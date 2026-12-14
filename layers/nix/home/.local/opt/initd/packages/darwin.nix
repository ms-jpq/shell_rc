{ stable, ... }:
{
  paths = with stable; [
    bash
    coreutils
    pinentry_mac
    pstree
  ];
}
