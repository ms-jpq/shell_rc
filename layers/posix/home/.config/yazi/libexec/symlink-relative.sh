#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

DEST_DIR="$PWD"

for SRC in "$@"; do
  BASE="${SRC##*/}"

  if [[ $BASE == .*.* ]]; then
    STEM="${BASE%.*}"
    EXT=".${BASE##*.}"
  elif [[ $BASE == .* || $BASE != *.* ]]; then
    STEM="$BASE"
    EXT=""
  else
    STEM="${BASE%.*}"
    EXT=".${BASE##*.}"
  fi

  NAME="$BASE"
  N=1
  while [[ -e $DEST_DIR/$NAME || -L $DEST_DIR/$NAME ]]; do
    NAME="${STEM}_$((N++))${EXT}"
  done

  ln -sTn --relative -- "$SRC" "$DEST_DIR/$NAME"
done
