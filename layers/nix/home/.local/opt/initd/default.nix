let
  channels = import ./libexec/channels.nix { };
  files = channels.stable.lib.fileset.toList (
    channels.stable.lib.fileset.fileFilter (f: f.hasExt "nix") ./packages
  );
  modules = map (file: import file channels) files;
in
channels.stable.buildEnv {
  name = "posix-tools";
  paths = builtins.concatMap (m: m.paths) modules;
  pathsToLink = builtins.concatMap (m: m.pathsToLink or [ ]) modules;
}
