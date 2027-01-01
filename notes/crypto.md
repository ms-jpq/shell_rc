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

## Transitional Split

```tree
[C]     ML-DSA-65 + Ed25519  (sq)
├── [A] ML-DSA-65 + Ed25519  (sq)
├── [S] ECDSA P-521          (gpg-agent)
└── [E] ECDH P-521           (gpg-agent)
```

---

## SSH

```tree
Routine
├── id_{ALGO}                  Passphrase protected
├── id_{ALGO}.pub              authorized_keys
└── id_{ALGO}.passwd.asc       OpenPGP encrypted

Alternative
├── ssh-intermediate.key.asc   OpenPGP encrypted
├── ssh-intermediate.key.pub   TrustedUserCAKeys
└── id_{ALGO}-cert.pub         Issued on demand
```

---

## Primary Keys

```bash
# [C] [A] OpenPGP: ML-DSA-65 + Ed25519
sq key generate --own-key --profile 'rfc9580' --cipher-suite 'mldsa65-ed25519' --expiration never --cannot-encrypt --cannot-sign --name '<name>'
```

- `rfc9580`: OpenPGP v6 key format

- `nistp521`: `[E]` and `[S]` work with gpg-agent.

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

  -keyout './root.key'
  -out './root.crt'
)
```

- `critical`: verifier must process ext, or fail

- `cRLSign`: can sign certification revocation list

## Sub Keys Transitional

### X.509 Intermediate (ML-DSA-65)

```bash
# [C] X.509 Intermediate / mTLS
ARGV=(
  openssl req
  -new -x509
  -newkey 'ML-DSA-65'
  -noenc

  -addext 'basicConstraints=critical,CA:TRUE'
  -addext 'keyUsage=critical,keyCertSign,cRLSign'

  -subj '/CN=<arbitrary text>'
  -days 69420

  -CAkey './root.key'
  -CA './root.crt'

  -keyout './intermediate.key'
  -out './intermediate.crt'
)
```

### OpenSSH Transitional (ML-DSA-44 + Ed25519)

#### 1. Create "Intermediate" CA ( Cannot derive from X.509 currently )

```bash
ssh-keygen -q -N '' -t mldsa44-ed25519 -f './ssh-intermediate.key' --
# {./ssh-intermediate.key,./ssh-intermediate.key.pub}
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
ssh-add './ssh-intermediate.key'

ssh-keygen -U -s './ssh-intermediate.key.pub' -I '' -n '<target-user>' -V +15m -- './arbitrary.pub'
# {./arbitrary.pub,./arbitrary-cert.pub}
```

```bash
ssh -i './arbitrary' -l '<target-user>' '<host>'
# auto infers -o CertificateFile=./arbitrary-cert.pub
```
