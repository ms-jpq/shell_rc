{ stable, ... }:
{
  paths = with stable; [
    age
    gnupg
    openssh
    openssl
    sequoia-sq
  ];
}
