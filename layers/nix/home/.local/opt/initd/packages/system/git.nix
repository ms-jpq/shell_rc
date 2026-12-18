{ stable, ... }:
let
  withLocale = import ../../libexec/with-locale.nix stable (
    if stable.stdenv.hostPlatform.isDarwin then "en_CA.UTF-8" else "en_US.UTF-8"
  );
in
{
  paths = with stable; [
    (withLocale lazygit)
    delta
    diffnav
  ];
}
