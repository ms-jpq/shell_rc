{ stable, ... }:
{
  paths = with stable; [
    docker-compose-language-service
    dockerfile-language-server
    hadolint
    (linkFarm "dockerfile-utils" {
      "bin/dockerfile-utils" =
        "${dockerfile-language-server}/lib/node_modules/dockerfile-language-server-nodejs/node_modules/.bin/dockerfile-utils";
    })
  ];
}
