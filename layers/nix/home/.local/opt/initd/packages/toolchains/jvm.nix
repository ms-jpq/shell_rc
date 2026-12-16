{ stable, ... }:
{
  paths = with stable; [
    clj-kondo
    cljfmt
    clojure
    clojure-lsp
    google-java-format
    gradle
    jdk25
    jdt-language-server
    kotlin
    ktfmt
  ];
}
