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

Якщо змінилась лише документація, конвеєр зупиняється після job `changes`. Зміни в `infra/` запускають job `terraform` (fmt, validate).

Після розгортання в кожне середовище `deploy.yml` проганяє `scripts/smoke.sh` і колекцію Postman через Newman, а в staging ще й навантажувальний тест k6 з порогами. Якщо хоч одна перевірка падає, production не розгортається.

## Тести після розгортання

```bash
npx newman run tests/postman/linkshort.postman_collection.json -e tests/postman/staging.postman_environment.json
docker run --rm -i -e BASE_URL=http://host.docker.internal:8090 grafana/k6:1.4.2 run - < tests/k6/load.js
```

## Інфраструктура (Terraform)

| Каталог | Що описує |
|---|---|
| `infra/bootstrap` | S3-бакет для стану (версіонування, шифрування, без публічного доступу), застосовується один раз |
| `infra/modules/network` | VPC, публічні й приватні підмережі у 2 зонах, NAT, теги для балансувальників EKS |
| `infra/modules/eks` | кластер EKS, IAM-ролі, група вузлів на Graviton (t4g) |
| `infra/modules/rds` | PostgreSQL 16 у приватних підмережах, пароль у Secrets Manager |
| `infra/modules/dns` | зона Route 53 і CNAME на балансувальник ingress-nginx |
| `infra/envs/staging` | середовище staging з модулів, OIDC-роль для GitHub Actions |

```bash
cd infra/envs/staging
cp backend.hcl.example backend.hcl
terraform init -backend-config=backend.hcl
terraform plan
```

Стан зберігається в S3 з блокуванням через `use_lockfile`, окрема таблиця DynamoDB не потрібна.

Для `deploy.yml` потрібен секрет `HASH_SALT` (Settings → Secrets and variables → Actions) і середовища `staging` та `production`.
