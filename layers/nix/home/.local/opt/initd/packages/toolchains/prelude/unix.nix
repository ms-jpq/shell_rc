{ stable, ... }:
{
  paths = with stable; [
    # (curl.override { openssl = openssl_oqs; })
    curl
    b3sum
    bash
    bash-completion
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
    gnum4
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
