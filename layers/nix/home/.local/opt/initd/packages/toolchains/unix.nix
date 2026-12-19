{ stable, ... }:
{
  paths = with stable; [
    # (curl.override { openssl = openssl_oqs; })
    curl
    b3sum
    bash
    coreutils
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
    libossp_uuid
    moreutils
    parallel
    wget
    which
  ];
}
