-- Retrato de guia (a escolha do guia e o tutorial), em pixel art no tom dark fantasy, busto 48x48 que pisca.
-- Mira, a Cartógrafa: ruiva de trança, sardas e uma cicatriz, capa verde-azulada com broche de ouro e o rolo
-- de mapa nas costas. Corvin, o Mercador: rosto anguloso, cabelo negro com fios grisalhos, monóculo de ouro,
-- bigode fino, casaco de gola alta e o corvo no ombro. Morwen, a Druida: capuz de musgo, cabelo prateado,
-- coroa de galhos, olhos verdes acesos e o cajado; trancada, só a silhueta.
-- Montado em texto (uma letra por pixel); o contorno de fora sai sozinho.
-- Rode: aseprite -b --script tools/pixel/retrato_mira.lua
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
      "......................9......................",
      ".................00099998776.................",
      "...............000009699987776...............",
      "............999999988688888777776............",
      "...........99999999886888888777776...........",
      "...........99999999886888888777776...........",
      "...........99999999888688888777776...........",
      "...........78688888777677776666666...........",
      "...........79898888877677766667776...........",
      "..........9798984844443333382817776..........",
      "..........9798998444443333328287776..........",
      "..........9796944444433333332221776..........",
      "..........9798944477433333777221776..........",
      "..........9798944444733337332221776..........",
      "..........9799844422233332222221776..........",
      "..........97996444wAE3333wAE3221776..........",
      "..........9979844444433333332221776..........",
      "..........99798444554f3333332f21776..........",
      "..........997984444f5333333f2221776..........",
      "..........997964444443333233r299876..........",
      "...........979894444443333322r9876...........",
      "...........9799844444433333222r998...........",
      "............7998944444rRRr32217987...........",
      "............799699444433332217998............",
      "............799899933322221177987.....Ss.....",
      ".............798999833322117776998...Ss......",
      ".............7.89991111111776..987.SSs.......",
      ".............7.6.88222222266..998.s.s........",
      ".......DDDDDDDDDUU333272111lbb987bbba........",
      "......DDDDDDDDDDUUUUuuuuuLLlbbb998lLba.......",
      "......ddddddddtZUUUUuuuuuLLLlbb987lLba.......",
      "......ddddddddT+UUUuuuuuuLLLlb998lLbbba......",
      ".....ddddddddddUUUUUuuuuuuLLLl987lLbbba......",
      "....dddddddddddUUUUUuuuuuuLLLlb998bbbbba.....",
      "....dddddddddduuuuuLLLLLLLlllll987bbbbba.....",
      "....dddddddddduuuuuLLLLLLLlllllTZbbbbbbba....",
      "...ddddddddddddddcccccccccccccblLbbbbbbbba...",
      "..ddddddddddddddcccccccccccccclLbbbbbbbbba...",
      "..ddddddddddddddcccccccccccccclLbbbbbbbbbba..",
      "..ddddddddddddddccccccccccccclLbbbbbbbbbbba..",
      ".dddddddddddddddccccccccccccclLbbbbbbbbbbbba.",
      "ccccccccccccccccbbbbbbbbbbbblLbaaaaaaaaaaaaa.",
      "ccccccccccccccccbbbbbbbbbbbblLbaaaaaaaaaaaaaa",
    }, 2, 5 },
  }),
  q({
    { {
      "......................9......................",
      ".................00099998776.................",
      "...............000009699987776...............",
      "............999999988688888777776............",
      "...........99999999886888888777776...........",
      "...........99999999886888888777776...........",
      "...........99999999888688888777776...........",
      "...........78688888777677776666666...........",
      "...........79898888877677766667776...........",
      "..........9798984844443333382817776..........",
      "..........9798998444443333328287776..........",
      "..........9796944444433333332221776..........",
      "..........9798944477433333777221776..........",
      "..........9798944444733337332221776..........",
      "..........9799844444433333332221776..........",
      "..........9799644422233332222221776..........",
      "..........9979844444433333332221776..........",
      "..........99798444554f3333332f21776..........",
      "..........997984444f5333333f2221776..........",
      "..........997964444443333233r299876..........",
      "...........979894444443333322r9876...........",
      "...........9799844444433333222r998...........",
      "............7998944444rRRr32217987...........",
      "............799699444433332217998............",
      "............799899933322221177987.....Ss.....",
      ".............798999833322117776998...Ss......",
      ".............7.89991111111776..987.SSs.......",
      ".............7.6.88222222266..998.s.s........",
      ".......DDDDDDDDDUU333272111lbb987bbba........",
      "......DDDDDDDDDDUUUUuuuuuLLlbbb998lLba.......",
      "......ddddddddtZUUUUuuuuuLLLlbb987lLba.......",
      "......ddddddddT+UUUuuuuuuLLLlb998lLbbba......",
      ".....ddddddddddUUUUUuuuuuuLLLl987lLbbba......",
      "....dddddddddddUUUUUuuuuuuLLLlb998bbbbba.....",
      "....dddddddddduuuuuLLLLLLLlllll987bbbbba.....",
      "....dddddddddduuuuuLLLLLLLlllllTZbbbbbbba....",
      "...ddddddddddddddcccccccccccccblLbbbbbbbba...",
      "..ddddddddddddddcccccccccccccclLbbbbbbbbba...",
      "..ddddddddddddddcccccccccccccclLbbbbbbbbbba..",
      "..ddddddddddddddccccccccccccclLbbbbbbbbbbba..",
      ".dddddddddddddddccccccccccccclLbbbbbbbbbbbba.",
      "ccccccccccccccccbbbbbbbbbbbblLbaaaaaaaaaaaaa.",
      "ccccccccccccccccbbbbbbbbbbbblLbaaaaaaaaaaaaaa",
    }, 2, 5 },
  }),
}

local pasta = app.fs.joinPath(raiz, "assets", "sprites")
B.salvar({
  w = W, h = H, pes = 48,
  anims = {
    { "parado", A["parado"], { 2600, 140 } },
  },
  ase = app.fs.joinPath(pasta, "retrato_mira.aseprite"),
  png = app.fs.joinPath(pasta, "retrato_mira_sheet.png"),
  json = app.fs.joinPath(pasta, "retrato_mira.json"),
})
