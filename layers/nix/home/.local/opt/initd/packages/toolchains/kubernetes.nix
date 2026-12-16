{ stable, ... }:
{
  paths = with stable; [
    k9s
    kubectl
  ];
  pathsToLink = [ "/share/k9s/skins" ];
}
