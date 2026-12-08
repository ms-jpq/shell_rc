#!/usr/bin/env -S -- nix-shell
#! nix-shell -p nix -i 'nix-build --out-link "${BIN:?}"'

let
  pkgs = import <nixpkgs> { };
in
  pkgs.linkFarm "nix-editor-tools" {
    nixd = "${pkgs.nixd}/bin/nixd";
    nixfmt = "${pkgs.nixfmt}/bin/nixfmt";
  }
