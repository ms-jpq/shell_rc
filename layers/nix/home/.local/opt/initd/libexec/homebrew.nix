{ stable, ... }:
let
  inherit (stable) lib stdenv;
  inherit (stdenv) hostPlatform;

  sequoia =
    let
      dependencies = [
        (if hostPlatform.isDarwin then stable.openssl_4_1 else stable.openssl)
      ]
      ++ lib.optionals hostPlatform.isLinux [
        stable.sqlite
        stdenv.cc.cc.lib
      ];
      package = name: util.homebrew { inherit name dependencies; };
    in
    map package [
      "sequoia-sq"
      "sequoia-chameleon-gnupg"
    ];

  util.homebrew =
    { name, dependencies }:
    let
      tags = {
        aarch64-darwin = "arm64_sequoia";
        aarch64-linux = "arm64_linux";
        x86_64-linux = "x86_64_linux";
      };
      tag = tags.${hostPlatform.system};
      libs = stable.buildEnv {
        name = "homebrew-libs";
        paths = map lib.getLib dependencies;
        pathsToLink = [ "/lib" ];
      };
      metadata = builtins.fetchurl "https://formulae.brew.sh/api/formula/${name}.json";
      formula = lib.importJSON metadata;
    in
    stdenv.mkDerivation {
      pname = name;
      version = formula.versions.stable;
      src = stable.fetchurl {
        name = "${name}-${tag}.tar.gz";
        inherit (formula.bottle.stable.files.${tag}) url sha256;
        curlOptsList = [
          "-H"
          "Authorization: Bearer QQ=="
        ];
      };
      nativeBuildInputs = lib.optionals hostPlatform.isLinux [ stable.autoPatchelfHook ];
      buildInputs = dependencies;
      dontBuild = true;
      dontConfigure = true;
      installPhase = ''
        install -D -m 755 -t "$out/bin" -- */bin/*
        COMPLETIONS=(*/share/zsh/site-functions/*)
        if [[ -f ''${COMPLETIONS[0]:-} ]]; then
          install -D -m 644 -t "$out/share/zsh/site-functions" -- "''${COMPLETIONS[@]}"
        fi
      '';
      postFixup = lib.optionalString hostPlatform.isDarwin ''
        set -Eeuo pipefail
        shopt -s inherit_errexit dotglob nullglob extglob failglob globstar

        read -r -d ''' -- AWK <<- 'AWK' || true
        sub(/:$/, "", $0) {
          BIN = $0
        }

        /@@HOMEBREW_PREFIX@@/ {
          print BIN, $1
        }
        AWK

        otool -L "$out"/bin/* | awk "$AWK" | while read -r BIN OLD; do
          NEW="$(realpath -e "${libs}/lib/''${OLD##*/}")"
          install_name_tool -change "$OLD" "$NEW" "$BIN"
        done
      '';
    };
in
{
  inherit util sequoia;
}
