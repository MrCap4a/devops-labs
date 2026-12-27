#!/usr/bin/env bash
# Все команды kubectl направляются только в выделенный кластер kind.
set -euo pipefail
cd "$(dirname "$0")"
cluster=devops-hotel-11
port="${HOTEL_PORT:-18081}"
k() { kubectl --context "kind-$cluster" "$@"; }

docker info --format 'Docker engine: {{.OSType}}'
for tag in 1.0.0 1.1.0; do
  docker build --build-arg "VERSION=$tag" -t "devops-hotel11:$tag" src
done
if ! kind get clusters | grep -Fxq "$cluster"; then
  kind create cluster --name "$cluster" --wait 120s
fi
kind load docker-image --name "$cluster" devops-hotel11:1.0.0 devops-hotel11:1.1.0
k get nodes
k apply -f deployment.yaml -f service.yaml
k rollout status deployment/hotel --timeout=120s
k get deploy,pods,svc
k get endpointslice -l kubernetes.io/service-name=hotel

# Port-forward выбирает конкретный Pod. Для проверки смены версии
# создаём туннель заново после обновления и после отката.
pf=
pf_logs=$(mktemp)
stop_forward() {
  if [[ -n "$pf" ]]; then kill "$pf" 2>/dev/null || true; wait "$pf" 2>/dev/null || true; fi
  rm -f -- "$pf_logs"
}
probe() {
  : >"$pf_logs"
  MSYS_NO_PATHCONV=1 kubectl --context "kind-$cluster" port-forward service/hotel "$port:8080" >"$pf_logs" 2>&1 &
  pf=$!
  for _ in {1..20}; do
    if grep -Fq 'Forwarding from 127.0.0.1:' "$pf_logs"; then break; fi
    if ! kill -0 "$pf" 2>/dev/null; then cat "$pf_logs"; return 1; fi
    sleep 1
  done
  local version
  version=$(curl -fsS --noproxy '*' "http://127.0.0.1:$port/health")
  printf 'GET /health: %s\n' "$version"
  [[ "$version" == "$1" ]]
  kill "$pf" 2>/dev/null || true
  wait "$pf" 2>/dev/null || true
  pf=
}
trap stop_forward EXIT
probe 1.0.0

k scale deployment/hotel --replicas=4
k rollout status deployment/hotel --timeout=100s
k get pods -l app=hotel
k scale deployment/hotel --replicas=2
k rollout status deployment/hotel --timeout=100s

k set image deployment/hotel app=devops-hotel11:1.1.0
k rollout status deployment/hotel --timeout=120s
probe 1.1.0
k rollout undo deployment/hotel
k rollout status deployment/hotel --timeout=120s
probe 1.0.0

# Ошибочный тег задаётся только в отдельном учебном кластере.
k set image deployment/hotel app=localhost:1/devops-hotel11:missing-tag
broken=
for _ in {1..35}; do
  broken=$(k get pods -l app=hotel -o 'custom-columns=NAME:.metadata.name,REASON:.status.containerStatuses[0].state.waiting.reason' --no-headers | awk '$2=="ImagePullBackOff"{print $1;exit}')
  [[ -n "$broken" ]] && break
  sleep 2
done
if [[ -n "$broken" ]]; then k describe pod "$broken"; fi
k set image deployment/hotel app=devops-hotel11:1.0.0
k rollout status deployment/hotel --timeout=120s
[[ -n "$broken" ]] || { echo 'ImagePullBackOff не наблюдался'; exit 1; }

pod=$(k get pods -l app=hotel -o jsonpath='{.items[0].metadata.name}')
k get pods -l app=hotel
k delete pod "$pod" --wait=true
k rollout status deployment/hotel --timeout=120s
k get pods -l app=hotel

# Нагружаем один контейнер на 8 секунд. Читаем лимиты и throttling до/после.
pod=$(k get pods -l app=hotel -o jsonpath='{.items[0].metadata.name}')
export MSYS_NO_PATHCONV=1
k exec "$pod" -- sh -ec '
  show_limits() {
    if [ -f /sys/fs/cgroup/cpu.max ]; then
      cat /sys/fs/cgroup/cpu.max /sys/fs/cgroup/memory.max
      cat /sys/fs/cgroup/cpu.stat
    else
      cat /sys/fs/cgroup/cpu/cpu.cfs_quota_us /sys/fs/cgroup/cpu/cpu.cfs_period_us
      cat /sys/fs/cgroup/memory/memory.limit_in_bytes /sys/fs/cgroup/cpu/cpu.stat
    fi
  }
  echo "--- before ---"
  show_limits
  sh -c "while true; do :; done" &
  load=$!
  trap "kill $load 2>/dev/null || true" EXIT
  sleep 8
  kill "$load"
  wait "$load" 2>/dev/null || true
  trap - EXIT
  echo "--- after ---"
  show_limits
'
