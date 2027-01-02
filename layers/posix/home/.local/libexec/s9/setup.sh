#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

DEV="$HOME/dev.localized"
case "${RECUR:-0}" in
0)
  HOST="$1"
  KEYS="$(sq --batch config get encrypt.for-self | awk -F '"' '{ print "--cert=" $2 }')"
  readarray -t CERTS <<< "$KEYS"
  ARGS=(env -- RECUR=1 .local/libexec/s9/setup.sh)
  sq cert export "${CERTS[@]}" | ssh -- "$HOST" "${ARGS[*]@Q}"
  ;;
1)
  export -- PATH="$HOME/.local/nix/bin:$PATH"
  export -- XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

  sq cert import
  mkdir -p -- "$DEV"
  for ((PAGE = 1; ; PAGE++)); do
    REPOS="$(curl --fail --location --no-progress-meter -- "https://api.github.com/users/ms-jpq/repos?per_page=100&page=$PAGE")"
    COUNT="$(jq -e 'length' <<< "$REPOS")"
    if ((COUNT == 0)); then
      break
    fi
    jq -e --raw-output '.[].ssh_url' <<< "$REPOS"
    if ((COUNT < 100)); then
      break
    fi
  done | RECUR=2 xargs -r -n 1 -P 0 -- "$0"
  ;;
2)
  URL="$1"
  NAME="${URL##*/}"
  DIR="$DEV/${NAME%.git}"

  if [[ -e $DIR/.git ]]; then
    exec -- git -C "$DIR" pull --ff-only
  else
    exec -- git clone -- "$URL" "$DIR"
  fi
  ;;
*)
  set -x
  exit 2
  ;;
esac
