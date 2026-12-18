#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

: "${XDG_CACHE_HOME:?}"
: "${XDG_CONFIG_HOME:?}"
: "${XDG_DATA_HOME:?}"
: "${XDG_RUNTIME_DIR:?}"
: "${XDG_STATE_HOME:?}"

XDG_CACHE_HOME="$(realpath -- "$XDG_CACHE_HOME")"
XDG_CONFIG_HOME="$(realpath -- "$XDG_CONFIG_HOME")"
XDG_DATA_HOME="$(realpath -- "$XDG_DATA_HOME")"
XDG_RUNTIME_DIR="$(realpath -- "$XDG_RUNTIME_DIR")"
XDG_STATE_HOME="$(realpath -- "$XDG_STATE_HOME")"

GPG_HOME="$(gpgconf --list-dirs homedir)"

SANDBOX=(
  "$HOME/.local/libexec/sandbox/libexec/dispatch.sh"
  --network
  --dir "$XDG_CONFIG_HOME/aerc"
  --dir "$HOME/.local/opt/isync"
  --dir "$XDG_CACHE_HOME/maildir"
  --dir "$XDG_CACHE_HOME/aerc:rw"
  --dir "$XDG_STATE_HOME/aerc:rw"
  --dir "$XDG_RUNTIME_DIR/aerc:rw"
  --dir "$XDG_STATE_HOME/isync:rw"
  --dir "$XDG_DATA_HOME/maildir:rw"
  --dir "$GPG_HOME:rw"
  --dir "$HOME/Downloads:rw"
)

LC_ALL=en_CA.UTF-8 exec -- "${SANDBOX[@]}" -- aerc "$@"
