{ stable, ... }:
{
  paths = with stable; [
    tectonic
    texlab
    (linkFarm "latexindent" {
      "bin/latexindent" = lib.getExe' (texlive.withPackages (ps: [ ps.latexindent ])) "latexindent";
    })
  ];
}
