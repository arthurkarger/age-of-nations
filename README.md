# Age of Nations · 0.2.1 | Bosques do Vale

RTS multiplayer para Roblox. O Vale dos Três Vaus é um mapa fictício fixo de 2.048 × 2.048 studs com seis locais de fundação sorteados por servidor. A partida começa em 1800. O relógio avança um ano a cada 90 segundos, sem desbloqueios tecnológicos nesta versão.

## Primeiros minutos

1. Escolha um nome, uma bandeira e um estilo cultural. A capital na tela de fundação mostra o estilo russo, europeu ocidental, egípcio ou sul-americano. As quatro culturas têm os mesmos custos e atributos. O servidor filtra nomes personalizados. Se a filtragem estiver indisponível, use **Gerar**.
2. Selecione um dos cinco trabalhadores e toque numa árvore ou rocha. Ele transporta a carga até a capital, posto avançado ou centro de coleta mais próximo. Madeira e pedra entram no mesmo estoque. Se o recurso acabar, ele procura outro do mesmo tipo a até 72 studs. Um sinal de exclamação identifica trabalhadores ociosos.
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

A nação começa com 1.000 moedas, 500 recursos, 300 alimentos, uma capital, cinco trabalhadores e um explorador. São 15 vagas, com teto de 45. Não há salvamento entre servidores. Ao sair da partida a nação é removida. Não há combate, partidos, diplomacia, comércio entre jogadores ou pesquisa nesta versão.

## Expansão e economia

Toque nos recursos do topo para abrir o orçamento, consultar a renda, os gastos e o número de trabalhadores ociosos. A barra usa o espaço superior livre do Roblox. Quando os dois painéis não cabem, a interface acomoda cada um no primeiro espaço seguro.

- Impostos baixos, médios e altos rendem 12, 18 e 30 moedas por habitante por minuto. A coleta corresponde a 120%, 100% ou 80% da produção normal. A arrecadação é proporcional ao tempo em cada alíquota. O pagamento e o desconto da manutenção ocorrem a cada 10 segundos.
- A cada 10 segundos, cada grupo de até três habitantes consome um alimento. Sem alimento, a produção cai 35%. A fazenda continua funcionando para permitir a recuperação.
- Selecione a unidade e ative **Fila** para acumular até oito ordens pendentes. Com uma ordem aguardando, o trabalhador termina a entrega atual e passa para a seguinte. **Parar** interrompe a tarefa e limpa a fila. Obras confirmadas já consomem o custo e continuam no terreno para retomada.

| Aba de construção | Edifícios e efeito |
|---|---|
| Vila | Casa, fazenda e centro de coleta. |
| Produção | Serraria, mina e moinho aumentam em 50% a carga de madeira, pedra e alimento coletada até 80 studs do respectivo edifício. O mesmo bônus não se acumula. |
| Expansão | Posto avançado, mercado e estrada. O mercado vende 50 recursos por 75 moedas. Cada trecho de estrada aumenta a velocidade de passagem em 40%. |

O posto deve ficar nos últimos 40 studs do lado interno da fronteira. Ao ser concluído, incorpora um círculo de 96 studs de raio, revela terreno e recebe cargas. Cada nação aceita até oito postos. O servidor protege as regiões das outras capitais, inclusive os pontos de início ainda livres. As três pontes sobre o rio são passagens descobertas durante a exploração.

## Estrutura

- `src/server` mantém o mapa, rotas, economia, limites, visibilidade e contatos. A simulação usa passos de 100 ms. O servidor envia atualizações individuais a cada 200 ms e, entre elas, posições intermediárias das unidades próprias em movimento. Setores de relevo são enviados uma vez por descoberta.
- `src/shared` reúne câmera, dimensões, custos e validação geométrica. A interface também usa as regras para prever erros de posicionamento.
- `src/client` ajusta a câmera estratégica da 0.0.2, recebe ordens de toque ou mouse, monta o terreno local e desenha personagens R6, ferramentas, construções e HUD. As roupas e os edifícios usam materiais nativos, acessórios e geometria procedural. Os efeitos de trabalho e a interpolação rodam no cliente.

## Modelos de vegetação

O [conjunto do vale](assets/NaturePreview.png) tem quatro árvores, dois afloramentos e cinco plantas. As 11 malhas usam a mesma textura de 1024 × 1024. A [prévia aérea](assets/GrovePreview.png) foi renderizada no Blender com o ângulo da câmera inicial e o espaçamento do mapa. A luz e o terreno no Roblox podem diferir.

O servidor carrega o modelo aprovado `126343816324244` em `WoodlandLoader`. O cliente escolhe a espécie pela posição e pelo identificador do recurso. Apenas madeira e pedra recebem toques. Se a importação atrasar, marcadores temporários permitem coletar e são trocados pelas malhas quando chegam.

Para recriar os arquivos no Blender 4.3, execute os comandos a seguir.

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/nature_mesh.py
blender -b --factory-startup --python-exit-code 1 -P tools/preview_nature.py
```

O primeiro comando gera `assets/AON_Nature.glb` e as medidas em `src/shared/Woodland.luau`. O segundo reabre o GLB e verifica as malhas e o mapa de textura. Na main, envie primeiro o GLB e as prévias. Após a aprovação pelo fluxo Nature model, atualize o ID no carregador e envie as medidas junto com o código da place.

## Validação

Da raiz do repositório, execute os comandos abaixo com Python 3.10+, Luau CLI e Rojo disponíveis.

```sh
python3 tests/woodland.py
luau tests/check.luau
luau tests/controls.luau
luau tests/crossings.luau
luau tests/expansion.luau
luau tests/insets.luau
luau-compile --null src/client/*.luau src/server/*.luau src/shared/*.luau
rojo build default.project.json -o AgeOfNations.rbxlx
```

Para testar no Studio, abra a place e use **Play**. A montagem do terreno começa após a fundação. Para verificar descoberta, use **Server & Clients** com dois clientes. Confirme que o visitante conserva o contato sem acompanhar unidades fora de visão, que o outro jogador precisa fazer a própria visita e que uma ordem de movimento não é disparada após pinça ou arraste. No emulador de dispositivos, valide a rotação da tela e o espaço para selecionar trabalhadores em zoom distante. Toque em solo livre nas quatro extremidades da tela, com zoom próximo e afastado. O marcador deve surgir no ponto tocado. Uma unidade deve parar ali e grupos se distribuir ao redor. Água, encostas e objetos bloqueados exigem uma aproximação por terra. Com nenhum objeto selecionado, o painel inferior deve sumir.

## Destino

O fluxo de publicação da main usa o segredo existente `ROBLOX_API_KEY` e valida o UniverseId 3974205397 e a [Place 11105591399](https://www.roblox.com/games/11105591399). O limite de seis nações é aplicado pelo jogo. A capacidade de jogadores do servidor é uma configuração independente no Creator Hub.
