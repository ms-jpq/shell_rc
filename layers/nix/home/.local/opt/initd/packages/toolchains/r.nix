{ stable, ... }:
{
  paths = with stable; [
    (rWrapper.override { packages = [ rPackages.languageserver ]; })
  ];
}
