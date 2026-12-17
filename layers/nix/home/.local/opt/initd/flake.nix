{
  outputs =
    _:
    let
      channels = import ./libexec/channels.nix { };
      inherit (channels.stable.lib) fileset;
      files = fileset.toList (fileset.fileFilter (f: f.hasExt "nix") ./packages);
      modules = map (file: import file channels) files;
    in
    {
      packages.${builtins.currentSystem}.default = channels.stable.buildEnv {
        name = "posix-tools";
        paths = builtins.concatMap (m: m.paths) modules;
      };
    };
}
