# Age of Nations

Projeto RTS medieval para Roblox. Repositório separado de STANDS e DON'T SINK!.

## Roblox
- UniverseId: 3974205397
- PlaceId: 11105591399
- [Creator Hub](https://create.roblox.com/dashboard/creations/experiences/3974205397/places/11105591399/configure)

## Desenvolvimento
Instale Rojo 7.6.1. Use `rojo serve default.project.json` para desenvolvimento local ou `rojo build default.project.json -o AgeOfNations.rbxlx` para gerar o place.

A estrutura inicial possui Shared, Server e Client. O protótipo 0.1.0 ainda será implementado.

## Publicação
GitHub Actions compila e valida a Place em cada alteração da main. O segredo de repositório `ROBLOX_API_KEY` deve ter acesso somente a este universo, com permissão de escrita em Places.

A publicação está desativada em `release.json` até o primeiro protótipo jogável. Após validação, altere `publishEnabled` para true para publicar automaticamente. O workflow verifica o universo e a Place antes de enviar a versão.
