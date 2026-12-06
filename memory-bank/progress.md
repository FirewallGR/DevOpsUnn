# Прогресс

## Сейчас

Все обязательные этапы 1–7 пройдены на стенде WSL Ubuntu 24.04. Черновик и PDF собраны.

## Что работает

- Исходники Memos 26.11.0, ветка `course-release`
- `.deb` `course-app_1.0-1_amd64.deb`, systemd `course-app`, пользователь `app`
- `pnpm test`: 192 файла / 1616 тестов
- pgBackRest: A есть / B нет на restore, C на restore-БД
- Docker UID 10001, HTTPS 301, blue/green 8/8
- Ansible на `course-clean`: Docker поставлен playbook, повтор `changed=0 failed=0`
- Ansible на основной ВМ: повтор bootstrap `changed=0`; Helm ревизия 5, 2 реплики v1
- Alertmanager: AppUnavailable firing 08:31:49Z / resolved 08:31:59Z
- Gitleaks 42/0; Trivy HIGH/CRITICAL код 42; SBOM содержит `golang.org/x/net`
- PAT: до 200/200, после 401/200; TLS serial …ACF6 → …ACF7

## Что осталось вне стенда

- [ ] Push в https://gitlab.com/meowmure/devopsunn.git
- [ ] PAT GitLab с правом `api` / токен runner из UI (GCM OAuth без scope `api`)
- [ ] Регистрация gitlab-runner тег `course`, protected
- [ ] Имена участников в таблице отчёта

## Известные ограничения

- WSL, не VirtualBox: svclb Traefik не слушает 80/443, HTTPS через NodePort 32610
- Поды падают, если Compose PostgreSQL остановлен (нет встроенной БД)
- Секреты только в `~/stand/.env`, `/etc/app/env`, `~/.course/` — не в Git и не в PDF
