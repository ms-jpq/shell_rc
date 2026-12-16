{ stable, ... }:
{
  paths = with stable; [
    php
    phpPackages.composer
    phpPackages.phan
    phpPackages.php-cs-fixer
    phpPackages.psalm
    phpactor
    phpstan
  ];
}
