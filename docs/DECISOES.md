# Decisões depois do GDD

Este arquivo vale mais que o `docs/GDD.md`. Registra o que foi decidido ao montar a base (14/12/2026) onde o
GDD deixava em aberto, e o que ainda falta. Tudo é provisório até o playtest: mudou aqui, muda no código e
no teste (`tests/teste_regras.gd`).

## Regras da Etapa e do baralho
- **Uma Etapa é uma volta.** A Bota de Sete Léguas dá a volta extra nas Etapas 3 e 6; a Luz da Etapa é a
  soma das voltas.
- **Baralho e estrada.** A carta posta na estrada sai do baralho enquanto estiver lá. A carta coberta por
  outra volta para o baralho; a destruída (Queimada, Dragão, maldição, Mímico) some de vez. No fim da Etapa,
  o que sobrou na mão volta para o baralho, e a próxima Etapa embaralha e compra 5 (Guilda: +1).
- **"Até 3 cartas" conta feitiços também.** Feitiço usado volta para o baralho.
- **Redesenho** = trocar uma carta da mão por outra do baralho (botão direito na carta). 2 por Etapa.
- **Etapa 1** (tutorial): a mão só compra Terrenos.
- **Casa devorada não recebe carta** até o Desbravar limpar.

## Pontuação (Procissão)
- **Vizinhança é circular**: a casa 16 é vizinha da casa 1 (elas se tocam no tabuleiro). As Constelações
  **não** dão a volta: o padrão tem que acontecer dentro da mesma volta, da casa 1 para a 16.
- "Próxima casa" (Rio, Templo, Colina) não passa da casa 16 para a 1.
- Ordem dentro de um disparo: soma o Brilho, soma o Fervor, depois multiplica; edições depois (Dourada +3
  Ouro, Encantada +4 Fervor, Estelar ×1,5); Árvore-Mundo por último (×1,1 nas Florestas).
- Fervor e Brilho nunca ficam abaixo de 0 (a Montanha no começo da volta pode zerar o Fervor: a ordem importa).
- Disparos extras se somam (Templo, Colina, Amaldiçoada, Pântano, Eco, Coração do Cometa).
- **Colheita do Trigo**: +1 por volta em que a caravana passou (não por disparo extra). Esporos: +1 por volta.
- **Lago Espelhado**: repete o último disparo da casa anterior, com os mesmos números.
- **Ponte Arco-Íris**: quando chega a vez da Ponte, a casa oposta (8 casas adiante) dispara junto.
- **Bosque Antigo**: quando a 4ª Floresta dispara, as 4 do padrão disparam mais uma vez.
- **Mapa Rasgado**: casa vazia +2 a mais (3; com a Mira, 4).
- **Coroa do Rei-Mendigo**: ×(1 + Ouro/10, arredondado para baixo) no fim da volta.
- **Melhoria da Feira (+50%)**: números que somam ×1,5 (para cima); multiplicadores crescem 50% no que
  passa de 1 (×1,5 vira ×1,75). Penalidades não pioram.

## Covis e aparo
- O aparo é bônus, nunca requisito (GDD): **golpe não evitado não tira nada**. A vitória é Escolta ≥ Força,
  ou todos os golpes aparados (contra-ataque: a vitória dispara 2 vezes).
- Esquiva não conta como aparo perfeito, mas não quebra a sequência do Desfile Perfeito; só o acerto quebra.
- Ímpeto vale por volta (zera na volta seguinte), até 5.
- Arena vizinha: +1 golpe e +1 disparo da vitória. O Templo antes de um Covil também dá +1 disparo da vitória.
- Covil que dispara fora do combate (Ponte, Relógio, Cripta, Lago) só repete a vitória se venceu nesta volta.
- **Golpe Dourado** (Dragão, Espantalho): pede Salto; saltar no tempo certo devolve o golpe com ×1,5 Fervor.
- **Mímico vencido** vira a carta "mais forte" da estrada (Brilho + 5×Fervor + 40×(mult − 1)) até o fim da
  Etapa e dispara como ela; derrotado, rouba uma carta da mão (ou do baralho).
- Janelas: aparo ±50 ms, esquiva ±125 ms (Broquel: ×1,3). Fintas seguram o golpe 0,32 s no meio do anel.
- O monstro de cada Covil é um boneco 3D próprio: goblin (Toca de Goblins), lobo (Covil de Lobos), esqueleto
  (Cripta), harpia (Ninho de Harpias), mímico (Toca do Mímico) e dragão (Caverna do Dragão). Ele sai da Bruma
  atrás da escolta, pela estrada; a câmera chega perto da briga e uma luz fria acende em cima dos dois.

## Fim da Etapa, Feira e eventos
- **Falhar o Limiar**: apaga 1 Lanterna (2 com o Pacto) e a Bruma devora a casa que menos rendeu na volta
  (Brilho + 5×Fervor); a Montanha nunca. O Ouro base da Etapa vem mesmo assim; o Excedente, não.
- **O Guardião se repete** até ser vencido (ou acabarem as Lanternas). A Revoada de Corvos ataca na casa 8;
  o Espantalho ataca o Campo de Trigo mais rico quando a caravana chega nele (errar o salto: a casa vira Bruma).
- Feira depois de cada Etapa. A da Etapa 1 só vende cartas (a primeira Feira completa é a da Etapa 2).
  Covis entram na oferta depois da Etapa 4; a Rara garantida, depois da Etapa 5. Remover e melhorar valem
  para as cartas do baralho (não as da estrada).
- **Preço dos amuletos** (o GDD não diz): Comum 4, Incomum 6, Rara 9, Lendária 13.
- Eventos entre Etapas a partir da Etapa 3, antes da Feira (o Mercador Errante dá o desconto na Feira dela).
- O desbloqueio do Bento, de Arena/Templo/Moinho, do Dragão, do Pó de Estrela/Pacto e da Árvore-Mundo fica
  salvo em `user://progresso.cfg` (`Jogo`).

## Arte
- **A ilustração da carta é o diorama dela fotografado** (`ArteCartas`): a carta e o pop-up são sempre a
  mesma arte, e cada peça nova já ganha a carta pronta.
- **Rodada 2 (14/12/2026): tudo é 3D, com cara de pixel art.** Cenário, construções, carroça, personagens e
  monstros são modelos 3D low-poly renderizados pequenos (640x360, ampliados 3x), com contorno de 1 pixel
  (pós-processo `shaders/contorno.gdshader`) e luz em faixas (toon). Os personagens (`Boneco`, trocados por sprites de pixel art na Rodada 3) eram esqueletos
  de juntas animados **pose a pose** (antecipação, golpe, assentamento), em **degraus de 15 quadros por
  segundo**, o mesmo truque do Dead Cells (modelos 3D animados que aparecem como pixel art). Por quê: a câmera
  gira e chega perto (sprites precisariam de 4 a 8 direções por animação), a luz da Fogueira e das lanternas
  cai igual em tudo, a Bruma volumétrica envolve os bonecos de verdade, cada monstro novo custa uma tarde (não
  uma semana de quadros) e não existe mistura de tamanhos de pixel entre sprite e cenário. Os sprites 2D da
  base v0.1 saíram.
- **Câmera de maquete**: perspectiva com lente fechada e tilt-shift (desfoque na frente e no fundo), olhando
  de cima na diagonal; zoom é a distância da câmera (o pixel do render não muda). Momentos de impacto (Covil
  que abre, combate) chegam perto e tremem a câmera.
- **Paleta dark fantasy**: noite fria (verde-azulado, cinza-azulado) contra a luz quente das lanternas e da
  Fogueira; névoa volumétrica que vive (volumes com ruído), vagalumes, fumaça, olhos na Bruma.
- A carroça é puxada por um **cavalo** (era um boi), como na referência da tela de início.
- **Nomes trocados para o tom dark fantasy** (as regras não mudam): Farol → Torre de Vigia, Campo de Girassóis
  → Campo de Papoulas, Ponte Arco-Íris → Ponte Espectral, Relógio de Sol → Relógio Lunar, a Constelação
  Arco-Íris → Aurora. Os toldos do Mercado ficaram vinho e verde-escuro (o pano do Mercador Errante).
- A estrada sobe de nível com as passagens (calçada com 2, estrada real com lampiões com 4). Por enquanto
  **só muda a aparência e esquenta a luz**: "casas percorridas ficam mais ricas" ainda não dá pontos.
- Cartas: 240x360 na tela com pixel de 2 px; o mundo usa pixel de 3 px.

## Interface e jeito de jogar (rodada 2)
- **A carta quase não tem texto**: moldura de tarô com ouro gasto, medalhão do tipo no alto, a ilustração
  grande, a placa do nome, selos de Brilho e Fervor (nos Covis, Força e Golpes) e **marcadores em ícone**
  (`Cartas.MARCAS`, ícones de `tools/gerar_marcadores.py`): vizinha, próxima, anterior, dispara de novo,
  cresce para sempre, a Bruma, os tipos... A regra inteira aparece ao passar o mouse (a dica da carta).
- **Pôr carta**: arrastar da mão até a casa (ou clicar na carta e na casa). As casas que servem acendem de
  leve; o número da casa só aparece com o mouse em cima (o tabuleiro fica limpo).
- **Prévia da Luz**: a barra do Limiar mostra, enquanto se traça a estrada, a Luz que a volta vai fazer (uma
  volta simulada numa cópia da run, sem aparo, com outro sorteio para não adivinhar a Fonte). Desliga nas Opções.
- **Desfazer** (Z ou o botão da seta): volta a última carta posta, feitiço lançado ou redesenho, devolvendo a
  jogada. Vale só na hora de traçar.
- O **baralho é montado na frente de quem joga** no começo da jornada (as cartas aparecem, viram, embaralham
  e vão para o monte no canto); a mão sai do monte, virada, e se desvira no caminho.
- **Efeitos de ambiente**: cada carta mexe no terreno quando cai (folhas, respingos, esporos, pétalas, poeira,
  a rachadura do Covil com tremor e zoom); a Chuva Boa chove nos Campos de Trigo e deixa o chão molhado com
  poças até a Etapa acabar; a Queimada deixa brasa e fumaça; o Desbravar varre a névoa.
- **HUD na identidade do jogo**: placas escuras com filete de ouro; as Lanternas são lanternas penduradas numa
  viga, acesas ou apagadas; o Ouro é uma pilha de moedas que cresce.
- **A Feira acontece no mundo**: a barraca do Mercador Errante sobe da Bruma na praça; as cartas ficam num
  varal com pregador e etiqueta de preço, os amuletos numa bandeja de veludo; o mercador fala e reage. Os
  serviços são o sino (trocar ofertas), o braseiro (remover carta) e a bigorna (melhorar).
- **Tutorial com a Mira** na primeira jornada (retrato 3D dela, balão curto e seta): boas-vindas, arrastar,
  os selos, a barra do Limiar, partir, o primeiro Covil (espera o "Entendi") e a Feira. Pode pular; dá para
  rever nas Opções.
- **Tela de início**: o Vale das Lanternas em 3D (estrada, árvores secas, ruínas, caravana, barracas com
  fogueira, penhasco com olhos na caverna, facho de luz), o logo animado feito no Aseprite (o A de ROAD é uma
  estrada em perspectiva que sai pela base e serpenteia sob o nome) e o menu JOGAR, CONTINUAR, OPÇÕES, SAIR.
- **Continuar**: a jornada é salva em `user://jornada.sav` no começo de cada Etapa e apagada quando acaba.
- O jogo **abre em tela cheia** (F11 ou Alt+Enter alternam; a escolha fica salva).
- **Tela de carregamento** (pedido de 14/12/2026: "para não ficar cinza"): o boot do Godot mostra o logo no
  fundo da noite e emenda na tela de carregamento do jogo (o logo animado, uma estrada que acende como barra
  de progresso, com a lanterna da caravana andando e os postes acendendo, vagalumes e uma dica). Ela cobre o
  começo e cada troca de cena (a cena nova carrega em segundo plano e avisa quando já desenhou).

## Ainda não feito (próximos passos)
- Salvar no meio de uma Etapa (hoje é no começo dela); os 9 idiomas; aparo automático e janela ajustável (acessibilidade); controle completo
  para escolher cartas; Steam Deck.
- Atlas, Marcos da Bruma, Estrada Sem Fim, Rota da Semana, telemetria.
- Trilha em camadas pelo Fervor; bonecos próprios de corvos e do espantalho (hoje os eventos não mostram
  monstro); sons para os efeitos novos (chuva, braseiro, sino do mercador).
- Balanceamento com o simulador: com um robô simples (45% de aparos perfeitos), quase todos passam das
  Etapas 1 a 4, a Etapa 5 fica perto do Limiar e o Guardião vence em ~20% das jornadas.

## Rodada 3 (dez/2026): dark fantasy de verdade nos personagens, comitiva e interface de livro

**Personagens e monstros em sprite de pixel art (não mais bonecos 3D).** O cenário continua 3D; quem tem
corpo é sprite desenhado à mão, em pé no mundo, do jeito do Hotel da Última Noite. Pesquisa de referência:
paletas escuras e dessaturadas (o calor só nas luzes: lanterna, brasa, olhos), silhuetas fortes (capuz,
capa esfarrapada, lâmina), sombreado com luz de cima à esquerda, contorno escuro; animação pose a pose
(passo de 6 quadros: contato, baixo, passagem; ataque com preparação, rastro da lâmina e o golpe que fica;
respiração de 1 pixel; a capa atrasada no balanço).
- A **Escolta** (quem anda com a caravana e apara nos Covis) é um cavaleiro de capuz fundo sobre o elmo de
  viseira em T (só o brilho da lanterna aparece lá dentro), tabardo cor de sangue seco, capa e manto
  esfarrapados cor de ardósia, escudo de madeira escura com a chama pálida e a lanterna na cintura. Não é o
  guia escolhido no menu: o guia conduz a jornada (habilidade e baralho); a escolta é a força da caravana.
- O **cavalo** é preto, de tração (coleira, hames de latão, a lanterna pendurada), olho pálido.
- Monstros: lobo da Bruma (olhos azuis pálidos), goblin (verde-oliva apagado, olho amarelo), esqueleto
  (elmo cônico enferrujado, olhos azuis), harpia (pele de cadáver, asas negras, olhos vermelhos), mímico
  (baú de cintas de ferro, a bocarra e os olhos lá dentro), dragão (serpe negra e cor de sangue, brasas no
  peito), corvo, espantalho na estaca (olhos laranja). O Mercador Errante (casaco cor de ameixa, chapéu de
  aba larga, monóculo, lanterna).
- O que brilha no escuro vai com alfa 250 na folha e o shader acende sozinho (não depende da luz da cena).
- A carroça cresceu (escala 3) para ficar na proporção dos sprites.

**Comitiva.** Cada ponto de Escolta além da base vira gente andando atrás da carroça, seguindo a estrada
pelo rastro (nada muda nas regras): o mercenário de cada Taverna na estrada (até 2), os recrutas do
Recrutamento na Etapa (até 4), o caçador com o cão de cada Caçada (até 2). No combate, o duelo fica lado a
lado na tela (o monstro do lado do Covil). Ideia para depois: combos de terreno que somem unidades.

**Guias renomeados.** Os nomes não precisam ser brasileiros: Bento virou **Corvin, o Mercador** (o corvo no
ombro), Sálvia virou **Morwen, a Druida**; Mira fica. Ids `corvin` e `morwen`; jornadas e desbloqueios
salvos com os nomes antigos continuam valendo (`Run.GUIAS_ANTIGAS`, `Jogo.carregar`).

**Interface de livro de fantasia, sem cara de IA.** Molduras desenhadas à mão em pixel de 3 px (madeira
escura com ferro e rebite de ouro nos painéis, pergaminho com borda queimada onde se lê, botões de couro com
cantoneira de ferro, dica do mouse num retalho de pergaminho). Os menus são um livro aberto: o Diário da
Jornada (com a caravana desenhada andando na página), a escolha do guia (retrato, habilidade, baralho
inicial; o trancado em silhueta com o que falta), opções e controles, e o **Grimório** (todas as cartas
por tipo, as trancadas em silhueta com o que libera, e os amuletos). Sem cartas soltas flutuando na tela
de início. A página vira de verdade (a folha passa pela lombada).
**Tela de carregamento**: a caravana atravessa a noite (montanhas, morros com árvores secas e o chão em
camadas que correm), a lua, a Bruma em faixas; o progresso é uma fileira de lanternas que acendem. Nada de
estrada moderna com faixa.
**Verso das cartas**: couro de noite gravado, filete de ouro e o selo da lanterna acesa sobre a Bruma.
**Amuletos e feitiços** redesenhados em 24x24, com mais tons (os amuletos em slots de ferro).

### Ajustes pedidos em 15/12 (depois de ver a rodada 3)
- **Sem comitiva andando com a carroça** (às vezes saía do mapa): fica só o guerreiro (a Escolta). No duelo,
  a escolta e o monstro ficam sempre em cima da ilha. A ideia de unidades extras fica para depois.
- **Tela de início não é um print do jogo**: arte pintada que lembra o jogo (a estrada de cartas até Lume, a
  caravana no morro, a torre em ruína com a lua e os corvos). Logo e menu centralizados; sem o subtítulo
  "Cartas que viram caminho".
- **Só o Grimório é livro**, e livro escuro (velino escurecido, couro negro, letra cor de osso). A escolha do
  guia, o Diário da Jornada (recordes, desbloqueios com o quanto falta, a jornada salva) e as opções viraram
  telas próprias, em placas escuras.
- **O Ouro é uma bolsa de couro com moedas** (no HUD e na Feira), no lugar da pilha de moedinhas.
- **A Bruma avança de verdade**: quando a Luz não chega ao Limiar, a névoa engrossa, uma onda de névoa vem
  da borda da ilha e fecha na casa que a Bruma engole; o terreno treme, racha, afunda e se desfaz em pedaços
  escuros; fica o chão morto embaixo do domo de névoa. O mesmo no Espantalho Faminto.

### A arte da equipe (15/12)
A IAVANA trouxe os sprites e os bustos que a equipe fez (em `arte/`): o Cavaleiro de Cinzas (a Escolta, com
o penacho vermelho e a fenda do elmo acesa), o cavalo negro de crina pálida, lobo, goblin, esqueleto,
harpia, baú mímico, dragão vermelho, corvo, espantalho e **o pato mercador** (o Mercador Errante da Feira é um
pato com mochila e lanterna), mais os bustos animados de Mira, Corvin e Morwen. Eles substituem os sprites
desenhados antes e **são a referência de estilo para todos os outros** (personagens e monstros novos seguem
esse traço: pixel grosso, contorno escuro em degraus, 3 valores por material, sombra azul-marinho, luz de
lua nas bordas, olhos pequenos e acesos). Têm vista de frente e de costas: o jogo usa a de costas quando a
figura anda para longe e a de frente quando vem direto para a câmera (o mercador fica de frente na barraca).

### Pedidos de 15/12, depois da arte da equipe
- **A câmera do tabuleiro olha a ilha de frente** (antes, pela quina). Os sprites da equipe são desenhados
  de perfil, de frente e de costas; com a câmera na quina, a estrada corria na diagonal da tela e o cavalo
  parecia andar de lado. De frente, dois lados do laço correm de lado na tela (perfil) e dois para cima e
  para baixo (costas e frente). Q/E continuam girando de 90 em 90. A vista de cada figura sai da direção na
  tela, e o passo das patas acompanha a velocidade da caravana (a Procissão corre de casa em casa).
- **Tela de início sem personagens**: bem ao fundo, a ilha do jogo nasce da Bruma (cada peça da estrada sai de
  uma baforada de névoa, como pop-up), fica acesa girando devagar, a Bruma volta e apaga tudo, e a luz volta
  de novo, num ciclo. A lua e o logo escurecem e acendem junto.
- **Grimório refeito** a partir dos compêndios de jogos (o Diário do Caçador de Hollow Knight, o bestiário de
  The Witcher, a biblioteca de cartas de Slay the Spire): um livro de couro negro com marcadores de capítulo;
  na esquerda o índice ilustrado, na direita a carta escolhida grande, com os números, a regra e uma linha de
  lenda. As lendas (`Grimorio.LENDAS`) são texto de clima, para a equipe reescrever à vontade.

### A lista de ajustes de 18/12
- **Ícones da equipe** (folha gerada por eles, `arte/icones`): amuletos e HUD em 32x32. É o padrão de design de
  todo ícone novo.
- **A luta é na praça, na frente da Fogueira** (antes, perto da carroça: as peças das casas cobriam os desenhos e
  o lobo atravessava a carroça). O bote do monstro para ao encostar na escolta. O aparo tem faíscas, o arco da
  espada, empurrão e um instante parado; o golpe que entra risca a escolta e a empurra; o contra-ataque corta
  duas vezes. A tecla de aparar (ESPAÇO; W no salto) fica à mostra em cima da escolta e acende na hora certa.
- **Feira**: a câmera não gira com o mercador aberto; a barraca ganhou prateleiras, bandeirinhas, coisas
  penduradas, velas, tapete e barril.
- **Vitória e derrota** têm cena própria antes do painel (vitória: raios de sol, fogos, a Bruma recua;
  derrota: a Bruma engole a ilha, a luz cai, a escolta cai).
- **Login minimalista**: só o logo no escuro, a luz nasce na lanterna e enche as letras; uma tecla e o menu
  aparece. (A ilha nascendo da Bruma saiu da tela de início.)
- **Progressão fora da jornada (muda o GDD, que dizia "nada de poder permanente")**: a equipe pediu uma moeda
  de fora da jornada. São as **Centelhas** (2 por Limiar vencido, 1 por Covil vencido, 5 por Guardião e mais 1
  por Estágio acima do I). No **Acampamento** compram, para sempre: Terra Fértil (a jornada começa com até 3
  Terrenos na estrada), Mãos Firmes (até +2 cartas por Etapa), Bolsa de Partida (até +6 Ouro) e Olho de
  Cartógrafo (+1 redesenho); e, a cada jornada, um amuleto para levar (5/8/12 Centelhas; os Lendários não vão).
- **Cinco Estágios por guia** (I Primeira Luz: Limiares ×0,7, 4 Lanternas, +2 Ouro; II Vale das Lanternas: o
  GDD; III Bruma Espessa: ×1,15 e uma casa já devorada; IV Noite dos Covis: ×1,3, Covis com +1 de Força e a
  Feira +1 Ouro; V Coração da Bruma: ×1,5, 2 Lanternas e metade do Ouro do Excedente). A primeira jornada é
  sempre no I; vencer um Estágio libera o próximo para o guia. Os números são o primeiro corte, para ajustar
  depois de jogar.
- **COMBO**: cartas que disparam uma atrás da outra (casa vazia, calada ou devorada quebra). A cada 4 seguidas o
  Fervor multiplica (×1,1, ×1,2, ×1,3, ×1,4). O HUD mostra "COMBO ×N". As regras do GDD (o exemplo de 756/504)
  continuam conferidas sem combo.
- **Cartas novas**: Vinhedo (Terreno: +1 Fervor por Vila vizinha), Ruínas Antigas (Terreno: +3 Brilho por casa
  devorada), Acampamento (Povoado: +3 Fervor depois de um Covil vencido) e Poço dos Desejos (Maravilha: +1 Ouro;
  ×1,5 Fervor com 10+ Ouro). Entram na Feira e no Grimório como as outras.

