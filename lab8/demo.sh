#!/usr/bin/env bash
# ЛР 8: все контейнеры, сети и тома этой демонстрации имеют уникальные имена.
set -Eeuo pipefail
cd "$(dirname "$0")"
# Перед запуском нужен Docker Engine в режиме Linux-контейнеров.
html_dir="$PWD/html"
if [[ "$(uname -s)" == MINGW* || "$(uname -s)" == MSYS* ]]; then
  export MSYS_NO_PATHCONV=1
  html_dir="$(cygpath -am "$PWD/html")"
fi
service_src="$(cd ../base/hotel && pwd)"
base="devops-lab8-${UID}-$$"
ng="$base-nginx"; web="$base-web"; db="$base-db"; db2="$base-db2"; api="$base-api"
bound="$base-bind"; ro="$base-ro"; broken="$base-no-tmpfs"; net="$base-mynet"; appnet="$base-appnet"; volume="$base-pgdata"
raw="$base-hotel:before"; image="$base-hotel:v1"
context=""
cleanup() {
  docker rm -f "$ng" "$web" "$db" "$db2" "$api" "$bound" "$ro" "$broken" >/dev/null 2>&1 || true
  docker network rm "$net" "$appnet" >/dev/null 2>&1 || true
  docker volume rm "$volume" >/dev/null 2>&1 || true
  docker image rm "$raw" "$image" >/dev/null 2>&1 || true
  if [[ -n "$context" ]]; then rm -rf -- "$context"; fi
}
trap cleanup EXIT
step(){ printf '\n=== %s ===\n' "$*"; }
db_ready() {
  for i in {1..60}; do
    if docker exec "$1" pg_isready -h 127.0.0.1 -U postgres -d lab8 >/dev/null 2>&1; then return; fi
    sleep 1
  done
  docker logs "$1"
  return 1
}
url() { printf 'http://%s' "$(docker port "$1" "$2" | head -n1)"; }

step "Версия и пробный запуск"
# Не регистрируем обработчик очистки, если движок недоступен.
trap - EXIT
docker version
trap cleanup EXIT
docker run --rm hello-world
docker pull nginx:1.28-alpine
docker image ls nginx:1.28-alpine

step "Контейнер, журнал, порты и exec"
docker run -d --name "$ng" nginx:1.28-alpine
docker ps --filter "name=$ng"
docker logs "$ng"
docker stop "$ng"
docker start "$ng"
docker restart "$ng"
docker run -d --name "$web" -p 127.0.0.1::80 nginx:1.28-alpine
curl -fsS --retry 8 --retry-connrefused --retry-delay 1 "$(url "$web" 80)"
docker exec "$web" hostname
docker exec "$web" nginx -t

step "Bind mount: страница из каталога хоста"
docker run -d --name "$bound" -p 127.0.0.1::80 --mount "type=bind,source=$html_dir,target=/usr/share/nginx/html,readonly" nginx:1.28-alpine
curl -fsS --retry 8 --retry-connrefused --retry-delay 1 "$(url "$bound" 80)" | grep -F "DevOps lab 8"

step "Named volume и сохранение PostgreSQL"
docker volume create "$volume"
docker volume inspect "$volume"
docker run -d --name "$db" -e POSTGRES_PASSWORD=devops_local -e POSTGRES_DB=lab8 -v "$volume:/var/lib/postgresql/data" postgres:16
db_ready "$db"
docker exec "$db" psql -v ON_ERROR_STOP=1 -U postgres -d lab8 -c "CREATE TABLE demo (id int PRIMARY KEY); INSERT INTO demo VALUES (42);"
docker rm -f "$db"
docker run -d --name "$db2" -e POSTGRES_PASSWORD=devops_local -e POSTGRES_DB=lab8 -v "$volume:/var/lib/postgresql/data" postgres:16
db_ready "$db2"
actual="$(docker exec "$db2" psql -U postgres -d lab8 -Atc 'SELECT id FROM demo;')"
printf 'Значение после пересоздания: %s\n' "$actual"
[[ "$actual" == 42 ]]

step "Пользовательская bridge-сеть"
docker network create "$net"
docker network connect --alias nginx1 "$net" "$ng"
docker network inspect "$net"
docker run --rm --network "$net" nginx:1.28-alpine wget -qO- http://nginx1

step "Образ гостиничного микросервиса и .dockerignore"
context="$(mktemp -d)"
docker_context="$context"
if command -v cygpath >/dev/null 2>&1; then docker_context="$(cygpath -am "$context")"; fi
cp -a "$service_src"/. "$context/"
rm -f -- "$context/.dockerignore"
# Контрольный файл нужен, чтобы было что исключить из контекста.
dd if=/dev/zero of="$context/lab8-unused.log" bs=1024 count=1024 status=none
docker build --progress plain -t "$raw" "$docker_context"
cp "$service_src/.dockerignore" "$context/.dockerignore"
docker build --progress plain -t "$image" "$docker_context"
docker image inspect --format '{{index .RepoTags 0}} {{.Size}} bytes' "$raw" "$image"
docker network create "$appnet"
docker network connect --alias db "$appnet" "$db2"
docker run -d --name "$api" --network "$appnet" --network-alias api -p 127.0.0.1::8080 "$image"
docker exec "$api" nslookup db
root="$(url "$api" 8080)"
curl -fsS --retry 8 --retry-connrefused --retry-delay 1 -H 'Content-Type: application/json' --data '{"hotel_name":"Kavkaz","room_number":"201","price_per_night":3500,"capacity":2}' "$root/rooms"
printf '\n'
curl -fsS "$root/rooms/1"
printf '\n'

step "Вариант 12: контроль без tmpfs"
docker run -d --name "$broken" --read-only nginx:1.28-alpine
bad_status="$(timeout 20s docker wait "$broken")"
docker logs "$broken"
printf 'Код выхода Nginx без tmpfs: %s\n' "$bad_status"
[[ "$bad_status" != 0 ]]

step "Вариант 12: read-only плюс два tmpfs"
docker run -d --name "$ro" --read-only --tmpfs /var/cache/nginx --tmpfs /var/run -p 127.0.0.1::80 nginx:1.28-alpine
docker inspect --format 'ReadonlyRootfs={{.HostConfig.ReadonlyRootfs}} Tmpfs={{json .HostConfig.Tmpfs}}' "$ro"
curl -fsS --retry 8 --retry-connrefused --retry-delay 1 "$(url "$ro" 80)"
docker exec "$ro" sh -ec 'touch /var/cache/nginx/lab8 /var/run/lab8'
if docker exec "$ro" touch /read-only-check; then echo 'Ошибка: запись в корень удалась' >&2; exit 1; fi

step "Учёт места до и после уборки ресурсов этой работы"
docker system df
cleanup
context=""
trap - EXIT
docker system df
printf '\nПроверки завершены. Docker Hub не затрагивался.\n'
