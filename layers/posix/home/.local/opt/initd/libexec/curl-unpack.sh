#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SRC="$1"
DST="$2"
NAME=${SRC##*/}
shift -- 2

CURL=(
  curl
  --fail
  --location
  --no-progress-meter
)

case "$OSTYPE" in
msys | cygwin)
  : "${SYSTEMROOT?}"
  TAR="$SYSTEMROOT/system32/tar.exe"
  ;;
*)
  TAR=bsdtar
  ;;
esac

case "$SRC" in
*.tar.gz | *.tgz | *.tar.xz | *.txz)
  "${CURL[@]}" -- "$SRC" | "$TAR" -xpom -C "$DST" -f - "$@"
  ;;
*.zip | *.sit)
  FILE="$DST/$NAME"
  "${CURL[@]}" --output "$FILE" -- "$SRC"
  "$TAR" -xf "$FILE" -C "$DST" "$@"
  ;;
*)
  "${CURL[@]}" --output "$DST/$NAME" -- "$SRC"
  ;;
esac
