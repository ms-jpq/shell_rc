{ stable, ... }:
{
  paths = with stable; [
    clj-kondo
    cljfmt
    clojure
    clojure-lsp
  ];
}
