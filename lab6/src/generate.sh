#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
command -v protoc >/dev/null || { echo 'Установите protobuf-compiler' >&2; exit 1; }
mkdir -p .tools
export GOBIN="$PWD/.tools"
go install google.golang.org/protobuf/cmd/protoc-gen-go@v1.33.0
go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@v1.3.0
export PATH="$GOBIN:$PATH"
protoc --go_out=. --go_opt=module=devops/hotel \
  --go-grpc_out=. --go-grpc_opt=module=devops/hotel proto/hotel.proto
go mod tidy
gofmt -w main.go service endpoint transport
if [[ "${GENERATE_ONLY:-0}" != 1 ]]; then
  go test -race -coverprofile=coverage.out ./...
  go build ./...
fi
