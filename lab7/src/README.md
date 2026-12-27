# Hotel service — лабораторная работа 7 — вариант 12

Вариант 12: мониторинг pipeline, публикация метрик в Prometheus через Pushgateway.

После создания репозитория замените OWNER и REPO в бейджах:

![CI](https://github.com/OWNER/REPO/actions/workflows/ci.yml/badge.svg)
![Docker](https://github.com/OWNER/REPO/actions/workflows/docker.yml/badge.svg)

## Подготовка

```bash
bash generate.sh
go run .
```

Матрица Go 1.21/1.22 оставлена по прямому требованию методички. Это учебная матрица, не рекомендация для нового production-проекта. Версии зависимостей и protobuf-плагинов закреплены. go.sum и сгенерированный пакет pb включены в комплект.

## GitHub и Docker Hub

1. Создайте репозиторий, загрузите содержимое `src` в его корень, включая скрытые `.github`, `.gitignore`, `.golangci.yml`.
2. Добавьте секреты `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`. Имя пользователя Docker Hub должно быть в нижнем регистре.
3. CI запускается на push в main и PR. Сохраняются два артефакта покрытия с разными именами. В Actions откройте Build, Test, Run golangci-lint.
4. Docker workflow генерирует protobuf, запускает тесты, затем строит образ. При PR публикация выключена. При push main или v* публикуются соответствующие теги и sha-тег.
5. Проверьте опубликованный образ:

```bash
docker pull ВАШ_ЛОГИН/hotel-service:main
docker run --rm -p 8080:8080 -p 9090:9090 ВАШ_ЛОГИН/hotel-service:main
curl -i localhost:8080/healthz
```

Проверки API приведены в requests.http и README лабораторной №6.

## Проверка отказа и защиты main

В Settings → Branches добавьте правило main: Require a pull request before merging, Require status checks to pass. Обязательные проверки: `Build and Test (Go 1.21)`, `Build and Test (Go 1.22)`, а также Docker job, если он нужен для допуска к слиянию. Проверьте, что у вашего аккаунта не включён обход правила.

```bash
git switch -c test/ci-failure
printf '\nvar broken = undefinedVariable\n' >> main.go
git add main.go
git commit -m 'Demonstrate CI failure'
git push -u origin test/ci-failure
```

Создайте PR: ошибка должна блокировать слияние. Сохраните реальный лог. Затем удалите добавленную строку, сделайте коммит, дождитесь зелёных проверок и слейте PR. Неиспользуемая локальная переменная или неопределённое имя обнаруживается уже компилятором; это не доказательство работы отдельного линтера. Для проверки govet отдельно добавьте в тестовой ветке неверный формат `fmt.Printf("%d", "text")`: шаг golangci-lint должен сообщить проблему.

## Покрытие и кэш

Скачайте артефакт coverage-go-1.22, затем `go tool cover -html=coverage.out -o coverage.html`. Сравните длительность двух запусков на одинаковой версии Go и записи Cache restored. Запишите реальные значения. Кэш не гарантирует ускорение на каждом запуске; время не подставлено заранее.

## Мониторинг по варианту 12

```bash
docker compose -f monitoring/compose.yml up -d
PUSHGATEWAY_URL=http://localhost:9091 PIPELINE_RESULT=success GO_VERSION=1.22 bash scripts/push-metrics.sh
curl -fsS localhost:9091/metrics
```

Prometheus: http://localhost:9092, запросы `ci_pipeline_success`, `ci_pipeline_duration_seconds`, `time() - ci_pipeline_last_run_timestamp_seconds`.

Для GitHub-hosted runner адрес localhost компьютера недоступен. Нужен доступный runner'у HTTPS endpoint с аутентификацией либо собственный runner с доступом к Pushgateway. Сохраните его в `PUSHGATEWAY_URL`, при использовании bearer proxy — токен в `PUSHGATEWAY_TOKEN`. Локальный compose намеренно слушает только loopback. Без внешнего endpoint публикация из GitHub не выполнится. Шаг публикации не меняет результат проверок кода при сбое мониторинга; сам сбой виден в логе и step outcome.

Метрики публикуются только из доверенного push в main. PR не получает секретов и не перезаписывает метрики основной ветки. Матрица различается label go_version. Ключи не содержат run_id или SHA, чтобы не накапливать серии. Для вывода проекта из эксплуатации удалите группы:

```bash
curl -X DELETE http://localhost:9091/metrics/job/hotel_ci/repository/OWNER_REPO/go_version/1.21
curl -X DELETE http://localhost:9091/metrics/job/hotel_ci/repository/OWNER_REPO/go_version/1.22
```

Публикация, реальное ускорение кэша, зелёный CI и branch protection в этой сессии не подтверждены. После выполнения сохраните скриншоты и обновите раздел проверки отчёта.

## Документация

https://pkg.go.dev/github.com/go-kit/kit/transport/grpc

https://prometheus.io/docs/practices/pushing/
