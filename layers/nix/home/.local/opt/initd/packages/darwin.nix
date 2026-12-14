{ stable, ... }:
{
  paths =
    with stable;
    lib.optionals stdenv.hostPlatform.isDarwin [
      pinentry_mac
      pstree
    ];
}
