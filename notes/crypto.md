# Crypto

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
└── Biometrics
    ├── Passphrase
    │   └── [C] OpenPGP
    └── Passphrase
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
# [C] OpenPGP
sq key generate --own-key --profile 'rfc9580' --signing-algorithm 'mldsa65-ed25519' --cannot-sign --cannot-encrypt --cannot-authenticate --name '<name>'
```

- `rfc9580`: OpenPGP v6 key format

```bash
# [C] X.509 Root
openssl req -new -x509 -newkey 'ML-DSA-65' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -subj '/CN=<arbitrary>' -days '<69420>' -keyout '<root.key>' -out '<root.crt>'
```

- `critical`: verifier must process ext, or fail

- `cRLSign`: can sign certification revocation list
