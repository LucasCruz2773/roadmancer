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
- O monstro de cada Covil: lobo (Lobos, Cripta, Dragão, com cor e tamanho diferentes) e goblin (Goblins,
  Harpias, Mímico) até cada um ganhar o seu sprite.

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
- Cenário, construções e a carroça em 3D low-poly com textura em pixel (como no Last Night Hotel); escolta,
  boi e monstros em sprite 2D. O escudo e a espada ficam no sprite da escolta (pose de aparo legível).
- O boi é desenhado de lado (o mesmo quadro de frente e de costas, espelhado para a esquerda).
- A estrada sobe de nível com as passagens (calçada com 2, estrada real com lampiões com 4). Por enquanto
  **só muda a aparência e esquenta a luz**: "casas percorridas ficam mais ricas" ainda não dá pontos.
- Cartas: 240x360 na tela com pixel de 2 px (o texto do efeito cabe em até 4 linhas); o mundo usa pixel de 3 px.

## Ainda não feito (próximos passos)
- Salvar no meio da run; os 9 idiomas; aparo automático e janela ajustável (acessibilidade); controle completo
  para escolher cartas; Steam Deck.
- Atlas, Marcos da Bruma, Estrada Sem Fim, Rota da Semana, telemetria.
- Trilha em camadas pelo Fervor; sprites próprios de corvos, espantalho, harpia, mímico e dragão.
- Balanceamento com o simulador: com um robô simples (45% de aparos perfeitos), quase todos passam das
  Etapas 1 a 4, a Etapa 5 fica perto do Limiar e o Guardião vence em ~20% das jornadas.
