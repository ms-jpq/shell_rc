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
    s3cmd
    shellcheck
    shfmt
    python3Packages.ssort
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
      gnum4
      go
      gradle
      jdk25
      kotlin
      lua
      nixd
      nixfmt
      opentofu
      perl
      php
      phpPackages.composer
      powershell
      python3Packages.pip
      ruby
      rustc
      rustfmt
      swi-prolog
      unstable.codex
    ]);
}
