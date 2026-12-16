{ stable, unstable, ... }:
{
  paths = with stable; [
    bitwarden-cli
    s3cmd
    unstable.codex
  ];
}
