{ stable, ... }:
{
  paths = with stable; [
    google-java-format
    gradle
    jdk25
    jdt-language-server
  ];
}
