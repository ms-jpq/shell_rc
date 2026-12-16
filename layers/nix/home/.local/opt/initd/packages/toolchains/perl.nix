{ stable, ... }:
{
  paths = with stable; [
    perl
    perlPackages.PerlCritic
    perlPackages.PerlTidy
    perlnavigator
  ];
}
