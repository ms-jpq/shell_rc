{ stable, ... }:
let
  withOpenSSL =
    package: features:
    package.overrideAttrs (old: {
      cargoBuildNoDefaultFeatures = true;
      cargoCheckNoDefaultFeatures = true;
      cargoBuildFeatures = [ "crypto-openssl" ] ++ features;
      cargoCheckFeatures = [ "crypto-openssl" ] ++ features;
      buildInputs = stable.lib.unique (old.buildInputs ++ [ stable.openssl ]);
    });
in
{
  paths =
    with stable;
    lib.optionals stdenv.hostPlatform.isLinux [
      bubblewrap
      gcc
      iotop-c
      ndisc6
      psmisc
      s6
      (withOpenSSL sequoia-chameleon-gnupg [ "dane" ])
      (withOpenSSL sequoia-sq [ ])
      sysstat
    ];
}
