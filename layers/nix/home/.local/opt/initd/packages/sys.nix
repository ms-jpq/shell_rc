{ stable, ... }:
{
  paths = with stable; [
    _7zz
    b3sum
    dnsmasq
    exiftool
    freerdp
    graphviz
    iperf3
    kubectl
    libxml2
    mtr
    newsboat
    nmap
    openvpn
    poppler-utils
    qemu
    rclone
    recode
    recutils
    sequoia-sq
    socat
    unar
    unison
    wireguard-tools
    xdg-ninja
  ];
  pathsToLink = [
    "/bin"
  ];
}
