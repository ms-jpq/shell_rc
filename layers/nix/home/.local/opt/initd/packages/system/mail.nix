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
      shopt -s inherit_errexit dotglob nullglob extglob failglob globstar

      ENCRYPT='sq --quiet encrypt --for-self --signer-self'
      DECRYPT='sq --quiet decrypt'
      exec -- ${python3}/bin/python3 ${neomutt}/share/neomutt/oauth2/mutt_oauth2.py --encryption-pipe "$ENCRYPT" --decryption-pipe "$DECRYPT" "$@"
    '')
    (symlinkJoin {
      name = "isync";
      paths = [ isync ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        set -Eeuo pipefail
        shopt -s inherit_errexit dotglob nullglob extglob failglob globstar

        wrapProgram "$out/bin/mbsync" --set SASL_PATH "${cyrus-sasl-xoauth2}/lib/sasl2:${cyrus_sasl.out}/lib/sasl2"
      '';
    })
  ];
}
