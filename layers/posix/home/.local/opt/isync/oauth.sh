#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

exec -- "$HOME/.local/nix/bin/python3" "$HOME/.local/nix/share/neomutt/oauth2/mutt_oauth2.py" "$@"
