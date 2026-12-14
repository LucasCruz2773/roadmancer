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
- Cena inicial: `scenes/menu_principal.tscn` (o vale, o logo, JOGAR/CONTINUAR/OPÇÕES/SAIR). A partida:
  `scenes/partida.tscn` (`scripts/partida.gd`). Vitrine das peças: `scenes/vitrine.tscn` (Q/E giram, 1/2/3
  trocam a página, P testa o pop-up).
- Autoloads: `Entrada` (ações de teclado/controle; modo de teste; tela cheia), `Som` (escada sonora
  pentatônica e efeitos), `Jogo` (a run atual, o progresso e as opções em `user://progresso.cfg`, a jornada
  salva em `user://jornada.sav`), `Carregando` (a tela de carregamento: troque de cena com
  `Carregando.ir_para(cena)` e, na cena nova, chame `Carregando.pronto()` quando o primeiro quadro estiver
  pronto), `MCPRuntime` (plugin MCP). O boot usa `assets/ui/splash.png` (gerada por
  `tools/splash_roadmancer.lua`) e o fundo padrão é a noite (`#0a1116`), nunca o cinza do Godot.

### Regras (scripts/regras, sem tela)
- `Cartas` (`cartas.gd`): as 40 cartas, 12 amuletos, Constelações, edições e Guias, com os números do GDD.
- `Run` (`run.gd`): a jornada (Etapas, mão, baralho, Lanternas, Ouro, Feira, eventos). `Casa` (`casa.gd`):
  uma das 16 casas. `CartaMao`: uma carta do baralho.
- `Procissao` (`procissao.gd`): uma volta da caravana, casa a casa, devolvendo eventos para a tela animar
  (e pausando nos combates). O efeito de cada carta fica em `Procissao._efeito()` e `_vitoria()`.
- Carta nova: dados em `Cartas.CARTAS`, efeito em `Procissao`, diorama em `Pecas.construir()` e um caso no
  teste. Feitiço novo: dados + `Run.lancar()` + ícone `f_<id>` em `tools/gerar_icones.py`.

### Visual (3D com cara de pixel art, em diorama dark fantasy)
- O mundo 3D renderiza num SubViewport de 640x360 ampliado 3x (pixel de verdade); a interface é desenhada
  para 1920x1080 com "pixel" de 3 px (cartas: 2 px). Zoom = distância da câmera (`CameraDiorama.aproximar`),
  nunca o tamanho do pixel. O jogo abre em tela cheia (F11 / Alt+Enter alternam).
- `CameraDiorama`: perspectiva de lente fechada (30°), 41° para baixo, gira 90° com Q/E, tilt-shift (DOF),
  `focar()`/`voltar()` (o combate chega perto), `tremer()` e `soco()` (impacto). Pós-processo de contorno de
  1 pixel em tudo (`shaders/contorno.gdshader`, um quadro preso na câmera).
- Bruma volumétrica: `Environment` com névoa volumétrica + `FogVolume`s com `shaders/bruma_volume.gdshader`
  (ruído 3D que anda). Gradação de cor em `Tabuleiro.gradacao()` (noite fria, luz quente).
- Cenário e objetos: 3D low-poly com textura em pixel (`Kit`, `scripts/mundo/kit.gd`), 24 pixels por metro.
- **Personagens e monstros: `Boneco`** (`scripts/mundo/boneco.gd`): esqueleto de juntas montado em código
  (escolta, cavalo, mercador, mira, goblin, lobo, esqueleto, harpia, mímico, dragão), luz em faixas (toon),
  animação pose a pose em degraus de 15 quadros por segundo; ciclos (andar, respirar) somados por cima.
  Ações: `acao("aparo"|"golpe"|"bote"|"salto"|"comemora"|"susto"|"ferido"|"esquiva"|"acena"...)`, poses
  seguradas: `segurar("guarda"|"alerta")`, `repouso` = a pose para onde volta. Convenção: frente = +X; ângulo
  positivo em Z leva braço/perna para a frente e tronco/cabeça para trás. Bancada para olhar de perto:
  `scenes/testes/teste_bonecos.tscn` (com `-- --captura=<pasta>` tira os quadros).
- `Tabuleiro` (`scripts/mundo/tabuleiro.gd`): ilha de pedra flutuando na Bruma, grade 5x5 (16 casas no laço,
  a praça da Fogueira no miolo); número da casa só com o mouse em cima; efeitos de terreno (`efeito_ao_por`,
  `molhar`, `queimar`, `varrer_nevoa`, `encantar`) e os olhos na Bruma. `Efeitos` (`efeitos.gd`): rajadas de
  partículas (folhas, respingos, esporos, pétalas, brasas, chuva, baforada de névoa, rachadura).
- `Pecas` (`scripts/mundo/pecas.gd`): o diorama de cada carta, no espaço do lote (x de -0,96 a 0,96; z de
  -0,67 a 0,67, a estrada em +z), cada pedaço numa **dobra** (`Kit.dobra`) que se levanta no pop-up.
- `Caravana`: carroça 3D, cavalo e escolta (`Boneco`); encara o monstro, apara, golpeia e comemora.
- `Barraca`: a barraca do Mercador Errante (a Feira no mundo). `Vale`: o cenário da tela de início.
- A ilustração da carta é o próprio diorama fotografado (`ArteCartas`, 104x75, mostrado 2x na carta).
- Interface (`Estilo`): placas escuras com filete de ouro (`Estilo.moldura`, 9 partes em pixel de 3 px),
  pergaminho onde se lê. `CartaVisual` (tarô com marcadores em ícone de `Cartas.MARCAS`; flutua, inclina,
  vira, arrasta), `Mao` (leque, baralho no canto, dica da carta), `HUD` (lanternas penduradas, pilha de
  moedas, barra do Limiar com a prévia), `Feira` (varal, bandeja, balão do mercador), `Aparo` (anel que
  encolhe; Espaço apara, W salta), `Tutorial` (a Mira com retrato 3D e seta).
- Logo: `assets/ui/logo.aseprite` (camadas e tag "loop"), gerado por `tools/logo_roadmancer.lua`; o menu
  toca `logo_sheet.png` (16 quadros de 80 ms) ampliado 3x.

### Ferramentas (tools/)
- `python3 tools/gerar_texturas.py` (texturas), `gerar_fonte.py` (fontes pixel, com minúsculas e acentos;
  tamanhos múltiplos de 10), `gerar_icones.py` (ícones 16x16 da interface, amuletos e feitiços),
  `gerar_marcadores.py` (os marcadores das cartas: silhueta com contorno e sombra automáticos),
  `gerar_audio.py` (notas da escada sonora e efeitos). Todos aceitam nomes para gerar só alguns.
- Logo: `aseprite -b --script tools/logo_roadmancer.lua` (gera `.aseprite`, a folha e um `.gif`).
- Arquivo novo de textura, som ou ícone: `Godot --headless --import --path .` antes de testar.
- Pendências pedidas pela equipe: `docs/PENDENCIAS.md`.

### Testes
- Regras: `Godot --headless --path . -s tests/teste_regras.gd` (o exemplo do GDD tem que dar 756 com os
  dois aparos e 504 sem).
- Simulador de runs (balanceamento): `Godot --headless --path . -s tests/simulador.gd -- --runs=200
  --aparo=0.45 --guia=mira`.
- Prints automáticos (janela pequena no canto, sem foco, sem som):
  `Godot --path . --audio-driver Dummy res://scenes/partida.tscn -- --captura=<pasta>` (Etapa 1 com
  Tríade, Feira, Etapa 2 com o aparo no Covil); também `menu_principal.tscn` (menu e opções),
  `vitrine.tscn`, `testes/teste_bonecos.tscn` e `testes/teste_carregando.tscn`.
- Mouse de verdade (arrastar carta, clicar carta e casa, desfazer):
  `Godot --path . --audio-driver Dummy res://scenes/partida.tscn -- --captura=<pasta> --teste-mouse`.
