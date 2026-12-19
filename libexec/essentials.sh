#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

case "$OSTYPE" in
darwin*)
  hash -- make jq
  ;;
linux*)
  # shellcheck source=/dev/null
  source -- /etc/os-release

  case "${ID:-}" in
  nix | nixos)
    hash -- nix rsync
    ;;
  ubuntu | debian)
    if ! hash -- rsync gmake curl jq gpg || ! [[ -d /usr/share/doc/python3-venv ]] || ! [[ -f /etc/ssl/certs/ca-certificates.crt ]]; then
      PKG=(ca-certificates rsync make curl jq gnupg python3-venv)
      sudo -- apt-get update
      sudo -- env -- DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends --yes -- "${PKG[@]}"
    fi
    ;;
  *)
    set -x
    exit 2
    ;;
  esac
  ;;
msys | cygwin)
  PATH="/usr/bin:$PATH"
  LOCALAPPDATA="$(cygpath -- "$LOCALAPPDATA")"
  PATH="$LOCALAPPDATA/Microsoft/WinGet/Links:$PATH"

  WINGET=(
    winget install
    --disable-interactivity
    --accept-source-agreements --accept-package-agreements
  )
  if ! hash -- make jq; then
    PKG=(ezwinports.make jqlang.jq)
    for PKG in "${PKG[@]}"; do
      "${WINGET[@]}" --exact --id "$PKG"
    done
  fi

  if ! python --help > /dev/null; then
    "${WINGET[@]}" python3
  fi
  ;;
*)
  exit 1
  ;;
esac
