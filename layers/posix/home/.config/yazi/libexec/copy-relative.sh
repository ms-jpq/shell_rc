#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

T=1
if ! TOP="$(git --no-optional-locks rev-parse --path-format=absolute --show-toplevel)"; then
  T=0
  TOP='/'
fi

for NAME in "$@"; do
  if ((T)); then
    realpath --no-symlinks --relative-to "$TOP" -- "$NAME"
  elif [[ $NAME == "$HOME"/* ]]; then
    # shellcheck disable=SC2088
    printf -- '%s' '~/'
    realpath --no-symlinks --relative-base "$HOME" -- "$NAME"
  else
    printf -- '%s' "$NAME"
  fi
done | sed -E -z -e 's/\n$//' | ~/.config/zsh/bin/c
