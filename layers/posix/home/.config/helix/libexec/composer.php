#!/usr/bin/env -S -- php -d zend.assertions=1
<?php

declare(strict_types=1);

[,$pkg] = $argv;

$userHome = getenv("HOME");
assert($userHome);

$json = json_encode([
    "require" => array_fill_keys([$pkg, ...array_slice($argv, offset: 2)], value: "*")
], flags: JSON_THROW_ON_ERROR);

$home = join(DIRECTORY_SEPARATOR, array: [$userHome, ".cache", "helix-rt", "php", str_replace(DIRECTORY_SEPARATOR, replace: "-", subject: $pkg)]);

if (!is_dir($home)) {
    assert(mkdir($home, recursive: true));
}
assert(file_put_contents(join(DIRECTORY_SEPARATOR, array: [$home, "composer.json"]), data: $json));

$phar = dirname(PHP_BINARY) . DIRECTORY_SEPARATOR . "composer.phar";
$composer = [
    ...(PHP_OS_FAMILY === "Windows" && is_file($phar) ? [PHP_BINARY, $phar] : ["composer"]),
    "--no-scripts",
    "--no-plugins",
    "--no-interaction",
    "--working-dir",
    $home,
    "install",
];


$tmp = join(DIRECTORY_SEPARATOR, array: [sys_get_temp_dir(), "composer"]);
assert(putenv("COMPOSER_CACHE_DIR=$tmp"));

$output = [];
$code = -1;
exec(
    join(" ", array_map("escapeshellarg", $composer)),
    $output,
    $code
);
assert($code === 0, join(PHP_EOL, $output));
