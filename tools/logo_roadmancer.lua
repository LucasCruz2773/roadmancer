-- O logo do Roadmancer, feito no Aseprite (rode: aseprite -b --script tools/logo_roadmancer.lua).
--
-- Simples e legível: o nome em letras de pixel grossas (haste de 3 pixels, 14 de altura), no ouro das
-- lanternas, com contorno escuro duplo e sombra. A identidade fica num detalhe só: o O de ROAD é uma
-- lanterna acesa (a alça em cima, a chama tremulando dentro). Cada letra é desenhada à mão em texto.
--
-- Animação de 8 quadros (100 ms): a chama tremula, o halo da lanterna respira e uma faísca pisca.
-- Camadas: sombra, contorno, letras, lanterna, brilho. Tag: "loop".
-- Saída: assets/ui/logo.aseprite, assets/ui/logo_sheet.png (8 quadros em fila) e assets/ui/logo.gif.

local QUADROS = 8
local MS = 100
local ALTURA = 14
local ESPACO = 2
local MARGEM = 8
local TOPO = 9 -- y da linha 0 das letras (a alça da lanterna sobe acima)

local LETRAS = {
  R = {
    "#######...",
    "########..",
    "###..####.",
    "###...###.",
    "###...###.",
    "###..####.",
    "########..",
    "#######...",
    "###.####..",
    "###..####.",
    "###...###.",
    "###...###.",
    "###...####",
    "###....###" },
  A = {
    "..######..",
    ".########.",
    "###....###",
    "###....###",
    "###....###",
    "###....###",
    "##########",
    "##########",
    "###....###",
    "###....###",
    "###....###",
    "###....###",
    "###....###",
    "###....###" },
  D = {
    "#######...",
    "########..",
    "###..####.",
    "###...####",
    "###....###",
    "###....###",
    "###....###",
    "###....###",
    "###....###",
    "###....###",
    "###...####",
    "###..####.",
    "########..",
    "#######..." },
  M = {
    "###......###",
    "####....####",
    "#####..#####",
    "############",
    "###.####.###",
    "###..##..###",
    "###......###",
    "###......###",
    "###......###",
    "###......###",
    "###......###",
    "###......###",
    "###......###",
    "###......###" },
  N = {
    "######..###",
    "######..###",
    "######..###",
    "###.###.###",
    "###.###.###",
    "###.###.###",
    "###..######",
    "###..######",
    "###...#####",
    "###...#####",
    "###...#####",
    "###....####",
    "###....####",
    "###.....###" },
  C = {
    "..#######.",
    ".#########",
    "####....##",
    "###.......",
    "###.......",
    "###.......",
    "###.......",
    "###.......",
    "###.......",
    "###.......",
    "###.......",
    "####....##",
    ".#########",
    "..#######." },
  E = {
    "#########",
    "#########",
    "###......",
    "###......",
    "###......",
    "###......",
    "#######..",
    "#######..",
    "###......",
    "###......",
    "###......",
    "###......",
    "#########",
    "#########" },
  -- o O de ROAD: a lanterna. "#" é a moldura (no ouro das letras), "o" é o vidro aceso, "a" a alça
  L = {
    "....aaa....",
    "...a...a...",
    "...a...a...",
    "..#######..",
    ".#########.",
    "###########",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "##ooooooo##",
    "###########",
    ".#########." },
}
local PALAVRA = { "R", "L", "A", "D", "M", "A", "N", "C", "E", "R" }
local SOBE_L = 4 -- a lanterna tem 4 linhas acima da altura das letras

local function cor(hex, a)
  return Color{ r = tonumber(hex:sub(1, 2), 16), g = tonumber(hex:sub(3, 4), 16), b = tonumber(hex:sub(5, 6), 16),
    a = a or 255 }
end

-- largura total
local W = MARGEM * 2
for i, l in ipairs(PALAVRA) do
  W = W + #LETRAS[l][1] + (i < #PALAVRA and ESPACO or 0)
end
local H = TOPO + ALTURA + 3 + MARGEM - 2

-- máscaras: letras (ouro), vidro da lanterna, alça
local tinta, vidro, alca = {}, {}, {}
local function marca(m, x, y) m[y * W + x] = true end
local function tem(m, x, y) return x >= 0 and y >= 0 and x < W and y < H and m[y * W + x] end
local x = MARGEM
local lanterna = { x0 = 0, x1 = 0, y0 = 0, y1 = 0 }
for _, l in ipairs(PALAVRA) do
  local g = LETRAS[l]
  local y0 = TOPO - (l == "L" and SOBE_L or 0)
  for r, linha in ipairs(g) do
    for c = 1, #linha do
      local ch = linha:sub(c, c)
      local px, py = x + c - 1, y0 + r - 1
      if ch == "#" then marca(tinta, px, py)
      elseif ch == "o" then marca(vidro, px, py)
      elseif ch == "a" then marca(alca, px, py) end
    end
  end
  if l == "L" then lanterna = { x0 = x, x1 = x + #g[1] - 1, y0 = y0, y1 = y0 + #g - 1 } end
  x = x + #g[1] + ESPACO
end

local function qualquer(px, py) return tem(tinta, px, py) or tem(vidro, px, py) or tem(alca, px, py) end

local function imagem() return Image(W, H, ColorMode.RGB) end

-- contorno duplo: escuro colado (8 vizinhos) e um roxo-noite por fora (4 vizinhos); sombra 2 px abaixo
local CONTORNO = cor("1c1520")
local ROXO = cor("3a2a48")
local contorno, sombra = imagem(), imagem()
local primeira = {}
for py = 0, H - 1 do
  for px = 0, W - 1 do
    if not qualquer(px, py) then
      for dy = -1, 1 do
        for dx = -1, 1 do
          if qualquer(px + dx, py + dy) then primeira[py * W + px] = true end
        end
      end
    end
  end
end
for py = 0, H - 1 do
  for px = 0, W - 1 do
    if primeira[py * W + px] then
      contorno:drawPixel(px, py, CONTORNO)
    elseif not qualquer(px, py) then
      local perto = false
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local nx, ny = px + d[1], py + d[2]
        if nx >= 0 and ny >= 0 and nx < W and ny < H and primeira[ny * W + nx] then perto = true end
      end
      if perto then contorno:drawPixel(px, py, ROXO) end
    end
    -- sombra: tudo (com o contorno) deslocado 2 pixels para baixo
    local sx, sy = px, py - 2
    if sy >= 0 and (qualquer(sx, sy) or primeira[sy * W + sx]) then sombra:drawPixel(px, py, cor("0b0812", 200)) end
  end
end

-- o ouro das letras: faixas de cima para baixo, fio claro na borda de cima, sombra na de baixo
local FAIXAS = { cor("fff1c8"), cor("f2d48c"), cor("e3b45e"), cor("c98c3c"), cor("a06a2a") }
local letras = imagem()
for py = 0, H - 1 do
  for px = 0, W - 1 do
    if tem(tinta, px, py) or tem(alca, px, py) then
      local r = py - TOPO
      local k
      if r <= 0 then k = 1 elseif r <= 4 then k = 2 elseif r <= 8 then k = 3 elseif r <= 11 then k = 4 else k = 5 end
      if not qualquer(px, py - 1) then k = 1 end
      if not qualquer(px, py + 1) and k < 5 then k = math.min(5, k + 1) end
      letras:drawPixel(px, py, FAIXAS[k])
    end
  end
end

-- a lanterna acesa: o vidro âmbar e a chama que muda a cada quadro
local CHAMAS = {
  { "...#...", "..###..", "..###..", ".#####.", ".##o##.", "##ooo##", "#ooooo#", "#oo*oo#", "#ooooo#" },
  { "....#..", "...##..", "..###..", ".####..", ".##o##.", "##ooo##", "#ooooo#", "#oo*oo#", "#ooooo#" },
  { "..#....", "..##...", "..###..", "..####.", ".##o##.", "##ooo##", "#ooooo#", "#o**oo#", "#ooooo#" },
  { "...#...", "...#...", "..###..", ".#####.", ".#ooo#.", "##ooo##", "#ooooo#", "#oo*oo#", "#ooooo#" },
  { "...#...", "..###..", ".####..", ".#####.", ".##o##.", "##ooo##", "#oo*oo#", "#oo*oo#", "#ooooo#" },
  { "....#..", "...##..", "..###..", "..####.", ".##o##.", "##ooo##", "#ooooo#", "#oo*oo#", "#ooooo#" },
  { "...#...", "..###..", "..###..", ".#####.", ".#ooo#.", "##ooo##", "#ooooo#", "#o*oo##", "#ooooo#" },
  { "..#....", "..##...", "..###..", ".####..", ".##o##.", "##ooo##", "#ooooo#", "#oo*oo#", "#ooooo#" },
}
local VIDRO = { cor("6a2c12"), cor("8a3c16") }
local function desenhar_lanterna(img, q)
  for py = 0, H - 1 do
    for px = 0, W - 1 do
      if tem(vidro, px, py) then
        -- o vidro: âmbar escuro, mais claro no meio
        local meio = math.abs(px - (lanterna.x0 + lanterna.x1) / 2)
        img:drawPixel(px, py, meio < 2 and VIDRO[2] or VIDRO[1])
      end
    end
  end
  local chama = CHAMAS[q + 1]
  local cx = math.floor((lanterna.x0 + lanterna.x1) / 2) - 3
  local cy = lanterna.y1 - 2 - #chama
  for r, linha in ipairs(chama) do
    for c = 1, #linha do
      local ch = linha:sub(c, c)
      local px, py = cx + c - 1, cy + r
      if tem(vidro, px, py) then
        if ch == "#" then img:drawPixel(px, py, cor("e0802a"))
        elseif ch == "o" then img:drawPixel(px, py, cor("ffc85a"))
        elseif ch == "*" then img:drawPixel(px, py, cor("fff6d8")) end
      end
    end
  end
end

local function desenhar_brilho(img, q)
  -- o halo em volta da lanterna, respirando
  local cx = (lanterna.x0 + lanterna.x1) / 2
  local cy = (lanterna.y0 + lanterna.y1) / 2 + 2
  local r = 13 + ({ 0, 1, 1, 2, 1, 0, 1, 2 })[q + 1]
  for py = 0, H - 1 do
    for px = 0, W - 1 do
      if not qualquer(px, py) and not primeira[py * W + px] then
        local d = math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2)
        if d < r then
          local a = math.floor(70 * (1 - d / r) ^ 1.5)
          if a > 6 then img:drawPixel(px, py, Color{ r = 255, g = 190, b = 100, a = a }) end
        end
      end
    end
  end
  -- uma faísca que pisca em dois lugares fixos
  local faiscas = { [2] = { lanterna.x1 + 3, lanterna.y0 + 2 }, [3] = { lanterna.x1 + 3, lanterna.y0 + 2 },
    [6] = { W - MARGEM - 2, TOPO - 3 }, [7] = { W - MARGEM - 2, TOPO - 3 } }
  local f = faiscas[q]
  if f then
    local fx, fy = f[1], f[2]
    img:drawPixel(fx, fy, cor("fff6d8"))
    img:drawPixel(fx - 1, fy, cor("ffd27a", 180))
    img:drawPixel(fx + 1, fy, cor("ffd27a", 180))
    img:drawPixel(fx, fy - 1, cor("ffd27a", 180))
    img:drawPixel(fx, fy + 1, cor("ffd27a", 180))
  end
end

-- o sprite
local spr = Sprite(W, H, ColorMode.RGB)
local nomes = { "sombra", "brilho", "contorno", "letras", "lanterna" }
local camada = {}
for i, nome in ipairs(nomes) do
  local l = (i == 1) and spr.layers[1] or spr:newLayer()
  l.name = nome
  camada[nome] = l
end
for q = 0, QUADROS - 1 do
  if q > 0 then spr:newEmptyFrame() end
  local f = q + 1
  spr.frames[f].duration = MS / 1000
  spr:newCel(camada.sombra, f, sombra:clone(), Point(0, 0))
  local b = imagem()
  desenhar_brilho(b, q)
  spr:newCel(camada.brilho, f, b, Point(0, 0))
  spr:newCel(camada.contorno, f, contorno:clone(), Point(0, 0))
  spr:newCel(camada.letras, f, letras:clone(), Point(0, 0))
  local l = imagem()
  desenhar_lanterna(l, q)
  spr:newCel(camada.lanterna, f, l, Point(0, 0))
end
local tag = spr:newTag(1, QUADROS)
tag.name = "loop"

local raiz = app.fs.filePath(app.fs.filePath(app.params["script"] or debug.getinfo(1, "S").source:sub(2)))
local SAIDA = app.fs.joinPath(raiz, "assets", "ui")
spr:saveAs(app.fs.joinPath(SAIDA, "logo.aseprite"))
local folha = Image(W * QUADROS, H, ColorMode.RGB)
for q = 1, QUADROS do folha:drawSprite(spr, q, Point((q - 1) * W, 0)) end
folha:saveAs(app.fs.joinPath(SAIDA, "logo_sheet.png"))
spr:saveCopyAs(app.fs.joinPath(SAIDA, "logo.gif"))
print("ok: logo " .. W .. "x" .. H .. ", " .. QUADROS .. " quadros")
