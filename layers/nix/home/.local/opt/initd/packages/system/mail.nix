{ stable, ... }:
let
  withLocale = import ../../libexec/with-locale.nix stable "en_CA.UTF-8";
in
{
  paths = with stable; [
    (withLocale aerc)
    mblaze
    neomutt
    pandoc
    universal-ctags
    w3m
    (writeShellScriptBin "mutt-oauth2" ''
      set -Eeuo pipefail
      exec -- ${python3}/bin/python3 ${neomutt}/share/neomutt/oauth2/mutt_oauth2.py "$@"
    '')
    (symlinkJoin {
      name = "isync";
      paths = [ isync ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        set -Eeuo pipefail
        wrapProgram "$out/bin/mbsync" --set SASL_PATH "${cyrus-sasl-xoauth2}/lib/sasl2:${cyrus_sasl.out}/lib/sasl2"
      '';
    })
  ];
}
