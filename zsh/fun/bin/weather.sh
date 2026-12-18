#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

URIS=(
  'https://wttr.in?m&format=4'
  'https://wttr.in?mT'
  'https://v2.wttr.in?mT'
)

URI="${URIS[$((RANDOM % ${#URIS[@]}))]}"

CURL=(
  curl
  --fail
  --no-progress-meter
)

if [[ -n ${LC_ALL:-} ]]; then
  CURL+=(--header "Accept-Language: ${LC_ALL%_*}")
fi

CURL+=(-- "$URI")

exec -- "${CURL[@]}"
