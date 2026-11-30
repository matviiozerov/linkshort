# LinkShort

Сервіс скорочення посилань з аналітикою переходів (Основи DevOps, варіант 13).

## API

| Метод | Шлях | Опис |
|---|---|---|
| POST | `/api/links` | створити коротке посилання `{"url": "...", "alias": "необов'язково"}` |
| GET | `/api/links/{code}` | інформація про посилання |
| GET | `/api/links/{code}/stats` | статистика переходів |
| GET | `/{code}` | редірект на оригінальний URL |
| GET | `/health` | перевірка стану і версія образу (для Docker і Kubernetes) |
| GET | `/metrics` | метрики Prometheus |

## Локальний запуск

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
pytest -v
uvicorn app.main:app --reload
```

## Docker Compose

```bash
cp .env.example .env
docker compose up -d --build --wait
```

Сервіс буде доступний на http://localhost:8080. Стек складається з трьох контейнерів: `db` (PostgreSQL 16 з томом `pgdata`), `app` (FastAPI, порт назовні не відкритий) і `proxy` (Nginx, єдина точка входу). `proxy` стартує лише після того, як `app` пройде HEALTHCHECK, а `/metrics` назовні не віддається.

## CI/CD

| Workflow | Що робить |
|---|---|
| `pipeline.yml` | changes (paths-filter) → lint + test (матриця Python 3.11-3.13 × SQLite/PostgreSQL) + compose (стек через Nginx і смоук-тест) → build (образ у GHCR) → deploy-staging → deploy-production (лише main, з затвердженням) |
| `deploy.yml` | reusable workflow розгортання: піднімає образ з PostgreSQL і проганяє `scripts/smoke.sh` |

Якщо змінилась лише документація, конвеєр зупиняється після job `changes`.

Для `deploy.yml` потрібен секрет `HASH_SALT` (Settings → Secrets and variables → Actions) і середовища `staging` та `production`.
