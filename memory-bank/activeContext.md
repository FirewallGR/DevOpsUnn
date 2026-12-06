# Активный контекст

## Фокус

Семь этапов семестрового проекта по Memos на Ubuntu 24.04 (WSL) выполнены. Итоговый PDF: `report/project-team.pdf`.

## Принятые решения

- Сервис: Memos 26.11.0, SHA `b40d8a7b573774c52b022c8d6537d6baf2129dc0`
- Стенд: WSL Ubuntu-24.04 вместо VirtualBox/Multipass (Hyper-V включён, Multipass MSI 1603)
- Данные Memos в PostgreSQL 18; каталог `--data /var/lib/course-app` всё равно создаётся
- Образ адресуется digest; в k3s `imagePullPolicy: IfNotPresent`
- PostgreSQL для подов слушает `10.42.0.1:5432` (cni0) + `pg_hba` `10.42.0.0/16`
- Traefik svclb в WSL падает — клиент ходит на NodePort 32610
- Ansible не ставит `docker.io`, если Docker CE уже есть

## Контрольные идентификаторы (не секреты)

- Заметка этапа 1: `avvG3fjXUtcF5J5NjLAuhL`
- После переустановки: `L3rKBTX73fF82RepejFj63`
- A/B/C: `XqZzRZwiQQhji5t9AexxR2` / `Emgd6TyTp4FHL3AMRaU3Dk` / `CNLnUzqV3F33rTdWqzKTef`
- Копии: `20261206-080522F`, `20261206-080528F`, restore-копия `20261206-080601F`
- v1 digest `sha256:90f424fc739b5474288a4aabc626e8f69bdec7c777395f45e230a91a3906add2`
- v2 digest `sha256:dedb32d66e1f3bda6f7b4e83e222199f4d744b69c324eeccc30feb15426b670b`

## Что сделать команде перед сдачей

1. Вписать имена в таблицу вклада в PDF
2. GitLab: https://gitlab.com/meowmure/devopsunn.git — push `course-release`, защитить ветку, зарегистрировать runner тег `course` (нужен PAT с `api` или токен runner из UI)
3. Чистая ВМ `course-clean` уже импортирована; Ansible повтор `changed=0`
