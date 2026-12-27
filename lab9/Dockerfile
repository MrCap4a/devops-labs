FROM golang:1.24-bookworm AS builder
WORKDIR /app
COPY go.mod .
COPY main.go main_test.go ./
RUN go test ./... && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /length .

FROM scratch AS runtime
USER 65532:65532
EXPOSE 8080
HEALTHCHECK --interval=3s --timeout=2s --retries=3 CMD ["/length","healthcheck"]
ENTRYPOINT ["/length"]

FROM runtime AS plain
COPY --from=builder /length /length

FROM alpine:3.22 AS packer
RUN apk add --no-cache upx
COPY --from=builder /length /length
RUN upx -1 /length && upx -t /length

FROM runtime AS packed
COPY --from=packer /length /length

