FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -mod=readonly -trimpath -o /hotel .
FROM alpine:3.20
WORKDIR /app
COPY --from=builder /hotel /app/hotel
USER 10001
EXPOSE 8080 9090
ENTRYPOINT ["/app/hotel"]

