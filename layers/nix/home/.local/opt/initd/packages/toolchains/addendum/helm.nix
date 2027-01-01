{ stable, ... }:
{
  paths = with stable; [
    helm-ls
  ];
}
