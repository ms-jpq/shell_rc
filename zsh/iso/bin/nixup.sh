#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

INITD="$HOME/.local/opt/initd"
NIX_PROFILE="$HOME/.local/nix"

SUDO=()
if [[ $OSTYPE == linux* ]]; then
  SUDO=(sudo --)
fi

"${SUDO[@]}" nix build --impure --no-write-lock-file --no-link --profile "$NIX_PROFILE" -- "$INITD"
"${SUDO[@]}" nix profile wipe-history --profile "$NIX_PROFILE"
"${SUDO[@]}" nix store gc
