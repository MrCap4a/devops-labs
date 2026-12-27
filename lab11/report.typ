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
  *ПО ЛАБОРАТОРНОЙ РАБОТЕ №11* \
  *дисциплины «Контейнерные технологии и DevOps»* \
  *Тема: Введение в Kubernetes* \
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

Развернуть микросервис «Отели» в Kubernetes. Проверить доступ через Service, масштабирование, обновление и откат, диагностику ошибки образа и восстановление пода. Индивидуальный вариант 12: запросы и лимиты ресурсов, проверка поведения под нагрузкой.

= Ход работы

== Подготовка приложения

Использовался Go-сервис с HTTP на порту 8080 и gRPC на 9090. В обработчик добавлен /health, который возвращает HTTP 200 и версию приложения из HOTEL_VERSION.

Версия задаётся аргументом сборки VERSION и передаётся в переменную HOTEL_VERSION. Полный исходный код сервиса и Dockerfile рассмотрены в предыдущих работах.

== Создание кластера

kind запускает локальный Kubernetes в Docker. Образы собираются на компьютере и загружаются в узел кластера без внешнего реестра.

```text
docker build --build-arg VERSION=1.0.0 -t devops-hotel11:1.0.0 src
docker build --build-arg VERSION=1.1.0 -t devops-hotel11:1.1.0 src
kind create cluster --name devops-hotel-11 --wait 120s
kind load docker-image --name devops-hotel-11 \
  devops-hotel11:1.0.0 devops-hotel11:1.1.0
k() { kubectl --context kind-devops-hotel-11 "$@"; }
k get nodes
```
#align(center)[#text(size: 14pt)[Листинг 1 — Команды сборки и подготовки]]

```text
NAME                            STATUS   ROLES           AGE   VERSION
devops-hotel-11-control-plane   Ready    control-plane   69s   v1.32.2
```
#align(center)[#text(size: 14pt)[Листинг 2 — Результат выполнения (фрагмент)]]

Узел Ready; функция k направляет команды kubectl в отдельный кластер kind-devops-hotel-11.

#pagebreak()

== Deployment

Deployment задаёт число экземпляров и порядок обновления приложения.

```text
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hotel
spec:
  replicas: 2
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxUnavailable: 0
      maxSurge: 1
  selector:
    matchLabels:
      app: hotel
  template:
    metadata:
      labels:
        app: hotel
    spec:
      containers:
        - name: app
          image: devops-hotel11:1.0.0
          imagePullPolicy: IfNotPresent
          ports:
            - name: http
              containerPort: 8080
          readinessProbe:
            httpGet:
              path: /health
              port: http
            periodSeconds: 2
          livenessProbe:
            httpGet:
              path: /health
              port: http
            periodSeconds: 10
          resources:
            requests:
              cpu: 100m
              memory: 64Mi
            limits:
              cpu: 250m
              memory: 128Mi
```
#align(center)[#text(size: 14pt)[Листинг 3 — deployment.yaml]]

replicas: 2 задаёт две копии. Метка app: hotel связывает поды с Deployment и Service. Readiness определяет готовность пода, liveness — необходимость перезапуска контейнера.

#pagebreak()

== Service и запуск приложения

Service типа ClusterIP создаёт постоянный внутренний адрес для подов с меткой app: hotel. Именованный targetPort http соответствует порту контейнера 8080.

```text
apiVersion: v1
kind: Service
metadata:
  name: hotel
spec:
  type: ClusterIP
  selector:
    app: hotel
  ports:
    - name: http
      port: 8080
      targetPort: http
```
#align(center)[#text(size: 14pt)[Листинг 4 — service.yaml]]

```text
k apply -f deployment.yaml -f service.yaml
k rollout status deployment/hotel --timeout=120s
k get deploy,pods,svc
k get endpointslice -l kubernetes.io/service-name=hotel
k port-forward service/hotel 18081:8080
# In another terminal
curl http://127.0.0.1:18081/health
```
#align(center)[#text(size: 14pt)[Листинг 5 — Команды развёртывания]]

```text
deployment.apps/hotel created
service/hotel created
deployment "hotel" successfully rolled out
NAME                    READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/hotel   2/2     2            2           3s

NAME                         READY   STATUS    RESTARTS   AGE
pod/hotel-5f956cbd7b-44vg2   1/1     Running   0          3s
pod/hotel-5f956cbd7b-6j5vf   1/1     Running   0          3s

NAME                 TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
service/hotel        ClusterIP   10.96.38.128   <none>        8080/TCP   3s
NAME          ADDRESSTYPE   PORTS   ENDPOINTS               AGE
hotel-tv7vh   IPv4          8080    10.244.0.6,10.244.0.5   4s
GET /health: 1.0.0
```
#align(center)[#text(size: 14pt)[Листинг 6 — Результат выполнения (фрагмент)]]

Два пода Running (1/1). EndpointSlice содержит два адреса. Ответ /health — 1.0.0. Port-forward открывает доступ с компьютера, однако привязан к одному поду и не доказывает балансировку.

== Масштабирование

Число реплик изменяется с двух до четырёх, после чего возвращается к двум.

```text
k scale deployment/hotel --replicas=4
k rollout status deployment/hotel --timeout=100s
k get pods -l app=hotel
k scale deployment/hotel --replicas=2
k rollout status deployment/hotel --timeout=100s
```
#align(center)[#text(size: 14pt)[Листинг 7 — Команды]]

```text
deployment.apps/hotel scaled
Waiting for deployment "hotel" rollout to finish: 2 of 4 updated replicas are available...
Waiting for deployment "hotel" rollout to finish: 3 of 4 updated replicas are available...
deployment "hotel" successfully rolled out
NAME                     READY   STATUS    RESTARTS   AGE
hotel-5f956cbd7b-44vg2   1/1     Running   0          11s
hotel-5f956cbd7b-6j5vf   1/1     Running   0          11s
hotel-5f956cbd7b-c7gtc   1/1     Running   0          4s
hotel-5f956cbd7b-q9r2w   1/1     Running   0          4s
deployment.apps/hotel scaled
deployment "hotel" successfully rolled out
```
#align(center)[#text(size: 14pt)[Листинг 8 — Результат выполнения (фрагмент)]]

В выводе видны четыре пода Running. Затем Deployment вернулся к двум экземплярам.

== Обновление и откат

maxSurge: 1 допускает создание одного дополнительного пода. maxUnavailable: 0 не допускает планового уменьшения числа доступных реплик. Новые поды проходят readiness перед удалением старых.

```text
k set image deployment/hotel app=devops-hotel11:1.1.0
k rollout status deployment/hotel --timeout=120s
# Reopen port-forward and request /health
k rollout undo deployment/hotel
k rollout status deployment/hotel --timeout=120s
# Reopen port-forward and request /health
```
#align(center)[#text(size: 14pt)[Листинг 9 — Команды]]

```text
deployment.apps/hotel image updated
Waiting for deployment "hotel" rollout to finish: 1 out of 2 new replicas have been updated...
Waiting for deployment "hotel" rollout to finish: 1 old replicas are pending termination...
deployment "hotel" successfully rolled out
GET /health: 1.1.0
deployment.apps/hotel rolled back
Waiting for deployment "hotel" rollout to finish: 1 out of 2 new replicas have been updated...
Waiting for deployment "hotel" rollout to finish: 1 old replicas are pending termination...
deployment "hotel" successfully rolled out
GET /health: 1.0.0
```
#align(center)[#text(size: 14pt)[Листинг 10 — Результат выполнения (фрагмент)]]

После обновления /health вернул 1.1.0, после отката — 1.0.0. Туннель port-forward открывался заново при каждой проверке версии.

== Диагностика ошибки загрузки образа

Для получения ошибки в учебном кластере указывается недоступный адрес реестра. Команда describe показывает причину. Затем возвращается рабочий образ.

```text
k set image deployment/hotel \
  app=localhost:1/devops-hotel11:missing-tag
k get pods -l app=hotel
k describe pod hotel-8fb5bbdf-bkjkb
k set image deployment/hotel app=devops-hotel11:1.0.0
k rollout status deployment/hotel --timeout=120s
```
#align(center)[#text(size: 14pt)[Листинг 11 — Команды]]

```text
Name:             hotel-8fb5bbdf-bkjkb
Status:           Pending
    Image:          localhost:1/devops-hotel11:missing-tag
    State:          Waiting
      Reason:       ImagePullBackOff
    Ready:          False
  Warning  Failed     14s               kubelet            Error: ImagePullBackOff
  Warning  Failed     1s (x2 over 14s)  kubelet            Error: ErrImagePull
... dial tcp [::1]:1: connect: connection refused
```
#align(center)[#text(size: 14pt)[Листинг 12 — Фрагменты вывода kubectl describe pod]]

ImagePullBackOff означает, что загрузка образа не удалась и Kubernetes повторяет попытки с задержкой. В полном журнале зафиксирован отказ соединения с localhost:1.

== Восстановление пода

После возврата рабочего образа удаляется один из двух подов. Deployment восстанавливает заданное число экземпляров.

```text
k get pods -l app=hotel
k delete pod hotel-5f956cbd7b-6vtc9 --wait=true
k rollout status deployment/hotel --timeout=120s
k get pods -l app=hotel
```
#align(center)[#text(size: 14pt)[Листинг 13 — Команды]]

```text
NAME                     READY   STATUS        RESTARTS   AGE
hotel-5f956cbd7b-6vtc9   1/1     Running       0          27s
hotel-5f956cbd7b-msvfh   1/1     Running       0          24s
hotel-8fb5bbdf-bkjkb     0/1     Terminating   0          17s
pod "hotel-5f956cbd7b-6vtc9" deleted
Waiting for deployment "hotel" rollout to finish: 1 of 2 updated replicas are available...
deployment "hotel" successfully rolled out
NAME                     READY   STATUS    RESTARTS   AGE
hotel-5f956cbd7b-msvfh   1/1     Running   0          27s
hotel-5f956cbd7b-xgg6z   1/1     Running   0          2s
```
#align(center)[#text(size: 14pt)[Листинг 14 — Результат выполнения (фрагмент)]]

Вместо удалённого пода hotel-5f956cbd7b-6vtc9 появился новый hotel-5f956cbd7b-xgg6z. Число готовых реплик снова равно двум.

== Вариант 12: запросы и лимиты ресурсов

В deployment.yaml заданы requests 100m CPU и 64 MiB памяти, limits 250m CPU и 128 MiB. Requests учитываются при выборе узла. Limits задают максимальную долю CPU и объём памяти контейнера.

```text
pod=$(k get pods -l app=hotel -o jsonpath='{.items[0].metadata.name}')
k exec "$pod" -- sh -ec '
  cat /sys/fs/cgroup/cpu.max /sys/fs/cgroup/memory.max
  cat /sys/fs/cgroup/cpu.stat
  sh -c "while true; do :; done" &
  load=$!
  sleep 8; kill "$load"
  wait "$load" 2>/dev/null || true
  cat /sys/fs/cgroup/cpu.stat
'
```
#align(center)[#text(size: 14pt)[Листинг 15 — Фрагмент команд demo.sh для cgroup v2]]

```text
--- before ---
25000 100000
134217728
nr_periods 34
nr_throttled 5
--- after ---
25000 100000
134217728
nr_periods 115
nr_throttled 75
```
#align(center)[#text(size: 14pt)[Листинг 16 — Результат выполнения (фрагмент)]]

cpu.max = 25000 / 100000 мкс, то есть 250m CPU (четверть ядра). memory.max = 134 217 728 байт (128 MiB). За восемь секунд nr_throttled вырос с 5 до 75 (+70): процесс периодически упирался в CPU-квоту. Переполнение памяти намеренно не проводилось.

= Вывод

В ходе работы выполнено развёртывание микросервиса в локальном Kubernetes. Проверены доступ через Service, масштабирование, обновление и откат, диагностика ошибки и восстановление удалённого пода. Под нагрузкой зарегистрировано срабатывание ограничения CPU. Данные этого сервиса хранятся в памяти каждого процесса; общая база PostgreSQL рассмотрена в работе №10.
