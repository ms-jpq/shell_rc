{ stable, ... }:
{
  paths =
    with stable;
    lib.optionals stdenv.hostPlatform.isDarwin [
      bash
      coreutils
      pinentry_mac
      pstree
    ];
}
