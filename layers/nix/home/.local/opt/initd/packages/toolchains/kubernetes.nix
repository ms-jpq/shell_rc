{ stable, ... }:
{
  paths = with stable; [
    k9s
    kubectl
  ];
}
