{ stable, ... }:
{
  paths = with stable; [
    age
    gnupg
    openssh
    sequoia-sq
  ];
}
