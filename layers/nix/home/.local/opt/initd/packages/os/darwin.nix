{ stable, ... }:
{
  paths =
    with stable;
    lib.optionals stdenv.hostPlatform.isDarwin [
      bitwarden-cli
      freerdp
      mpv
      pinentry_mac
      pstree
      qemu
      rsync
      (linkFarm "gpg-g10code" {
        "bin/gpg-g10code" = "${gnupg}/bin/gpg";
        "bin/gpgconf" = "${gnupg}/bin/gpgconf";
      })
    ];
}
