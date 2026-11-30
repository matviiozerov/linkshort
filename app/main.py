import hashlib
import os
import re
import secrets
import string
import time
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlparse

from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import FileResponse, RedirectResponse, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
from pydantic import BaseModel, HttpUrl
from sqlalchemy import DateTime, ForeignKey, String, create_engine, func, select, text
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column

DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./links.db")
BASE_URL = os.getenv("BASE_URL", "http://localhost:8000").rstrip("/")
HASH_SALT = os.getenv("HASH_SALT", "dev-salt")
APP_VERSION = os.getenv("APP_VERSION", "dev")

ALPHABET = string.ascii_letters + string.digits
ALIAS_RE = re.compile(r"^[A-Za-z0-9_-]{3,32}$")
RESERVED = {"api", "health", "metrics", "static", "docs", "openapi.json"}

connect_args = {"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {}
engine = create_engine(DATABASE_URL, connect_args=connect_args, pool_pre_ping=True)


class Base(DeclarativeBase):
    pass


class Link(Base):
    __tablename__ = "links"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(32), unique=True, index=True)
    url: Mapped[str] = mapped_column(String(2048))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))


class Click(Base):
    __tablename__ = "clicks"
    id: Mapped[int] = mapped_column(primary_key=True)
    link_id: Mapped[int] = mapped_column(ForeignKey("links.id", ondelete="CASCADE"), index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    referrer: Mapped[str] = mapped_column(String(255))
    device: Mapped[str] = mapped_column(String(16))
    visitor: Mapped[str] = mapped_column(String(16))


LINKS_CREATED = Counter("links_created_total", "Створені короткі посилання")
REDIRECTS = Counter("redirects_total", "Переходи за посиланнями", ["result"])
REQUEST_TIME = Histogram(
    "http_request_duration_seconds", "Час обробки запиту", ["method", "path", "status"]
)


@asynccontextmanager
async def lifespan(app):
    Base.metadata.create_all(engine)
    yield


app = FastAPI(title="LinkShort", lifespan=lifespan)


@app.middleware("http")
async def measure(request: Request, call_next):
    start = time.perf_counter()
    # необроблений виняток (наприклад, база недоступна) доходить сюди без відповіді,
    # а клієнт отримує 500 - його теж треба порахувати, інакше алерт на 5xx мовчить
    status = 500
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        route = request.scope.get("route")
        path = route.path if route else "unknown"
        REQUEST_TIME.labels(request.method, path, status).observe(time.perf_counter() - start)


class LinkIn(BaseModel):
    url: HttpUrl
    alias: str | None = None


def link_out(link):
    return {"code": link.code, "url": link.url, "short_url": BASE_URL + "/" + link.code}


@app.get("/", include_in_schema=False)
def index():
    return FileResponse(Path(__file__).parent / "static" / "index.html")


@app.get("/health")
def health():
    with engine.connect() as conn:
        conn.execute(text("select 1"))
    return {"status": "ok", "version": APP_VERSION}


@app.get("/metrics", include_in_schema=False)
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.post("/api/links", status_code=201)
def create_link(data: LinkIn):
    with Session(engine) as db:
        if data.alias:
            if not ALIAS_RE.match(data.alias) or data.alias.lower() in RESERVED:
                raise HTTPException(400, "Некоректний аліас")
            if db.scalar(select(Link).where(Link.code == data.alias)):
                raise HTTPException(409, "Аліас вже зайнятий")
            code = data.alias
        else:
            code = "".join(secrets.choice(ALPHABET) for _ in range(7))
            while db.scalar(select(Link).where(Link.code == code)):
                code = "".join(secrets.choice(ALPHABET) for _ in range(7))
        link = Link(code=code, url=str(data.url), created_at=datetime.now(timezone.utc))
        db.add(link)
        db.commit()
        LINKS_CREATED.inc()
        return link_out(link)


@app.get("/api/links/{code}")
def get_link(code: str):
    with Session(engine) as db:
        link = db.scalar(select(Link).where(Link.code == code))
        if not link:
            raise HTTPException(404, "Посилання не знайдено")
        return link_out(link)


@app.get("/api/links/{code}/stats")
def link_stats(code: str):
    with Session(engine) as db:
        link = db.scalar(select(Link).where(Link.code == code))
        if not link:
            raise HTTPException(404, "Посилання не знайдено")
        clicks = db.scalar(select(func.count()).where(Click.link_id == link.id))
        unique = db.scalar(
            select(func.count(func.distinct(Click.visitor))).where(Click.link_id == link.id)
        )
        day = func.date(Click.created_at)
        by_day = db.execute(
            select(day, func.count()).where(Click.link_id == link.id).group_by(day).order_by(day)
        ).all()
        referrers = db.execute(
            select(Click.referrer, func.count().label("n"))
            .where(Click.link_id == link.id)
            .group_by(Click.referrer)
            .order_by(func.count().desc())
            .limit(10)
        ).all()
        devices = db.execute(
            select(Click.device, func.count()).where(Click.link_id == link.id).group_by(Click.device)
        ).all()
        return {
            **link_out(link),
            "clicks": clicks,
            "unique_visitors": unique,
            "by_day": [{"day": str(d), "clicks": n} for d, n in by_day],
            "referrers": [{"referrer": r, "clicks": n} for r, n in referrers],
            "devices": {d: n for d, n in devices},
        }


@app.api_route("/{code}", methods=["GET", "HEAD"], include_in_schema=False)
def follow(code: str, request: Request):
    with Session(engine) as db:
        link = db.scalar(select(Link).where(Link.code == code))
        if not link:
            REDIRECTS.labels("not_found").inc()
            raise HTTPException(404, "Посилання не знайдено")
        # HEAD шлють прев'ю месенджерів, це не перехід
        if request.method == "HEAD":
            return RedirectResponse(link.url, status_code=307)
        ua = request.headers.get("user-agent", "")
        # за проксі реальний ip приходить у X-Forwarded-For
        ip = request.headers.get("x-forwarded-for", request.client.host).split(",")[0].strip()
        referrer = urlparse(request.headers.get("referer", "")).netloc or "direct"
        device = "mobile" if "Mobile" in ua or "Android" in ua else "desktop"
        visitor = hashlib.sha256((HASH_SALT + ip + ua).encode()).hexdigest()[:16]
        db.add(Click(
            link_id=link.id,
            created_at=datetime.now(timezone.utc),
            referrer=referrer[:255],
            device=device,
            visitor=visitor,
        ))
        db.commit()
        REDIRECTS.labels("ok").inc()
        return RedirectResponse(link.url, status_code=307)
