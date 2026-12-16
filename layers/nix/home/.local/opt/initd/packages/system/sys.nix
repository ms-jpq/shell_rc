{ stable, ... }:
{
  paths = with stable; [
    _7zz
    aha
    autossh
    bandwhich
    datamash
    dialog
    dnsmasq
    exiftool
    fswatch
    gnuplot
    graphviz
    iftop
    iperf3
    libxml2
    miller
    mosh
    mtr
    nmap
    openvpn
    poppler-utils
    pv
    rclone
    recode
    recutils
    rs
    sequoia-sq
    unar
    unison
    wireguard-tools
  ];
  pathsToLink = [
    "/bin"
  ];
}
