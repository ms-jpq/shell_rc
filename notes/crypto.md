# Crypto

```tree
OpenPGP
└── [C] Certification
    ├── [E] Encryption                                             (many)
    │   └── [C] X.509 root                                            (1)
    │       └── [C] X.509 intermediate                             (many)
    │           ├──→ [C][S] OpenSSH     git  -c user.signingKey=    (1:1)
    │           │    ├── [PUB]          sshd -o TrustedUserCAKeys=  (1:1)
    │           │    └── [A]            ssh  -o CertificateFile=   (many)
    │           └── [A] mTLS: serverAuth, clientAuth, both         (many)
    ├── [S] Signing                                                (many)
    └── [A] Authentication                                         (many)
```
