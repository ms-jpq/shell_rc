{ stable, unstable, ... }:
let
  repoTools = with stable; [
    bitwarden-cli
    black
    hadolint
    isort
    lua-language-server
    mypy
    prettier
    python3Packages.ssort
    s3cmd
    shellcheck
    shfmt
    stylua
    taplo
    typescript
  ];
in
{
  inherit repoTools;
  paths =
    repoTools
    ++ (with stable; [
      awscli2
      bun
      cargo
      clippy
      clojure
      dotnet-sdk
      ghc
      gnum4
      go
      gradle
      jdk25
      julia-bin
      kotlin
      lua
      nixd
      nixfmt
      nodejs
      opentofu
      perl
      php
      phpPackages.composer
      powershell
      python3Packages.pip
      R
      ruby
      rustc
      rustfmt
      swi-prolog
      unstable.codex
    ]);
}
