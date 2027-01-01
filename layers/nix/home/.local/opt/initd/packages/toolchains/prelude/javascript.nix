{ stable, ... }:
{
  paths = with stable; [
    eslint
    nodejs
    prettier
    typescript
    typescript-language-server
  ];
}
