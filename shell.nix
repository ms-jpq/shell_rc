let
  inherit (import ./. { }) channels toolchains;
  inherit (channels) stable unstable;

  nix = stable.buildEnv {
    name = "repo-tools";
    pathsToLink = [ "/bin" ];
    paths =
      (
        with toolchains;
        compress ++ conv ++ docker ++ javascript ++ lua ++ python ++ s3 ++ sh ++ toml ++ unix
      )
      ++ [
        stable.bitwarden-cli
        unstable.neovim-unwrapped
      ];
  };
in
stable.mkShellNoCC {
  packages = [ nix ];
  passthru = { inherit nix; };
}
