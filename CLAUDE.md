# Roadmancer

Roguelike de estrada para Steam: cartas que viram o caminho de uma caravana, uma Procissão que pontua
como caça-níquel (Brilho × Fervor = Luz) e aparo no tempo certo nos Covis. Godot 4.7, GDScript.

## Bíblia do jogo
- `docs/GDD.md`: o GDD da demo (cópia do Claude Doc https://claude.ai/artifact/1LxNyH8YekNurDvu5u5L8G,
  exportada em 14/12/2026; os diagramas viraram texto). Consulte antes de decidir design, regra ou arte.
- `docs/DECISOES.md`: o que foi decidido depois do GDD (e o que o GDD deixava em aberto). **Vale mais que o
  GDD.** Toda regra nova ou interpretação entra lá.
- `docs/referencias/`: as 4 imagens de referência do GDD (geradas com IA, só clima; não entram no jogo).

## Como a equipe trabalha (preferências)
- Conversa em português. Claude atua como desenvolvedor, diretor de arte e programador.
- Esforço: máximo (ou extra/alto) para a base do jogo, gráficos e código; baixo para tarefas simples de git.
- "Envia pro GitHub" (ou "sobe pro git"): `tools/enviar_github.sh "mensagem"` faz tudo num comando
  (commit, push na branch `base`, pull request para a `main` e merge). Ver o próprio script.
- Construção com intenção: fileiras, espaço igual, nada espalhado por sorteio nas peças e no cenário.
- Testar só o que foi mexido (os prints automáticos de cada cena); não rodar tudo de novo à toa.

## Projeto Godot
- Godot: `/Users/mac/Downloads/Godot_mono.app/Contents/MacOS/Godot` (4.7.2). Aseprite:
  `/Applications/Aseprite.app/Contents/MacOS/aseprite`.
- Cena inicial: `scenes/menu_principal.tscn` (a ilha girando, escolha do Guia). A partida:
  `scenes/partida.tscn` (`scripts/partida.gd`). Vitrine das peças: `scenes/vitrine.tscn` (Q/E giram, 1/2/3
  trocam a página, P testa o pop-up).
- Autoloads: `Entrada` (ações de teclado/controle; modo de teste), `Som` (escada sonora pentatônica e
  efeitos), `Jogo` (a run atual e o progresso salvo em `user://progresso.cfg`), `MCPRuntime` (plugin MCP).

### Regras (scripts/regras, sem tela)
- `Cartas` (`cartas.gd`): as 40 cartas, 12 amuletos, Constelações, edições e Guias, com os números do GDD.
- `Run` (`run.gd`): a jornada (Etapas, mão, baralho, Lanternas, Ouro, Feira, eventos). `Casa` (`casa.gd`):
  uma das 16 casas. `CartaMao`: uma carta do baralho.
- `Procissao` (`procissao.gd`): uma volta da caravana, casa a casa, devolvendo eventos para a tela animar
  (e pausando nos combates). O efeito de cada carta fica em `Procissao._efeito()` e `_vitoria()`.
- Carta nova: dados em `Cartas.CARTAS`, efeito em `Procissao`, diorama em `Pecas.construir()` e um caso no
  teste. Feitiço novo: dados + `Run.lancar()` + ícone `f_<id>` em `tools/gerar_icones.py`.

### Visual (o pipeline do Last Night Hotel, em diorama isométrico)
- O mundo 3D renderiza num SubViewport de 640x360 ampliado 3x (pixel art de verdade); a interface é
  desenhada para 1920x1080. Zoom = tamanho do SubViewport (`partida.SHRINKS`), nunca a escala.
- Escala única: **24 pixels por metro**. Texturas 32x32 com `uv1_scale` 0,75 (triplanar no mundo); sprites
  com 1 pixel = 1/24 m. Câmera ortográfica isométrica (`CameraDiorama`: 35° para baixo, gira 90° com Q/E,
  trava na grade de pixels, desfoque de profundidade nas bordas).
- Cenário e objetos são 3D low-poly com textura em pixel (`Kit` em `scripts/mundo/kit.gd`); personagens e
  monstros são sprites 2D iluminados (`SpriteMundo` + `shaders/sprite_mundo.gdshader`, com a profundidade
  "em pé" para a casa de trás não cortar a cabeça). A carroça é 3D (veículo); boi e escolta são sprites.
- `Tabuleiro` (`scripts/mundo/tabuleiro.gd`): ilha de pedra flutuando na Bruma (`shaders/bruma.gdshader`),
  grade 5x5 (16 casas numeradas no laço, a praça da Fogueira no miolo), a estrada na beira de dentro das
  casas, o lote de cada carta na beira de fora. `Fogueira`: chama em pixel (`shaders/fogo.gdshader`) que
  mede o Fervor e vira coluna a cada ×Fervor. `Caravana`: anda pelo caminho e reage.
- `Pecas` (`scripts/mundo/pecas.gd`): o diorama de cada carta, montado no espaço do lote (x de -0,96 a
  0,96; z de -0,67 a 0,67, a estrada em +z). Cada pedaço vai numa **dobra** (`Kit.dobra`), que se levanta
  no pop-up da carta (`Tabuleiro.popup`, 0,4 s).
- A ilustração da carta é o próprio diorama fotografado (`ArteCartas`, 100x60, mostrado 2x na carta).
- Interface de papel e tinta (`Estilo`): `CartaVisual` (240x360, pixel de 2 px), `Mao`, `HUD`, `Feira`,
  `Aparo` (o combate: anel que encolhe até o impacto; Espaço apara, W salta).
- Luz: noite violeta, lua fria, a Fogueira quente com sombra, janelas e lampiões que brilham (glow).

### Ferramentas (tools/)
- `python3 tools/gerar_texturas.py` (texturas), `gerar_fonte.py` (fontes pixel, com minúsculas e acentos;
  tamanhos múltiplos de 10), `gerar_icones.py` (ícones 16x16 da interface, amuletos e feitiços),
  `gerar_audio.py` (notas da escada sonora e efeitos). Todos aceitam nomes para gerar só alguns.
- Sprites: `aseprite -b --script tools/escolta_sprite.lua` (também `boi_sprite.lua`, `lobo_sprite.lua`,
  `goblin_sprite.lua`); geram `assets/sprites/<nome>.aseprite` e `<nome>_sheet.png`. Montagem comum em
  `tools/sprite_comum.lua` (peças desenhadas em texto, quadros e tags).
- Arquivo novo de textura, som ou sprite: `Godot --headless --import --path .` antes de testar.

### Testes
- Regras: `Godot --headless --path . -s tests/teste_regras.gd` (o exemplo do GDD tem que dar 756 com os
  dois aparos e 504 sem).
- Simulador de runs (balanceamento): `Godot --headless --path . -s tests/simulador.gd -- --runs=200
  --aparo=0.45 --guia=mira`.
- Prints automáticos (janela pequena no canto, sem foco, sem som):
  `Godot --path . --audio-driver Dummy res://scenes/partida.tscn -- --captura=<pasta>` (Etapa 1 com
  Tríade, Feira, Etapa 2 com o aparo no Covil); também `menu_principal.tscn` e `vitrine.tscn`.
