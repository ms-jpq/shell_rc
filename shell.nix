let
  channels = import ./layers/nix/home/.local/opt/initd/libexec/channels.nix { };
  inherit (channels) stable unstable;
  basic = import ./layers/nix/home/.local/opt/initd/packages/basic.nix channels;
  dev = import ./layers/nix/home/.local/opt/initd/packages/dev.nix channels;
in
stable.mkShellNoCC {
  packages =
    basic.paths
    ++ dev.repoTools
    ++ [ unstable.neovim ]
    ++ (with stable.python3Packages; [
      pyyaml
      tomli
      tomli-w
      types-pyyaml
    ]);
}
