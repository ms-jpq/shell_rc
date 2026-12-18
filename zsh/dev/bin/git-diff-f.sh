#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

case "${SCRIPT_MODE:-}" in
preview)
  readarray -t -d '' -- LINES
  for LINE in "${LINES[@]}"; do
    SHA="${LINE%% *}"
    git diff --relative "$SHA^" "$SHA" -- "$*"
  done | ${GIT_PAGER:-delta}
  ;;
execute)
  readarray -t -d '' -- LINES
  for LINE in "${LINES[@]}"; do
    SHA="${LINE%% *}"
    ARGV=(git restore --source "$SHA~" -- "$*")
    printf -- '%q ' "${ARGV[@]}"
    "${ARGV[@]}"
    break
  done
  ;;
*)
  ARGV=(
    git log
    --relative
    --all
    --color --pretty='format:%Cgreen%h%Creset %Cblue%ad%Creset %s'
    -z
    --
    "$*"
  )
  "${ARGV[@]}" | "${0%/*}/../libexec/fzf-lr.sh" -- "$0" "$*"
  ;;
esac
