#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

LONG_OPTS='fingerprint:,output:,root:,intermediate:'
GO="$(getopt --options='' --longoptions="$LONG_OPTS" --name="$0" -- "$@")"
eval -- set -- "$GO"

FINGERPRINT=
OUT=
ROOT=Dog
INTERMEDIATE=Poodle
while (($#)); do
  case "$1" in
  --fingerprint)
    FINGERPRINT="$2"
    ;;
  --output)
    OUT="$2"
    ;;
  --root)
    ROOT="$2"
    ;;
  --intermediate)
    INTERMEDIATE="$2"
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

: "${FINGERPRINT:?}"
: "${OUT:?}"
: "${ROOT:?}"
: "${INTERMEDIATE:?}"

umask 077
ulimit -c 0

ENCRYPT=(sq --batch encrypt --for "$FINGERPRINT" --signer "$FINGERPRINT")
DECRYPT=(sq --batch decrypt --signer "$FINGERPRINT")
printf -- '%s' 'dog' | "${ENCRYPT[@]}" | "${DECRYPT[@]}" | grep -Fxq dog

mkdir -p -- "$OUT"
cd -- "$OUT"
CA=(
  openssl req
  -new
  -newkey ML-DSA-65
  -days 69420
  -addext 'basicConstraints=critical,CA:TRUE'
  -addext 'keyUsage=critical,keyCertSign,cRLSign'
  -keyout -
)
ISSUE=("${CA[@]}" -noenc -CA ./root.crt -CAkey /dev/stdin -subj "/CN=$INTERMEDIATE" -out ./intermediate.crt)

"${CA[@]}" -x509 -subj "/CN=$ROOT" -out ./root.crt | "${ENCRYPT[@]}" --output ./root.key.asc
"${DECRYPT[@]}" < ./root.key.asc | "${ISSUE[@]}" | "${ENCRYPT[@]}" --output ./intermediate.key.asc

{
  openssl verify -check_ss_sig -CAfile ./root.crt ./intermediate.crt
  KEY_PUB="$("${DECRYPT[@]}" < ./intermediate.key.asc | openssl pkey -pubout)"
  CERT_PUB="$(openssl x509 -in ./intermediate.crt -pubkey -noout)"
  [[ $KEY_PUB == "$CERT_PUB" ]]
}
