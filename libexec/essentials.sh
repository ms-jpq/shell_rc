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
  nixos)
    sudo -- systemctl daemon-reload
    hash -- nix tar
    ;;
  ubuntu | debian)
    if ! hash -- tar gmake curl jq || ! [[ -d /usr/share/doc/python3-venv ]] || ! [[ -f /etc/ssl/certs/ca-certificates.crt ]]; then
      PKG=(ca-certificates tar make curl jq python3-venv)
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
