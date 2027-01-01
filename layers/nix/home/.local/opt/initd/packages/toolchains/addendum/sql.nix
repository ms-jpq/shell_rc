{ stable, ... }:
{
  paths = with stable; [
    prisma-language-server
    sql-formatter
  ];
}
