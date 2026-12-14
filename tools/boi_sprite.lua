-- Gera assets/sprites/boi.aseprite e assets/sprites/boi_sheet.png: o boi que puxa a carroça (de lado,
-- olhando para a direita; a esquerda é o mesmo quadro espelhado). Manta vermelha da caravana nas costas e
-- a canga de madeira no pescoço. Quadros de 32x24, pés terminando na linha 22.
--
-- Uso: /Applications/Aseprite.app/Contents/MacOS/aseprite -b --script tools/boi_sprite.lua
-- Linhas: 0 andar_frente (4)  1 andar_costas (4)  2 parado_frente (2)  3 parado_costas (2)
-- (de lado, frente e costas são o mesmo desenho por enquanto)

local RAIZ = app.fs.currentPath
local M = dofile(app.fs.joinPath(RAIZ, "tools/sprite_comum.lua"))

local PALETA = {
  O = "1c1520",
  b = "5e3d27", B = "8a5a36", L = "c79a68",  -- pelo
  R = "b8402e",                              -- manta
  H = "efe4cc", h = "bfae8e",                -- chifres
  N = "d99a7e",                              -- focinho
  k = "2a2026",                              -- cascos
  w = "7b5232",                              -- canga
}

local P = {}
local peca = M.peca

P.corpo = peca("corpo", 2, 6, {
  "...................O...O....",
  "..................OhO.OhO...",
  "......OOOOOOOOOOOOOHHOHHO...",
  ".....ObbRRRRRRRBBBBBOBBBBBO.",
  "....ObbBRRRRRRRBBBBBBOBOBBBO",
  "...OObbBBLLLLLLBBBBBBBOBBBNO",
  "..O.ObbBBLLLLLLBBBBBBBBOBNNO",
  "..O.ObbbBBBBBBBBBBBBBBBOONNO",
  "..O.ObbbbBBBBBBBBBBBBBbbOOO.",
  "..O..ObbbbbbbbbbbbbbbbbO....",
  "..OO..OOOOOOOOOOOOOOOOO.....",
})
P.canga = peca("canga", 18, 6, {
  "OOOOO",
  "OwwwO",
  "OOOOO",
})
P.pernas = peca("pernas", 2, 17, {
  ".......ObOObO.....ObOObO....",
  ".......ObOObO.....ObOObO....",
  ".......ObOObO.....ObOObO....",
  ".......OkOOkO.....OkOOkO....",
  ".......OOOOOO.....OOOOOO....",
})
P.pernas_a = peca("pernas", 2, 17, {
  ".......ObOObO.....ObOObO....",
  ".......ObOObO.....ObOObO....",
  "........ObOObO...ObOObO.....",
  "........OkOOkO...OkOOkO.....",
  "........OOOOOO...OOOOOO.....",
})
P.pernas_b = peca("pernas", 2, 17, {
  ".......ObOObO.....ObOObO....",
  ".......ObOObO.....ObOObO....",
  "......ObOObO.......ObOObO...",
  "......OkOOkO.......OkOOkO...",
  "......OOOOOO.......OOOOOO...",
})

local function q(pernas, dy)
  return { { pernas, 0, 0 }, { "corpo", 0, dy }, { "canga", 0, dy } }
end

local andar = { q("pernas_a", 0), q("pernas", -1), q("pernas_b", 0), q("pernas", -1) }
local parado = { q("pernas", 0), q("pernas", 1) }

M.montar{
  ase = app.fs.joinPath(RAIZ, "assets/sprites/boi.aseprite"),
  png = app.fs.joinPath(RAIZ, "assets/sprites/boi_sheet.png"),
  w = 32, h = 24, paleta = PALETA, camadas = { "pernas", "corpo", "canga" }, pecas = P,
  anims = {
    { tag = "andar_frente", ms = 150, quadros = andar },
    { tag = "andar_costas", ms = 150, quadros = andar },
    { tag = "parado_frente", ms = 600, quadros = parado },
    { tag = "parado_costas", ms = 600, quadros = parado },
  },
  colunas = 4,
}
