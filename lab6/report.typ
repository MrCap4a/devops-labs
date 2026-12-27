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
  *ПО ЛАБОРАТОРНОЙ РАБОТЕ №6* \
  *дисциплины «Контейнерные технологии и DevOps»* \
  *Тема: Основы микросервисной архитектуры* \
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

Изучить трёхслойную архитектуру Go kit и создать сервис с HTTP и gRPC. Индивидуальный вариант 12 — «Отели».

= Ход работы

== Структура проекта

Базовый пример заказов находится в `src/base/main.go` и запускается отдельно командой `go run ./base`. Подготовлены создание, чтение и изменение статуса заказа. Индивидуальный сервис имеет три слоя:

```text
src/
  service/room.go        бизнес-логика и хранилище
  endpoint/endpoints.go  адаптеры операций Go kit
  transport/http.go     HTTP JSON
  transport/grpc.go     gRPC Go kit
  proto/hotel.proto     контракт
  main.go               запуск двух серверов
  generate.sh           генерация и проверка
```

Производные файлы пакета `pb` создаются из контракта через protoc. Версии генераторов закреплены; файл `go.sum` включён после получения зависимостей.

== Сущность и интерфейс

```go
type Room struct {
	ID            string  `json:"id"`
	HotelName     string  `json:"hotel_name"`
	RoomNumber    string  `json:"room_number"`
	PricePerNight float64 `json:"price_per_night"`
	Occupied      bool    `json:"occupied"`
	Capacity      int     `json:"capacity"`
}
type Service interface {
	Create(context.Context, Room) (string, error)
	GetByID(context.Context, string) (Room, error)
	CheckIn(context.Context, string) error
}
```

Все поля варианта сохранены. Номер комнаты имеет строковый тип, что позволяет хранить обозначения с буквами. Методы Create, GetByID и CheckIn соответствуют заданию.

Карта `map[string]Room` защищена `sync.RWMutex`. Чтение использует RLock, создание и заселение — Lock. Обоим транспортам передаётся один экземпляр сервиса. Название и номер не должны быть пустыми, цена должна быть конечной и неотрицательной, вместимость — положительной. Дубликат номера в одном отеле отклоняется.

```go
func (s *memory) CheckIn(ctx context.Context, id string) error {
	if err := ctx.Err(); err != nil {
		return err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	room, ok := s.rooms[id]
	if !ok {
		return ErrNotFound
	}
	if room.Occupied {
		return ErrOccupied
	}
	room.Occupied = true
	s.rooms[id] = room
	return nil
}
```

Проверка занятости и изменение выполняются под одной блокировкой. Поэтому два одновременных запроса не могут успешно заселить один номер. Данные живут между запросами, но теряются после перезапуска процесса.

== Эндпоинты

```go
func New(s service.Service) Endpoints {
	return Endpoints{
		Create: func(ctx context.Context, request interface{}) (interface{}, error) {
			id, err := s.Create(ctx, request.(CreateRequest).Room)
			if err != nil {
				return nil, err
			}
			return CreateResponse{ID: id}, nil
		},
		Get: func(ctx context.Context, request interface{}) (interface{}, error) {
			return s.GetByID(ctx, request.(IDRequest).ID)
		},
		CheckIn: func(ctx context.Context, request interface{}) (interface{}, error) {
			err := s.CheckIn(ctx, request.(IDRequest).ID)
			if err != nil {
				return nil, err
			}
			return CheckInResponse{OK: true}, nil
		},
	}
}
```

Слой преобразует типизированные запросы в вызовы сервиса. Он не зависит от конкретного транспорта. Бизнес-логика не импортирует HTTP или protobuf.

== HTTP транспорт

Используется `github.com/go-kit/kit/transport/http`. Маршруты: `POST /rooms` создаёт номер с ответом 201; `GET /rooms/{id}` читает номер; `POST /rooms/{id}/check-in` заселяет; `GET /healthz` проверяет доступность процесса.

Неверный ввод получает 400, отсутствующий номер — 404, занятый или дублирующийся номер — 409, неподдерживаемый метод — 405. JSON-декодер ограничивает размер входа, отклоняет неизвестные поля и лишний объект после основного.

```sh
curl -i -H 'Content-Type: application/json' \
  -d '{"hotel_name":"Кавказ","room_number":"201",
       "price_per_night":3500,"capacity":2}' \
  localhost:8080/rooms
curl -i localhost:8080/rooms/1
curl -i -X POST localhost:8080/rooms/1/check-in
```

После заселения поле occupied должно стать true. Повторное заселение должно вернуть 409. Полный набор запросов включён в `requests.http`.

== Контракт gRPC

```proto
syntax = "proto3";
package hotel;
option go_package = "devops/hotel/pb";
service Hotel {
  rpc Create(Room) returns (ID);
  rpc GetByID(ID) returns (Room);
  rpc CheckIn(ID) returns (CheckInResult);
}
message Room {
  string id = 1;
  string hotel_name = 2;
  string room_number = 3;
  double price_per_night = 4;
  bool occupied = 5;
  int32 capacity = 6;
}
message ID { string id = 1; }
message CheckInResult { bool ok = 1; }
```

Генерация использует protoc-gen-go 1.33.0 и protoc-gen-go-grpc 1.3.0. В декодерах сообщения переводятся в доменные структуры, в кодировщиках ответы преобразуются обратно.

```go
func (s *grpcServer) GetByID(ctx context.Context, r *pb.ID) (*pb.Room, error) {
	_, v, err := s.get.ServeGRPC(ctx, r)
	if err != nil {
		return nil, grpcError(err)
	}
	return v.(*pb.Room), nil
}
```

Метод вызывает ServeGRPC обработчика Go kit. Ошибки преобразуются в NotFound, InvalidArgument, AlreadyExists и FailedPrecondition. Основная программа запускает HTTP на 8080 и gRPC на 9090 параллельно. Reflection позволяет проверять сервис через grpcurl без ручной передачи схемы.

```sh
grpcurl -plaintext -d '{"id":"1"}' \
  localhost:9090 hotel.Hotel/GetByID
grpcurl -plaintext -d '{"id":"1"}' \
  localhost:9090 hotel.Hotel/CheckIn
```

Создание через HTTP и чтение через gRPC проверяют общее состояние. При остановке используются Shutdown и GracefulStop с ограничением времени ожидания.

== Проверка

```sh
cd src
bash generate.sh
go test -race -coverprofile=coverage.out ./...
go build ./...
go run .
```

Тесты проверяют жизненный цикл, неправильные данные, отсутствие записи, дубликат и повторное заселение. При двадцати конкурирующих заселениях успешным должен быть один запрос. HTTP-тесты проверяют нормальные ответы и статусы ошибок. Результаты тестирования приведены в `checks.txt`.

== Результаты выполнения

Сборка, статический анализ `go vet` и тесты завершились успешно на Go 1.22.12. Покрытие пакета `service` составляет 88,2%, пакета `transport` — 62,7%. Интеграционный тест проверяет общее состояние HTTP и gRPC: создание номера через HTTP, заселение через gRPC и чтение обновлённых данных. В проект включены сгенерированные файлы `pb` и файл зависимостей `go.sum`.

#align(center, block(breakable: false)[
  #image("screens/out_tests.png", width: 80%)
  Рисунок 1 - Результаты тестирования HTTP и gRPC
])

= Вывод

Подготовлен сервис отелей по варианту 12. Бизнес-логика отделена от эндпоинтов и транспортов. HTTP и gRPC используют общую карту с синхронизацией. Корректность проверяется тестами и последовательностью межтранспортных запросов.
