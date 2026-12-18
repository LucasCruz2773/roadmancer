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
- Godot: `/Applications/Godot_mono.app/Contents/MacOS/Godot` (4.7.2). Aseprite:
  `/Applications/Aseprite.app/Contents/MacOS/aseprite`.
- Cena inicial: `scenes/menu_principal.tscn` (a ilha nascendo da Bruma ao fundo, o logo e o menu). A partida:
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
- `CameraDiorama`: perspectiva de lente fechada (30°), 41° para baixo, **olhando a ilha de frente** (giro 0: a
  estrada corre de lado e para cima/baixo na tela, como os sprites da equipe foram desenhados), gira 90° com
  Q/E, tilt-shift (DOF),
  `focar()`/`voltar()` (o combate chega perto), `tremer()` e `soco()` (impacto). Pós-processo de contorno de
  1 pixel em tudo (`shaders/contorno.gdshader`, um quadro preso na câmera).
- Bruma volumétrica: `Environment` com névoa volumétrica + `FogVolume`s com `shaders/bruma_volume.gdshader`
  (ruído 3D que anda). Gradação de cor em `Tabuleiro.gradacao()` (noite fria, luz quente).
- Cenário e objetos: 3D low-poly com textura em pixel (`Kit`, `scripts/mundo/kit.gd`), 24 pixels por metro.
- **Personagens e monstros: sprites de pixel art** (`SpritePixel`, `scripts/mundo/sprite_pixel.gd`, shader
  `shaders/sprite_pixel.gdshader`), no jeito do Hotel: o quadro fica de frente para a câmera e em pé sobre os
  pés, recebe a luz da cena e tem sombra de contato; 1 pixel da folha = 1 pixel do render no zoom normal.
  Olham para a direita (espelham para a esquerda); `costas_*` é a vista de costas e `frente_*` a de frente: a
  vista sai da direção **na tela** (`virar_para`), e `ritmo` acelera o passo com a velocidade (sem patinar). O que tem alfa 250 na folha
  (lanternas, viseira, olhos, brasas) brilha sozinho no escuro. Tom dark fantasy: paletas escuras e
  dessaturadas, o calor só nas luzes (ver docs/DECISOES.md).
- **A arte dos personagens vem da equipe** (`arte/`, com os `.aseprite` editáveis; o Godot não lê a pasta):
  `arte/sprites` (guerreiro, cavalo, lobo, goblin, esqueleto, harpia, mímico, dragão, corvo, espantalho e o
  pato mercador; idle e move de perfil, de frente e de costas) e `arte/bustos` (os bustos animados de Mira,
  Corvin e Morwen). **É a referência de estilo para todo personagem ou monstro novo.**
  `aseprite -b --script tools/pixel/importar.lua` converte para `assets/sprites/<nome>_sheet.png` + `.json`
  (o guerreiro vira `escolta`, o pato vira `mercador`; os bustos viram `retrato_<guia>`): parado/anda de
  perfil, `frente_*` e `costas_*`, e as ações (golpe, aparo, bote, ferido, comemora, relincha, empina, acena)
  tiradas dos próprios quadros. Olhos e lanternas vivos ganham alfa 250 (brilham no escuro).
  `tools/pixel/base.lua` + geradores em texto ficam para o resto (`carroca2d`, molduras);
  `tools/pixel/prancha.lua` junta imagens ampliadas numa prancha para conferir.
  Na interface, `SpriteUI` (`scripts/ui/sprite_ui.gd`) toca as mesmas folhas.
  Bancada: `scenes/testes/teste_sprites.tscn` (a caravana e a fila dos monstros; `-- --captura=<pasta>`,
  `--fila=lobo,goblin` para escolher).
- `Tabuleiro` (`scripts/mundo/tabuleiro.gd`): ilha de pedra flutuando na Bruma, grade 5x5 (16 casas no laço,
  a praça da Fogueira no miolo); número da casa só com o mouse em cima; efeitos de terreno (`efeito_ao_por`,
  `molhar`, `queimar`, `varrer_nevoa`, `encantar`) e os olhos na Bruma. `bruma_avanca(casa)` (await): a onda
  de névoa vem da borda da ilha e fecha na casa, o terreno racha, afunda e se desfaz; depois o domo de névoa
  e o chão morto (bancada: `scenes/testes/teste_bruma.tscn`). `Efeitos` (`efeitos.gd`): rajadas de
  partículas (folhas, respingos, esporos, pétalas, brasas, chuva, baforada, rachadura, destroços) e a
  `onda_de_bruma`.
- `Pecas` (`scripts/mundo/pecas.gd`): o diorama de cada carta, no espaço do lote (x de -0,96 a 0,96; z de
  -0,67 a 0,67, a estrada em +z), cada pedaço numa **dobra** (`Kit.dobra`) que se levanta no pop-up.
- `Caravana`: carroça 3D, o cavalo e a escolta (sprites); a escolta segue o rastro da carroça pela estrada.
  No combate ela vai para um lugar à vista e em cima da ilha (`ir_ao_duelo(longe)` escolhe junto o lugar dela e
  o do monstro, `lugar_monstro`, longe da carroça, do cavalo e da Fogueira) e o duelo fica lado a lado na
  tela; apara, golpeia e comemora. Nada de comitiva andando junto (a equipe tirou: saía do mapa).
- `Barraca`: a barraca do Mercador Errante (a Feira no mundo).
- A ilustração da carta é o próprio diorama fotografado (`ArteCartas`, 104x75, mostrado 2x na carta).
- Interface (`Estilo`): as molduras do kit desenhado à mão (abaixo), pergaminho onde se lê. `CartaVisual`
  (tarô com marcadores em ícone de `Cartas.MARCAS`; flutua, inclina, vira, arrasta; o verso é o selo da
  lanterna), `Mao` (leque, baralho no canto, dica da carta), `HUD` (lanternas penduradas, a bolsa de Ouro,
  barra do Limiar com a prévia, os amuletos em slots), `Feira` (varal, bandeja, balão do mercador), `Aparo`
  (anel que encolhe; Espaço apara, W salta), `Tutorial` (a Mira com o retrato em pixel art e a seta).
- Logo: `assets/ui/logo.aseprite` (camadas e tag "loop"), gerado por `tools/logo_roadmancer.lua`: letras de
  ouro simples e o O de ROAD é uma lanterna acesa; o menu toca `logo_sheet.png` (8 quadros de 100 ms) em 6x.
- Interface "livro de fantasia" em pixel art, sem cara de IA: o kit de molduras desenhado à mão
  (`tools/pixel/molduras.lua` → `assets/ui/molduras`: placa de madeira com ferro e ouro, pergaminho, botões
  de couro, a dica do mouse, páginas e capa do livro escuro, fita, o verso das cartas) entra por
  `Estilo.kit()`, `Estilo.moldura()` e `Estilo.botao()`. `Painel` (`scripts/ui/painel.gd`): as peças das telas
  escuras (títulos de ouro, entradas do menu, chave, régua). O tema global (`assets/ui/tema.tres`, feito por
  `tools/gerar_tema.gd`) põe a fonte de pixel e a dica do mouse em pergaminho.
- Tela de início: `FundoDiorama` (a ilha do jogo bem ao longe, sem ninguém, num ciclo de escuro e luz: no
  escuro só a brasa e a névoa grossa; a luz volta num anel, a névoa recua e cada peça da estrada se levanta de
  uma baforada de névoa; acesa, ela gira devagar; a Bruma volta, as peças deitam e tudo apaga), `CeuInicio`
  (estrelas, a lua e a vinheta; a lua e o logo acompanham a luz), o logo e o menu no meio (JOGAR, CONTINUAR,
  DIÁRIO, GRIMÓRIO, OPÇÕES, SAIR). Telas: `EscolhaGuia` (retratos, habilidade, baralho inicial), `Diario`
  (recordes, desbloqueios com quanto falta, a jornada salva), `TelaOpcoes`, e o `Grimorio` — o único livro:
  couro negro com cantoneiras e corte dourado, um marcador de couro por capítulo (Terrenos, Povoados, Covis,
  Maravilhas, Feitiços, Amuletos), o índice ilustrado na página da esquerda (as trancadas em silhueta com
  cadeado) e a prancha da escolhida na da direita (a carta 1,5x, o tipo, a raridade, os números, a regra e
  uma linha de lenda, `Grimorio.LENDAS`); a página vira ao trocar de capítulo.

### Ferramentas (tools/)
- `python3 tools/gerar_texturas.py` (texturas), `gerar_fonte.py` (fontes pixel, com minúsculas e acentos;
  tamanhos múltiplos de 10), `gerar_icones.py` (ícones 16x16 da interface e dos marcadores),
  `gerar_icones_detalhados.py` (24x24: os amuletos `amuleto_<id>` e os feitiços `f_<id>`),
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
  `vitrine.tscn`, `testes/teste_sprites.tscn` e `testes/teste_carregando.tscn`.
- Mouse de verdade (arrastar carta, clicar carta e casa, desfazer):
  `Godot --path . --audio-driver Dummy res://scenes/partida.tscn -- --captura=<pasta> --teste-mouse`.
