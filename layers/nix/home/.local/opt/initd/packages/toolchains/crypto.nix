{ stable, ... }:
{
  paths = with stable; [
    gnupg
    openssh
    sequoia-sq
  ];
}
