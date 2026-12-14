let
  pkgs = import (builtins.fetchTarball "https://channels.nixos.org/nixos-26.11/nixexprs.tar.xz") { };
  names = import ./packages/posix.nix;
in
pkgs.buildEnv {
  name = "posix-tools";
  paths = map (name: pkgs.${name}) names;
  pathsToLink = [ "/bin" ];
}
