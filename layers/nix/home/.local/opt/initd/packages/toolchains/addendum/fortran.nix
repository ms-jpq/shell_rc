{ stable, ... }:
{
  paths = with stable; [
    fortls
    fprettify
  ];
}
