# LinkShort

Сервіс скорочення посилань з аналітикою переходів (ЛР1, Основи DevOps, варіант 13).

## API

| Метод | Шлях | Опис |
|---|---|---|
| POST | `/api/links` | створити коротке посилання `{"url": "...", "alias": "необов'язково"}` |
| GET | `/api/links/{code}` | інформація про посилання |
| GET | `/api/links/{code}/stats` | статистика переходів |
| GET | `/{code}` | редірект на оригінальний URL |
| GET | `/health` | перевірка стану (для Docker і Kubernetes) |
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
docker compose up --build
```

Сервіс буде доступний на http://localhost:8000.
