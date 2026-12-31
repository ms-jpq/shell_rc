#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

DEV="$HOME/dev.localized"

if [[ ${RECUR:-} != 1 ]]; then
  mkdir -p -- "$DEV"
  for ((PAGE = 1; ; PAGE++)); do
    REPOS="$(curl --fail --location --no-progress-meter -- "https://api.github.com/users/ms-jpq/repos?per_page=100&page=$PAGE")"
    jq -r '.[].ssh_url' <<< "$REPOS"
    if jq -e 'length < 100' <<< "$REPOS" > /dev/null; then
      break
    fi
  done | RECUR=1 xargs -r -n 1 -P 0 -- "$0"
  exit
fi

URL="$1"
NAME="${URL##*/}"
DIR="$DEV/${NAME%.git}"

if [[ -e $DIR/.git ]]; then
  exec -- git -C "$DIR" pull --ff-only
else
  exec -- git clone -- "$URL" "$DIR"
fi
