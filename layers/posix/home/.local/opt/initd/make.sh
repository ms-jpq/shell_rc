#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

case "$OSTYPE" in
linux*)
  # shellcheck source=/dev/null
  source -- /etc/os-release

  case "${ID:-}" in
  nix | nixos)
    MAKE=(
      nix
      --extra-experimental-features 'nix-command flakes'
      shell
      --impure
      --file ./libexec/channels.nix
      stable.gnumake stable.perl stable.git stable.curl
      --command make
    )
    ;;
  *)
    MAKE=(make)
    ;;
  esac
  ;;
darwin*)
  MAKE=(make)
  ;;
msys | cygwin)
  shopt -u failglob
  : "${LOCALAPPDATA?}"
  LOCALAPPDATA="$(/usr/bin/cygpath -- "$LOCALAPPDATA")"
  PY=(
    "$LOCALAPPDATA/Programs/Python"/Python*/
    /usr/bin
    "$PATH"
  )
  IFS=':'
  PATH="${PY[*]}"
  unset -- IFS
  MAKE=(make.exe)
  export -- MSYSTEM='MSYS' MSYS='winsymlinks:nativestrict'
  ;;
*)
  exit 1
  ;;
esac

cd -- "$(dirname -- "$0")"
exec -- "${MAKE[@]}" "$@"
