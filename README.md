# Roadmancer

*Cartas que Viram Caminho.* Desenhe a estrada com cartas, veja a caravana transformar cada passo em luz e
apare os monstros no tempo certo. Roguelike de construção de estrada com pontuação em cadeia, em pixel art
num diorama 3D. Godot 4.7.

- GDD: [`docs/GDD.md`](docs/GDD.md) · decisões depois do GDD: [`docs/DECISOES.md`](docs/DECISOES.md)
- Como o projeto está montado (para quem programa, inclusive o Claude): [`CLAUDE.md`](CLAUDE.md)

## Jogar

Abra a pasta no Godot 4.7 e rode (F5). No menu, escolha a jornada com a Mira.

- Clique numa carta da mão e depois numa casa da estrada (botão direito na carta: redesenhar).
- PARTIR (ou Enter) começa a Procissão. 1x, 2x e 4x mudam a velocidade; PULAR vai para o resultado.
- Nos Covis: Espaço (ou clique) no momento do impacto apara; W salta o Golpe Dourado.
- Q e E giram a câmera; a roda do mouse dá zoom.

## O que já tem (base v0.1)

- As regras da Procissão com as 40 cartas, 12 amuletos, 6 Constelações e 4 edições do GDD, testadas.
- O tabuleiro em diorama: ilha flutuando na Bruma, 16 casas, a Fogueira que mede o Fervor, a caravana.
- As cartas desdobrando em pop-up, a escada sonora, o aparo com anel de aviso, a Feira, as 5 Etapas e o
  Guardião, as Lanternas e o desbloqueio do Corvin.
- Um simulador de runs para balancear os Limiares.
