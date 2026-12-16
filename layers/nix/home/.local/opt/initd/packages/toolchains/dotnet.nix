{ stable, unstable, ... }:
{
  paths = with stable; [
    dotnet-sdk
    unstable.fsautocomplete
    unstable.omnisharp-roslyn
    fantomas
  ];
}
