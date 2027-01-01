{ stable, ... }:
{
  paths = with stable; [
    kotlin
    ktfmt
    # TODO: kotlin-lsp. https://github.com/NixOS/nixpkgs/pull/514623
  ];
}
