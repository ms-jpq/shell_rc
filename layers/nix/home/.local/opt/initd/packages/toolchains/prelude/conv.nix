{ stable, ... }:
{
  paths = with stable; [
    aha
    gojq
    libxml2
    recode
    xmlstarlet
    yq-go
  ];
}
