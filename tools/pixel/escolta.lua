-- A Escolta (o protagonista que anda ao lado da caravana), em pixel art desenhada à mão no tom dark fantasy:
-- capuz fundo sobre um elmo de viseira em T (só o brilho da lanterna aparece lá dentro), manto e capa
-- esfarrapados cor de ardósia, tabardo cor de sangue seco, cota de malha, ombreira de aço enegrecido, escudo
-- de madeira escura com a chama pálida pintada e uma lanterna acesa na cintura (a luz de Lume).
-- Quadro 48x52, olhando para a direita (a vista de 3/4 de frente); "costas_" é a vista de 3/4 de costas.
-- Rode: aseprite -b --script tools/pixel/escolta.lua
local raiz = app.fs.filePath(app.fs.filePath(app.fs.filePath(debug.getinfo(1, "S").source:sub(2))))
local B = dofile(app.fs.joinPath(raiz, "tools", "pixel", "base.lua"))
local W, H = 48, 52

local P = B.paleta({
  O = "120f17",                                                           -- contorno
  ["1"] = "161b22", ["2"] = "222a33", ["3"] = "303a45", ["4"] = "435260", ["5"] = "5d7180", -- capuz, manto, capa
  a = "1c1f26", b = "2a2e37", c = "3d434f", d = "5a6271", e = "8a95a6", f = "c9d3de", -- aço enegrecido, lâmina
  r = "2b1115", s = "45191e", t = "632427", u = "823530",                 -- tabardo
  l = "1f1517", m = "35251f", n = "4e3628", p = "6c4b36",                 -- couro (botas, cinto)
  y = "5a4320", z = "8c6a30", Z = "c89c4a",                               -- latão (fivela, guarda)
  N = "d9822c", L = "ffcf73", M = "fff3c8",                               -- a lanterna acesa
  h = "18171d", i = "25242c", j = "34323c",                               -- calça
  W = "b5ad98",                                                           -- a chama pálida do escudo
  k = "24180f", K = "38261a", q = "513627",                               -- madeira do escudo
  g = "ffb347",                                                           -- o brilho dentro da viseira
})
local ACESAS = { N = true, L = true, M = true, g = true } -- brilham no escuro

-- ============================== de frente (3/4, olhando para a direita) ==============================
local CABECA = {
"...4554....",
"..454443...",
".45433333..",
"4543333322.",
"44333322222",
"4333221111.",
"333221Og1..",
"33222acOc..",
"22221bdOb..",
".2211aba1..",
}
local TRONCO = {
"....43322211....",
"...4433322211...",
"..443333222111..",
".54433322221111.",
".4433322221111..",
"543.332.2211.11.",
"...bctuuts2cb...",
"...bctuuts2cbc..",
"...bctuuts2cbc..",
"...bcttuts2cbc..",
"...bcsttss1cbc..",
"...mnyZzymmlb...",
"...bnnzymmlb....",
"...bcsttss1lyb..",
"....sttss1lbLNb.",
"....sts.s.lbMLb.",
"....s.s....bNb..",
}
local QUADRIL = { "iijjjji" } -- por baixo do tabardo (nunca fica um buraco entre o tronco e as pernas)
local ESCUDO = {
".bcdddc.",
"bdqqqqKb",
"cqqqWqKb",
"cqqWWqKb",
"cqqWWqKa",
"cqqqWqka",
"cKqqqKka",
"bKKqKKka",
".bKKKka.",
".bKKkka.",
"..bkka..",
"...ba...",
}
local CAPA_A = {
"...3322.........",
"..33322.........",
"..332221........",
".3332221........",
".3322211........",
".332221.........",
"33322211........",
"3322211.........",
"332211.1111.....",
"3222111111111...",
"32221111111111..",
"22211111111111..",
"22211111111111..",
"2221111111111...",
"2211.111.111....",
"2.1...1...1.....",
}
local CAPA_B = {
"...3322.........",
"..33322.........",
"..332221........",
".3332221........",
".3322211........",
".332221.........",
"33322211........",
"3322211.........",
"332211.1111.....",
"3222111111111...",
"32221111111111..",
"22211111111111..",
"22211111111111..",
".221111111111...",
".211.111.1111...",
"..1...11...1....",
}
-- a capa voando para trás (andando)
local CAPA_C = {
"....3322.........",
"...33322.........",
"..332221.........",
".3332221.........",
"33322211.........",
"3332221..........",
"3322211..........",
"322211..1111.....",
"22211.111111111..",
"2211111111111111.",
"2211111111111111.",
".21111111111111..",
".2111111111111...",
"..11.111.1111....",
"..1...1...11.....",
}
local CAPA_D = {
"....3322.........",
"...33322.........",
"..332221.........",
".3332221.........",
"33322211.........",
"3332221..........",
"3322211..........",
"322211..1111.....",
"22211.111111111..",
"2211111111111111.",
"221111111111111..",
"2211111111111111.",
".11111111111111..",
".1..1111.11111...",
"....11...1..1....",
}
local BRACO = {
".cdeec.",
"cdeffdc",
"bcdedcb",
".bccb..",
".bcbb..",
".bccb..",
".abcb..",
"..bdeb.",
"..bdeeb",
"..yzZy.",
"..aeca.",
".abfdba",
"...fd..",
"...fd..",
"...fd..",
"....fd.",
"....fd.",
"....fd.",
"....fd.",
".....fd",
".....fd",
".....f.",
}
-- espada no alto (guarda alta, preparação do golpe, susto)
local BRACO_ALTO = {
".f........",
".fd.......",
"..fd......",
"..fd......",
"..fd......",
"...fd.....",
"...fd.....",
"...fd.....",
"....fd....",
"....fd....",
"....fd....",
".....fd...",
".....fd...",
"....bczcb.",
".....cdec.",
".....bcdc.",
"......zbc.",
"..cdeec.bc",
"..cdeffdcb",
"..bcdedcb.",
}
-- o golpe descendo, com o rastro (smear) da lâmina
local BRACO_GOLPE = {
"..ffff..............",
"....eeff............",
"......eeff..........",
"........eef.........",
".........eef........",
"..........eef.......",
"...........eef......",
"............eef.....",
".............eef....",
"..............eef...",
"...............eef..",
"...............eef..",
".cdeec..........eef.",
"cdeffdc.........eef.",
"bcdedcbcc.......eef.",
".bccbbcdec......eef.",
"......bcdcdc.....ef.",
".........cdeb...ef..",
".........bzbfd..e...",
"..............fd....",
"...............fd...",
"................fd..",
".................fd.",
"..................f.",
}
-- a espada para o céu (comemora)
local BRACO_CEU = {
"....f...",
"....fd..",
"....fd..",
"....fd..",
"....fd..",
"....fd..",
"....fd..",
"....fd..",
"....fd..",
"....fd..",
"..bczcb.",
"...cdec.",
"...bcdc.",
"....zbc.",
".....cc.",
".....cb.",
"....bcb.",
"...bcb..",
"..bcb...",
".bcb....",
"........",
".cdeec..",
"cdeffdc.",
"bcdedcb.",
}
local ESCUDO_FRENTE = {
".bcddc.",
"bdqWqKb",
"cqWWqKb",
"cqWWWKb",
"cqWWWKa",
"cqqqqka",
"cKqqKka",
"bKKKKka",
".bKKka.",
".bKkka.",
"..bka..",
"...a...",
}
local FAISCA = {
"..M..",
".MLM.",
"MLMLM",
".MLM.",
"..M..",
}

-- pernas: a de cá (perto) e a de lá (longe, mais escura); as poses do passo
local PERTO = {
  reta = { x = 25, y = 37, {
"jjj.",
"jjji",
"ijji",
"ijji",
"cdeb",
"bcdb",
"ijji",
"mnnp",
"mnnp",
"mnnp",
"mnnpm",
"mnnpmm",
"llllll",
  } },
  frente = { x = 25, y = 37, {
"jjj....",
"jjji...",
"ijjji..",
".ijji..",
".cdeb..",
".bcdb..",
"..ijji.",
"..mnnp.",
"..mnnp.",
"...mnnp",
"...mnnpm",
"...mnnpmm",
"...llllll",
  } },
  tras = { x = 22, y = 37, {
"...jjj.",
"...jjji",
"..ijji.",
"..ijji.",
".cdeb..",
".bcdb..",
"ijji...",
"mnnp...",
"mnnp...",
"mnnp...",
"mnnpm..",
".mnnpm.",
"..llll.",
  } },
  passando = { x = 25, y = 37, {
"jjj...",
"jjjj..",
".jjjj.",
"..ijcd",
"..icdeb",
"..ijjb",
"..mnnp",
"..mnnp",
".mnnp.",
".mnnpm",
".llll.",
  } },
}
local LONGE = {
  reta = { x = 20, y = 37, {
".ij",
".ij",
".ii",
".ii",
".ii",
".ab",
".ii",
".mn",
".mn",
".mn",
"mnn",
"mnnm",
"lllll",
  } },
  frente = { x = 20, y = 37, {
".ij....",
".iij...",
"..ii...",
"..iij..",
"...ab..",
"...ii..",
"...ii..",
"...mn..",
"...mnn.",
"....mn.",
"...mnnn",
"...mnnnm",
"...lllll",
  } },
  tras = { x = 16, y = 37, {
".....ij",
".....ij",
"....ii.",
"....ii.",
"...ab..",
"...ii..",
"..ii...",
".mn....",
".mn....",
".mn....",
"mnn....",
".mnm...",
".lll...",
  } },
  passando = { x = 20, y = 37, {
".ij..",
".iij.",
"..iij",
"..iab",
"...ii",
"...ii",
"...mn",
"...mn",
"..mnn",
"..mnnm",
"..llll",
  } },
}

-- monta um quadro de frente: pose = { perto, longe, bob, dx do corpo, capa, braço, escudo na frente?, extras }
local function frente(o)
  local by, dx = o.bob or 0, o.dx or 0
  local pecas = {}
  local function por(peca, x, y) pecas[#pecas + 1] = { peca, x, y } end
  por(o.capa or CAPA_A, 12 + dx, 25 + by)
  if not o.escudo_frente then por(ESCUDO, 12 + dx + (o.escudo_dx or 0), 25 + by) end
  local lo, pe = LONGE[o.longe or "reta"], PERTO[o.perto or "reta"]
  por(lo[1], lo.x, lo.y)
  por(QUADRIL, 20 + dx, 36 + by)
  por(pe[1], pe.x, pe.y)
  por(TRONCO, 16 + dx, 20 + by)
  por(CABECA, 20 + dx + (o.cabeca_dx or 0), 11 + by + (o.cabeca_dy or 0))
  if o.escudo_frente then por(ESCUDO_FRENTE, 27 + dx + (o.escudo_dx or 0), 24 + by) end
  local braco = o.braco or "baixo"
  if braco == "baixo" then por(BRACO, 28 + dx + (o.braco_dx or 0), 21 + by + (o.braco_dy or 0))
  elseif braco == "alto" then por(BRACO_ALTO, 26 + dx, 4 + by)
  elseif braco == "golpe" then por(BRACO_GOLPE, 28 + dx, 9 + by)
  elseif braco == "ceu" then por(BRACO_CEU, 28 + dx, 0 + by) end
  for _, e in ipairs(o.extras or {}) do por(e[1], e[2], e[3]) end
  return B.quadro(W, H, pecas, P, P.O, ACESAS)
end

-- ============================== de costas (3/4, indo para longe) ==============================
local CABECA_COSTAS = {
"...4554...",
"..455443..",
".45444332.",
"4544433322",
"4443333222",
"4433332221",
"3333222211",
"3322222111",
".22221111.",
"..21111...",
}
local ESCUDO_COSTAS = {
".bcddc.",
"bKqqqqb",
"cqqmqqb",
"cqqmqqb",
"cmmmmmb",
"cqqmqKa",
"cKqmqka",
"bKKmKka",
".bKKka.",
"..bka..",
}
local COSTAS_A = {
".....43322211.....",
"....4433322211....",
"...443333222111...",
"..54433322221111..",
"..44333222211111..",
".5443332222211111.",
".44332.32222.1111.",
".4432332323221111.",
".4432332323221111.",
".4432332323221111.",
".3432232322221111.",
".3432232322221111.",
".3332232322221111.",
".3332232322221111.",
".3322232222221111.",
".3322232222221111.",
"..322222222221111.",
"..322222222221111.",
"..222222222211111.",
"..222222222211111.",
"..22222222221111..",
"..2222.2222.1111..",
"..2.2..2.22..1.1..",
}
local COSTAS_B = {
".....43322211.....",
"....4433322211....",
"...443333222111...",
"..54433322221111..",
"..44333222211111..",
".5443332222211111.",
".44332.32222.1111.",
".4432332323221111.",
".4432332323221111.",
".4432332323221111.",
".3432232322221111.",
".3432232322221111.",
".3332232322221111.",
".3332232322221111.",
".3322232222221111.",
".3322232222221111.",
".3322222222221111.",
".3322222222221111.",
".2222222222211111.",
".2222222222211111.",
".22222222222111...",
".2222.2222.111....",
"..2..2..2.2.1.....",
}
local LANTERNA_COSTAS = {
".a.",
"bLb",
"bMb",
".N.",
}
local function costas(o)
  local by = o.bob or 0
  local pecas = {}
  local function por(peca, x, y) pecas[#pecas + 1] = { peca, x, y } end
  local lo, pe = LONGE[o.longe or "reta"], PERTO[o.perto or "reta"]
  por(lo[1], lo.x, lo.y)
  por(QUADRIL, 20, 36 + by)
  por(pe[1], pe.x, pe.y)
  por(ESCUDO_COSTAS, 12, 26 + by)
  por(o.capa or COSTAS_A, 14, 20 + by)
  por(LANTERNA_COSTAS, 29, 33 + by)
  por(CABECA_COSTAS, 19, 11 + by)
  por(BRACO, 28 + (o.braco_dx or 0), 21 + by)
  return B.quadro(W, H, pecas, P, P.O, ACESAS)
end

-- ============================== as animações ==============================
local PASSO = {
  { perto = "frente", longe = "tras", bob = 0, braco_dx = -1, escudo_dx = 1 },
  { perto = "frente", longe = "tras", bob = 1, braco_dx = -1, escudo_dx = 1 },
  { perto = "reta", longe = "passando", bob = -1, braco_dx = 0, escudo_dx = 0 },
  { perto = "tras", longe = "frente", bob = 0, braco_dx = 1, escudo_dx = -1 },
  { perto = "tras", longe = "frente", bob = 1, braco_dx = 1, escudo_dx = -1 },
  { perto = "passando", longe = "reta", bob = -1, braco_dx = 0, escudo_dx = 0 },
}
local anda, costas_anda = {}, {}
for i, p in ipairs(PASSO) do
  local capa = (i <= 3) and CAPA_C or CAPA_D
  anda[i] = frente({ perto = p.perto, longe = p.longe, bob = p.bob, braco_dx = p.braco_dx, escudo_dx = p.escudo_dx, capa = capa })
  costas_anda[i] = costas({ perto = p.perto, longe = p.longe, bob = p.bob, braco_dx = p.braco_dx,
    capa = (i <= 3) and COSTAS_A or COSTAS_B })
end

local parado = {
  frente({ capa = CAPA_A }),
  frente({ capa = CAPA_B }),
  frente({ capa = CAPA_B, bob = 1, braco_dy = 0 }),
  frente({ capa = CAPA_A, bob = 1 }),
}
local guarda = { frente({ perto = "frente", longe = "tras", escudo_frente = true, braco = "alto", capa = CAPA_C }) }
local aparo = {
  frente({ perto = "frente", longe = "tras", escudo_frente = true, escudo_dx = 2, braco = "alto", capa = CAPA_C,
    extras = { { FAISCA, 35, 25 } } }),
  frente({ perto = "frente", longe = "tras", escudo_frente = true, escudo_dx = 1, braco = "alto", capa = CAPA_D }),
}
local golpe = {
  frente({ perto = "reta", longe = "tras", dx = -1, braco = "alto", capa = CAPA_A, escudo_dx = -1 }),
  frente({ perto = "frente", longe = "tras", dx = 1, bob = 1, braco = "golpe", capa = CAPA_C }),
  frente({ perto = "frente", longe = "tras", dx = 1, bob = 1, braco = "baixo", braco_dx = 3, braco_dy = 1, capa = CAPA_D }),
}
local comemora = {
  frente({ braco = "ceu", capa = CAPA_A }),
  frente({ braco = "ceu", capa = CAPA_B, bob = -1 }),
}
local susto = { frente({ perto = "reta", longe = "tras", dx = -1, bob = -1, escudo_frente = true, braco = "alto", capa = CAPA_C,
  cabeca_dx = -1 }) }
local ferido = { frente({ perto = "tras", longe = "reta", dx = -1, bob = 1, cabeca_dx = -1, cabeca_dy = 1, braco_dx = -1,
  braco_dy = 1, capa = CAPA_D }) }
local costas_parado = { costas({ capa = COSTAS_A }), costas({ capa = COSTAS_B }) }

local pasta = app.fs.joinPath(raiz, "assets", "sprites")
B.salvar({
  w = W, h = H, pes = 51,
  anims = {
    { "parado", parado, 300 },
    { "anda", anda, 110 },
    { "costas_parado", costas_parado, 420 },
    { "costas_anda", costas_anda, 110 },
    { "guarda", guarda, 200 },
    { "aparo", aparo, { 120, 220 } },
    { "golpe", golpe, { 170, 90, 260 } },
    { "comemora", comemora, 200 },
    { "susto", susto, 300 },
    { "ferido", ferido, 300 },
  },
  ase = app.fs.joinPath(pasta, "escolta.aseprite"),
  png = app.fs.joinPath(pasta, "escolta_sheet.png"),
  json = app.fs.joinPath(pasta, "escolta.json"),
})
