#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

LONG_OPTS='output:'
GO="$(getopt --options='' --longoptions="$LONG_OPTS" --name="$0" -- "$@")"
eval -- set -- "$GO"

OUT=
while (($#)); do
  case "$1" in
  --output)
    OUT="$2"
    ;;
  --)
    shift -- 1
    break
    ;;
  *)
    set -x
    exit 2
    ;;
  esac
  shift -- 2
done

: "${OUT:?}"

set -C
umask 077
ulimit -c 0

WORK="$(mktemp -d)"
trap 'rm -fr -- "$WORK" || exit 1' EXIT
KEY="$WORK/ssh-intermediate.key"
CA="$OUT/ssh-intermediate.key"
ENCRYPT=(sq --batch encrypt --for-self --signer-self)

mkdir -p -- "$OUT"
{
  exec {FD}>&1
  ln -sTnfr -- "/dev/fd/$FD" "$KEY"
  ssh-keygen -q -N '' -t mldsa44-ed25519 -f "$KEY" -- <<< y > /dev/null
} | "${ENCRYPT[@]}" --output "$CA.asc"

cat -- "$KEY.pub" > "$CA.pub"
