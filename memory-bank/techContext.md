# Технический контекст

## Хост

- ОС ноутбука: Windows 10
- Hyper-V включён — VirtualBox не используем; Multipass не встал (MSI 1603)
- Стенд: WSL2 `Ubuntu-24.04` (course-main) и `course-clean` (чистая ВМ этапа 5)
- GitLab: https://gitlab.com/meowmure/devopsunn.git
- SSH/туннели: порт 2222 при необходимости; с хоста команды через `wsl -d Ubuntu-24.04`
- Исходники: `C:\Users\sskam\Desktop\devops` ↔ `/mnt/c/Users/sskam/Desktop/devops` и копия `~/course`

## Стек на ВМ

- Docker Engine (CE) + Compose plugin, не пакет `docker.io`
- PostgreSQL 18 (образ `course-pgbackrest:18`) + pgBackRest
- Go 1.27.2, Node.js 24, pnpm 11.0.1 (сборка `.deb` и образа)
- GitLab Shell runner 19.6.2, тег `course` (не зарегистрирован)
- k3s + Traefik + Helm 3
- Gitleaks 8.24.3, Trivy 0.77.0, Ansible 2.16.3, jq, Buildx

## Приложение

- Memos 26.11.0, SHA `b40d8a7b573774c52b022c8d6537d6baf2129dc0`
- API: `POST /api/memos`, `GET /api/memos/{id}`, Bearer PAT
- Health: `GET /healthz` → `Service ready.`
- Драйвер: `MEMOS_DRIVER=postgres`, DSN на loopback или `10.42.0.1:5432`

## CI

- GitLab университета (URL уточняется командой)
- Стадии: `secrets`, `test`, `build`, `scan`, `deploy`
- Тесты: `cd web && pnpm install --frozen-lockfile && pnpm test`
- Платформа скана: `linux/amd64`

## Цели восстановления и доступности (учебные)

- RTO: 30 минут (факт restore ≈ 17 с)
- RPO: 1 час (факт окно < 1 мин)
- SLO: 99% успешных HTTPS-проб за 30 дней; учебный замер — окно 5 минут
