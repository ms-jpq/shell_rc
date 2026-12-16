{ stable, ... }:
{
  paths = with stable; [
    htmlhint
    superhtml
    tailwindcss-language-server
  ];
}
