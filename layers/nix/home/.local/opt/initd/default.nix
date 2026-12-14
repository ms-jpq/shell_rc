let
  inherit (import ./libexec/channels.nix { }) channel stable unstable;
  sources = { inherit stable unstable; };
  platform = if stable.stdenv.hostPlatform.isDarwin then "darwin" else "linux";
  names = import ./packages/posix.nix ++ import (./packages + "/${platform}.nix");

  package =
    spec:
    let
      parts = stable.lib.splitString "@" spec;
      name = builtins.head parts;
      source = if builtins.length parts == 1 then "stable" else builtins.elemAt parts 1;
      pkgs = sources.${source} or (channel source);
    in
    pkgs.${name};
in
stable.buildEnv {
  name = "posix-tools";
  paths = map package names;
  pathsToLink = [ "/bin" ];
}
