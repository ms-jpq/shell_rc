{ }:
let
  channels = import ./layers/nix/home/.local/opt/initd/libexec/channels.nix { };
  dir = ./layers/nix/home/.local/opt/initd/packages/toolchains;
  inherit (channels.stable) lib;
  files = builtins.filter (lib.hasSuffix ".nix") (builtins.attrNames (builtins.readDir dir));
  toolchain = file: {
    name = lib.removeSuffix ".nix" file;
    value = (import (dir + "/${file}") channels).paths;
  };
in
{
  inherit channels;
  toolchains = builtins.listToAttrs (map toolchain files);
}
