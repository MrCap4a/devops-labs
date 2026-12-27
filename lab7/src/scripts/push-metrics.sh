#!/usr/bin/env bash
set -euo pipefail
if [[ -z "${PUSHGATEWAY_URL:-}" ]]; then
  echo 'PUSHGATEWAY_URL не задан; публикация не выполняется.' >&2
  exit 1
fi
now="$(date +%s)"
duration=$((now - ${PIPELINE_START:-now}))
success=0
[[ "${PIPELINE_RESULT:-failure}" == success ]] && success=1
payload="$(mktemp)"
trap 'rm -f -- "$payload"' EXIT
cat > "$payload" <<EOF
# HELP ci_pipeline_duration_seconds Duration of the latest job.
# TYPE ci_pipeline_duration_seconds gauge
ci_pipeline_duration_seconds $duration
# HELP ci_pipeline_success Latest job result, one for success.
# TYPE ci_pipeline_success gauge
ci_pipeline_success $success
# HELP ci_pipeline_last_run_timestamp_seconds Latest run timestamp.
# TYPE ci_pipeline_last_run_timestamp_seconds gauge
ci_pipeline_last_run_timestamp_seconds $now
EOF
# Постоянный ключ: не создаём новую серию на каждый run_id/sha.
repo="${GITHUB_REPOSITORY:-local/hotel-service}"
repo="${repo//\//_}"
auth=()
if [[ -n "${PUSHGATEWAY_TOKEN:-}" ]]; then auth=(-H "Authorization: Bearer $PUSHGATEWAY_TOKEN"); fi
curl --fail --silent --show-error --connect-timeout 5 --max-time 20 \
  --request PUT "${auth[@]}" --data-binary "@$payload" \
  "${PUSHGATEWAY_URL%/}/metrics/job/hotel_ci/repository/$repo/go_version/${GO_VERSION:-local}"
