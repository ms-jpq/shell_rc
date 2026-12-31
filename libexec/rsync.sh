#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

REMOTE="$2"
SRC="$3"
SINK="$4"

TAR=tar
CONN=("${@:5}")
RSH=()

printf -- '%s >>> %s:%s\n' "${SRC@Q}" "$REMOTE" "${SINK@Q}"
if [[ $REMOTE != localhost ]]; then
  RSH+=("${CONN[@]}" "$REMOTE")
fi

case "$1" in
darwin)
  if [[ $REMOTE != localhost ]]; then
    SINK="$REMOTE:$SINK"
  fi
  RSYNC=(
    rsync
    --recursive
    --keep-dirlinks
    --links
    --executability
    --times
    --rsh "${CONN[*]@Q}"
  )
  exec -- "${RSYNC[@]}" -- "$SRC" "$SINK"
  ;;
ubuntu | nixos)
  if [[ $REMOTE != localhost ]]; then
    SINK="${SINK@Q}"
  fi
  ;;
nt)
  if [[ $REMOTE == localhost ]]; then
    PATH="/usr/bin:$PATH"
    SINK="$(cygpath --absolute --mixed --windows "$SINK")"
  else
    TAR='"%PROGRAMFILES%\Git\usr\bin\tar"'
    SINK="\"$SINK\""
  fi
  ;;
*)
  set -x
  exit 2
  ;;
esac

UNTAR=(
  "$TAR"
  --extract
  --no-overwrite-dir
  --no-same-owner
  --keep-directory-symlink
  --directory
  "$SINK"
)

tar --create --directory "$SRC" -- . | "${RSH[@]}" "${UNTAR[@]}"
