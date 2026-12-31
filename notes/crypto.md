# Crypto

## Ideal Trust Model

```tree
OpenPGP
└── [C] Certification
    ├── [E] Encryption                                                (many)
    │   └── [C] X.509 Root                                               (1)
    │       └── [C] X.509 Intermediate                                (many)
    │           ├──→ [C][S] OpenSSH     git  -c user.signingKey=       (1:1)
    │           │    ├── [PUB]          sshd -o TrustedUserCAKeys=     (1:1)
    │           │    └── [A]            ssh  -o CertificateFile=      (many)
    │           └── [A] mTLS            serverAuth, clientAuth, both  (many)
    ├── [S] Signing                                                   (many)
    └── [A] Authentication                                            (many)
```

---

## Keyrings

```tree
OS Keyring
└── pinentry
    ├── [C] OpenPGP
    └── [E] OpenPGP
        └── [C] X.509 root

ssh-agent
├── [S] git -c user.signingKey=
└── [A] ssh -o CertificateFile=, -o IdentityFile

gpg-agent
├── [E] gpg --encrypt, gpg --decrypt
├── [S] gpg --sign
└── [A] 🤷‍♀️
```

---

## Primary Keys

```bash
# [C] OpenPGP: ML-DSA-65 + Ed25519
sq key generate --own-key --profile 'rfc9580' --signing-algorithm 'mldsa65-ed25519' --cannot-sign --cannot-encrypt --cannot-authenticate --name '<name>'
```

- `rfc9580`: OpenPGP v6 key format

```bash
# [C] X.509 Root: ML-DSA-65
ARGV=(
  openssl req
  -new -x509
  -newkey 'ML-DSA-65'

  -addext 'basicConstraints=critical,CA:TRUE'
  -addext 'keyUsage=critical,keyCertSign,cRLSign'

  -subj '/CN=<arbitrary text>'
  -days 69420

  -keyout -
  -out '<root.crt>'
)

"${ARGV[@]}" | sq encrypt --batch --signer-self --for-self > '<root.key.asc>'
```

- `critical`: verifier must process ext, or fail

- `cRLSign`: can sign certification revocation list

## Sub Keys

```bash
# [E] ML-KEM-768 + X25519
sq key subkey add --cipher-suite 'mldsa65-ed25519' --cert '<fingerprint>' --can-encrypt universal

# [S] [A] ML-DSA-65 + Ed25519
sq key subkey add --cipher-suite 'mldsa65-ed25519' --cert '<fingerprint>' --can-sign
sq key subkey add --cipher-suite 'mldsa65-ed25519' --cert '<fingerprint>' --can-authenticate
```

### X.509 Intermediate (ML-DSA-65)

```bash
# [C] X.509 Intermediate / mTLS
ARGV=(
  openssl req
  -new
  -newkey 'ML-DSA-65'
  -noenc

  -addext 'basicConstraints=critical,CA:TRUE'
  -addext 'keyUsage=critical,keyCertSign,cRLSign'

  -subj '/CN=<arbitrary text>'
  -days 69420

  -CA '<root.crt>'
  -CAkey /dev/stdin
  -out '<intermediate.crt>'
  -keyout -
)

sq decrypt --batch < '<root.key.asc>' | "${ARGV[@]}" | sq encrypt --batch --signer-self --for-self > '<intermediate.key.asc>'
```

### OpenSSH Transitional (ML-DSA-44 + Ed25519)

#### 1. Create "Intermediate" CA ( Cannot derive from X.509 currently )

```bash
(
  LINK='./ssh-intermediate.key'
  exec {FD}>&1
  ln -sTnfr -- "/dev/fd/$FD" "$LINK"
  trap 'unlink -- "$LINK"' EXIT

  ssh-keygen -q -N '' -t mldsa44-ed25519 -f "$LINK" -- > /dev/null <<< y
) | sq encrypt --batch --signer-self --for-self --output './ssh-intermediate.key.asc'
# {./ssh-intermediate.key.asc,./ssh-intermediate.key.pub}
```

```tree
/etc/sshd/foo/
└── ssh-intermediate.key.pub
```

```sshconfig
TrustedUserCAKeys /etc/sshd/foo/ssh-intermediate.key.pub
```

#### 2. Delegated Signing

```bash
sq decrypt --batch < './ssh-intermediate.key.asc' | ssh-add -

ssh-keygen -U -s './ssh-intermediate.key.pub' -I '' -n '<target-user>' -V +15m -- './arbitrary.pub'
# {./arbitrary.pub,./arbitrary-cert.pub}
```

```bash
ssh -i './arbitrary' -l '<target-user>' '<host>'
# auto infers -o CertificateFile=./arbitrary-cert.pub
```
