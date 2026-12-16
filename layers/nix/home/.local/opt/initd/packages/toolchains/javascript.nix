{ stable, ... }:
{
  paths = with stable; [
    nodejs
    prettier
    typescript
  ];
}
