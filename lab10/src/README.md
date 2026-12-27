# Лабораторная №10 • вариант 12
Сервис «Отели» из работы №6: HTTP и gRPC оставлены, хранилище заменено на PostgreSQL. В каталоге исходников выполните:
```powershell
Copy-Item .env.example .env
docker compose config --services
docker compose up -d --build
docker compose ps -a
.\verify.ps1
```
Для регулярного запуска таблица создаётся автоматически контейнером migrate. В .env можно изменить APP_PORT и выполнить docker compose up -d; внутренний порт не меняется. DB_DSN содержит учебные реквизиты подключения: при смене логина, пароля или базы правьте и эту строку. Не публикуйте полный вывод docker compose config с паролем. Порт базы наружу не проброшен.
 
Проверка варианта: сценарий показывает schema_migrations v2 → v1 → v2, наличие столбца notes и GET уже созданного номера после отката. Ручной откат (из PowerShell, после обычного запуска): `docker compose run --rm --no-deps migrate -path=/migrations "-database=$(((Get-Content .env | Select-String '^DB_DSN=').Line).Substring(7))" down 1`. Ключевое ограничение: down 1 удаляет только столбец notes, включая его содержимое; таблица и остальные данные остаются. Следующий обычный запуск мигратора возвращает v2.

Для проверки ошибки старта создайте отдельный проект, а не изменяйте работающий:
```powershell
docker compose -p hotel10-unready -f compose.yaml -f compose.unready.yaml up -d db
docker compose -p hotel10-unready -f compose.yaml -f compose.unready.yaml run --build --no-deps app
docker compose -p hotel10-unready down -v
```
У второго запуска ожидается cannot connect to db, если образ app заранее собран и запуск успел в 15-секундное окно. Если сборка заняла его, повторите после очистки без --build. В штатной конфигурации healthcheck базы и завершение мигратора предшествуют запуску app.

stop сохраняет контейнеры, сеть и том; down удаляет контейнеры и сеть, оставляя том; down -v дополнительно удаляет данные тома проекта. verify.ps1 применяет down -v только к своему случайно названному проекту. Для логов вручную используйте docker compose logs -f app; для оболочки docker compose exec app sh.
