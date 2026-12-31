{ stable, ... }:
{
  paths = with stable; [
    age
    openssh
    openssl
    (linkFarm "gpg-agent" {
      "bin/gpg-agent" = "${gnupg}/bin/gpg-agent";
      "bin/gpgconf" = "${gnupg}/bin/gpgconf";
    })
  ];
}
