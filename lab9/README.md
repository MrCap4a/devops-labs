# Лабораторная №9, вариант 12
В PowerShell: `powershell -ExecutionPolicy Bypass -File .\check.ps1`. Нужен запущенный Docker Desktop (Linux containers). Скрипт не трогает сторонние контейнеры, не публикует образ и оставляет учебные теги. Сохрани реальный вывод: `& .\check.ps1 2>&1 | Tee-Object checks.txt`. Для сравнения контекстов ищи `transferring context` в двух первых сборках; при кэше можно повторить сравнение с `--no-cache`. Размеры из `docker image inspect` — байты, а не объём передачи сжатого образа в registry.
Для проверки на хосте без Docker: `go test ./...` и `go run .`; маршруты перечислены в отчёте. `BROKEN_HEALTH=1` включает 500 на /health без пересборки. По методичке для отдельного дефектного образа можно добавить `ENV BROKEN_HEALTH=1` в стадию packed и собрать под другим тегом.
Публикация выполняется только владельцем: `docker login`, тегируй `dsh-length-lab9:1.0.0` под своим `<username>/length-service:1.0.0` и `latest`, отправь оба `docker push`. В чистом окружении сделай `docker pull <username>/length-service:1.0.0` и запусти с `-p 127.0.0.1:8099:8080`. Проверь три запроса и добавь ссылку Docker Hub в отчёт.


## Как объяснить на сдаче
1. Открой main.go. Запрос /ft-to-m?value=1 идёт в convert, умножает 1 на 0,3048 и возвращает JSON. В запросе /health отдельный обработчик.
2. Открой Dockerfile. builder компилирует; plain берёт только бинарник; packed получает тот же бинарник, но после UPX. Сравни plain и 1.0.0, чтобы не приписать UPX экономию от удаления Go.
3. В scratch нет даже оболочки, поэтому HEALTHCHECK вызывает сам бинарник с аргументом healthcheck. Флаг BROKEN_HEALTH=1 нужен только для демонстрации ответа 500.
4. Покажи docker images --digests dsh-length-lab9. Один ID у нескольких тегов означает один образ, а не пять копий.
