{ stable, ... }:
{
  paths =
    with stable;
    lib.optionals stdenv.hostPlatform.isDarwin [
      freerdp
      mpv
      pinentry_mac
      pstree
      qemu
      rsync
    ];
}
