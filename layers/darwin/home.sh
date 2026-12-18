#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SCRIPT="$HOME/Library/Script Libraries"
CACHE="$HOME/Library/Caches"
mkdir -v -p -- "$SCRIPT" "$HOME/Applications"

declare -A -- LINKS=()
LINKS=(
  ["$HOME/.cache"]="$CACHE"
  ["$HOME/.config"]="$HOME/Library/Preferences"
  ["$HOME/.local/opt"]="$HOME/Applications"
  ["$HOME/.local/scripts"]="$SCRIPT"
  ["$HOME/.local/share"]="$HOME/Library/Application Support"
  ["$HOME/.local/state"]="$CACHE"
)

for FROM in "${!LINKS[@]}"; do
  TO="${LINKS["$FROM"]}"
  if ! [[ -L $FROM ]]; then
    mkdir -v -p -- "${FROM%/*}"
    ln -v -sTnfr -- "$TO" "$FROM"
  fi
done
