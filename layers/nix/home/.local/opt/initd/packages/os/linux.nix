{ stable, ... }:
{
  paths =
    with stable;
    lib.optionals stdenv.hostPlatform.isLinux [
      gcc
      iotop-c
      ndisc6
      psmisc
      s6
      sysstat
    ];
}
