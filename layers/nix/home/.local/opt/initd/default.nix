let
  channels = import ./libexec/channels.nix { };
  platform = if channels.stable.stdenv.hostPlatform.isDarwin then "darwin" else "linux";
  posix = import ./packages/posix.nix channels;
  system = import (./packages + "/${platform}.nix") channels;
in
channels.stable.buildEnv {
  name = "posix-tools";
  paths = posix.paths ++ system.paths;
  pathsToLink = posix.pathsToLink ++ (system.pathsToLink or [ ]);
}
