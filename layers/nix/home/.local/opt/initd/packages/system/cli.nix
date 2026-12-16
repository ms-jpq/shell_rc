{ stable, ... }:
{
  paths = with stable; [
    autossh
    bandwhich
    datamash
    dialog
    exiftool
    gnuplot
    graphviz
    iftop
    iperf3
    less
    lsof
    mosh
    mtr
    nmap
    openssh
    openvpn
    poppler-utils
    pv
    rclone
    recutils
    rs
    sequoia-sq
    socat
    tmux
    tree
    unison
    watch
    wireguard-tools
  ];
  pathsToLink = [ "/bin" ];
}
