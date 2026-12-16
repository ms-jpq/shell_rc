{ stable, ... }:
{
  paths = with stable; [
    opentofu
    terraform-ls
    tflint
  ];
}
