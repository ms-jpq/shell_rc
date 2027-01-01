{
  outputs =
    _:
    let
      channels = import ./libexec/channels.nix { };
      inherit (channels.stable) lib stdenv;
      inherit (lib) fileset;
      dirs = [
        ./packages/os
        ./packages/system
        ./packages/toolchains/prelude
      ]
      ++ lib.optional (!stdenv.hostPlatform.isDarwin) ./packages/toolchains/addendum;
      files = builtins.concatMap (dir: fileset.toList (fileset.fileFilter (f: f.hasExt "nix") dir)) dirs;
      modules = map (file: import file channels) files;
    in
    {
      packages.${builtins.currentSystem}.default = channels.stable.buildEnv {
        name = "posix-tools";
        paths = builtins.concatMap (m: m.paths) modules;
      };
    };
}
