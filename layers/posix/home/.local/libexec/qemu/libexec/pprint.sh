#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

while (($#)); do
  NEXT="${2:-}"
  if [[ -n $NEXT ]] && ! [[ $NEXT =~ ^- ]]; then
    CH=' '
  else
    CH='\n'
  fi
  printf -- "%s$CH" "$1"
  shift -- 1
done | column -t >&2
