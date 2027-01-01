{ stable, ... }:
{
  paths = with stable; [
    php
    phpactor
    phpPackages.composer
    phpPackages.phan
    phpPackages.php-cs-fixer
    phpPackages.psalm
    phpstan
  ];
}
