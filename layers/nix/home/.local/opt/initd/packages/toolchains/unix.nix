{ stable, ... }:
{
  paths = with stable; [
    b3sum
    bash
    coreutils
    curl
    dash
    diffutils
    findutils
    flock
    gawk
    getopt
    gettext
    git
    gnugrep
    gnumake
    gnused
    gnutar
    jq
    moreutils
    parallel
    wget
    which
  ];
}
