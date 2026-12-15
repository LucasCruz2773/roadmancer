-- Retrato de guia (a escolha do guia e o tutorial), em pixel art no tom dark fantasy, busto 48x48 que pisca.
-- Mira, a Cartógrafa: ruiva de trança, sardas e uma cicatriz, capa verde-azulada com broche de ouro e o rolo
-- de mapa nas costas. Corvin, o Mercador: rosto anguloso, cabelo negro com fios grisalhos, monóculo de ouro,
-- bigode fino, casaco de gola alta e o corvo no ombro. Morwen, a Druida: capuz de musgo, cabelo prateado,
-- coroa de galhos, olhos verdes acesos e o cajado; trancada, só a silhueta.
-- Montado em texto (uma letra por pixel); o contorno de fora sai sozinho.
-- Rode: aseprite -b --script tools/pixel/retrato_corvin.lua
local raiz = app.fs.filePath(app.fs.filePath(app.fs.filePath(debug.getinfo(1, "S").source:sub(2))))
local B = dofile(app.fs.joinPath(raiz, "tools", "pixel", "base.lua"))
local W, H = 48, 48
local P = B.paleta({
  ["O"] = "120e14", ["1"] = "4a2a22", ["2"] = "7a4634", ["3"] = "a8664c", ["4"] = "cf8e6c", ["5"] = "ecb894",
  ["!"] = "4a4048", ["@"] = "6e6470", ["#"] = "968c96", ["$"] = "bab2b8", ["%"] = "dcd6d8", ["6"] = "3a1410",
  ["7"] = "5e2214", ["8"] = "8a3a1c", ["9"] = "b25a28", ["0"] = "d8863c", ["j"] = "0e0d12", ["k"] = "1a1a22",
  ["K"] = "2a2a36", ["q"] = "40404e", ["Q"] = "6a6a78", ["x"] = "4a4a52", ["X"] = "6e6e78", ["y"] = "9a9aa4",
  ["Y"] = "c2c2ca", ["z"] = "e4e4ea", ["a"] = "0e1a1c", ["b"] = "16292b", ["c"] = "21403e", ["d"] = "33605a",
  ["D"] = "4a8a7c", ["g"] = "0f1412", ["h"] = "18201c", ["i"] = "24302a", ["I"] = "34443a", ["J"] = "4a5e50",
  ["m"] = "17200f", ["n"] = "243218", ["o"] = "354a22", ["p"] = "4e6a30", ["P"] = "6e8c42", ["l"] = "2e2018",
  ["L"] = "4a3424", ["u"] = "6a4c34", ["U"] = "8a6a48", ["t"] = "5a4320", ["T"] = "8c6a30", ["Z"] = "c89c4a",
  ["+"] = "f0d080", ["E"] = "120e14", ["A"] = "d8a050", ["V"] = "7fe9a5", ["w"] = "f4eee4", ["r"] = "8a3a34",
  ["R"] = "b85a4a", ["f"] = "9a5a40", ["s"] = "8a7a5a", ["S"] = "c8b48a",
})
local ACESAS = {["V"] = true} -- brilham no escuro

-- cada quadro: as peças {linhas, x, y}, de trás para a frente
local function q(pecas) return B.quadro(W, H, pecas, P, P.O, ACESAS) end
local A = {}
A["parado"] = {
  q({
    { {
      "....................q......................",
      "..............QQQQQqqqqkkkj................",
      ".............qqqqqqKKKKKkkkj...............",
      "...........qqQqqQqqQKKQKKQkkQj.............",
      "...........qqqqqqqqKKqKKqkkqkj.............",
      "..........qqqqqqqqKKKKKKKkkkkkj............",
      "..........qqqkKqqqKKKKKKKkkkkkj............",
      "..........qqqkKqqqKKKKKKKkkkkkj............",
      "...........KKkKKKKKkkkkkkjjjjj.............",
      "...........KKkKKKKKkkkk4444jjj.............",
      ".............kK4Q4444333332421.............",
      ".............kKQ4kk44333kkk221.............",
      ".............kKQk44k433Z+ZZ221.............",
      "..............Q4444433Z3333Z221............",
      "..............KQ4wE233T3wEET221............",
      "..............q4444433Z3333Z221............",
      "..............q444444333ZZT2T1.............",
      "..............q44444433333222t.............",
      "..............q44444433333222t....jjk......",
      "...............Z44444333422221...jkKkV.....",
      "...............+44444kKKk3221....jkKKkqq...",
      "................4444krrRrk221...jjkKKk.....",
      ".........JJJIIihZ44443333221JIIjjkKKqKk....",
      ".........IIIiiihZ.333kKk211TIijjkKKqqKKk...",
      ".........IIIiiihZ.4433k211.TIiijkKKqKKKk...",
      "........IIIiiihhZ.4443K321.TIIiijkKKKKk....",
      "........IIIiiihhZ4443333221TIIiiijjkkj.....",
      ".......JIIIiiiihh3332222111TIIiiihu..u.....",
      ".......JIIIiiiihh3rRRrRr111TIIiiihg........",
      "......IIIIIiiiihhZirTRiiiiiTIIIiiihg.......",
      "......IiiiihhhhggZiiriiiiiiTiiihhhgg.......",
      ".....IIiiiihhhhggZiiTiiiiiiTiiihhhgg.......",
      ".....IIIIIIIIIIIiiiiTiiiiiiihhhhhhhhg......",
      "....IIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhg.....",
      "....IIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhg.....",
      "...IIIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhhg....",
      "...IIIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhhg....",
      "..IIIIIIIIIIIIIiiiiiiTiiiiiiiihhhhhhhhhg...",
      "..IIIIIIIIIIIIIiiiiiiiTiiiiiiiihhhhhhhhhg..",
      ".IIIIIIIIIIIIIiiiiiiiiTiiiiiiihhhhhhhhhhg..",
      ".IIIIIIIIIIIIIIiiiiiiiTiiiiiiiihhhhhhhhhhg.",
      "iiiiiiiiiiiiiihhhhhhhhThhhhhhhhggggggggggg.",
      "iiiiiiiiiiiiiihhhhhhhhThhhhhhhhhggggggggggg",
    }, 3, 5 },
  }),
  q({
    { {
      "....................q......................",
      "..............QQQQQqqqqkkkj................",
      ".............qqqqqqKKKKKkkkj...............",
      "...........qqQqqQqqQKKQKKQkkQj.............",
      "...........qqqqqqqqKKqKKqkkqkj.............",
      "..........qqqqqqqqKKKKKKKkkkkkj............",
      "..........qqqkKqqqKKKKKKKkkkkkj............",
      "..........qqqkKqqqKKKKKKKkkkkkj............",
      "...........KKkKKKKKkkkkkkjjjjj.............",
      "...........KKkKKKKKkkkk4444jjj.............",
      ".............kK4Q4444333332421.............",
      ".............kKQ4kk44333kkk221.............",
      ".............kKQk44k433Z+ZZ221.............",
      "..............Q4444433Z3333Z221............",
      "..............KQ422233T3222T221............",
      "..............q4444433Z3333Z221............",
      "..............q444444333ZZT2T1.............",
      "..............q44444433333222t.............",
      "..............q44444433333222t....jjk......",
      "...............Z44444333422221...jkKkV.....",
      "...............+44444kKKk3221....jkKKkqq...",
      "................4444krrRrk221...jjkKKk.....",
      ".........JJJIIihZ44443333221JIIjjkKKqKk....",
      ".........IIIiiihZ.333kKk211TIijjkKKqqKKk...",
      ".........IIIiiihZ.4433k211.TIiijkKKqKKKk...",
      "........IIIiiihhZ.4443K321.TIIiijkKKKKk....",
      "........IIIiiihhZ4443333221TIIiiijjkkj.....",
      ".......JIIIiiiihh3332222111TIIiiihu..u.....",
      ".......JIIIiiiihh3rRRrRr111TIIiiihg........",
      "......IIIIIiiiihhZirTRiiiiiTIIIiiihg.......",
      "......IiiiihhhhggZiiriiiiiiTiiihhhgg.......",
      ".....IIiiiihhhhggZiiTiiiiiiTiiihhhgg.......",
      ".....IIIIIIIIIIIiiiiTiiiiiiihhhhhhhhg......",
      "....IIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhg.....",
      "....IIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhg.....",
      "...IIIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhhg....",
      "...IIIIIIIIIIIIiiiiiiTiiiiiiihhhhhhhhhg....",
      "..IIIIIIIIIIIIIiiiiiiTiiiiiiiihhhhhhhhhg...",
      "..IIIIIIIIIIIIIiiiiiiiTiiiiiiiihhhhhhhhhg..",
      ".IIIIIIIIIIIIIiiiiiiiiTiiiiiiihhhhhhhhhhg..",
      ".IIIIIIIIIIIIIIiiiiiiiTiiiiiiiihhhhhhhhhhg.",
      "iiiiiiiiiiiiiihhhhhhhhThhhhhhhhggggggggggg.",
      "iiiiiiiiiiiiiihhhhhhhhThhhhhhhhhggggggggggg",
    }, 3, 5 },
  }),
}

local pasta = app.fs.joinPath(raiz, "assets", "sprites")
B.salvar({
  w = W, h = H, pes = 48,
  anims = {
    { "parado", A["parado"], { 2300, 140 } },
  },
  ase = app.fs.joinPath(pasta, "retrato_corvin.aseprite"),
  png = app.fs.joinPath(pasta, "retrato_corvin_sheet.png"),
  json = app.fs.joinPath(pasta, "retrato_corvin.json"),
})
