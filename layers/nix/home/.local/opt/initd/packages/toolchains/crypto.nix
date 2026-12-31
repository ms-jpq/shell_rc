{ stable, ... }:
{
  paths = with stable; [
    age
    openssh
    openssl
    sequoia-chameleon-gnupg
    sequoia-sq
    (linkFarm "gpg-agent" {
      "bin/gpg-agent" = "${gnupg}/bin/gpg-agent";
    })
  ];
}
