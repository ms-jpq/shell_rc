{ stable, ... }:
{
  paths = with stable; [
    cargo
    clippy
    rust-analyzer
    rustc
    rustfmt
  ];
}
