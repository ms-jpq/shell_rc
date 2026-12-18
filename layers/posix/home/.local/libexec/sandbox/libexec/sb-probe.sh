#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit
shopt -u failglob

ROOT="${1-$HOME/Library/Caches}"

for ENTRY in "$ROOT"/*/; do
  ENTRY="${ENTRY%/}"
  if [[ -r $ENTRY && -w $ENTRY ]]; then
    printf -- '%s\n' "${ENTRY##*/}"
  fi
done
