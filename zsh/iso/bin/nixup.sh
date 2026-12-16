#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

SUDO=()
if [[ $OSTYPE == linux* ]]; then
  SUDO=(sudo --)
fi

cd -- "$HOME/.local/opt/initd"

"${SUDO[@]}" nix-build --option tarball-ttl 0 --out-link "$HOME/.local/nix" -- default.nix
"${SUDO[@]}" nix-store --gc
