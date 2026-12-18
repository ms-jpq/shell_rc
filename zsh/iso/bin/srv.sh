#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

PORT="${PORT:-8080}"
printf -- '%s\n' "http://$HOSTNAME:$PORT/"
RCLONE=(
  rclone
  --config /dev/null
  --copy-links
  serve http
  --dir-cache-time 0
  --addr "[::]:$PORT"
  "$@"
)
exec -- "${RCLONE[@]}"
