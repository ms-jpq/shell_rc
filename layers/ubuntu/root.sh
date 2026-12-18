#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SYSTEMD=/usr/local/lib/systemd/system

declare -A -- LINKS=()
LINKS=(
  ["$SYSTEMD/motd-news.timer"]=/dev/null
  ["$SYSTEMD/update-notifier-motd.timer"]=/dev/null
)

for FROM in "${!LINKS[@]}"; do
  TO="${LINKS["$FROM"]}"
  if ! [[ -L $FROM ]]; then
    mkdir -v -p -- "${FROM%/*}"
    ln -v -sTnfr -- "$TO" "$FROM"
  fi
done
