{ stable, ... }:
{
  paths = with stable; [
    rubocop
    ruby
    ruby-lsp
    solargraph
  ];
}
