#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SRC="$2"
DST="$3"
REMOTE="${DST%%:*}"
SINK="${DST#*:}"

# shellcheck disable=SC1003
if [[ $REMOTE == 'localhost' ]]; then
  PATH="/usr/bin:$PATH"
  RSH=()
  TAR='tar'
  SINK="$(cygpath --absolute --mixed --windows "$SINK")"
else
  # shellcheck disable=SC2206
  RSH=($1 "$REMOTE")
  TAR='"%PROGRAMFILES%\Git\usr\bin\tar"'
  SINK="\"$SINK\""
fi

UNTAR=(
  "$TAR"
  --extract
  --preserve-permissions
  --keep-directory-symlink
  --directory
  "$SINK"
)

tar --create --directory "$SRC" -- . | "${RSH[@]}" "${UNTAR[@]}"
