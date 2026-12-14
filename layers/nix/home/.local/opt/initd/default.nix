let
  channels = import ./libexec/channels.nix { };
  platform = if channels.stable.stdenv.hostPlatform.isDarwin then "darwin" else "linux";
  modules = [
    (import (./packages + "/${platform}.nix") channels)
    (import ./packages/dev.nix channels)
    (import ./packages/sys.nix channels)
  ];
in
channels.stable.buildEnv {
  name = "posix-tools";
  paths = builtins.concatMap (m: m.paths) modules;
  pathsToLink = builtins.concatMap (m: m.pathsToLink or [ ]) modules;
}
