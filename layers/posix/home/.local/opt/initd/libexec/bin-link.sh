#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SRC="$1"
DST="$2"

for F in "$SRC"/*; do
  NAME="${F##*/}"
  ln -sTnfr -- "$F" "$DST/${NAME%.*}"
done
