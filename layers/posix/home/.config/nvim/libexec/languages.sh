#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -o pipefail
shopt -s inherit_errexit

read -r -d '' -- PY <<- 'PYTHON' || true
from json import dump
from yaml import safe_load
from sys import stdin, stdout

j = safe_load(stdin.buffer)
dump(j, stdout, ensure_ascii=False, sort_keys=True)
PYTHON

export -- PYTHONIOENCODING=utf-8
exec -- python3 -c "$PY"
