-- Gera assets/sprites/goblin.aseprite e assets/sprites/goblin_sheet.png: o goblin da Toca de Goblins
-- (verde, orelhas grandes, olhos amarelos, lança). Quadros de 20x20, pés terminando na linha 18.
--
-- Uso: /Applications/Aseprite.app/Contents/MacOS/aseprite -b --script tools/goblin_sprite.lua
-- Linhas: 0 parado (2)  1 ataque (3)  2 ferido (1)

local RAIZ = app.fs.currentPath
local M = dofile(app.fs.joinPath(RAIZ, "tools/sprite_comum.lua"))

local PALETA = {
  O = "1c1520",
  G = "6fa04a", g = "4a7a32",  -- pele
  R = "ffd23f",                -- olhos
  W = "f2ead6",                -- dentes
  B = "7b5232", b = "4e3322",  -- túnica
  k = "2a2026",
  S = "c8c8d4", s = "8a8a9a",  -- ponta da lança
  w = "8a5a36",                -- cabo
}

local P = {}
local peca = M.peca

P.corpo = peca("corpo", 1, 3, {
  "................",
  "OO....OOOO....OO",
  "OGO..OGGGGO..OGO",
  ".OGOOGGGGGGOOGO.",
  "..OGGGRGGRGGGO..",
  "..OGGGGGGGGGGO..",
  "...OGGOWWOGGO...",
  "....OOGGGGOO....",
  "...ObbBBBBbbO...",
  "..ObBBBBBBBBbO..",
  "..ObBBBBBBBBbO..",
  "...ObbbbbbbbO...",
  "....OGGO.OGGO...",
  "....OkkO.OkkO...",
  "....OOOO.OOOO...",
})
P.lanca = peca("lanca", 15, 1, {
  ".O.",
  "OSO",
  "OSO",
  "OsO",
  ".O.",
  "OwO",
  "OwO",
  "OGO",
  "OwO",
  "OwO",
  "OwO",
  "OwO",
  "OwO",
  "OwO",
  ".O.",
})

M.montar{
  ase = app.fs.joinPath(RAIZ, "assets/sprites/goblin.aseprite"),
  png = app.fs.joinPath(RAIZ, "assets/sprites/goblin_sheet.png"),
  w = 20, h = 20, paleta = PALETA, camadas = { "corpo", "lanca" }, pecas = P,
  anims = {
    { tag = "parado", ms = 380, quadros = {
      { { "corpo", 0, 0 }, { "lanca", 0, 0 } }, { { "corpo", 0, 1 }, { "lanca", 0, 1 } } } },
    { tag = "ataque", ms = { 120, 160, 200 }, quadros = {
      { { "corpo", 1, 0 }, { "lanca", 1, -2 } },
      { { "corpo", -1, 1 }, { "lanca", -4, 2 } },
      { { "corpo", 0, 0 }, { "lanca", 0, 0 } } } },
    { tag = "ferido", ms = 300, quadros = { { { "corpo", -1, 0 }, { "lanca", -1, 0 } } } },
  },
  colunas = 4,
}
