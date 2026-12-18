#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

: "${XDG_CONFIG_HOME?}"

if ! (($#)); then
  exit 1
fi

case "$1" in
aerc | autossh | */autossh | nvim | */nvim | socat)
  exit
  ;;
"$HOME/.local/opt/isomorphic-copy/tmp/python"*)
  exit
  ;;
*) ;;
esac

case "$*" in
*/codex* | */notificationd)
  exit
  ;;
*"$XDG_CONFIG_HOME/zsh/bin/pom"* | *"$XDG_CONFIG_HOME/zsh/bin/mq"* | *"$XDG_CONFIG_HOME/zsh/bin/rq"*)
  exit
  ;;
*) ;;
esac

printf -- '%s\n' "$@" >&2
exit 1
