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
