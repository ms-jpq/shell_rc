#!/usr/bin/env -S -- bash

if [[ $- == *i* ]] && [[ -x ~/.local/nix/bin/zsh ]]; then
  export -- SHELL="$HOME/.local/nix/bin/zsh"
  exec -- "$SHELL" -l
fi

if [[ -r ~/.bashrc ]]; then
  unalias -- l ll ls 2>/dev/null || :
  # shellcheck disable=SC1090
  source -- ~/.bashrc
fi
