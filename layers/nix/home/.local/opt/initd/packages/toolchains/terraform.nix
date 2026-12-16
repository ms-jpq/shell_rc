{ stable, ... }:
{
  paths = with stable; [
    terraform-ls
    tflint
  ];
}
