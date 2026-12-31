#!/usr/bin/env -S -- bash

# shellcheck disable=SC2154
fpath=(
  "$ZDOTDIR/fn"
  "$HOME/.local/nix/share/zsh/site-functions"
  "/opt/homebrew/share/zsh/site-functions"
  "${fpath[@]}"
)
