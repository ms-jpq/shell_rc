{ stable, ... }:
{
  paths = with stable; [
    kotlin
    ktfmt
  ];
}
