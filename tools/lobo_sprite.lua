-- Gera assets/sprites/lobo.aseprite e assets/sprites/lobo_sheet.png: o lobo do Covil de Lobos (de lado,
-- olhando para a direita; pelo cinza-violeta da Bruma, olho vermelho, rabo erguido). Quadros de 32x24,
-- pés terminando na linha 22. O clarão do aparo e o golpe são feitos pelo shader (SpriteMundo.clarao).
--
-- Uso: /Applications/Aseprite.app/Contents/MacOS/aseprite -b --script tools/lobo_sprite.lua
-- Linhas: 0 parado (2)  1 salto (3: agacha, salta, cai)  2 ferido (1)

local RAIZ = app.fs.currentPath
local M = dofile(app.fs.joinPath(RAIZ, "tools/sprite_comum.lua"))

local PALETA = {
  O = "1c1520",
  G = "8c86a0", g = "5a5470", S = "b4aec4",  -- pelo
  R = "ff4030",                              -- olho
  W = "f2ead6",                              -- dentes
  k = "2a2026",                              -- patas
}

local P = {}
local peca = M.peca

P.corpo = peca("corpo", 2, 6, {
  ".....................O..O...",
  "....................OSOOSO..",
  "OO.................OSSSSSO..",
  "OGO....OOOOOOOOOOOOSSSRSSO..",
  ".OGO..OGGGGGGGGGGGGGSSSSSSSO",
  "..OGOOGGGGGGGGGGGGGGSSSSSSkO",
  "...OGGGGGGGGGGGGGGGGSSOWWWO.",
  "....OgGGGGGGGGGGGGGGSSSOOO..",
  "....OggGGGGGGGGGGGGgSSO.....",
  ".....OggggggggggggggO.......",
  "......OOOOOOOOOOOOOO........",
})
P.pernas = peca("pernas", 2, 17, {
  "......OggOggO..OggOggO......",
  "......OggOggO..OggOggO......",
  "......OggOggO..OggOggO......",
  "......OkkOkkO..OkkOkkO......",
  "......OOOOOOO..OOOOOOO......",
})
P.pernas_salto = peca("pernas", 2, 17, {
  "......OggO........OggO......",
  ".....OggO..........OggO.....",
  "....OggO............OggO....",
  "...OkkO..............OkkO...",
  "...OOO................OOO...",
})
P.pernas_agachado = peca("pernas", 2, 19, {
  "......OggOggO..OggOggO......",
  ".....OkkOkkO..OkkOkkO.......",
  ".....OOOOOOO..OOOOOOO.......",
})

M.montar{
  ase = app.fs.joinPath(RAIZ, "assets/sprites/lobo.aseprite"),
  png = app.fs.joinPath(RAIZ, "assets/sprites/lobo_sheet.png"),
  w = 32, h = 24, paleta = PALETA, camadas = { "pernas", "corpo" }, pecas = P,
  anims = {
    { tag = "parado", ms = 420, quadros = {
      { { "pernas", 0, 0 }, { "corpo", 0, 0 } }, { { "pernas", 0, 0 }, { "corpo", 0, 1 } } } },
    { tag = "salto", ms = { 160, 200, 160 }, quadros = {
      { { "pernas_agachado", 0, 0 }, { "corpo", 0, 2 } },
      { { "pernas_salto", 0, -3 }, { "corpo", 0, -3 } },
      { { "pernas", 0, 0 }, { "corpo", 0, 0 } } } },
    { tag = "ferido", ms = 300, quadros = { { { "pernas", -2, 0 }, { "corpo", -2, 1 } } } },
  },
  colunas = 4,
}
