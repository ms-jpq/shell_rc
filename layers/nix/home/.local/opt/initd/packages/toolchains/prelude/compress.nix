{ stable, ... }:
{
  paths = with stable; [
    _7zz
    libarchive
    unar
  ];
}
