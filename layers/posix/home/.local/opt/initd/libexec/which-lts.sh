#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

CONSERVE=3

if [[ -z ${RELEASE:-} ]]; then
  TIME="$(date -- '+%y %m')"
  YEAR="${TIME%% *}"
  MONTH="${TIME##* }"
  MONTH="${MONTH#0}"

  if ! ((YEAR % 2)) && ((MONTH < (4 + CONSERVE))); then
    YEAR=$((YEAR - 1))
  fi

  RELEASE="$((YEAR / 2 * 2)).04"
fi

printf -- '%s' "$RELEASE"
