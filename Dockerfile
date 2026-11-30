FROM python:3.12-slim AS build
WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM python:3.12-slim
WORKDIR /srv
COPY --from=build /install /usr/local
COPY app ./app
RUN useradd --create-home appuser
USER appuser
ARG APP_VERSION=dev
ENV PYTHONUNBUFFERED=1 APP_VERSION=$APP_VERSION
EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=3s --retries=3 --start-period=20s --start-interval=2s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')"
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
