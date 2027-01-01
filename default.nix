{ }:
let
  initd = ./layers/nix/home/.local/opt/initd;
  channels = import (initd + "/libexec/channels.nix") { };
  inherit (channels.stable) lib;
  inherit (import (initd + "/libexec/homebrew.nix") channels) util sequoia;

  toolchains =
    let
      dir = initd + "/packages/toolchains";
      files = builtins.filter (lib.hasSuffix ".nix") (builtins.attrNames (builtins.readDir dir));
      toolchain = file: {
        name = lib.removeSuffix ".nix" file;
        value = (import (dir + "/${file}") channels).paths;
      };
    in
    builtins.listToAttrs (map toolchain files) // { inherit sequoia; };
in
{
  inherit channels toolchains util;
}
