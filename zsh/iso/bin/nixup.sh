#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

NIX_PROFILE="$HOME/.local/nix"

SUDO=()
if [[ $OSTYPE == linux* ]]; then
  SUDO=(sudo --)
fi

"${SUDO[@]}" nix-env --profile "$NIX_PROFILE" --delete-generations +2
"${SUDO[@]}" nix store gc
