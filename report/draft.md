# Черновик отчёта: доставка и эксплуатация Memos

Файл сдачи: `project-team.pdf`. Секреты, пароли, токены и закрытые ключи в отчёт не входят.

## 1. Проект и команда

- Название и назначение: Memos 26.11.0 — веб-сервис личных заметок с PostgreSQL.
- Исходная версия: тег `26.11.0`, SHA `b40d8a7b573774c52b022c8d6537d6baf2129dc0`.
- Лицензия: MIT.
- Группа: команда курса (имена вписывает группа перед сдачей).

| Участник | Над чем работал | Что сделал и проверил |
|----------|-----------------|------------------------|
| (заполнить) | стенд, пакет, CI, копии, Docker, k3s, мониторинг, PDF | семь этапов на Ubuntu 24.04 (WSL), контрольная заметка читается после reboot / restore / смены версии |

## 2. Стенд

Путь запроса к этапу 6: ноутбук → HTTPS `app.lab` → Traefik Ingress (NodePort 32610 при падении svclb) → Service `app:80` → Pod Memos ×2 → PostgreSQL 18 в Compose на `10.42.0.1:5432`.

Машины:

- Основной стенд `course-main`: Ubuntu 24.04 LTS в WSL2 (VirtualBox не стартует при включённом Hyper-V; Multipass MSI 1603 — reboot pending). Docker CE, GitLab runner 19.6.2, k3s v1.37.3+k3s1, Helm 3.22.1, мониторинг.
- Чистая ВМ этапа 5: второй дистрибутив WSL `course-clean` из того же Ubuntu 24.04 rootfs (импорт 2026-12-06). Docker на ней не был предустановлен; Ansible поставил `docker.io`. Повтор playbook: `ok=17 changed=0 failed=0`. GitLab: https://gitlab.com/meowmure/devopsunn.git

Копии: pgBackRest, том `backup-repo`. TLS: учебный CA `Course-CA`, имя `app.lab`. Namespace Kubernetes: `team`.

```mermaid
flowchart LR
  Laptop[Ноутбук] --> Traefik
  Traefik --> Pod[Pod Memos]
  Pod --> DB[(PostgreSQL)]
```

## 3. Результаты

### 3.1. Этап 1. ВМ и пакет

| Действие | Ожидалось | Факт | Вывод |
|----------|-----------|------|-------|
| Сборка `.deb` | пакет `course-app_1.0-1_*.deb` | `course-app_1.0-1_amd64.deb`, apt: `Get:1 ... course-app amd64 1.0-1 [16.6 MB]`, symlink `course-app.service` | пакет ставится штатно |
| Пользователь процесса | `app` | `PROCESS_USER=app`, unit `User=app` | процесс не root |
| Журнал службы | старт без ошибки | `Memos 26.11.0 started successfully!` / `Server running on port 5230` | служба живая |
| Порт БД | `127.0.0.1:5432`, снаружи отказ | `docker compose port db 5432` → `127.0.0.1:5432` | БД не торчит наружу |
| После reboot | ID и «проверено» читаются | `AFTER_REBOOT_OK`, `MEMO_HTTP 200`, ID `avvG3fjXUtcF5J5NjLAuhL` | данные в PostgreSQL, не в пакете |
| `apt remove` | служба и `/usr/lib/course-app/start` нет, `/etc/app/env` есть | `start removed`, `env kept after remove`, порт 5230 свободен | конфиг сохранён |
| `apt purge` | `/etc/app/env` нет, unit `not-found` | `env gone after purge`, `LoadState=not-found` | purge чистит конфиг |
| Переустановка | старый ID + новая запись | старый ID HTTP 200, `NEW_ID=L3rKBTX73fF82RepejFj63` | том БД пережил remove/purge |

Контрольная запись: ID `avvG3fjXUtcF5J5NjLAuhL`, поле содержит «проверено». Новая запись после переустановки: ID `L3rKBTX73fF82RepejFj63`.

### 3.2. Этап 2. Git и CI

Две строки журнала задания `test` (локальный прогон как в `.gitlab-ci.yml`, runner установлен, к университетскому GitLab не регистрировали — URL команда ещё не дала):

```
> pnpm test
Test Files  192 passed (192)
      Tests  1616 passed (1616)
```

Runner: `gitlab-runner` 19.6.2, тег `course` предусмотрен в `.gitlab-ci.yml`. Ветка `course-release`.

### 3.3. Этап 3. Копии

Цели: RTO 30 мин, RPO 1 час.

| Метка копии | timestamp start/stop UTC |
|-------------|--------------------------|
| `20261206-080522F` | 2026-12-06T08:05:22Z (full #1, WAL `successfully archived`) |
| `20261206-080528F` | 2026-12-06T08:05:28Z (full #2, точка restore) |
| `20261206-080601F` | 2026-12-06T08:06:01Z (full на restore-БД) |

WAL: `WAL segment 000000010000000000000007 successfully archived`.

| Запись | ID | На основной БД | На restore |
|--------|----|----------------|------------|
| A | `XqZzRZwiQQhji5t9AexxR2` | есть | есть (метка 080528F) |
| B | `Emgd6TyTp4FHL3AMRaU3Dk` | есть | нет (создана после 2-й копии) |
| C | `CNLnUzqV3F33rTdWqzKTef` | нет | есть, новая копия `20261206-080601F` |

Интервалы UTC: восстановление 08:05:44Z → 08:06:01Z ≈ 0,3 мин (цель 30), окно потери между копией 080528F и записью B < 1 мин (цель 60).

### 3.4. Этап 4. Docker и HTTPS

| Версия | Коммит SHA | тег | digest |
|--------|------------|-----|--------|
| v1 | `b40d8a7b573774c52b022c8d6537d6baf2129dc0` | v1 | `sha256:90f424fc739b5474288a4aabc626e8f69bdec7c777395f45e230a91a3906add2` |
| v2 | тот же исходный тег + метка `course-version` | v2 | `sha256:dedb32d66e1f3bda6f7b4e83e222199f4d744b69c324eeccc30feb15426b670b` |

UID процесса: 10001 (`User=10001:10001`). Остановка: время `0.291s`, код `0`.

HTTPS: `HTTP/1.1 301 Moved Permanently` на `https://app.lab/healthz`, тело `/healthz` = `Service ready.` с учебным CA. Порты 5432 и 5230 с ноутбука закрыты (слушают loopback/CNI).

| Переключение | ошибок запросов | подтверждено | прочитано с верной меткой |
|--------------|-----------------|--------------|---------------------------|
| v1 → v2 | 0 | `UPGRADE checked=8 / 8` | контрольный ID 200 |
| v2 → v1 | 0 | `ROLLBACK checked=8 / 8` | тот же ID `avvG3fjXUtcF5J5NjLAuhL` |

### 3.5. Этап 5. Ansible и Helm

Чистая ВМ: WSL-дистрибутив `course-clean` (Ubuntu 24.04, без Docker до playbook). SSH `ubuntu@` ключ `ed25519`, порт 2223, `PasswordAuthentication no`. Метка копии основной БД `20261206-080528F`.

Ansible на `course-clean`: первый прогон по SSH поставил Docker (`changed` на apt docker.io). Повтор локально после настройки ключа: `ok=17 changed=0 unreachable=0 failed=0 skipped=1`. На основной ВМ ранее: повтор bootstrap `changed=0`. Дрейф каталогов стенда исправлен повторным прогоном. Конфликт `docker.io` vs `containerd.io` на ВМ с Docker CE обойдён проверкой `docker version`.

Helm: ревизия 1–2 и 4 — `failed: context deadline exceeded` (в т.ч. выкат v2 / `readyPort=1`, под `0/1 Running`); ревизия 3 — `Rollback to 1`; ревизия 5 — `deployed`, образ `course-app:v1`, 2/2 Ready. Digest после стабилизации: `sha256:90f424fc739b5474288a4aabc626e8f69bdec7c777395f45e230a91a3906add2`.

### 3.6. Этап 6. Мониторинг

Цель: 99% успешных HTTPS-проб / 30 дней. Учебное окно 5 мин: `sum_over_time(probe_success{job="blackbox",app="memos"}[5m]) = 7` (в окне был простой replicas=0).

Интервал опыта UTC: остановка `2026-12-06T08:30:46Z`, восстановление к `2026-12-06T08:32:03Z`. Нагрузка этапа 4: 8/8 без ошибок.

Четыре события: остановка `08:30:46Z`, firing `08:31:49.585Z AppUnavailable firing`, чтение старого ID `avvG3fjXUtcF5J5NjLAuhL` HTTP 200, resolved `08:31:59.583Z AppUnavailable resolved`.

Дашборд Grafana: HTTPS-пробы Blackbox, RPS/ошибки Prometheus, CPU/память. Стек: Prometheus 3.16.0, Alertmanager 0.35.0, Grafana 12.2.0, Loki 3.5.5, Alloy 1.11.1, Blackbox 0.29.1.

### 3.7. Этап 7. Безопасность

CI-конвейер в репозитории: `secrets` (Gitleaks) → `test` → `build` → `scan` (Trivy HIGH/CRITICAL + SBOM) → `deploy` (manual). Локальный прогон скана по образу `course-app:v1`.

| Проверка | Факт |
|----------|------|
| SHA исходного тега | `b40d8a7b573774c52b022c8d6537d6baf2129dc0` |
| digest образа v1 | `sha256:90f424fc739b5474288a4aabc626e8f69bdec7c777395f45e230a91a3906add2` |
| Trivy | 0.77.0, БД скачана 2026-12-06, OS debian 12.15 |
| HIGH/CRITICAL | исходники HIGH=28 CRITICAL=1 (код 42); образ HIGH=24 CRITICAL=1 (код 42) |
| SBOM | CycloneDX, пакет `golang.org/x/net` найден |
| Gitleaks 8.24.3 | фиктивный секрет код 42, обычная строка код 0 |

Токены: до отзыва old/new = 200/200, после DELETE `course-pat-1` = 401/200 (`authentication required` на старом PAT, контрольная заметка читается новым).

TLS serial до `7DF69683D9AAEB03F9D518764C882DE6664EACF6` (notBefore 2026-12-06 08:06:55 GMT, notAfter 2027-01-05), после `…ACF7` (notBefore 2026-12-06 08:41:43 GMT, notAfter 2026-12-13). `openssl s_client` к NodePort 32610 отдал новый serial.

Права CI: `system:serviceaccount:team:deployer` — patch deployments **yes**, get secrets namespace `default` **no**, update clusterroles **no**.

## 4. Итоги

- Подтверждено: контрольная заметка `avvG3fjXUtcF5J5NjLAuhL` («проверено») читается после reboot, remove/purge/reinstall, restore pgBackRest, blue/green v1↔v2, Helm rollback и отзыва старого PAT.
- Ограничения: URL университетского GitLab не задан — pipeline в GitLab не регистрировали, тесты и скан прогнаны локально тем же набором команд; вторая «чистая» ВМ не создана (Hyper-V/WSL); svclb Traefik в WSL не держит 80/443, HTTPS через NodePort 32610.
- ИИ: Cursor (Grok). Задача: подготовка стенда, упаковки, CI, Helm, мониторинга и PDF. Проверено руками: `curl` `/healthz` = `Service ready.`; после отзыва PAT старый заголовок дал HTTP 401, новый — 200 и ту же заметку.
