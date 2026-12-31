{
  outputs =
    _:
    let
      inherit (import ./. { }) channels toolchains;
      inherit (channels) stable unstable;

      nix = stable.buildEnv {
        name = "repo-tools";
        paths =
          (
            with toolchains;
            conv
            ++ crypto
            ++ docker
            ++ javascript
            ++ lua
            ++ toolchains.nix
            ++ python
            ++ s3
            ++ sh
            ++ toml
            ++ unix
          )
          ++ [
            stable.bitwarden-cli
            (stable.linkFarm "gpg25" {
              "bin/gpg25" = "${unstable.gnupg_25_experimental}/bin/gpg";
            })
            unstable.neovim-unwrapped
          ];
      };
    in
    {
      packages.${builtins.currentSystem}.default = nix;
      devShells.${builtins.currentSystem}.default = stable.mkShellNoCC {
        packages = [ nix ];
      };
    };
}
