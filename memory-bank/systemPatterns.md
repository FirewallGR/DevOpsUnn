# Системные паттерны

## Путь запроса по этапам

```mermaid
flowchart TD
  Laptop[Ноутбук]
  Laptop -->|этап 1 туннель| Systemd[systemd course-app]
  Systemd --> PG[(PostgreSQL 127.0.0.1:5432)]
  Laptop -->|этап 4 HTTPS| Nginx[Nginx proxy]
  Nginx --> Blue[blue или green]
  Blue --> PG
  Laptop -->|этап 5 HTTPS NodePort| Traefik[Traefik Ingress]
  Traefik --> Pods[Pod Memos]
  Pods --> PG2[(PostgreSQL 10.42.0.1:5432)]
```

## Решения

- Один том `pgdata` на весь семестр: данные переживают смену способа запуска
- Пользователь Linux `app` и роль PostgreSQL `app` — разные сущности с одним именем
- Образ приложения всегда идентифицируется **digest**, не тегом
- Memos: две реплики, `RollingUpdate`, `maxUnavailable: 0`
- Секреты: `/etc/app/env`, GitLab File variables, Kubernetes Secret. Не Git
- CA учебный (`~/course-ca`): год для CA, короткий срок для `app.lab`, перевыпуск на этапе 7 тем же CA
- Сборка образа: `go mod vendor` из‑за TLS timeout `go mod download` в Docker
- Ansible: не ставить `docker.io`, если `docker version` уже успешен
- k3s в WSL: публиковать Postgres на IP `cni0`; HTTPS клиента — NodePort Traefik

## Структура репозитория

| Путь | Назначение |
|------|------------|
| `packaging/` | Сборка `.deb` и unit systemd |
| `Dockerfile` | Образ v1/v2, UID 10001 |
| `.gitlab-ci.yml` | secrets → test → build → scan → deploy |
| `ansible/` | Стенд Compose |
| `chart/` | Helm-релиз в namespace `team` |
| `ci/scan-release.sh` | Trivy + SBOM |
| `monitor/` | Prometheus/Loki/Grafana (без токенов) |
| `client/` | Нагрузочный клиент этапа 4 |
| `stand-templates/` | Шаблоны Compose без паролей |
| `scripts/vm/` | Скрипты на учебной ВМ |
| `report/` | Черновик и PDF |

## Именование

- Пакет и служба: `course-app`
- Ветвь: `course-release` (protected)
- Тег runner: `course`
- DNS: `app.lab`
- Namespace k8s: `team`, SA: `deployer`
