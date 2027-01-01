{ stable, ... }:
let
  withLocale = import ../../../libexec/with-locale.nix stable "en_CA.UTF-8";
in
{
  paths = with stable; [
    (withLocale k9s)
    kubectl
  ];
}
