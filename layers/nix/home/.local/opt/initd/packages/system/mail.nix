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
}
