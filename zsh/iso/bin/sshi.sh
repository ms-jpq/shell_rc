#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

FILE="$1"
shift -- 1

ARGV=()
if [[ $FILE == '-' ]]; then
  ARGV=("$@")
else
  ARGV=(-o IdentitiesOnly=yes -i "$HOME/.ssh/$FILE" "$@")
fi

exec -- ssh "${ARGV[@]}"
