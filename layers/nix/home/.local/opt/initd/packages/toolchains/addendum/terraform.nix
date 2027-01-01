{ stable, ... }:
{
  paths = with stable; [
    opentofu
    tflint
    tofu-ls
  ];
}
