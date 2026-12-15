# Arte de origem da equipe

As folhas e os arquivos do Aseprite que a equipe fez (personagens, monstros e os bustos dos guias). O jogo
não lê esta pasta (`.gdignore`): `tools/pixel/importar.lua` converte tudo para `assets/sprites/`, no formato
do jogo (uma fila de quadros e um `.json` com as animações).

- `sprites/`: 11 personagens em folhas de 8x8 (idle e move em direita, frente, costas e esquerda), o
  `roadmancer.json` (células, pivô, tempos) e os `.aseprite` editáveis. Ver `sprites/LEIA-ME.txt`.
- `bustos/`: os retratos animados de Mira, Corvin e Morwen (64x64, 32 quadros a 100 ms).

Editou no Aseprite? Exporte a folha de novo para `sprites/spritesheets/` (ou `bustos/PNG/`) e rode
`aseprite -b --script tools/pixel/importar.lua`.

Estas são a referência de estilo para todos os outros personagens e monstros do jogo.
