#!/usr/bin/env -S -- bash -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar

set -Eeuo pipefail
shopt -s inherit_errexit

LONG_OPTS='name:,output:'
GO="$(getopt --options='' --longoptions="$LONG_OPTS" --name="$0" -- "$@")"
eval -- set -- "$GO"

NAME=
OUT=
while (($#)); do
  case "$1" in
  --name)
    NAME="$2"
    ;;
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

: "${NAME:?}"
: "${OUT:?}"

set -C
umask 077
ulimit -c 0

PINENTRY="$(command -v -- pinentry-mac || command -v -- pinentry)"
GPG25="$(realpath -- "${0%/*}/../var/nix/bin/gpg25")"
KEYS="${GNUPGHOME:-$HOME/.gnupg}/private-keys-v1.d"

WORK="$(mktemp -d /tmp/pgp.XXXXXXXX)"
trap 'rm -fr -- "$WORK" || exit 1' EXIT
STAGE="$WORK/gpg"
SOCKETS="$WORK/bind"
mkdir -p -- "$OUT" "$KEYS" "$STAGE" "$SOCKETS"

GPG=("$GPG25" --homedir "$STAGE" --batch --allow-9980)
GPGCONF=(gpgconf --homedir "$STAGE")
AGENT=(gpg-connect-agent --homedir "$STAGE")
SQ=(env -u SEQUOIA_CERT_STORE -u SEQUOIA_KEY_STORE GNUPGHOME="$SOCKETS" sq --home "$WORK/sq")
GENERATE=("${SQ[@]}" --quiet key generate --own-key --profile rfc9580 --expiration never)
P521=(
  --signing-algorithm nistp521
  --encryption-algorithm nistp521
  --cannot-authenticate
  --name Staging
  --without-password
  --rev-cert "$WORK/stage.rev"
  --output -
)
HYBRID=(
  --cipher-suite mldsa65-ed25519
  --cannot-sign
  --cannot-encrypt
  --name "$NAME"
  --rev-cert "$OUT/revocation.asc"
  --output "$WORK/primary"
)

IFS= read -r -d '' -- SUBKEYS << 'AWK' || true
BEGIN {
  FS = ":"
}

$1 == "ssb" {
  SUBKEY = 1
}

SUBKEY && $1 == "fpr" {
  FPR = $10
}

SUBKEY && $1 == "grp" {
  print FPR, $10
  SUBKEY = 0
}
AWK

AGENT_STATUS='/^OK/ { OK++ } END { exit OK != 2 }'

IFS= read -r -d '' -- INSPECT << 'AWK' || true
/Fingerprint:/ {
  print $2
}

/Secret key:/ && !/Secret key: Encrypted/ {
  exit 1
}
AWK

tee -- "$STAGE/common.conf" > /dev/null << 'EOF'
use-keyboxd
EOF
tee -- "$STAGE/gpg-agent.conf" > /dev/null << EOF
pinentry-program $PINENTRY
no-allow-external-cache
EOF

(
  trap '"${GPGCONF[@]}" --kill all || exit 1' EXIT
  EXTRA="$("${GPGCONF[@]}" --list-dirs agent-extra-socket)"
  ln -s -- "$EXTRA" "$SOCKETS/S.gpg-agent"

  "${GENERATE[@]}" "${P521[@]}" | "${GPG[@]}" --import
  "${GPG[@]}" --with-colons --with-keygrip --list-secret-keys | awk -- "$SUBKEYS" > "$WORK/subkeys"

  BIND=()
  while read -r FPR GRIP; do
    COMMANDS=("PASSWD $GRIP" "KEYATTR $GRIP Remote-list: true" /bye)
    "${AGENT[@]}" "${COMMANDS[@]}" | awk -- "$AGENT_STATUS"
    grep -aFq -- '(protected-private-key' "$STAGE/private-keys-v1.d/$GRIP.key"
    BIND+=(--key "$FPR")
  done < "$WORK/subkeys"

  "${GPG[@]}" --export | "${SQ[@]}" cert import
  "${GENERATE[@]}" "${HYBRID[@]}"
  "${SQ[@]}" key subkey bind --cert-file "$WORK/primary" --expiration never "${BIND[@]}" --output "$WORK/bound"
)

FINGERPRINT="$(LC_ALL=C.UTF-8 "${SQ[@]}" inspect "$WORK/bound" | awk -- "$INSPECT")"
ENCRYPT=(sq --batch encrypt --for "$FINGERPRINT" --signer "$FINGERPRINT")
DECRYPT=(sq --batch decrypt --signer "$FINGERPRINT")

"${SQ[@]}" cert import "$WORK/bound"
"${SQ[@]}" cert export --cert "$FINGERPRINT" > "$OUT/certificate.asc"

while read -r _ GRIP; do
  cat -- "$STAGE/private-keys-v1.d/$GRIP.key" > "$KEYS/$GRIP.key"
done < "$WORK/subkeys"

sq key import "$WORK/bound"
sq pki link authorize --unconstrained --cert "$FINGERPRINT" --all

"${ENCRYPT[@]}" <<< dog | "${DECRYPT[@]}" | grep -Fx dog > /dev/null

printf -- '%s\n' "$FINGERPRINT" > "$OUT/fingerprint"
printf -- 'OpenPGP primary %s\n' "$FINGERPRINT"
