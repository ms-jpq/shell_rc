#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

: "${XDG_CONFIG_HOME?}"
: "${XDG_STATE_HOME?}"

SESSION="$*"

PLANNED_SESSION="$XDG_CONFIG_HOME/tmux/sessions/$SESSION.sh"

SESSION_SCRIPT='/dev/null'
if [[ -s $PLANNED_SESSION ]]; then
  SESSION_SCRIPT="$PLANNED_SESSION"
elif [[ -n $SESSION ]]; then
  if [[ $SESSION == me/* ]]; then
    SESSION_SCRIPT="$XDG_STATE_HOME/tmux/$SESSION.sh"
  fi
elif [[ -n ${TMUX:-} ]]; then
  exec -- tmux choose-tree -G -Z -O name -s -NN
elif SESSIONS="$(tmux list-sessions -F '#{session_name}' 2> /dev/null)" && [[ -n $SESSIONS ]]; then
  exec -- tmux attach-session -t "=${SESSIONS%%$'\n'*}" \; choose-tree -G -Z -O name -s -NN
else
  SESSION='me/owo'
  SESSION_SCRIPT="$XDG_STATE_HOME/tmux/$SESSION.sh"
fi

ARGV=()
if [[ -x $SESSION_SCRIPT ]]; then
  ARGV=("$SESSION_SCRIPT")
fi

exec -- "$XDG_CONFIG_HOME/tmux/libexec/switch-to.sh" "$SESSION" "${ARGV[@]}"
