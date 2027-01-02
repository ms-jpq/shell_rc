#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SRC="$2"
DST="$3"
HOST="$4"
OPTS=("${@:5}")
CONN=(ssh "${OPTS[@]}" --)

tee -- >&2 <<- EOF
	${SRC@Q} >>> $HOST:${DST@Q}
EOF

TAR=tar
case "$1" in
s3)
  exec -- s5cmd sync "${OPTS[@]}" -- "$SRC" "$HOST$DST"
  ;;
darwin)
  if [[ $HOST != localhost ]]; then
    DST="$HOST:$DST"
  fi
  RSYNC=(
    rsync
    --recursive
    --keep-dirlinks
    --links
    --executability
    --times
    --omit-dir-times
    --rsh "${CONN[*]@Q}"
  )
  exec -- "${RSYNC[@]}" -- "$SRC" "$DST"
  ;;
ubuntu | nixos)
  if [[ $HOST != localhost ]]; then
    DST="${DST@Q}"
  fi
  ;;
nt)
  if [[ $HOST == localhost ]]; then
    PATH="/usr/bin:$PATH"
    DST="$(cygpath --absolute --mixed --windows "$DST")"
  else
    TAR='"%PROGRAMFILES%\Git\usr\bin\tar"'
    DST="\"$DST\""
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
  "$DST"
)

RSH=()
if [[ $HOST != localhost ]]; then
  RSH+=("${CONN[@]}" "$HOST")
fi
tar --create --directory "$SRC" -- . | "${RSH[@]}" "${UNTAR[@]}"
