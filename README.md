# telemetry-gitops

Сервис телеметрии «СмартДом» и конвейер его доставки в кластер по схеме GitOps
(вариант 06, slug `230237-v06`).

## Путь коммита

`git push` в `app/` → GitHub Actions: тесты и проверка правил → образ
`ghcr.io/alekasndr1/telemetry:<SHA>` → коммит бота с новым тегом в `infra/` → Argo CD приводит кластер
к состоянию git. Доступ к кластеру конвейеру не требуется.

Тот же конвейер открывает Pull Request в
[telemetry-gitops-infra](https://github.com/Alekasndr1/telemetry-gitops-infra). После слияния начинается
canary-развёртывание средствами Argo Rollouts.

## Содержимое

| Путь | Назначение |
| --- | --- |
| `app/` | сервис на FastAPI (порт 8086), тесты, `Dockerfile` |
| `infra/` | `deployment.yaml` и `service.yaml`; за каталогом следит приложение Argo CD `telemetry` |
| `argocd/` | описания приложений Argo CD `telemetry` и `telemetry-canary` |
| `terraform/` | стенд на OpenTofu: namespace, ConfigMap, квоты, Argo Rollouts, ingress-nginx |
| `policy/` | правила conftest для манифестов и плана OpenTofu, тесты правил |
| `.github/workflows/ci.yml` | тесты → образ → GHCR → бамп тега → Pull Request в infra-репозиторий |
| `.github/workflows/policy.yml` | проверка манифестов и плана OpenTofu |

## Сервис

| Метод и путь | Назначение |
| --- | --- |
| `GET /` | версия (SHA коммита), имя пода, `230237-v06` |
| `GET /config` | порог температуры из ConfigMap и порт |
| `GET /health/live`, `GET /health/ready` | пробы liveness и readiness |
| `POST /readings` | оценка показания датчика, например `{"device_id": "thermo-01", "value": 33.0}` |

## Секреты

| Секрет репозитория | Назначение |
| --- | --- |
| `GITHUB_TOKEN` | выдаётся GitHub Actions: push образа в GHCR и коммит бота в этот репозиторий |
| `INFRA_PAT` | fine-grained token только на `telemetry-gitops-infra` (`Contents`, `Pull requests`) |
