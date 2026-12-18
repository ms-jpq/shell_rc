{ stable, ... }:
let
  withLocale = import ../../libexec/with-locale.nix stable "en_CA.UTF-8";
in
{
  paths = with stable; [
    (withLocale senpai)
    bat
    bottom
    duf
    eza
    fd
    gdu
    glow
    htop
    httm
    hyperfine
    jnv
    pspg
    ripgrep
    sad
    tidy-viewer
    tokei
    watchexec
    xdg-ninja
    yank
    yazi
    zellij
  ];
}
