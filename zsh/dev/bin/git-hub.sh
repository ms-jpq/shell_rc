#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

UPSTREAM="$(git --no-optional-locks rev-parse --abbrev-ref --symbolic-full-name '@{upstream}')"
URI="$(git remote get-url "${UPSTREAM%%/*}")"
case "$URI" in
'https://github.com/'* | 'git@github.com:'*/*)
  URI="${URI%%'.git'}/tree/${UPSTREAM#*/}"
  ;;
'git@github.com:'*)
  URI="${URI%%'.git'}"
  URI="https://gist.github.com/${URI##"git@github.com:"}"
  ;;
*) ;;
esac

if [[ $URI =~ ^http ]]; then
  :
elif [[ $URI =~ ^([^@]+@?)([^:]+): ]]; then
  URI="${URI##"${BASH_REMATCH[0]}"}"
  URI="$(jq --exit-status --raw-input --raw-output '[split("/")[] | @uri] | join("/")' <<< "$URI")"
  URI="https://${BASH_REMATCH[2]}/$URI"
fi

printf -- '%s\n' "$URI"
if command -v -- open > /dev/null; then
  open "$URI"
fi
