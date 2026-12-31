#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

LONG_OPTS='output:,id-only'
GO="$(getopt --options='' --longoptions="$LONG_OPTS" --name="$0" -- "$@")"
eval -- set -- "$GO"

OUT=
ID_ONLY=0
while (($#)); do
  case "$1" in
  --output)
    OUT="$2"
    shift -- 2
    ;;
  --id-only)
    ID_ONLY=1
    shift -- 1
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
done

: "${OUT:?}"

umask 077
ulimit -c 0

mkdir -p -- "$OUT"
cd -- "$OUT"
WORK="$(mktemp -d -- "$PWD/.ssh.XXXXXXXXXX")"
trap 'rm -fr -- "$WORK" || exit 1' EXIT

# TODO: mldsa44-ed25519 - https://github.com/orgs/community/discussions/214623
ALGO='ed25519'
KEY="$WORK/id_${ALGO//-/_}"
ASKPASS="$WORK/askpass"
CA="$WORK/ssh-intermediate.key"
ENCRYPT=(sq --batch encrypt --for-self --signer-self)

FILES=("$KEY" "$KEY.pub" "$KEY.passwd.asc")
if ((ID_ONLY == 0)); then
  {
    exec {FD}>&1
    ln -sTnfr -- "/dev/fd/$FD" "$CA"
    ssh-keygen -q -N '' -t mldsa44-ed25519 -f "$CA" -- <<< y > /dev/null
  } | "${ENCRYPT[@]}" --output "$CA.asc"
  FILES+=("$CA.asc" "$CA.pub")
fi

tee -- "$ASKPASS" > /dev/null << 'BASH'
#!/usr/bin/env bash
exec -- sq --batch decrypt < "$PASSFILE"
BASH
chmod -- 700 "$ASKPASS"

openssl rand -base64 32 | "${ENCRYPT[@]}" --output "$KEY.passwd.asc"
PASSFILE="$KEY.passwd.asc" SSH_ASKPASS_REQUIRE=force SSH_ASKPASS="$ASKPASS" ssh-keygen -q -t "$ALGO" -f "$KEY" --

mv -f -- "${FILES[@]}" ./
