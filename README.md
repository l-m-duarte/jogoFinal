# Defenda os Biomas

**Engine-alvo:** Godot 4.7.x.

Projeto em GDScript, resolução lógica de referência **1152 × 648**, criado com base no planejamento original e no documento posterior de problemas e correções. O jogo não possui sistema de salvamento: o progresso existe somente enquanto a execução está aberta.

## Abrir o projeto

1. Extraia a pasta `Defenda_os_Biomas`.
2. No Gerenciador de Projetos do Godot 4.7.x, escolha **Importar**.
3. Selecione o arquivo `project.godot` desta pasta.
4. Abra o projeto e execute com **F6/F5**.

A janela é redimensionável. O projeto usa `canvas_items` e mantém a proporção 16:9, escalando a interface e o tabuleiro junto com a janela. Para evitar interferência de uma cópia antiga, extraia esta versão em uma pasta nova. Se reutilizar a pasta anterior, feche o Godot e remova somente a pasta `.godot` antes de reimportar.

## Fluxo de telas

- Ao iniciar, aparece somente a tela preta com o título sublinhado e os cinco nomes de regiões em texto branco.
- A seleção da região acontece uma única vez, no começo da execução. Não há botão no mapa para voltar a escolher região.
- O mapa mostra as regiões e os marcadores de fases disponíveis. Não há painel lateral de progresso.
- Ao clicar em um marcador, abre-se a janela de detalhes da fase. O contador `Pontos:` é somente texto, sem ícone.
- Ao perder uma fase, o jogo retorna ao mapa e mostra uma mensagem simples de derrota; não volta à seleção de região.

## Tabuleiro e HUD

- A geometria do tabuleiro usa as coordenadas fornecidas no documento mais recente, relativas à resolução lógica de referência `1152 × 648`. Os limites são: Cerrado `(222,181)`–`(930,517)`; Mata Atlântica `(220,181)`–`(939,518)`; Amazônia `(219,179)`–`(931,581)`; Pantanal `(222,181)`–`(930,518)`; Pampas `(222,181)`–`(930,518)`. A largura e a altura de cada célula são calculadas separadamente dividindo a área pelo número de colunas e linhas da fase.
- Fases comuns usam 5 × 9 células; fases da Amazônia usam 6 × 9, conforme o catálogo.
- O documento de correções não forneceu coordenadas específicas para a Caatinga. Enquanto elas não forem informadas, o jogo usa provisoriamente os mesmos limites do Cerrado para esse fundo; esse é o único bioma com geometria estimada.
- O HUD durante a partida contém somente o ícone circular de folhas com o número sobreposto e as cartas de plantas. Não há painel de instruções, título da fase ou painel extra de recursos.
- As cartas usam a textura da carta vazia como caixa de recorte, com o sprite da planta centralizado e reduzido dentro dela e o preço na parte inferior. A recarga aparece como uma cobertura cinza que diminui com o tempo.
- As células não desenham contorno, preenchimento colorido ou realce ao passar o mouse; os botões continuam ativos para receber cliques, mas são visualmente invisíveis. A textura de terreno seco continua aparecendo quando a regra da fase sorteia uma célula seca.
- O nevoeiro possui duas partes. Nas fases com `fog > 0`, uma extensão decorativa preenche a margem à direita do tabuleiro até o fim da janela, cobrindo visualmente os inimigos enquanto chegam de fora da tela. Essa extensão usa `z_index = 5`, não pertence às células e nunca é dissipada pela Brisinha. Dentro do tabuleiro, o `FogOverlay` usa `z_index = 10`, acima das plantas, projéteis e inimigos; suas texturas continuam vinculadas às células e podem ser dissipadas gradualmente pela Brisinha. HUD, seleção de cartas, contagem regressiva e janela de vitória usam `z_index = 30`, permanecendo à frente das duas camadas. Ambas ignoram eventos do mouse e não impedem o plantio.
- As plantas são mantidas dentro da área de cada célula. Os inimigos usam `Sprite2D` com origem central e escala calculada a partir das dimensões reais da textura. Nesta versão, o limite visual dos inimigos foi aumentado em **1,5×** em relação à versão anterior.
- Os projéteis são `Sprite2D` centralizados. Cada planta que dispara define `projectile_max_dimension` no próprio registro de `scripts/catalog.gd`; o valor limita em pixels o maior eixo do projétil na resolução de referência. Assim, cada textura futura pode ter um tamanho diferente sem alterar o código de batalha.

## Regras principais

- Clique em uma carta e depois em uma célula válida para plantar. Clique nas folhas que surgem no campo para coletar 25 unidades.
- O Coração da Natureza funciona como girassol e gera folhas periodicamente por conta própria. Folhas também podem aparecer espontaneamente no campo. Tronco Maluco funciona como Pedregoso: é invencível, rola para a direita na própria linha, elimina os inimigos que entram em sua hitbox e desaparece ao sair do tabuleiro.
- Depois que a contagem regressiva termina e a fase passa efetivamente ao estado jogável, aguardam-se **30 segundos** antes do primeiro grupo de inimigos. Cada inimigo nasce completamente fora da borda direita da janela e caminha para a esquerda, atravessando a margem visível até alcançar o tabuleiro. Se já houver uma ameaça à direita na mesma linha, a próxima nasce atrás dela para evitar sobreposição. Cada grupo contém uma quantidade aleatória de **1 a 3** unidades; o tipo é sorteado individualmente para cada unidade, usando uma bolsa embaralhada para evitar grupos inteiros de uma única espécie quando outras ainda estão disponíveis. Os totais por espécie nunca ultrapassam o catálogo da fase. Quando qualquer inimigo morre, um novo grupo é criado imediatamente, sem temporizador intermediário. Os integrantes do grupo usam linhas aleatórias elegíveis; primeiro se priorizam linhas ainda não usadas pelo mesmo tipo no grupo para evitar sobreposição.
- Lixo e Poluentes têm `aquatic=true`: podem aparecer em linhas terrestres ou aquáticas. Desmatamento é terrestre e, portanto, nunca é selecionado para uma linha aquática. Essa regra segue a descrição original de `criarInimigo()`: quando a linha é aquática, a propriedade do inimigo precisa permitir água. Todas as plantas que disparam (atiradores simples/duplos e Cactuaceiro) só identificam ameaças depois que a caixa visual do inimigo cruza a borda direita do tabuleiro; inimigos ainda fora da área jogável não iniciam a animação nem o preparo do ataque.
- Brisinha só dissipa nevoeiro quando encontra três células consecutivas enevoadas imediatamente à sua frente. A dissipação é gradual, dura 1,25 segundo e permanece ativa enquanto a planta viver. Quando a Brisinha é removida, o nevoeiro afetado retorna. Não existe outro uso de `dissiparNevoeiro`.
- Gota-d'água só pode ser plantada sobre uma célula seca. Ela permanece na animação `normal` por 2 segundos, muda para `ação` e, depois da duração placeholder de 1 segundo, desaparece e converte a célula seca em terreno normal.
- Células aquáticas só aceitam plantas aquáticas; células secas só aceitam Gota-d'água.
- Quando o conjunto de plantas disponíveis excede sete, antes da fase é necessário selecionar exatamente sete cartas. Com sete ou menos plantas, a fase começa diretamente.
- Ao vencer, os pontos e as recompensas são adicionados ao progresso da campanha em memória. Fases concluídas não podem ser repetidas na mesma sessão.

## Organização

- `scenes/`: seleção inicial, mapa e batalha.
- `scripts/catalog.gd`: catálogo de biomas, regiões, plantas, inimigos e fases.
- `scripts/game_state.gd`: estado da campanha em memória.
- `scripts/screen_base.gd`: funções gráficas comuns.
- `scripts/region_select.gd`: escolha da região somente na abertura.
- `scripts/world_map.gd`: mapa, marcadores, pontuação e diálogos.
- `scripts/battle.gd`: tabuleiro, HUD, plantio, inimigos, projéteis, folhas e condições de fim.
- `assets/`: fundos, regiões, biomas, plantas, inimigos, projéteis, interface e referências originais.

## Parâmetros provisórios

O planejamento não fixa todos os valores numéricos de vida, dano, velocidade, custo, recarga e tempos de atuação. Esses números ficam editáveis em `scripts/catalog.gd`. A duração de 1 segundo para a animação placeholder da Gota-d'água também é um valor provisório, pois o documento informa os 2 segundos da animação normal, mas não determina a duração numérica da ação.

A pontuação da fase Sul — Sul 1 (Pampas) aparece no documento original quebrada em `1` e `500`; foi interpretada como **1.500 pontos**.

## Validação

Os caminhos de recursos foram verificados estaticamente. O catálogo atualizado também referencia três imagens de projéteis que ainda não estão presentes no pacote: `assets/projectiles/coco.png`, `assets/projectiles/borracha.png` e `assets/projectiles/ovo.png`. Adicione os PNGs com esses nomes quando as novas texturas estiverem prontas. A implementação atual dos projéteis usa `Sprite2D` com escala calculada pelo tamanho nativo da imagem e pelo campo `projectile_max_dimension` da planta; a extensão decorativa do nevoeiro fica à direita do tabuleiro em `z_index = 5`, o nevoeiro das células fica em `z_index = 10` e ambos ficam abaixo dos elementos de interface; o primeiro grupo de inimigos surge 30 segundos após o início efetivo da partida, e cada morte dispara imediatamente um grupo de 1 a 3 unidades com tipo sorteado por unidade. Tronco Maluco e Pedregoso usam o mesmo comportamento `roller`. O ambiente em que o pacote foi preparado não possui o executável do Godot, portanto não foi possível fazer uma importação ou compilação real na engine; recomenda-se observar a saída de depuração na primeira abertura com Godot 4.7.x.

### Cartas de plantas e catálogo

As cartas compactas do HUD usam uma caixa de ilustração própria (`PlantIconBox`) na área superior. O sprite da planta é um `Sprite2D` centralizado e ajustado proporcionalmente ao tamanho dessa caixa; a faixa inferior permanece reservada ao custo. Os dados de plantas e as coordenadas `MAP_LAYOUT` seguem a versão mais recente do catálogo fornecida pelo usuário.


### Ajuste dos pontos do mapa
As coordenadas dos cinco marcadores foram deslocadas junto com cada imagem regional: Norte permanece igual; Nordeste `(+64, +17)`, Centro-Oeste `(+29, +29)`, Sudeste `(+29, +35)` e Sul `(+33, +69)`. Os pontos do catálogo indicam o centro visual do marcador. Tronco Maluco e Pedregoso mantêm `cooldown: 30.0`.
