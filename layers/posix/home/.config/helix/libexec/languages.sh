#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

DIR="${0%/*}"
PARENT="$DIR/.."

DST="$PARENT/languages.toml"
ROOT="$PARENT/../../../../.."
TOML="$ROOT/var/helix.lang.toml"

JQ=(
  jq
  --exit-status
  --from-file "$DIR/languages.jq"
  --slurpfile user "$PARENT/languages.json"
)

read -r -d '' -- PY1 <<- 'PYTHON' || true
from json import dump
from tomli import load
from sys import stdin, stdout

j = load(stdin.buffer)
dump(j, stdout, ensure_ascii=False, sort_keys=True)
PYTHON

read -r -d '' -- PY2 <<- 'PYTHON' || true
from json import load
from tomli_w import dump
from sys import stdin, stdout

j = load(stdin)
dump(j, stdout.buffer)
PYTHON

export -- PYTHONIOENCODING=utf-8
python3 -c "$PY1" < "$TOML" | "${JQ[@]}" | python3 -c "$PY2" > "$DST"
