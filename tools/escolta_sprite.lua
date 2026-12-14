-- Gera assets/sprites/escolta.aseprite e a sprite sheet assets/sprites/escolta_sheet.png: o guarda que
-- escolta a caravana (capacete de aço, capa vermelha, escudo com a estrela dourada; referência:
-- docs/referencias/4_aparo_covil_lobos.jpg). Chibi, quadros de 24x32, pés terminando na linha 30, contorno
-- escuro, luz de cima à esquerda.
--
-- Uso (na raiz do projeto):
--   /Applications/Aseprite.app/Contents/MacOS/aseprite -b --script tools/escolta_sprite.lua
--
-- Linhas da sprite sheet (8 colunas):
--   0 andar_frente (4)   1 andar_costas (4)   2 parado_frente (2)   3 parado_costas (2)
--   4 aparo (3: o escudo sobe, o impacto, segura)   5 ataque (3: prepara, estocada, volta)
--   6 comemora (2: a espada no alto, um pulinho)   7 susto (2)
-- "Frente" olha para baixo e para a direita da tela; "costas", para cima e para a direita. A esquerda é o
-- mesmo quadro espelhado (SpriteMundo.espelhar).

local RAIZ = app.fs.currentPath
local M = dofile(app.fs.joinPath(RAIZ, "tools/sprite_comum.lua"))

local PALETA = {
  O = "1c1520",                               -- contorno
  S = "d4d4de", s = "9a9aaa", t = "5c5c6e",   -- aço (capacete, ombreiras, lâmina)
  P = "f0b98a", p = "c98a62",                 -- pele
  R = "d8452f", r = "922c22",                 -- capa vermelha
  B = "8a5a36", b = "5a3a24",                 -- couro
  Y = "f0c64a",                               -- ouro (fivela, estrela, guarda da espada)
  K = "3d3450", k = "2a2026",                 -- calça e botas
  W = "f4efe4",                               -- brilho
  g = "6d7f9c",                               -- face do escudo
}

local P = {}
local peca = M.peca

---------------------------------------------------------------- DE FRENTE
P.corpo = peca("corpo", 6, 5, {
  "....OOOO....",
  "...OSSSsO...",
  "..OSSSSSsO..",
  "..OSSSSSsO..",
  ".OttttttttO.",
  "..OPPtPPpO..",
  "..OPOtPOpO..",
  "..OPPPPPpO..",
  "...OppppO...",
  "..OrbBBbrO..",
  ".OSSBBBBssO.",
  "OrSsBYYBstrO",
  "OrRBBBBBBRrO",
  "OrRBbbbbBRrO",
  "OrRbYYYYbRrO",
  "OrRBBBBBBRrO",
  "OrRBBbBBBRrO",
  ".OrrOOOOrrO.",
})
P.pernas = peca("pernas", 6, 23, {
  "...OKKOKKO..",
  "...OKKOKKO..",
  "...OKKOKKO..",
  "...OKKOKKO..",
  "...ObbObbO..",
  "..ObbbObbbO.",
  "..OOOO.OOOO.",
})
P.pernas_a = peca("pernas", 6, 23, {
  "...OKKOKKO..",
  "...OKKOKKO..",
  "...OKKOKKO..",
  "...ObbOKKO..",
  "..ObbbObbO..",
  "..OOOOObbbO.",
  "......OOOO..",
})
P.pernas_b = peca("pernas", 6, 23, {
  "...OKKOKKO..",
  "...OKKOKKO..",
  "...OKKOKKO..",
  "...OKKObbO..",
  "...ObbObbbO.",
  "..ObbbOOOOO.",
  "..OOOO......",
})
P.pernas_largas = peca("pernas", 6, 23, {
  "..OKKOOKKO..",
  "..OKKOOKKO..",
  ".OKKO..OKKO.",
  ".OKKO..OKKO.",
  ".ObbO..ObbO.",
  "ObbbO..ObbbO",
  "OOOO....OOOO",
})
P.braco = peca("bracos", 3, 15, {
  "..OSO",
  ".OSsO",
  ".OBbO",
  ".OBbO",
  ".OBbO",
  ".OPpO",
  "OOYOO",
  ".OSO.",
  ".OSO.",
  ".OSO.",
  ".OWO.",
  "..O..",
})
P.braco_alto = peca("bracos", 3, 4, {
  "..O..",
  ".OWO.",
  ".OSO.",
  ".OSO.",
  ".OSO.",
  "OOYOO",
  ".OPpO",
  ".OBbO",
  ".OBbO",
  ".OBbO",
  ".OSsO",
  "..OSO",
})
P.braco_estocada = peca("bracos", 0, 16, {
  "......OOOSO.",
  "OWSSSSYPBbO.",
  "OOOOOOYOOOO.",
})
P.escudo = peca("escudo", 14, 15, {
  "OOOOOOOO",
  "OSSSSSsO",
  "OSggggsO",
  "OSgYYgsO",
  "OSYWWYsO",
  "OSgYYgsO",
  ".OSgggO.",
  ".OSgggO.",
  "..OSgO..",
  "...OO...",
})

---------------------------------------------------------------- DE COSTAS
P.corpo_costas = peca("corpo", 6, 5, {
  "....OOOO....",
  "...OSSSsO...",
  "..OSSSSSsO..",
  "..OSSSSSsO..",
  ".OttttttttO.",
  "..OssssstO..",
  "..OssssstO..",
  "..OtsssttO..",
  "...OppppO...",
  "..OrRRRRrO..",
  ".OSRRRRRRsO.",
  "OrSRRRRRRsrO",
  "OrRRRRRRRRrO",
  "OrRRRRRRRRrO",
  "OrRRRRRRRRrO",
  "OrRRRRRRRrrO",
  "OrrRRRRRRrrO",
  ".OrrrrrrrrO.",
})
P.escudo_costas = peca("escudo", 2, 15, {
  "OOOOOOOO",
  "ObbbbbbO",
  "ObBBBBbO",
  "ObBkkBbO",
  "ObBBBBbO",
  "ObBkkBbO",
  ".ObBBbO.",
  ".ObBBbO.",
  "..ObbO..",
  "...OO...",
})
P.braco_costas = peca("bracos", 16, 15, {
  "OSO..",
  "OsSO.",
  "ObBO.",
  "ObBO.",
  "ObBO.",
  "OpPO.",
  "OOYOO",
  ".OSO.",
  ".OSO.",
  ".OSO.",
  ".OWO.",
  "..O..",
})

---------------------------------------------------------------- ANIMAÇÕES
local function frente(pernas, dy, braco, escudo)
  braco = braco or { "braco", 0, dy }
  escudo = escudo or { "escudo", 0, dy }
  return { { pernas, 0, 0 }, { "corpo", 0, dy }, escudo, braco }
end

local function costas(pernas, dy)
  return { { pernas, 0, 0 }, { "corpo_costas", 0, dy }, { "escudo_costas", 0, dy }, { "braco_costas", 0, dy } }
end

local ANIMS = {
  { tag = "andar_frente", ms = 140, quadros = {
    frente("pernas_a", 0), frente("pernas", -1), frente("pernas_b", 0), frente("pernas", -1) } },
  { tag = "andar_costas", ms = 140, quadros = {
    costas("pernas_a", 0), costas("pernas", -1), costas("pernas_b", 0), costas("pernas", -1) } },
  { tag = "parado_frente", ms = 520, quadros = { frente("pernas", 0), frente("pernas", 1) } },
  { tag = "parado_costas", ms = 520, quadros = { costas("pernas", 0), costas("pernas", 1) } },
  { tag = "aparo", ms = { 70, 90, 260 }, quadros = {
    { { "pernas_largas", 0, 0 }, { "corpo", 0, 1 }, { "escudo", -4, 0 }, { "braco", -1, 1 } },
    { { "pernas_largas", 0, 0 }, { "corpo", 0, 1 }, { "escudo", -7, -2 }, { "braco", -1, 1 } },
    { { "pernas_largas", 0, 0 }, { "corpo", 0, 1 }, { "escudo", -7, -2 }, { "braco", -1, 1 } } } },
  { tag = "ataque", ms = { 80, 80, 300 }, quadros = {
    { { "pernas", 0, 0 }, { "corpo", 1, 0 }, { "escudo", 1, 0 }, { "braco_alto", 1, 0 } },
    { { "pernas_largas", 0, 0 }, { "corpo", -1, 1 }, { "escudo", -1, 1 }, { "braco_estocada", -1, 1 } },
    frente("pernas", 0) } },
  { tag = "comemora", ms = 220, quadros = {
    { { "pernas", 0, 0 }, { "corpo", 0, 0 }, { "escudo", 0, 0 }, { "braco_alto", 0, 0 } },
    { { "pernas", 0, -2 }, { "corpo", 0, -2 }, { "escudo", 0, -2 }, { "braco_alto", 0, -2 } } } },
  { tag = "susto", ms = 160, quadros = {
    { { "pernas_a", 0, -3 }, { "corpo", 0, -3 }, { "escudo", 1, -4 }, { "braco", -1, -4 } },
    { { "pernas_largas", 0, -1 }, { "corpo", 0, -1 }, { "escudo", 0, -1 }, { "braco", 0, -1 } } } },
}

M.montar{
  ase = app.fs.joinPath(RAIZ, "assets/sprites/escolta.aseprite"),
  png = app.fs.joinPath(RAIZ, "assets/sprites/escolta_sheet.png"),
  w = 24, h = 32, paleta = PALETA, camadas = { "pernas", "corpo", "escudo", "bracos" }, pecas = P,
  anims = ANIMS, colunas = 8,
}
