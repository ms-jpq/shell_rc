{ }:
let
  initd = ./layers/nix/home/.local/opt/initd;
  channels = import (initd + "/libexec/channels.nix") { };
  inherit (channels.stable) lib;
  inherit (import (initd + "/libexec/homebrew.nix") channels) util sequoia;

  toolchains =
    let
      dir = initd + "/packages/toolchains";
      files = lib.fileset.toList (lib.fileset.fileFilter (f: f.hasExt "nix") dir);
      toolchain = file: {
        name = lib.removeSuffix ".nix" (baseNameOf file);
        value = (import file channels).paths;
      };
    in
    builtins.listToAttrs (map toolchain files) // { inherit sequoia; };
in
{
  inherit channels toolchains util;
}
