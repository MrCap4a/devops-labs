#import "../template/src/export.typ": gost

#set page(
  paper: "a4",
  margin: (top: 2cm, bottom: 2cm, left: 3cm, right: 1.5cm)
)

#set text(
  font: ("Times New Roman", "Liberation Serif"),
  size: 14pt
)

#show raw: set text(font: ("JetBrainsMono NF", "JetBrains Mono", "Menlo"), size: 10pt)
#show raw.where(block: true): it => block(
  width: 100%,
  breakable: false,
  fill: luma(248),
  stroke: 0.5pt + luma(180),
  inset: 10pt,
  radius: 3pt,
  it,
)

#align(center)[
  Министерство науки и высшего образования Российской Федерации
  Федеральное государственное автономное образовательное учреждение
  высшего образования \
  «СЕВЕРО-КАВКАЗСКИЙ ФЕДЕРАЛЬНЫЙ УНИВЕРСИТЕТ»
]

#v(1.2cm)

#align(center)[
  Департамент цифровых, робототехнических
  систем и электроники \
  Институт перспективной инженерии
]

#v(2cm)

#align(center)[
  *ОТЧЕТ* \
  *ПО ЛАБОРАТОРНОЙ РАБОТЕ №7* \
  *дисциплины «Контейнерные технологии и DevOps»* \
  *Тема: Непрерывная интеграция и доставка* \
]

#v(2cm)

#show grid: set text(size: 12pt)
#grid(
  columns: (1fr, 1fr),

  align(left)[],

  align(left)[
    Выполнил: \
    Шевченко Денис Александрович \
    4 курс, группа ПИЖ-б-о-23-2 \
    09.03.04 «Программная инженерия», \
    очная форма обучения \

    #v(0.5em)
    #line(length: 100%)
    #v(-0.7em)
    #align(center)[(подпись)]

    Работу проверил: \
    Потапов Иван Романович

    #v(0.5em)
    #line(length: 100%)
    #v(-0.7em)
    #align(center)[(подпись)]
  ]
)


#v(2cm)

#align(left)[
  Отчет защищен с оценкой #box(width: 3cm, height: 1em, stroke: (bottom: 0.5pt))[]
  Дата защиты #box(width: 3cm, height: 1em, stroke: (bottom: 0.5pt))[]
]

#align(center)[
  \
  Ставрополь, 2026 г.
]

#pagebreak()

#show: gost.with(
  hide-title: true,
  add-pagebreaks: false,
  city: "Ставрополь",
  year: 2026,
)

= Цель работы

Подготовить CI/CD для сервиса из работы №6: сборку, тестирование, линтинг, Docker, кэш и артефакты. Индивидуальный вариант 12 — мониторинг pipeline в Prometheus через Pushgateway.

= Ход работы

== Подготовка проекта

Каталог `src` содержит самостоятельную копию сервиса, `.github/workflows/ci.yml`, `docker.yml`, Dockerfile, скрипт метрик и локальный стенд мониторинга. В GitHub нужно загрузить всё содержимое src в корень репозитория, включая скрытые файлы.

== Матрица и линтинг

CI запускается на push в main и PR. Матрица содержит Go 1.21 и 1.22 по прямому требованию методички. Версии учебные и сохранены для соответствия заданию. `fail-fast: false` позволяет получить результаты обоих job.

```yaml
strategy:
  fail-fast: false
  matrix:
    go-version: ['1.21', '1.22']
```

Шаги: checkout, setup-go, кэш, установка protoc, генерация protobuf, зависимости, golangci-lint, Build, Test, загрузка покрытия. Линтер версии 1.60.3 включает govet, ineffassign, staticcheck и unused.

```yaml
- name: Run golangci-lint
  uses: golangci/golangci-lint-action@v6
  with:
    version: v1.60.3
    args: --timeout=5m
```

Для проверки отказа в отдельной ветке добавляется `var broken = undefinedVariable`. CI должен завершиться ошибкой. Это проверяет компиляцию; для отдельной проверки govet используется неверный формат `fmt.Printf`. Затем ошибка удаляется, сохраняется коммит и повторяется запуск.

== Кэш и артефакты

Кэшируются модули, результаты Go build и плагины `.tools`. Ключ включает ОС, Go и хэш go.mod, контракта и скрипта генерации. `actions/setup-go` не включает второй независимый кэш.

Тесты запускаются с `-race` и `-coverprofile=coverage.out`. Артефакты матрицы имеют разные имена `coverage-go-1.21` и `coverage-go-1.22`.

```sh
go tool cover -html=coverage.out -o coverage.html
```

Эффективность кэширования оценивается сравнением длительности двух запусков на одной версии Go и наличием сообщения Cache restored в журнале.

== Dockerfile

```dockerfile
FROM golang:1.22-alpine AS builder
RUN apk add --no-cache bash protobuf
WORKDIR /app
COPY go.mod ./
RUN go mod download
COPY . .
RUN mkdir -p /tools &&     GOBIN=/tools go install google.golang.org/protobuf/cmd/protoc-gen-go@v1.33.0 &&     GOBIN=/tools go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@v1.3.0
RUN PATH="/tools:$PATH" protoc --go_out=. --go_opt=module=devops/hotel     --go-grpc_out=. --go-grpc_opt=module=devops/hotel proto/hotel.proto
RUN go mod tidy && CGO_ENABLED=0 GOOS=linux go build -trimpath -o /server .

FROM alpine:3.20
RUN apk add --no-cache ca-certificates && adduser -D -u 10001 app
WORKDIR /app
COPY --from=builder /server /app/server
USER app
EXPOSE 8080 9090
ENTRYPOINT ["/app/server"]
```

Первый этап генерирует protobuf и собирает статический Linux-бинарник. Поэтому сборка не требует заранее созданной папки pb на компьютере. Второй этап содержит бинарник и сертификаты; процесс работает от непривилегированного пользователя. Порты 8080 и 9090 соответствуют HTTP и gRPC.

== Сборка и публикация образа

Docker workflow запускается на push main, push `v*` и PR. Генерация и тесты выполняются до публикации. При PR вход в Docker Hub и push выключены. При доверенном push используются секреты DOCKERHUB_USERNAME и DOCKERHUB_TOKEN. metadata-action формирует теги ветки, PR, версии и SHA.

```sh
docker pull ВАШ_ЛОГИН/hotel-service:main
docker run --rm -p 8080:8080 -p 9090:9090 \
  ВАШ_ЛОГИН/hotel-service:main
curl -i localhost:8080/healthz
```

== Бейджи и защита main

Бейджи CI и Docker в README связываются с workflow соответствующего репозитория и отображают их статус.

Для main требуется включить обязательный PR и проверки Build and Test для Go 1.21 и 1.22. Создаётся PR с ошибкой: слияние должно блокироваться. После исправления и успешных проверок выполняется merge. Для демонстрации учётная запись не должна обходить правило защиты.

== Вариант 12. Мониторинг pipeline

Короткоживущий job передаёт метрики в Pushgateway, Prometheus периодически считывает их. Используются gauge-метрики длительности `ci_pipeline_duration_seconds`, результата `ci_pipeline_success` и времени последнего запуска `ci_pipeline_last_run_timestamp_seconds`.

Шаг запускается с `if: always()` и получает `job.status`. PUT заменяет группу метрик. Постоянный ключ включает репозиторий и версию Go; run_id и SHA не добавляются, чтобы не накапливать серии. Метрики отражают последний job каждой версии, а не всю историю.

```text
# TYPE ci_pipeline_duration_seconds gauge
ci_pipeline_duration_seconds <duration>
# TYPE ci_pipeline_success gauge
ci_pipeline_success <success>
# TYPE ci_pipeline_last_run_timestamp_seconds gauge
ci_pipeline_last_run_timestamp_seconds <timestamp>
```

Публикация разрешена только для push в main: PR не получает секретов и не перезаписывает состояние. Сбой мониторинга виден в логе, но не меняет результат проверок кода благодаря continue-on-error.

Локальный стенд:

```sh
docker compose -f monitoring/compose.yml up -d
PUSHGATEWAY_URL=http://localhost:9091 \
  PIPELINE_RESULT=success GO_VERSION=1.22 \
  bash scripts/push-metrics.sh
curl -fsS localhost:9091/metrics
```

Prometheus доступен на `http://localhost:9092`. Запросы: `ci_pipeline_success`, `ci_pipeline_duration_seconds`, `time() - ci_pipeline_last_run_timestamp_seconds`.

GitHub-hosted runner не видит localhost компьютера. Для удалённого запуска нужен доступный HTTPS endpoint или собственный runner. Адрес и токен задаются через PUSHGATEWAY_URL и PUSHGATEWAY_TOKEN. Локальный Compose слушает loopback и не публикует сервис автоматически наружу.

Pushgateway сохраняет метрики после завершения отправителя. При удалении проекта нужно удалить группы через HTTP DELETE. Постоянные labels и удаление старых групп необходимы для корректного жизненного цикла метрик.

== Проверка конфигураций

Проверен синтаксис YAML-конфигураций, события запуска CI и матрица версий Go. Исходники сервиса соответствуют протестированному проекту лабораторной работы №6. Результаты проверки сохранены в `checks.txt`.

= Вывод

Подготовлены конфигурации CI/CD и мониторинг по варианту 12. Пайплайн объединяет матрицу, линтер, тесты, покрытие и Docker. Последнее состояние job передаётся в Prometheus через Pushgateway. Параметры подключения и токены хранятся в секретах репозитория.

