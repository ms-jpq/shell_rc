#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

gawk --pretty-print=/dev/stdout --file=/dev/stdin | sed -E -e 's#\t#  #g'
