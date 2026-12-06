#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

: "${BIN?}"
: "${RUN?}"

BASE='https://github.com/Automattic/harper/releases/latest/download/harper-ls'

case "$OSTYPE" in
darwin*)
  URI="$BASE-$HOSTTYPE-apple-darwin.tar.gz"
  ;;
linux*)
  URI="$BASE-$HOSTTYPE-unknown-linux-gnu.tar.gz"
  ;;
*)
  URI="$BASE-$HOSTTYPE-pc-windows-msvc.zip"
  ;;
esac

get.sh "$URI" | unpack.sh "$RUN"
install -v -bD -t "$BIN" -- "$RUN/"*
