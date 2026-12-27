# Лабораторная работа 6 — вариант 12 — Отели

Нужны Go 1.21/1.22, protoc и grpcurl. В Linux: `sudo apt install protobuf-compiler build-essential`.

```bash
cd src
bash generate.sh
go run .
```

Сгенерированные `pb/hotel.pb.go`, `pb/hotel_grpc.pb.go` и `go.sum` включены в комплект. Для обычного запуска достаточно `go run .`; повторная генерация нужна при изменении .proto. В этой сессии нативный protoc не запускался из-за ошибки Windows DLL, поэтому контракт разобран переносимым компилятором Buf protocompile, а Go-код создан стандартными protoc-gen-go и protoc-gen-go-grpc закреплённых версий. Команды с protoc в generate.sh оставлены для обычной среды Linux.

```bash
curl -i -H 'Content-Type: application/json' -d '{"hotel_name":"Кавказ","room_number":"201","price_per_night":3500,"capacity":2}' localhost:8080/rooms
curl -i localhost:8080/rooms/1
curl -i -X POST localhost:8080/rooms/1/check-in
curl -i -X POST localhost:8080/rooms/1/check-in
grpcurl -plaintext -d '{"id":"1"}' localhost:9090 hotel.Hotel/GetByID
grpcurl -plaintext -d '{"hotelName":"Машук","roomNumber":"101","pricePerNight":2900,"capacity":1}' localhost:9090 hotel.Hotel/Create
grpcurl -plaintext -d '{"id":"2"}' localhost:9090 hotel.Hotel/CheckIn
curl -i localhost:8080/rooms/2
```

HTTP и gRPC используют один экземпляр сервиса. Данные общие для обоих транспортов и живут до перезапуска процесса. Повторное заселение отклоняется атомарно. Проверка: `go test -race ./...`. В `src/base` отдельно повторён базовый пример заказов из методички. Запускать его отдельно от отелей из-за одинакового HTTP-порта.
