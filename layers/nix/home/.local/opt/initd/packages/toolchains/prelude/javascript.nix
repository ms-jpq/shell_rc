{ stable, ... }:
{
  paths = with stable; [
    nodejs
    prettier
    typescript
    typescript-language-server
  ];
}
