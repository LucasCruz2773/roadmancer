# GDD da demo: Roadmancer

14/12/2026 · IAVANA

> Cópia do GDD em Claude Doc ([link](https://claude.ai/artifact/1LxNyH8YekNurDvu5u5L8G)), exportada em 14/12/2026.
> Os três diagramas viraram texto e as quatro imagens de referência estão em `docs/referencias/`.
> O que for decidido depois do GDD fica em [`docs/DECISOES.md`](DECISOES.md), que vale mais que este arquivo.

## Visão geral

Um roguelike de estrada para Steam: você joga cartas que viram o caminho de uma caravana, e cada volta dela pelo laço é uma procissão de combos que empurra a Bruma. Loop Hero encontra Balatro, com aparos no tempo certo, no estilo Clair Obscur, nos momentos de perigo.

**Frase da página da Steam:** Desenhe a estrada com cartas. Veja a caravana transformar cada passo em luz. Apare os monstros no tempo certo.

### Pilares

1. **Cada carta vira mundo.** A carta cai na estrada e se desdobra num diorama 3D, como um livro pop-up.
2. **A Procissão é o caça-níquel.** A caravana percorre o laço e dispara as casas em sequência; os números sobem, o tom da música sobe junto.
3. **A ordem importa.** Vizinhança, sequência e distância até a Fogueira decidem quanto cada carta rende.
4. **Reflexo nos momentos certos.** Covis e Guardiões atacam a caravana; aparar no tempo certo multiplica a recompensa. Quem só quer estratégia pode ligar o aparo automático.

### Ficha técnica

| Item | Definição |
| --- | --- |
| Gênero | Roguelike de construção de estrada com pontuação em cadeia |
| Plataforma | PC (Steam) e Steam Deck; consoles depois do lançamento |
| Preço alvo | US$ 9,99 |
| Duração de uma run | 25 a 35 minutos por Região |
| Visual | Pixel art em cenário 3D, tabuleiro em diorama, mesmo pipeline do Last Night |
| Público | Fãs de Balatro, Loop Hero, Slotbound e Luck be a Landlord |
| Idiomas na demo | Inglês, português, espanhol, alemão, francês, russo, chinês simplificado, japonês e coreano |
| Comparáveis | Loop Hero (laço e cartas-mapa), Balatro (Brilho × Fervor), Clair Obscur: Expedition 33 (aparo e contra-ataque), Dorfromantik (prazer de encaixar peças) |

## Nome do jogo

**Nome definido: Roadmancer** ("o mago que conjura estradas"). É curto, funciona em inglês e português, diz a mecânica e não encontramos jogo com esse nome. Na loja em português: *Roadmancer: Cartas que Viram Caminho*.

| Nome | Prós | Contras | Busca de conflito |
| --- | --- | --- | --- |
| **Roadmancer** | Diz a mecânica; soa como classe de RPG; fácil de buscar | Inventado, precisa de logotipo forte | Nenhum jogo encontrado |
| Lanternway | Evoca luz e caminho; bonito na capa | Não fala de cartas; muitos jogos com "Lantern" no nome confundem a busca | Nenhum jogo exato, mas há [Lantern](https://store.steampowered.com/app/487630), [Lanterns](https://store.steampowered.com/app/806670) e [Lantern Bearer](https://store.steampowered.com/app/938980) |
| ~~Cardographer~~ | Trocadilho ótimo (cartas + cartógrafo) | Já existe um jogo quase igual | [Cardtographer](https://store.steampowered.com/app/3460540) está na Steam |
| ~~Wayfarer's Deck~~ | Clássico, fácil de entender | Nome de uma linha de baralhos de RPG de mesa | [Wayfarer's Deck](https://itch.io/c/1102976/encounter-decks) no itch.io |

Antes de anunciar: checar marca no INPI e no USPTO e registrar domínio e redes sociais com o nome escolhido.

**Nomes dentro do jogo:** a Bruma (o inimigo), a Procissão (a volta que pontua), a Fogueira (centro do tabuleiro e medidor de Fervor), as Lanternas (vidas), a Feira da Estrada (loja) e o Atlas (coleção).

## Mundo e fantasia

O reino de Alvorada foi engolido pela **Bruma**: onde ninguém desenhou um caminho, não existe chão. Os Roadmancers carregam baralhos pintados com lugares; uma carta posta no chão vira lugar de verdade enquanto alguém passar por ela.

Você guia a última caravana com Lume, a semente de luz que precisa chegar ao Farol do Fim. A Bruma só recua diante de um caminho percorrido muitas vezes, então a caravana circula a Fogueira, firmando a estrada volta após volta, até a luz bastar para avançar.

A história fica nas bordas: nomes de cartas, falas curtas dos Guias, uma ilustração ao vencer cada Guardião. O foco é a jogabilidade.

## Loop principal

Uma run são 6 Etapas por Região; cada Etapa é montar, assistir e gastar, em 3 a 6 minutos.

**Ciclo de uma Etapa** (7 passos, 1 decisão): cada Etapa termina numa Procissão que decide se a Bruma recua.

```mermaid
flowchart LR
    A["Comprar 5 cartas<br/>do seu baralho,<br/>no início da Etapa"] --> B["Traçar a estrada<br/>até 3 cartas<br/>e 2 redesenhos"]
    B --> C["Procissão<br/>caravana dá a volta,<br/>covis pedem aparo"]
    C --> D{"Luz ≥ Limiar?"}
    D -- sim --> E["Excedente<br/>a sobra vira Ouro"]
    D -- não --> F["Perde 1 Lanterna<br/>Bruma devora 1 casa<br/>sem Lanternas: fim"]
    E --> G["Feira da Estrada<br/>cartas e amuletos"]
    F -- se restar Lanterna --> G
    G -- próxima Etapa --> A
```

Dentro da Procissão, cada Covil pausa a volta para o aparo. A cada cinco Etapas, a Procissão enfrenta um Guardião.

## A Estrada

O tabuleiro é um laço de 16 casas em volta da Fogueira; a estrada fica de uma Etapa para a outra e só muda quando o jogador sobrepõe, troca ou perde casas.

**Tabuleiro da demo** (16 casas em volta da Fogueira): a ordem e a vizinhança no laço de 16 casas decidem os pontos.
Exemplo de estrada na Etapa 5; a caravana anda da casa 1 à 16 no sentido horário.

```text
                 └──── Tríade: ×2 Fervor ────┘
┌────────────┬────────────┬────────────┬────────────┬────────────┐
│ 1          │ 2          │ 3          │ 4          │ 5          │
│ Trilha     │ Floresta   │ Floresta   │ Floresta   │ Rio        │
├────────────┼────────────┴────────────┴────────────┼────────────┤
│ 16         │                                      │ 6          │
│ Farol      │                                      │ Campo de   │
│ ×2 no fim ─┼──►        FOGUEIRA                   │ Trigo      │
├────────────┤                                      ├────────────┤
│ 15         │        Luz = Brilho × Fervor         │ 7          │
│ Templo     │          fim de cada volta           │ Vila       │
├────────────┤       a chama mostra o Fervor        ├────────────┤
│ 14         │                                      │ 8          │
│ Trilha     │                                      │ Covil de   │
│            │                                      │ Lobos      │
├────────────┼────────────┬────────────┬────────────┼────────────┤
│ 13         │ 12         │ 11         │ 10         │ 9          │
│ Montanha   │ Taverna    │ Fonte da   │ Trilha     │ Mercado    │
│            │            │ Fortuna    │            │            │
└────────────┴────────────┴────────────┴────────────┴────────────┘
```

No exemplo, o Templo na casa 15 abençoa o Farol: o ×2 da última casa dispara duas vezes. Cada Região do jogo completo acrescenta 4 casas ao laço.

## A Procissão: regras de pontuação

Cada volta da caravana dispara as casas em ordem e soma dois números: **Brilho** (âmbar) e **Fervor** (vermelho). No fim da volta, **Luz = Brilho × Fervor**, e a Luz precisa alcançar o Limiar da Bruma.

### Regras

1. A volta começa na casa 1, logo depois da Fogueira, e termina na casa 16, logo antes dela.
2. Cada casa dispara uma vez por volta, na ordem do caminho. Casa vazia (Trilha) vale +1 Brilho.
3. "+Brilho" e "+Fervor" somam. "×Fervor" multiplica o Fervor acumulado até aquele ponto, então **a ordem importa**: multiplicadores rendem mais perto do fim da volta.
4. Uma Constelação dispara quando a última carta do padrão dispara.
5. "Dispara de novo" e "dispara 2 vezes" repetem o efeito na hora, antes da próxima casa.
6. Covis pausam a Procissão para um combate curto com aparo (abaixo).
7. Na Fogueira, Brilho e Fervor se multiplicam. Luz acima do Limiar vira Excedente; Luz abaixo custa uma Lanterna.

### Exemplo de um trecho de 8 casas

Fervor começa em 1; Escolta da caravana em 3.

| Casa | Carta | O que acontece | Brilho | Fervor |
| --- | --- | --- | --- | --- |
| 1 | Trilha vazia | +1 Brilho | 1 | 1 |
| 2 | Floresta | +6, mais +3 pela Floresta vizinha | 10 | 1 |
| 3 | Floresta | +6, mais +6 pelas duas Florestas vizinhas | 22 | 1 |
| 4 | Floresta | +6, mais +3; Constelação Tríade: ×2 Fervor | 31 | 2 |
| 5 | Rio | +2 Fervor; a próxima casa ganha +4 Brilho | 31 | 4 |
| 6 | Campo de Trigo (já colhido 3 vezes) | +4 de base, +3 da colheita, +4 do Rio | 42 | 4 |
| 7 | Vila | +3 Fervor, +1 pelo Campo de Trigo | 42 | 8 |
| 8 | Covil de Lobos | Dois aparos perfeitos: contra-ataque, a vitória (×1,5) dispara 2 vezes | 42 | 18 |

Luz do trecho: 42 × 18 = **756**. Sem aparar, o Covil vence só pela Escolta (×1,5) e a Luz fica em 42 × 12 = 504.

### Aparo e contra-ataque (inspirado em Clair Obscur)

No Clair Obscur: Expedition 33, aparar todos os golpes de uma sequência inimiga gera um contra-ataque automático ([Automaton](https://automaton-media.com/en/tips/clair-obscur-expedition-33-how-to-get-the-hang-of-dodges-parries-jumps-and-gradient-counters/)). Trazemos isso para os momentos de perigo da estrada:

- **Covis:** ao chegar num Covil, o monstro ataca com 1 a 4 golpes anunciados por brilho e som. Aperte no impacto: **Esquiva** (janela larga, cerca de 250 ms) evita o golpe; **Aparo** (janela curta, cerca de 100 ms) evita e carrega o contra-ataque.
- **Contra-ataque:** aparar todos os golpes vence o Covil mesmo com Escolta menor que a Força, e o efeito de vitória dispara 2 vezes.
- **Sem aparar:** o combate se resolve pela estratégia, Escolta contra Força. O aparo é bônus, nunca requisito.
- **Golpe Dourado:** ataques grandes de Guardiões e do Dragão pedem **Salto** (outro botão). Saltar no tempo certo salva a casa atacada e devolve o golpe com ×1,5 Fervor.
- **Ímpeto:** cada aparo perfeito soma 1 Ímpeto (máximo 5); cada ponto dá +10% de Fervor no fim da volta. Cinco aparos perfeitos seguidos disparam **Desfile Perfeito**: ×2 Fervor.
- **Fintas:** monstros avançados atrasam o golpe para enganar quem aperta cedo; os Marcos da Bruma aumentam as fintas.
- **Acessibilidade:** aparo automático com metade do bônus, janela ajustável e sinais visuais e sonoros. Durante os golpes a velocidade volta a 1x, mesmo com a Procissão acelerada.

## Motor de dopamina

A estrada é calma para montar e explosiva para assistir. Toda volta é tratada como a puxada de uma alavanca: o jogador já fez a aposta ao posicionar as cartas e agora vê o resultado crescer casa a casa.

### Os oito sistemas

1. **A Procissão como caça-níquel.** As casas disparam em sequência, cada uma com número saltando; o ritmo acelera 8% a cada disparo seguido, até 0,06 s por casa.
2. **Escada sonora.** Cada disparo toca a próxima nota de uma escala pentatônica, então qualquer sequência soa bem e uma volta longa vira uma melodia que sobe.
3. **A Fogueira é o medidor.** O Fervor é a chama no centro do tabuleiro: cresce a cada +Fervor e vira coluna de fogo a cada ×Fervor. O jogador vê o multiplicador sem ler números.
4. **Constelações com nome.** Padrões completos congelam a tela por um instante e gritam o nome ("TRÍADE!", "BOSQUE ANTIGO!").
5. **Aparo e Ímpeto.** Momentos de reflexo no meio da estratégia; o Desfile Perfeito é o maior pico da volta.
6. **A explosão final.** Brilho e Fervor voam para o centro e colidem; a Luz explode, a Bruma recua numa onda e o Excedente chove em moedas.
7. **Sorte que se dobra.** Fonte da Fortuna, Moeda de Duas Caras, Cometa: pequenas apostas com jackpot visível, sempre com chances mostradas.
8. **A estrada evolui.** Casas percorridas ficam mais ricas e mudam de aparência: trilha de terra, depois calçada, depois estrada real com lampiões.

### Especificação de impacto

Valores iniciais para o protótipo; ajustar com playtest.

| Evento | Visual | Som | Duração |
| --- | --- | --- | --- |
| Casa dispara | Casa pula 6 px, número sobe | Próxima nota da escada | 0,18 s, acelerando até 0,06 s |
| +Fervor | Chama da Fogueira cresce | Sopro de fogo | 0,2 s |
| ×Fervor | Coluna de fogo, tremida leve de tela | Gongo e nota uma oitava acima | 0,35 s |
| Constelação | Congela, faixa com o nome, cartas do padrão brilham | Coro curto | 0,8 s |
| Aparo perfeito | Clarão branco, faíscas, "PERFEITO" | Metal e sino | 0,15 s em câmera lenta |
| Contra-ataque | Close na escolta golpeando | Tambor e grito | 0,6 s |
| Fim da volta | Brilho e Fervor colidem, número da Luz explode | Acorde maior completo | 1,2 s |
| Bruma recua | Onda de luz varre o tabuleiro e revela a borda | Vento e coral | 1,5 s |
| Excedente | Moedas chovem, uma por Ouro | Tilintar em cascata | 0,1 s por moeda |
| Novo recorde | Faixa dourada "NOVO RECORDE" | Fanfarra | 1 s |

### Velocidade e respeito ao tempo do jogador

- Botões 1x, 2x e 4x, mais "pular para o resultado".
- Os golpes dos Covis sempre voltam para 1x, para o aparo continuar justo.
- Números grandes ganham formato curto ("1,2 mi") e, no modo sem fim, notação científica.

### Momentos de clipe para trailer e GIF

1. Uma carta caindo e se desdobrando em diorama pop-up.
2. Uma volta inteira com a escada sonora subindo e a Fogueira virando coluna de fogo.
3. Um Desfile Perfeito: cinco aparos e o ×2 na tela.
4. A Fonte da Fortuna dando JACKPOT na última casa antes da Fogueira.
5. A Bruma recuando em onda e revelando terreno novo.

## Cartas protótipo

Quarenta cartas em cinco tipos para a demo, cada tipo com uma cor de borda. Na Feira, Comum custa 3 de Ouro, Incomum 5, Rara 8 e Lendária 12. Todos os números são ponto de partida para o balanceamento.

**Anatomia da carta** (exemplo: Bosque de Cogumelos): Brilho e Fervor ficam sempre nos mesmos cantos da carta.

```text
┌──────────────────────────┐
│ Bosque de Cogumelos   (◆)│ ◄── Nome e joia de raridade: a cor da joia mostra Comum, Incomum, Rara ou Lendária
│ ┌──────────────────────┐ │
│ │                      │ │ ◄── Ilustração em pixel art: a mesma arte que se desdobra no diorama pop-up
│ │ ilustração em        │ │
│ │ pixel art            │ │
│ └──────────────────────┘ │ ◄── Borda na cor do tipo: verde, âmbar, vermelho, violeta ou azul; edições ganham brilho
│ TERRENO                  │
│ Esporos: +1 Fervor       │ ◄── Efeito em até duas linhas: sem tooltip, o que está escrito é o que acontece
│ permanente por volta     │
│ (+2)                (+1) │ ◄── Fervor, sempre à direita: vermelho no jogo; soma ou multiplica
└──────────────────────────┘
  ▲
  └── Brilho, sempre à esquerda: âmbar no jogo; sempre soma
```

A carta é lida em um segundo: nome em cima, números nos cantos de baixo, efeito no meio.

### Terrenos (borda verde)

| Carta | Raridade | Brilho | Fervor | Efeito |
| --- | --- | --- | --- | --- |
| Floresta | Comum | +6 | 0 | +3 Brilho por Floresta vizinha |
| Campo de Trigo | Comum | +4 | 0 | Colheita: +1 Brilho permanente sempre que a caravana passa |
| Rio | Comum | 0 | +2 | A próxima casa ganha +4 Brilho nesta volta |
| Montanha | Comum | +15 | −1 | A Bruma nunca devora esta casa |
| Colina dos Ventos | Incomum | +3 | 0 | Se a próxima casa for um Povoado, ela dispara 2 vezes |
| Bosque de Cogumelos | Incomum | +2 | +1 | Esporos: +1 Fervor permanente a cada volta, até +10 |
| Pântano | Incomum | 0 | +1 | Cartas Amaldiçoadas vizinhas disparam 2 vezes |
| Campo de Girassóis | Incomum | +5 | 0 | +8 Brilho por Campo de Trigo vizinho |
| Lago Espelhado | Rara | 0 | 0 | Copia o efeito da casa anterior |

### Povoados (borda âmbar)

| Carta | Raridade | Brilho | Fervor | Efeito |
| --- | --- | --- | --- | --- |
| Vila | Comum | 0 | +3 | +1 Fervor por Campo de Trigo na estrada, até +5 |
| Taverna | Comum | 0 | +2 | +1 Escolta enquanto estiver na estrada |
| Mercado | Comum | 0 | +1 | +2 Ouro quando a caravana passa |
| Arena | Incomum | 0 | +2 | Covis vizinhos ganham +1 golpe, e a vitória deles dispara 2 vezes |
| Templo | Incomum | 0 | 0 | Bênção: a próxima casa dispara 2 vezes |
| Moinho | Incomum | +5 | 0 | Campos de Trigo vizinhos ganham +2 Brilho permanente por volta |
| Farol | Rara | 0 | ×1,25 | Vira ×2 Fervor se for a última casa antes da Fogueira |
| Guilda dos Cartógrafos | Rara | 0 | 0 | +1 carta na mão em todas as Etapas |

### Covis (borda vermelha)

Cada Covil tem Força e um número de golpes. Escolta maior ou igual à Força vence; aparar todos os golpes vence sempre e dispara a vitória 2 vezes.

| Carta | Raridade | Força | Golpes | Vitória | Derrota |
| --- | --- | --- | --- | --- | --- |
| Toca de Goblins | Comum | 1 | 1 | +3 Ouro | −3 Ouro |
| Covil de Lobos | Comum | 2 | 2 | ×1,5 Fervor; a cada volta, Força +1 e mais ×0,25 | Nada acontece |
| Cripta Esquecida | Incomum | 3 | 2 | A casa anterior dispara de novo | −10 Brilho |
| Ninho de Harpias | Incomum | 4 | 3, com fintas | ×2 Fervor | As 2 casas vizinhas não disparam na próxima volta |
| Toca do Mímico | Rara | 5 | 3 | Vira cópia da carta mais forte da estrada até o fim da Etapa | Rouba 1 carta da mão |
| Caverna do Dragão | Lendária | 8 | 4, o último é Golpe Dourado | ×4 Fervor e +10 Ouro | Queima as 2 casas vizinhas, que viram Cinzas |

### Maravilhas (borda violeta)

No máximo uma de cada na estrada.

| Carta | Raridade | Efeito |
| --- | --- | --- |
| Fonte da Fortuna | Incomum | Gira ao ser percorrida: 50% +5 Ouro, 35% ×2 Fervor, 15% JACKPOT ×5 Fervor |
| Círculo de Fadas | Incomum | Casas vizinhas contam como qualquer Terreno para Constelações |
| Estátua do Viajante | Incomum | +1 Fervor permanente a cada Etapa vencida com Excedente acima de 50% |
| Ponte Arco-Íris | Rara | Liga esta casa à casa oposta do laço: quando uma dispara, a outra dispara junto |
| Relógio de Sol | Rara | A primeira casa da volta dispara de novo no fim, antes da Fogueira |
| Obelisco Estelar | Rara | Multiplica o Fervor por 1 + o número de Constelações ativas na volta |
| Árvore-Mundo | Lendária | Cada Floresta da estrada dá ×1,1 Fervor ao disparar |

### Feitiços (borda azul)

Uso único, jogados da mão; não ocupam casa.

| Carta | Raridade | Efeito |
| --- | --- | --- |
| Atalho | Comum | Troca duas casas de lugar |
| Chuva Boa | Comum | Todos os Campos de Trigo ganham +3 Brilho permanente |
| Desbravar | Comum | Limpa uma casa devorada pela Bruma |
| Recrutamento | Comum | +2 Escolta até o fim da Etapa |
| Queimada | Comum | Destrói uma carta da estrada e dá 4 Ouro |
| Eco | Incomum | Uma casa escolhida dispara 2 vezes nas próximas 2 voltas |
| Douração | Incomum | Aplica a edição Dourada a uma carta da estrada |
| Encanto | Incomum | Aplica a edição Encantada a uma carta da estrada |
| Pó de Estrela | Rara | Aplica a edição Estelar a uma carta da estrada |
| Pacto da Bruma | Rara | A próxima volta vale ×3; se falhar o Limiar, perde 2 Lanternas |

### Baralhos iniciais

- **Mira (12 cartas):** 4 Florestas, 3 Campos de Trigo, 2 Vilas, 1 Rio, 1 Covil de Lobos, 1 Atalho.
- **Bento (12 cartas):** 3 Mercados, 2 Campos de Trigo, 2 Florestas, 2 Vilas, 1 Taverna, 1 Toca de Goblins, 1 Fonte da Fortuna.

## Constelações, edições e amuletos

Três camadas por cima das cartas: padrões na estrada (Constelações), versões especiais de uma carta (edições) e itens passivos da run (amuletos).

### Constelações da demo

Cada uma dispara uma vez por volta e grita o próprio nome.

| Constelação | Padrão na estrada | Bônus |
| --- | --- | --- |
| Tríade | 3 cartas iguais seguidas | ×2 Fervor |
| Bosque Antigo | 4 Florestas seguidas | Cada Floresta do padrão dispara 2 vezes |
| Rota Comercial | Vila, Mercado e Vila em sequência | +10 Ouro e +5 Fervor |
| Arco-Íris | 5 Terrenos diferentes seguidos | ×3 Fervor |
| Caçada | 3 Covis vencidos na mesma volta | ×2 Fervor e +1 Escolta permanente |
| Estrada Completa | Nenhuma casa vazia ou devorada | ×2 Fervor no fim da volta |

### Edições

Cada edição tem um brilho próprio na carta e no diorama.

| Edição | Efeito ao disparar | Como conseguir |
| --- | --- | --- |
| Dourada | +3 Ouro | Feitiço Douração, eventos |
| Encantada | +4 Fervor | Feitiço Encanto, baú do Guardião |
| Estelar | ×1,5 Fervor | Pó de Estrela, evento Cometa |
| Amaldiçoada | Dispara 2 vezes, mas some depois de 3 voltas | Eventos da Bruma, Pântano |

### Amuletos da demo

Itens passivos comprados na Feira ou ganhos de Guardiões; até 5 por run.

| Amuleto | Raridade | Efeito |
| --- | --- | --- |
| Bússola de Latão | Comum | +1 redesenho por Etapa |
| Lanterna Eterna | Comum | +1 Lanterna máxima |
| Mapa Rasgado | Comum | Casas vazias dão +3 Brilho |
| Broquel de Cobre | Comum | Janela de aparo 30% maior |
| Bota de Sete Léguas | Incomum | A cada 3 Etapas, a caravana dá uma volta extra |
| Dado do Contrabandista | Incomum | Rerolls na Feira custam 1 Ouro |
| Cantil do Peregrino | Incomum | +1 Fervor permanente a cada volta sem falhar o Limiar; zera ao falhar |
| Moeda de Duas Caras | Incomum | No início de cada volta: 50% de ×2 Fervor, 50% de ×0,5 Fervor |
| Tambor de Guerra | Rara | Cada aparo perfeito dá +2 Fervor na hora |
| Sino da Caravana | Rara | Toda Constelação dispara 2 vezes |
| Coroa do Rei-Mendigo | Lendária | ×1 Fervor extra a cada 10 Ouro guardado |
| Coração do Cometa | Lendária | Uma vez por volta, a casa com mais Brilho dispara 3 vezes |

## Guias jogáveis

Cada Guia muda o baralho inicial e uma regra da run. A demo traz dois; o terceiro aparece bloqueado na tela de escolha, como isca para a lista de desejos.

### Na demo

- **Mira, a Cartógrafa (equilibrada).** Casas vazias dão +2 Brilho em vez de +1. Habilidade: uma vez por Etapa, devolve uma carta da estrada para a mão. Ensina o jogo sem punir.
- **Bento Ouro-Fino, o Mercador (economia).** Mercados dão +1 Fervor extra. Juros: no fim de cada Etapa, +1 Ouro a cada 5 guardados, até +5. Desbloqueio: vencer a primeira Etapa com Mira.

### No jogo completo

| Guia | Estilo | Regra própria | Desbloqueio |
| --- | --- | --- | --- |
| Sálvia, a Druida | Terrenos que crescem | Todo Terreno ganha +1 Brilho permanente por volta; Constelações de Terreno valem ×1,5 | Completar Bosque Antigo 5 vezes |
| Rurik, o Caçador | Covis e aparo | Escolta inicial 6; janela de aparo 50% maior; Covis vencidos deixam Troféus (+1 Fervor permanente) | Vencer 30 Covis |
| Estela, a Astróloga | Constelações | Vê as 3 próximas cartas do baralho; começa com Obelisco Estelar | Ativar 4 Constelações numa só volta |
| Corvo, o Profeta da Bruma | Risco e maldição | Começa com 2 Lanternas, mas todo Fervor final vale ×1,5; cartas Amaldiçoadas não somem | Vencer o Guardião com 1 Lanterna restante |

## Região da demo: Vale das Lanternas

Campos de trigo, florestas baixas e vilas com lampiões, cercados por Bruma azulada. São cinco Etapas e um Guardião; uma run completa leva de 25 a 35 minutos. A caravana tem 3 Lanternas: falhar um Limiar apaga uma e faz a Bruma devorar a casa mais fraca da estrada.

### Limiares da Bruma

| Etapa | Limiar (Luz) | Ouro base | O que acontece |
| --- | --- | --- | --- |
| 1 | 100 | 3 | Tutorial embutido: só Terrenos na mão |
| 2 | 300 | 3 | Primeira Feira completa |
| 3 | 800 | 4 | Primeiro evento possível |
| 4 | 2.000 | 4 | Covis aparecem na oferta da Feira |
| 5 | 4.500 | 5 | A Feira oferece uma carta Rara garantida |
| Guardião | 8.000 | 8 + baú | Regras do Espantalho Faminto |

**Economia:** a run começa com 4 Ouro. O Excedente dá +1 Ouro a cada 25% acima do Limiar, até +5. Na Feira: 3 cartas e 2 amuletos à venda; reroll por 2 Ouro (+1 a cada uso); remover uma carta do baralho por 4; melhorar uma carta (+50% nos números) por 5.

### Eventos entre Etapas

| Evento | Chance | Efeito |
| --- | --- | --- |
| Cometa | 1 em 8 | Na próxima volta, todas as edições valem em dobro |
| Caravana Perdida | 1 em 6 | Escolha: uma carta Rara ou 8 Ouro |
| Bruma Espessa | 1 em 6 | Limiar +20%, mas o Excedente vale o dobro |
| Mercador Errante | 1 em 8 | Feira extra com um amuleto pela metade do preço |

### Guardião: o Espantalho Faminto

- **Golpe Dourado:** a cada volta, ataca o Campo de Trigo com mais Brilho. Saltar no tempo certo salva a casa e devolve o golpe com ×1,5 Fervor; errar faz a casa virar Bruma.
- **Revoada de Corvos:** três golpes rápidos em casas aleatórias; cada aparo perfeito soma Ímpeto.
- **Recompensa:** baú com 1 de 3 amuletos Raros, +8 Ouro e acesso à Estrada Sem Fim da demo (até a Etapa 15, com ranking).

## Meta-progressão e dificuldade

Nada de poder permanente comprado entre runs: o que se ganha é variedade (cartas, Guias, amuletos) e desafio. Assim uma vitória sempre vem da run, e o ranking continua justo.

### Atlas

Um livro com todas as cartas, amuletos e Constelações; o que ainda não foi visto aparece como silhueta. Completar páginas libera cartas novas na Feira e ilustrações do mundo.

### Desbloqueios da demo

| Desbloqueio | Condição |
| --- | --- |
| Bento Ouro-Fino | Vencer a Etapa 1 com Mira |
| Arena, Templo e Moinho na Feira | Vencer a Etapa 3 pela primeira vez |
| Caverna do Dragão na Feira | Vencer 15 Covis no total |
| Pó de Estrela e Pacto da Bruma | Completar 3 Constelações diferentes |
| Árvore-Mundo | Completar Bosque Antigo 3 vezes |
| Marco da Bruma 1 | Vencer o Espantalho Faminto |
| Estrada Sem Fim | Vencer o Espantalho Faminto |

### Marcos da Bruma (dificuldade crescente)

Cada Marco soma o modificador dele aos anteriores. A demo vai até o Marco 3.

| Marco | Modificador |
| --- | --- |
| 1 | Limiares 15% maiores |
| 2 | A run começa com 1 casa devorada pela Bruma |
| 3 | Preços da Feira +1 Ouro |
| 4 | Monstros com mais fintas |
| 5 | Começa com 2 Lanternas |
| 6 | O Excedente rende metade do Ouro |
| 7 | Guardiões ganham uma regra extra |
| 8 | A Bruma devora uma casa a cada 3 voltas |

### Rota do Dia e Rota da Semana

Uma semente igual para todos, uma tentativa valendo ranking. Na demo, a Rota da Semana troca toda segunda-feira e dá motivo para voltar durante o Next Fest.

## Direção de arte, áudio e referências gráficas

O tabuleiro é um diorama de pixel art em 3D flutuando na Bruma, iluminado pela Fogueira no centro. É o mesmo estilo do Last Night, aplicado a uma mesa de jogo viva.

### Pilares visuais

1. **Diorama na Bruma.** Ilha quadrada de terreno low-poly com texturas em pixel; sprites 2D para caravana, monstros e prédios; câmera isométrica que gira 90° e desfoque de profundidade nas bordas.
2. **Carta pop-up.** A carta voa da mão, bate na casa e se desdobra em diorama como um livro pop-up, em 0,4 s. É a assinatura visual do jogo.
3. **Luz quente contra Bruma fria.** Âmbar e laranja na estrada e na Fogueira; azul-violeta dessaturado na Bruma. Quanto mais a estrada é percorrida, mais quente ela fica.
4. **A estrada envelhece bem.** Trilha de terra, calçada, estrada real com lampiões: cada nível de casa tem um visual.
5. **Caravana viva.** Carroça, animais de tração e escolta com animações curtas de reação: comemoram Constelações, se assustam com Covis.

### Cartas e interface

- Moldura vertical de tarô, ilustração em pixel art, borda colorida por tipo: verde (Terreno), âmbar (Povoado), vermelho (Covil), violeta (Maravilha) e azul (Feitiço).
- Brilho e Fervor sempre nos mesmos cantos e cores, para leitura sem tooltip; joia de raridade no topo; edições com shader de brilho próprio.
- Interface de papel envelhecido e tinta, com números grandes e grossos na hora da pontuação.

### Áudio

- Escada sonora pentatônica na Procissão; cada tipo de carta tem um timbre (flauta para Terreno, alaúde para Povoado, tambor para Covil, harpa para Maravilha, sino para Feitiço).
- A trilha ganha camadas conforme o Fervor sobe: base calma, percussão no ×2, coro acima de ×10.
- Golpes dos Covis com aviso sonoro claro antes do impacto, para quem apara pelo ouvido.

### Referências gráficas

| Referência | O que levar |
| --- | --- |
| [Octopath Traveler II](https://store.steampowered.com/app/1971650/OCTOPATH_TRAVELER_II/) | Pixel art com cenário 3D (HD-2D), luz volumétrica e profundidade de campo |
| [A Short Hike](https://store.steampowered.com/app/1055540/A_Short_Hike/) | 3D em baixa resolução, aconchegante e legível |
| [Dorfromantik](https://store.steampowered.com/app/1455840/Dorfromantik/) | Prazer de encaixar peças que montam um diorama |
| [Loop Hero](https://store.steampowered.com/app/1282730/Loop_Hero/) | Laço legível e cartas que viram o mundo |
| [Balatro](https://store.steampowered.com/app/2379780/Balatro/) | Contagem de pontos com impacto, números que crescem na tela |
| [Inscryption](https://store.steampowered.com/app/1092790/Inscryption/) | Cartas como objetos físicos sobre a mesa |
| [Clair Obscur: Expedition 33](https://automaton-media.com/en/tips/clair-obscur-expedition-33-how-to-get-the-hang-of-dodges-parries-jumps-and-gradient-counters/) | Avisos claros de golpe, aparo e contra-ataque com peso |
| [Luck be a Landlord](https://store.steampowered.com/app/1404850/Luck_be_a_Landlord/) | Sinergias de vizinhança fáceis de ler |
| Livros pop-up (referência física) | Dobras de papel e camadas para a animação das cartas |

### Imagens de referência provisórias

Geradas com IA só para ilustrar o clima do jogo. Estão artificiais e não definem layout final: servem de guia de atmosfera para a implementação, e a interface ainda precisa de várias melhorias de usabilidade. Nenhuma delas entra no jogo nem na página da Steam.

**1. Carta se desdobrando em diorama**

![Carta de Floresta caindo na casa e se desdobrando em diorama pop-up, em três quadros](referencias/1_carta_desdobrando.jpg)

- **Manter:** os três tempos (impacto, desdobra, diorama pronto) e o diorama com lampião no fim.
- **Corrigir:** a moldura precisa da borda verde de Terreno e dos números de Brilho e Fervor; o impacto inteiro dura no máximo 0,4 s.

**2. Tabuleiro em volta da Fogueira**

![Tabuleiro quadrado flutuando na Bruma, com casas em volta de uma grande fogueira central e a caravana na estrada](referencias/2_tabuleiro_fogueira.jpg)

- **Manter:** laço quadrado em volta da Fogueira, ilha flutuando na Bruma roxa, Lanternas no canto superior direito, mão de cartas embaixo.
- **Corrigir:** as casas variam de tamanho e não ficam claras; o laço precisa de 16 casas iguais e numeradas. Faltam os contadores de Brilho e Fervor, as cartas da mão estão pequenas e sem números, e a bússola não tem função.

**3. A Procissão pontuando**

![Caravana passando pela estrada enquanto as casas soltam números dourados, moedas voam e a Fogueira vira uma coluna de fogo](referencias/3_procissao_pontuando.jpg)

- **Manter:** números saltando das casas, coluna de fogo na Fogueira, moedas voando: é a energia certa.
- **Corrigir:** efeitos demais ao mesmo tempo apagam a ordem de leitura. Os números devem aparecer em sequência, só na casa ativa; Brilho em âmbar e Fervor em vermelho, com os totais sempre visíveis.

**4. Aparo contra o Covil de Lobos**

![Guarda da caravana erguendo o escudo e aparando o salto de um lobo que sai da caverna, com um clarão branco](referencias/4_aparo_covil_lobos.jpg)

- **Manter:** clarão branco do aparo perfeito, anel de aviso no chão, barra de Ímpeto no topo.
- **Corrigir:** os corações devem ser as Lanternas do jogo; o anel de aviso precisa encolher até o momento do impacto para marcar o tempo do aparo; o close de câmera dura menos de 1 segundo.

### Notas para a implementação

- Usar o repositório do The Last Hotel como referência de como montar os gráficos: câmera, iluminação e a combinação de pixel art com 3D.
- Sprites de caravana, monstros e efeitos em Aseprite, com paleta limitada e exportados como sprite sheets.
- Terreno, construções e peças do tabuleiro como objetos 3D low-poly com texturas em pixel, encaixados nas casas.
- Priorizar legibilidade: a casa ativa, os números e os totais sempre ganham do efeito visual.

## Escopo da demo e métricas

A demo é uma Região completa, curta o bastante para terminar numa sessão e funda o bastante para pedir uma segunda run. Ela vai ao Steam Next Fest de 14 a 21 de junho de 2027.

### Conteúdo: demo e jogo completo

| Item | Demo | Jogo completo |
| --- | --- | --- |
| Regiões | 1 | 4 |
| Etapas por run | 6 (5 + Guardião) | 24 |
| Casas na estrada | 16 | 16, crescendo até 28 |
| Guias | 2 (+1 bloqueado à vista) | 6 |
| Cartas | 40 | 150 ou mais |
| Amuletos | 12 | 50 ou mais |
| Constelações | 6 | 15 ou mais |
| Guardiões | 1 | 4 |
| Marcos da Bruma | 3 | 8 |
| Modos | Jornada, Estrada Sem Fim até a Etapa 15, Rota da Semana | Jornada, Estrada Sem Fim, Rota do Dia, desafios |
| Tempo de jogo | 25 a 35 min por run; 2 a 4 h de conteúdo | 30 h ou mais |

### Requisitos técnicos da demo

- Salvar no meio da run, controle completo e verificação para Steam Deck.
- Os nove idiomas da ficha técnica desde o primeiro dia.
- Tela final com botão de lista de desejos e prévia das próximas Regiões.
- Telemetria anônima das métricas abaixo.

### Metas sugeridas para a demo

| Métrica | Meta |
| --- | --- |
| Mediana de tempo de jogo | 60 minutos ou mais |
| Jogadores que chegam ao Guardião | 40% ou mais |
| Jogadores que começam uma segunda run | 60% ou mais |
| Aparos perfeitos sobre o total de golpes | Entre 30% e 60%; fora disso, ajustar a janela |
| Uso de 2x ou 4x | Acompanhar; uso alto indica Procissão lenta demais |
| Etapa em que mais se perde | Não pode ser a 1 nem a 2 |

## Expansão: jogo completo e pós-lançamento

Tudo na demo foi pensado para crescer sem refazer sistemas: novas Regiões trazem uma mecânica cada, a estrada ganha 4 casas por Região, e cartas, amuletos e Guias entram como conteúdo.

### Regiões do jogo completo

| Região | Tema | Mecânica nova | Guardião |
| --- | --- | --- | --- |
| Vale das Lanternas | Campos, florestas, vilas | Base do jogo e aparo | O Espantalho Faminto: devora Campos de Trigo |
| Pântano dos Sussurros | Juncos, névoa densa, cartas Amaldiçoadas | Maldições que pagam muito e somem | A Rainha dos Juncos: inverte o sentido da caravana a cada volta |
| Montanhas de Cinza | Minas, forjas, covis fortes | Golpes com fintas e Covis de Força alta | O Ferreiro Gigante: funde duas casas vizinhas a cada volta |
| O Farol do Fim | Ruínas à beira do mundo | Casas que somem e voltam | A Mãe-Bruma: o Limiar sobe durante a própria volta |

### Depois do lançamento

- **Atualizações gratuitas:** Região de inverno, dois Guias novos, Constelações e eventos sazonais, no ritmo das atualizações do Ball x Pit.
- **DLC pago (US$ 2,99 a 4,99):** *Rotas do Mar*, em que a caravana vira navio, com casas de água, ilhas e piratas que atacam em ondas para aparar; *Estrada Subterrânea*, uma segunda camada de casas que dispara depois da superfície.
- **Duelo de Estradas:** modo assíncrono em que dois jogadores constroem na mesma semente e as Procissões são comparadas lado a lado.
- **Colaborações:** cartas convidadas de outros jogos independentes, como Balatro fez com dezenas de parceiros.
- **Plataformas:** Switch 2 e celular depois do PC; a interface de cartas e o laço funcionam bem na tela vertical.

## Riscos e perguntas abertas

O maior risco é parecer "Loop Hero em 3D"; a resposta é deixar a Procissão explosiva e o pop-up das cartas no centro de todo material de divulgação.

| Risco | Como reduzir |
| --- | --- |
| Comparação direta com Loop Hero | Vender como "Loop Hero encontra Balatro"; mostrar pontuação e aparo nos primeiros 5 segundos de trailer |
| Procissão longa ou repetitiva | Ritmo que acelera, 2x e 4x, pular para o resultado; medir uso de 4x na demo |
| Aparo afastar quem quer só estratégia | Aparo sempre opcional, aparo automático com metade do bônus, janela ajustável |
| Tabuleiro ilegível com 16 a 28 casas | Câmera com zoom, destaque da casa ativa, números sempre nos mesmos cantos da carta |
| Números fora de controle | Simulador de runs automáticas para balancear Limiares antes de cada playtest |
| Custo de arte de 40 dioramas pop-up | Kit modular de peças 3D por tipo; sprites reaproveitados com variação de cor e edição |
| Nome indisponível como marca | Checar INPI e USPTO antes do anúncio; manter Lanternway como reserva |

### Perguntas abertas

- Motor e reaproveitamento de código do Last Night.
- Quantas pessoas trabalham na demo e em qual ritmo.
- Se a estrada da Região 1 continua inteira ao entrar na Região 2 ou se o jogador escolhe quais cartas levar.

## Fontes

- [Automaton: esquiva, aparo, salto e contra-golpes em Clair Obscur: Expedition 33](https://automaton-media.com/en/tips/clair-obscur-expedition-33-how-to-get-the-hang-of-dodges-parries-jumps-and-gradient-counters/)
- [Cardtographer na Steam](https://store.steampowered.com/app/3460540) (conflito de nome)
- [Wayfarer's Deck no itch.io](https://itch.io/c/1102976/encounter-decks) (conflito de nome)
- [Octopath Traveler II na Steam](https://store.steampowered.com/app/1971650/OCTOPATH_TRAVELER_II/)
- [A Short Hike na Steam](https://store.steampowered.com/app/1055540/A_Short_Hike/)
- [Dorfromantik na Steam](https://store.steampowered.com/app/1455840/Dorfromantik/)
- [Loop Hero na Steam](https://store.steampowered.com/app/1282730/Loop_Hero/)
- [Inscryption na Steam](https://store.steampowered.com/app/1092790/Inscryption/)
- Dados de mercado, preço e calendário do Next Fest: ver o briefing anterior.
