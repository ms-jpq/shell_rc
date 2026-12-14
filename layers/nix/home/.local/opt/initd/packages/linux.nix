{ stable, ... }:
{
  paths = with stable; [
    gcc
    iotop-c
    ndisc6
    psmisc
    s6
    sysstat
  ];
}
