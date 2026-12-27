FROM golang:1.22-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -o /hotel .

FROM alpine:3.20
ARG VERSION=1.0.0
ENV HOTEL_VERSION=$VERSION
RUN adduser -D -u 10001 app
COPY --from=builder /hotel /hotel
USER app
EXPOSE 8080 9090
ENTRYPOINT ["/hotel"]
