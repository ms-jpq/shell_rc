let
  initd = ./layers/nix/home/.local/opt/initd;
  channels = import (initd + "/libexec/channels.nix") { };
  inherit (channels) stable unstable;
  basic = import (initd + "/packages/system/basic.nix") channels;
  inherit (import ./. { }) toolchains;
in
stable.buildEnv {
  name = "repo-tools";
  pathsToLink = [ "/bin" ];
  paths =
    basic.paths
    ++ (with toolchains; docker ++ javascript ++ lua ++ python ++ s3 ++ sh ++ toml)
    ++ [
      stable.bitwarden-cli
      unstable.neovim
      (stable.lib.hiPrio (
        stable.python3.withPackages (
          ps: with ps; [
            pyyaml
            tomli
            tomli-w
            types-pyyaml
          ]
        )
      ))
    ];
}
