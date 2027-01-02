# Age of Nations · 0.4.0 | Conquista do vale

RTS multiplayer para Roblox. Cada rodada gera uma versão do Vale dos Três Vaus, um mapa fictício de 2.048 × 2.048 studs com seis locais de fundação. A partida começa em 1800. O relógio avança um ano a cada 90 segundos, sem desbloqueios tecnológicos nesta versão.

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

A nação começa com 1.000 moedas, 500 recursos, 300 alimentos, uma capital, cinco trabalhadores e um explorador. São 15 vagas, com teto de 45. Não há salvamento entre servidores. Ao sair da partida a nação é removida. Esta versão permite alianças com a IA. Partidos, comércio entre jogadores e pesquisa ficam para versões futuras.

## Nações da IA

A primeira fundação da rodada cria dois países controlados pelo servidor. Eles começam com os mesmos recursos e unidades do jogador. As vagas dos seis territórios dão prioridade a jogadores. Quando não há vaga livre, um novo jogador pode substituir uma IA. Territórios já conquistados continuam reservados ao vencedor.

Cada país da IA manda seu explorador percorrer as margens do rio. Precisa cruzar a fronteira e avistar a capital para planejar uma invasão. Seus trabalhadores abastecem a cidade, erguem casas, postos e edifícios de produção. O governo ajusta impostos, treina um exército e mantém uma guarnição para defender a capital. O primeiro ataque espontâneo contra um jogador só pode ser declarado depois de três minutos de fundação desse jogador.

- Entre no território de um país para conhecê-lo. Em **Nações**, escolha **Aliança** ou **Guerra** para uma IA neutra. Confirme a decisão na segunda tela.
- Uma IA neutra aceita a aliança se ambos estiverem livres e ainda existir outro rival. A aliança vale até o fim da rodada ou a saída de um dos países. Aliados compartilham inimigos e podem vencer juntos. Cada um continua com a própria visão do mapa.
- Países de jogadores diferentes continuam rivais desde a fundação. As tropas não causam dano a aliados ou neutros, inclusive com disparos de canhão.

## Conquista

Selecione soldados e toque no posto ou na capital inimiga. Também é possível ocupar a área movendo soldados para perto do alvo. O círculo marca a área durante a disputa. As cores no minimapa e no terreno identificam quem controla as regiões visíveis.

| Objetivo | Tropas do mesmo país | Raio | Tempo sem oposição | Resultado |
|---|---|---|---|---|
| Posto | 1 ou mais | 28 studs | 12 s | Transfere a fronteira e o ponto de entrega. |
| Capital | 3 ou mais | 40 studs | 30 s | Elimina o país. A capital vira província e os postos concluídos passam ao vencedor. |

A presença de defensores ou de duas forças invasoras rivais pausa o progresso. Se os invasores recuarem abaixo do mínimo, a ocupação regride dois segundos por segundo. Toque no aviso de cerco para voltar à capital. Se duas regiões se sobrepõem, a maior distância até a borda interna de cada reivindicação decide a posse do terreno.

Use **Nações → Render-se** e confirme para sair da disputa. Se a capital estiver sob ocupação sem oposição, o invasor recebe a região. Quem ficar por último, sozinho ou com a IA aliada, vence. Após o fim da rodada, use **Nova partida** para voltar à fundação. Se outros jogadores ainda disputarem a partida, aguarde o resultado.

## Exércitos

Selecione um trabalhador e abra **Construir → Militar → Quartel**. A obra custa 150 moedas e 135 recursos, leva 16 segundos com um trabalhador e tem 540 pontos de vida quando concluída. Selecione o quartel pronto para recrutar.

| Unidade | Moedas | Alimentos | Tempo | Uso |
|---|---|---|---|---|
| Mosqueteiro | 55 | 40 | 8 s | Dispara em linha de visão, com bônus contra cavalaria. |
| Cavalaria | 90 | 65 | 12 s | Alcança inimigos rapidamente e causa dano extra a canhões. |
| Canhão | 140 | 55 | 17 s | Atinge vários soldados próximos e causa dano extra a construções. |

- Toque numa tropa e em **Todos** para reunir seu exército. Toque no nome da formação para alternar entre **Linha**, **Coluna** e **Dispersa**. As unidades assumem a formação no destino da próxima marcha.
- Toque em uma tropa inimiga visível ou em um edifício inimigo concluído para atacar. Casas, edifícios de produção, centros de coleta, mercados e quartéis podem ser destruídos. Postos e capitais são capturados. Estradas, obras, exploradores e trabalhadores ficam protegidos. Soldados ociosos defendem a área e perdem o alvo quando ele some de vista.
- Para testar sozinho, selecione soldados, ative **Treino** e toque em um ponto livre e visível do terreno. Cada tropa executa um ataque sem causar dano.

## Exploração

O curso do rio, os lagos, as montanhas, as matas e as posições iniciais variam por servidor. As três pontes preservam os pontos de travessia. As áreas iniciais têm reservas equivalentes de madeira e pedra. A vegetação muda entre pradaria, estepe e taiga. Cervos e lebres são decorativos e só aparecem em áreas visíveis. A névoa de guerra acompanha o contorno da área explorada.

## Expansão e economia

Toque nos recursos do topo para abrir o orçamento, consultar a renda, os gastos e o número de trabalhadores ociosos. A barra usa o espaço superior livre do Roblox. Quando os dois painéis não cabem, a interface acomoda cada um no primeiro espaço seguro.

- Impostos baixos, médios e altos rendem 12, 18 e 30 moedas por habitante por minuto. A coleta corresponde a 120%, 100% ou 80% da produção normal. A arrecadação é proporcional ao tempo em cada alíquota. O pagamento e o desconto da manutenção ocorrem a cada 10 segundos.
- A cada 10 segundos, cada grupo de até três habitantes consome um alimento. Sem alimento, a produção cai 35%. A fazenda continua funcionando para permitir a recuperação.
- Selecione a unidade e ative **Fila** para acumular até oito ordens pendentes. Com uma ordem aguardando, o trabalhador termina a entrega atual e passa para a seguinte. **Parar** interrompe a tarefa e limpa a fila. Obras confirmadas já consomem o custo e continuam no terreno para retomada.

| Aba de construção | Edifícios e efeito |
|---|---|
| Vila | Casa, fazenda e centro de coleta. |
| Produção | Serraria, mina e moinho aumentam em 50% a carga de madeira, pedra e alimento coletada até 80 studs do respectivo edifício. O mesmo bônus não se acumula. |
| Militar | Quartel para recrutar tropas. |
| Expansão | Posto avançado, mercado e estrada. O mercado vende 50 recursos por 75 moedas. Cada trecho de estrada aumenta a velocidade de passagem em 40%. |

O posto deve ficar nos últimos 40 studs do lado interno da fronteira. Ao ser concluído, incorpora um círculo de 96 studs de raio, revela terreno e recebe cargas. Cada nação aceita até oito postos. O servidor protege as regiões das outras capitais, inclusive os pontos de início ainda livres. As três pontes sobre o rio são passagens descobertas durante a exploração.

## Estrutura

- `src/server` mantém o mapa, rotas, economia, combate, limites, visibilidade e contatos. A simulação usa passos de 100 ms. O servidor envia atualizações individuais a cada 200 ms e, entre elas, posições intermediárias das unidades próprias em movimento. Setores de relevo são enviados uma vez por descoberta.
- `src/shared` reúne câmera, dimensões, custos e validação geométrica. A interface também usa as regras para prever erros de posicionamento.
- `src/client` ajusta a câmera estratégica da 0.0.2, recebe ordens de toque ou mouse, monta o terreno local e desenha personagens R6, ferramentas, construções e HUD. As roupas e os edifícios usam materiais nativos, acessórios e geometria procedural. Os efeitos de trabalho e a interpolação rodam no cliente.

## Modelos do vale e das tropas

O [conjunto do vale](assets/NaturePreview.png) tem quatro árvores, dois afloramentos e cinco plantas. O [conjunto de campo](assets/FieldPreview.png) acrescenta um cavalo, um cervo, uma lebre e um canhão com peças móveis. As 21 malhas usam a mesma textura de 1024 × 1024. A [prévia aérea](assets/GrovePreview.png) foi renderizada no Blender com o ângulo da câmera inicial e o espaçamento do mapa. A luz e o terreno no Roblox podem diferir.

O servidor carrega o modelo aprovado `103514898082480` em `WoodlandLoader`. O cliente escolhe a espécie pela posição e pelo identificador do recurso. Na vegetação e nos afloramentos, apenas madeira e pedra recebem toques. Se a importação atrasar, marcadores temporários permitem coletar e são trocados pelas malhas quando chegam.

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
luau tests/battle.luau
luau tests/conquest.luau
luau tests/skirmish.luau
luau tests/worlds.luau
luau tests/check.luau
luau tests/controls.luau
luau tests/crossings.luau
luau tests/expansion.luau
luau tests/insets.luau
luau-compile --null src/client/*.luau src/server/*.luau src/shared/*.luau
rojo build default.project.json -o AgeOfNations.rbxlx
```

Para testar no Studio, abra a place e use **Play**. A montagem do terreno começa após a fundação. Para verificar descoberta, use **Server & Clients** com dois clientes. Confirme que o visitante conserva o contato sem acompanhar unidades fora de visão, que o outro jogador precisa fazer a própria visita e que uma ordem de movimento não é disparada após pinça ou arraste. No emulador de dispositivos, valide a rotação da tela e o espaço para selecionar trabalhadores em zoom distante. Toque em solo livre nas quatro extremidades da tela, com zoom próximo e afastado. O marcador deve surgir no ponto tocado. Uma unidade deve parar ali e grupos se distribuir ao redor. Água, encostas e objetos bloqueados exigem uma aproximação por terra. Com nenhum objeto selecionado, o painel inferior deve sumir.

Em uma rodada de teste, deixe o inimigo chegar à capital, envie defensores ao círculo e confira se o avanço pausa. Capture um posto para verificar a bandeira, a mudança de fronteira e a disponibilidade de novas construções. Repita em tela pequena, teste a confirmação de rendição e depois confira se uma nova partida começa sem vestígios no minimapa.

## Destino

O fluxo de publicação da main usa o segredo existente `ROBLOX_API_KEY` e valida o UniverseId 3974205397 e a [Place 11105591399](https://www.roblox.com/games/11105591399). O limite de seis nações é aplicado pelo jogo. A capacidade de jogadores do servidor é uma configuração independente no Creator Hub.
