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

umask 077
ulimit -c 0

PINENTRY="$(command -v -- pinentry-mac || command -v -- pinentry)"
GPG25="$(realpath -- "${0%/*}/../var/nix/bin/gpg25")"
TOOLS="${GPG25%/*}"
KEYS="${GNUPGHOME:-$HOME/.gnupg}/private-keys-v1.d"
GEN=(sq --quiet key generate --own-key --profile rfc9580 --expiration never)
GPG=("$GPG25" --batch --allow-9980)

mkdir -p -- "$OUT"
OUT="$(realpath -- "$OUT")"

WORK="$(mktemp -d /tmp/pgp.XXXXXXXX)"
STAGE="$WORK/gpg"
trap 'rm -fr -- "$WORK"' EXIT
mkdir -p -- "$STAGE" "$KEYS"

(
  cd -- "$WORK"
  unset -- SEQUOIA_HOME SEQUOIA_CERT_STORE XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
  export -- HOME="$WORK" GNUPGHOME="$STAGE"

  trap 'GNUPGHOME="$STAGE" "$TOOLS/gpgconf" --kill all' EXIT
  printf -- 'use-keyboxd\n' > ./gpg/common.conf
  printf -- 'pinentry-program %s\nno-allow-external-cache\n' "$PINENTRY" > ./gpg/gpg-agent.conf

  "${GEN[@]}" --name Staging --cannot-authenticate --signing-algorithm nistp521 --encryption-algorithm nistp521 --without-password --output - --rev-cert ./stage.rev | "${GPG[@]}" --import
  "${GPG[@]}" --with-colons --with-keygrip --list-secret-keys | awk -F: '$1=="ssb"{subkey=1} subkey && $1=="fpr"{key=$10} subkey && $1=="grp"{print key,$10; subkey=0}' > ./subkeys
  BIND=()
  while read -r KEY GRIP; do
    "$TOOLS/gpg-connect-agent" "PASSWD $GRIP" "KEYATTR $GRIP Remote-list: true" /bye > ./status
    awk '/^OK/ {ok++} END {exit ok != 2}' ./status
    grep -aq '(protected-private-key' "./gpg/private-keys-v1.d/$GRIP.key"
    BIND+=(--key "$KEY")
  done < ./subkeys

  [[ ${#BIND[@]} == 4 ]]

  "${GPG[@]}" --export > ./stage.pub
  EXTRA="$("$TOOLS/gpgconf" --list-dirs agent-extra-socket)"
  export -- GNUPGHOME="$WORK/bind"
  mkdir -- "$GNUPGHOME"
  ln -s -- "$EXTRA" ./bind/S.gpg-agent
  sq cert import ./stage.pub
  "${GEN[@]}" --name "$NAME" --cipher-suite mldsa65-ed25519 --cannot-sign --cannot-encrypt --output ./primary --rev-cert "$OUT/revocation.asc"
  sq key subkey bind --cert-file ./primary --expiration never "${BIND[@]}" --output ./bound
  LC_ALL=C.UTF-8 sq inspect ./bound > ./info
  awk '/Secret key:/ {total++} /Secret key: Encrypted/ {locked++} END {exit total != 2 || locked != 2}' ./info
  FINGERPRINT="$(awk '/Fingerprint:/ {print $2}' ./info)"
  [[ $FINGERPRINT =~ ^[0-9A-F]{64}$ ]]
  sq cert import ./bound
  sq cert export --cert "$FINGERPRINT" > "$OUT/certificate.asc"
  printf -- '%s\n' "$FINGERPRINT" > "$OUT/fingerprint"
)

set -C
while read -r _ GRIP; do
  cat -- "$STAGE/private-keys-v1.d/$GRIP.key" > "$KEYS/$GRIP.key"
done < "$WORK/subkeys"
sq key import "$WORK/bound"
FINGERPRINT="$(< "$OUT/fingerprint")"
sq pki link authorize --unconstrained --cert "$FINGERPRINT" --all
printf -- 'dog' | sq --batch encrypt --for "$FINGERPRINT" --signer "$FINGERPRINT" | sq --batch decrypt --signer "$FINGERPRINT" | grep -Fxq dog
printf -- 'OpenPGP primary %s\n' "$FINGERPRINT"
