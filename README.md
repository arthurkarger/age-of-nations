# Age of Nations — 0.1.0 | RTS Foundation

Primeiro protótipo de RTS histórico. Cenário inicial de 1800 com quatro países reais e bandeiras inspiradas nos seus estandartes de época. O mapa regional é ilustrativo, não uma reconstrução geográfica exata.

## Gameplay
- Escolha França, Grã-Bretanha, Dinamarca-Noruega ou Suécia.
- Controle 4 aldeões e 1 soldado. Clique/toque nas unidades, no chão ou em uma árvore/pedra.
- Recursos: dinheiro, comida, recursos (madeira e pedra na mesma categoria) e população.
- Aldeões coletam e levam recursos ao centro urbano. Fazendas geram comida. Casas aumentam o limite populacional. Quartéis permitem treinar soldados.
- O ano começa em 1800 e avança a cada 45 segundos no protótipo.
- Sem combate, política ou mudança tecnológica automática nesta versão. Sem salvamento entre servidores.
- PC: WASD/setas, mouse direito/meio para arrastar, scroll, clique/arrasto esquerdo para selecionar, Shift para acrescentar.
- Mobile: arrastar e pinça para câmera; toque para seleção e comandos; seleção coletiva pelos botões.

## Fontes históricas
- França: https://www.elysee.fr/la-presidence/le-drapeau-francais
- Grã-Bretanha (anterior a 1801): https://www.rmg.co.uk/collections/objects/rmgc-object-598
- Dinamarca-Noruega: https://www.stortinget.no/en/In-English/About-the-Storting/News-archive/Front-page-news/2020-2021/the-bicentenary-of-the-norwegian-flag/
- Suécia: cruz azul e amarela histórica, representação simplificada para interface.

## Arquitetura
- Shared/Config: dados dos países, regras e custos.
- Shared/Flags: bandeiras desenhadas por interface, sem dependências de ativos externos.
- Server/Bootstrap: geração do mapa, economia autoritativa, unidades e ações.
- Client/Bootstrap: câmera RTS; Client/Interface: seleção, comandos e HUD.

Rojo 7.6.1. Universe 3974205397 / Place 11105591399, publicação exclusivamente neste jogo.
