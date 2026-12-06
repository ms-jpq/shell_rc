#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

: "${BIN?}"
: "${RUN?}"

BASE_URI='https://releases.hashicorp.com/terraform-ls'
VERSION="$(gh-latest.sh . 'hashicorp/terraform-ls')"
VERSION="${VERSION#v}"

case "$HOSTTYPE" in
aarch64)
  HT='arm64'
  ;;
*)
  HT='amd64'
  ;;
esac

case "$OSTYPE" in
darwin*)
  NAME="darwin_$HT"
  ;;
linux*)
  NAME="linux_$HT"
  ;;
*)
  NAME="windows_$HT"
  ;;
esac

URI="$BASE_URI/$VERSION/terraform-ls_${VERSION}_$NAME.zip"

get.sh "$URI" | unpack.sh "$RUN"
install -v -bD -t "$BIN" -- "$RUN/terraform"*
