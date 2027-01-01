# Age of Nations · 0.1.1 | Controles e ambientação

RTS multiplayer para Roblox. O Vale dos Três Vaus é um mapa fictício fixo de 2.048 × 2.048 studs com seis locais de fundação sorteados por servidor. A partida começa em 1800. O relógio avança um ano a cada 90 segundos, sem desbloqueios tecnológicos nesta versão.

## Primeiros minutos

1. Escolha um nome, uma bandeira e um estilo cultural. A capital na tela de fundação mostra o estilo russo ou europeu ocidental. Ambos têm os mesmos custos. O servidor filtra nomes personalizados. Se a filtragem estiver indisponível, use **Gerar**.
2. Selecione um dos cinco trabalhadores e toque numa árvore ou rocha. Ele transporta a carga até a capital ou o centro de coleta mais próximo. Madeira e pedra entram no mesmo estoque. A renda é de 20 moedas a cada 10 segundos.
3. Com um trabalhador selecionado, escolha **Construir**, selecione uma obra, toque no terreno dentro da fronteira e use **Girar** ou **Confirmar**. Uma obra interrompida aceita novos trabalhadores. Trabalhadores designados a uma fazenda levam alimentos aos depósitos.
4. Toque no nome da nação para voltar à capital e recrutar. Uma casa acrescenta cinco vagas. A fila aceita cinco unidades e reserva a população.
5. Selecione o explorador pelo chapéu com pluma e toque no terreno ou no minimapa. A parte escura é desconhecida. Áreas visitadas ficam esmaecidas ao sair da visão. Cruze uma fronteira para registrar bandeira, nome, cultura e governante em **Nações**. Os saldos e as ordens de outros jogadores permanecem privados.

| Ação | PC | Celular |
|---|---|---|
| Deslocar câmera | WASD, setas ou arraste direito/central | Deslizar |
| Zoom | Roda do mouse | Pinça |
| Selecionar uma unidade | Clique esquerdo | Toque na unidade |
| Selecionar todas as suas unidades iguais, inclusive fora da tela | Clique duplo na mesma unidade | Toque duplo na mesma unidade |
| Personalizar grupo | Shift + clique ou arraste esquerdo | Toque duplo para o grupo inteiro |
| Dar uma ordem | Clique no destino ou clique direito curto | Toque no destino |
| Centralizar câmera na capital | Espaço ou nome da nação | Nome da nação |
| Usar minimapa | Com unidades selecionadas, enviar grupo. Sem seleção, mover câmera. | Mesmo comportamento por toque |
| Girar prévia | R ou Girar | Girar |
| Cancelar ou limpar seleção | Tecla X ou × no painel | × no painel |

A nação começa com 1.000 moedas, 500 recursos, 300 alimentos, uma capital, cinco trabalhadores e um explorador. São 15 vagas, com teto de 45. Não há salvamento entre servidores. Ao sair da partida a nação é removida. Não há combate, política, diplomacia, comércio ou pesquisa nesta versão.

## Estrutura

- `src/server` mantém o mapa, rotas, economia, limites, visibilidade e contatos. A simulação usa passos de 100 ms. O servidor envia atualizações individuais a cada 200 ms e, entre elas, posições intermediárias das unidades próprias em movimento. Setores de relevo são enviados uma vez por descoberta.
- `src/shared` reúne câmera, dimensões, custos e validação geométrica. A interface também usa as regras para prever erros de posicionamento.
- `src/client` ajusta a câmera estratégica da 0.0.2, recebe ordens de toque ou mouse, monta o terreno local e desenha personagens R6, ferramentas, construções e HUD. As roupas e os edifícios usam materiais nativos, acessórios e geometria procedural. Os efeitos de trabalho e a interpolação rodam no cliente.

## Validação

Da raiz do repositório, execute os comandos abaixo com Luau CLI e Rojo disponíveis.

```sh
luau tests/check.luau
luau tests/controls.luau
luau tests/crossings.luau
luau-compile --null src/client/*.luau src/server/*.luau src/shared/*.luau
rojo build default.project.json -o AgeOfNations.rbxlx
```

Para testar no Studio, abra a place e use **Play**. A montagem do terreno começa após a fundação. Para verificar descoberta, use **Server & Clients** com dois clientes. Confirme que o visitante conserva o contato sem acompanhar unidades fora de visão, que o outro jogador precisa fazer a própria visita e que uma ordem de movimento não é disparada após pinça ou arraste. No emulador de dispositivos, valide a rotação da tela e o espaço para selecionar trabalhadores em zoom distante. Toque em solo livre nas quatro extremidades da tela, com zoom próximo e afastado. O marcador deve surgir no ponto tocado. Uma unidade deve parar ali e grupos se distribuir ao redor. Água, encostas e objetos bloqueados exigem uma aproximação por terra. Com nenhum objeto selecionado, o painel inferior deve sumir.

## Destino

O fluxo de publicação da main usa o segredo existente `ROBLOX_API_KEY` e valida o UniverseId 3974205397 e a [Place 11105591399](https://www.roblox.com/games/11105591399). O limite de seis nações é aplicado pelo jogo. A capacidade de jogadores do servidor é uma configuração independente no Creator Hub.
