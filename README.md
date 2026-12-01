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

Якщо змінилась лише документація, конвеєр зупиняється після job `changes`. Зміни в `infra/` запускають job `terraform` (fmt, validate), зміни в `k8s/` запускають job `k8s`: kubeconform перевіряє маніфести overlays разом зі схемами CRD, а promtool проганяє юніт-тести правил алертів.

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
| `infra/modules/rds` | PostgreSQL 16 у приватних підмережах, пароль write-only (у state не потрапляє) |
| `infra/modules/secrets` | секрети середовища в Secrets Manager: `db`, `app`, `grafana`, `telegram` |
| `infra/modules/dns` | зона Route 53 і CNAME на балансувальник ingress-nginx |
| `infra/envs/staging` | середовище staging з модулів, OIDC-роль для GitHub Actions, IRSA-роль для External Secrets |
| `infra/envs/local` | лише секрети, для перевірки з LocalStack і minikube |

```bash
cd infra/envs/staging
cp backend.hcl.example backend.hcl
terraform init -backend-config=backend.hcl
terraform plan
```

Стан зберігається в S3 з блокуванням через `use_lockfile`, окрема таблиця DynamoDB не потрібна.

Для `deploy.yml` потрібен секрет `HASH_SALT` (Settings → Secrets and variables → Actions) і середовища `staging` та `production`.

## Секрети

Секретів у репозиторії немає. Terraform генерує паролі ефемерними ресурсами і пише їх у Secrets Manager через write-only аргументи, тому вони не потрапляють ні в план, ні в state. У кластері External Secrets Operator читає `linkshort/<середовище>/*` і створює звичайні Secret: `linkshort-secrets` (DATABASE_URL збирається шаблоном з `db`, HASH_SALT з `app`), `postgres-secrets` у staging, `grafana-admin` і `alertmanager-telegram` у monitoring. В EKS оператор отримує роль через IRSA, локально ключі LocalStack.

```bash
helm upgrade --install external-secrets external-secrets/external-secrets \
  -n external-secrets --create-namespace -f k8s/platform/external-secrets/values-eks.yaml
kubectl apply -f k8s/platform/external-secrets/cluster-secret-store.yaml
```

Для minikube з LocalStack: `values-local.yaml`, `cluster-secret-store-local.yaml` і `infra/envs/local` з `AWS_ENDPOINT_URL=http://localhost.localstack.cloud:4566`.

## Моніторинг

```bash
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace -f k8s/platform/monitoring/values.yaml
kubectl apply -k k8s/platform/monitoring
```

Prometheus збирає `/metrics` через ServiceMonitor з `k8s/base`. Дашборд LinkShort у Grafana: запити, p95 редіректу, частка 5xx, переходи, поди, CPU і пам'ять. Алерти (`prometheusrule.yaml`):

| Алерт | Умова |
|---|---|
| LinkShortDown | немає доступних подів або метрики не збираються 1 хв |
| LinkShortSlowRedirects | p95 редіректу понад 100 мс протягом 5 хв |
| LinkShortHigh5xx | понад 1% відповідей 5xx протягом 5 хв |
| LinkShortPodRestarting | понад 2 перезапуски за 15 хв |

Alertmanager надсилає їх у Telegram, токен бота береться з `linkshort/<середовище>/telegram`.

## GitOps (ArgoCD)

Staging і конфігурація моніторингу розгортаються ArgoCD з гілки `develop`: застосунки описані в `k8s/argocd/`, синхронізація автоматична з `prune` і `selfHeal`. Зміна в `k8s/overlays/staging` потрапляє в кластер після коміту, без ручного `kubectl apply`. `spec.replicas` деплойменту ігнорується, бо ним керує HPA.

```bash
kubectl apply -f k8s/argocd/linkshort-staging.yaml
argocd app list
```
