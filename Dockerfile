FROM python:3.12-slim AS build
WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

FROM python:3.12-slim
WORKDIR /srv
COPY --from=build /install /usr/local
COPY app ./app
# числовий UID: kubelet з runAsNonRoot не може перевірити користувача за іменем
RUN useradd --create-home --uid 10001 appuser
USER 10001
ARG APP_VERSION=dev
ENV PYTHONUNBUFFERED=1 APP_VERSION=$APP_VERSION
EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=3s --retries=3 --start-period=20s --start-interval=2s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')"
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
