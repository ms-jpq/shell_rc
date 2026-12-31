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
TOOLS="${GPG25%/*}"
KEYS="${GNUPGHOME:-$HOME/.gnupg}/private-keys-v1.d"

WORK="$(mktemp -d -p /tmp)"
trap 'rm -fr -- "$WORK" || exit 1' EXIT
STAGE="$WORK/gpg"
STAGED_KEYS="$STAGE/private-keys-v1.d"
SOCKETS="$WORK/bind"
SUBKEYS="$WORK/subkeys"
BOUND="$WORK/bound"

GPG=("$GPG25" --homedir "$STAGE" --batch --allow-9980)
GPGCONF=("$TOOLS/gpgconf" --homedir "$STAGE")
AGENT=("$TOOLS/gpg-connect-agent" --homedir "$STAGE")
STAGED_SQ=(
  env
  -u SEQUOIA_CERT_STORE
  -u SEQUOIA_HOME
  -u SEQUOIA_KEY_STORE
  -u XDG_CACHE_HOME
  -u XDG_CONFIG_HOME
  -u XDG_DATA_HOME
  -- HOME="$WORK" GNUPGHOME="$SOCKETS" sq
)

GENERATE=("${STAGED_SQ[@]}" --quiet key generate --own-key --profile rfc9580 --expiration never --output -)
GENERATE_SUBKEYS=(
  "${GENERATE[@]}"
  --signing-algorithm nistp521
  --encryption-algorithm nistp521
  --cannot-authenticate
  --name Staging
  --without-password
  --rev-cert "$WORK/stage.rev"
)
GENERATE_PRIMARY=(
  "${GENERATE[@]}"
  --cipher-suite mldsa65-ed25519
  --cannot-sign
  --cannot-encrypt
  --name "$NAME"
  --rev-cert "$OUT/revocation.asc"
)
BIND=("${STAGED_SQ[@]}" key subkey bind --cert-file - --expiration never --output "$BOUND")

IFS= read -r -d '' -- LIST_SUBKEYS << 'AWK' || true
BEGIN { FS = ":" }
$1 == "ssb", $1 == "grp" {
  if ($1 == "fpr") FPR = $10
  if ($1 == "grp") print FPR, $10
}
AWK

IFS= read -r -d '' -- AGENT_STATUS << 'AWK' || true
/^OK/ { OK++ }
END { exit OK != 2 }
AWK

IFS= read -r -d '' -- INSPECT << 'AWK' || true
/Fingerprint:/ { print $2 }
/Secret key:/ && !/Secret key: Encrypted/ { exit 1 }
AWK

mkdir -p -- "$OUT" "$KEYS" "$STAGE" "$SOCKETS"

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
  ln -sTnfr -- "$EXTRA" "$SOCKETS/S.gpg-agent"

  "${GENERATE_SUBKEYS[@]}" | "${GPG[@]}" --import
  "${GPG[@]}" --with-colons --with-keygrip --list-secret-keys | awk -- "$LIST_SUBKEYS" > "$SUBKEYS"

  while read -r FPR GRIP; do
    COMMANDS=("PASSWD $GRIP" "KEYATTR $GRIP Remote-list: true" /bye)
    "${AGENT[@]}" "${COMMANDS[@]}" | awk -- "$AGENT_STATUS"
    grep -F --text -q -- '(protected-private-key' "$STAGED_KEYS/$GRIP.key"
    BIND+=(--key "$FPR")
  done < "$SUBKEYS"

  "${GPG[@]}" --export | "${STAGED_SQ[@]}" cert import
  "${GENERATE_PRIMARY[@]}" | "${BIND[@]}"
) >&2

FINGERPRINT="$(LC_ALL=C.UTF-8 "${STAGED_SQ[@]}" inspect "$BOUND" | awk -- "$INSPECT")"
ENCRYPT=(sq --batch encrypt --for "$FINGERPRINT" --signer "$FINGERPRINT")
DECRYPT=(sq --batch decrypt --signer "$FINGERPRINT")

"${STAGED_SQ[@]}" --keyring "$BOUND" cert export --cert "$FINGERPRINT" > "$OUT/certificate.asc"

while read -r _ GRIP; do
  cat -- "$STAGED_KEYS/$GRIP.key" > "$KEYS/$GRIP.key"
done < "$SUBKEYS"

sq key import "$BOUND" >&2
sq pki link authorize --unconstrained --cert "$FINGERPRINT" --all >&2

"${ENCRYPT[@]}" <<< dog | "${DECRYPT[@]}" | grep -Fx dog > /dev/null

printf -- '%s\n' "$FINGERPRINT" > "$OUT/fingerprint"
cat -- "$OUT/fingerprint"
