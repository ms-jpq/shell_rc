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
    │   └── [C] OpenPGP Certification
    └── Passphrase
        └── [E] OpenPGP Encryption
            └── [C] X.509 root

ssh-agent
├── [S] git -c user.signingKey=
└── [A] ssh -o CertificateFile=, -o IdentityFile

gpg-agent
├── [E] gpg --encrypt, gpg --decrypt
├── [S] gpg --sign
└── [A] 🤷‍♀️
```
