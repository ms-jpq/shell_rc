#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

ENV=TMUX_NO_SAVE
trap 'tmux set-environment -g -h -u -- "$ENV"' EXIT
tmux set-environment -g -h -- "$ENV" 1

tmux new-window -c ~/Downloads
tmux select-pane -m
tmux set-buffer -- $'aerc\n'
tmux paste-buffer -d -p
tmux select-pane -t '{marked}'
tmux select-pane -M

tmux new-window -c "$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents"
tmux select-pane -m
tmux set-buffer -- $'yazi\n'
tmux paste-buffer -d -p
tmux select-pane -t '{marked}'
tmux select-pane -M

tmux new-window -c ~/Downloads
tmux set-buffer -- $'~/.local/libexec/ropen.sh\n'
tmux paste-buffer -d -p
tmux select-pane -m
tmux split-window -h -c ~/Downloads
tmux set-buffer -- $'~/.config/kitty/libexec/keep-alived.sh\n'
tmux paste-buffer -d -p
tmux select-pane -t '{marked}'
tmux select-pane -M

tmux select-window -t :-2

# tmux new-window -- ~/.local/libexec/aerospace-route.sh kitty '^me/uwu' 3
