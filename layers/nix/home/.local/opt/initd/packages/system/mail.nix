{ stable, ... }:
{
  paths = with stable; [
    aerc
    cyrus-sasl-xoauth2
    cyrus_sasl.out
    isync
    mblaze
    neomutt
    pandoc
    universal-ctags
    w3m
  ];
  pathsToLink = [
    "/lib/sasl2"
    "/libexec/aerc/filters"
    "/share/aerc"
    "/share/neomutt/oauth2"
  ];
}
