#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

case "$OSTYPE" in
darwin*)
  export -- LC_ALL=en_CA.UTF-8
  ;;
*)
  export -- LC_ALL=en_US.UTF-8
  ;;
esac

exec -- lazygit "$@"
