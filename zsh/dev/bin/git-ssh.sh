#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

SSH_KEY="$1"
shift

if ! [[ $SSH_KEY =~ '/' ]]; then
  SSH_KEY="$HOME/.ssh/$SSH_KEY"
fi

SSH=(exec ssh -o IdentitiesOnly=yes -i "$SSH_KEY" --)
SSH_KEY="${SSH[*]@Q}"
printf -- '%s\n' "$SSH_KEY" >&2
GIT_SSH_COMMAND="$SSH_KEY" git "$@"
