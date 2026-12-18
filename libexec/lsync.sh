#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

DST="$1"
shift -- 1

mkdir -v -p -- "$DST"

CP=(-a -f)
case "$OSTYPE" in
msys | cygwin)
  CP+=(--dereference)
  ;;
*) ;;
esac

for SRC in "$@"; do
  if [[ -d $SRC ]]; then
    cp "${CP[@]}" -- "$SRC"/* "$DST"
  fi
done

touch -- "$DST"
