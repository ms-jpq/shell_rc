{ stable, ... }:
{
  paths = with stable; [
    diagnostic-languageserver
    nodejs
    prettier
    typescript
    typespec
    vue-language-server
  ];
}
