-- O logo animado do Roadmancer, feito no Aseprite (rode: aseprite -b --script tools/logo_roadmancer.lua).
--
-- Letras romanas com serifa, em ouro gasto: cada letra é desenhada por geometria (haste grossa, traço fino,
-- barriga em anel, serifa em cunha) e rasterizada com 4x4 amostras por pixel, para a borda sair limpa.
-- O gestalt: o A de ROAD é uma ESTRADA em perspectiva. As pernas do A são as beiras do caminho, a travessa
-- continua sendo a travessa do A (a palavra se lê normal), o vértice é o ponto de fuga onde brilha uma
-- lanterna, e a estrada sai pela base do A e serpenteia por baixo do nome até outra lanterna no fim.
--
-- Animação de 16 quadros (80 ms): as faixas do meio da estrada correm na direção de quem olha, a
-- lanterna tremula, um brilho passa pelas letras e faíscas andam pela estrada de baixo.
-- Camadas: sombra, contorno, estrada, ouro, brilho. Tag: "loop".
-- Saída: assets/ui/logo.aseprite, assets/ui/logo_sheet.png (16 quadros em fila) e assets/ui/logo.gif.

local W, H = 0, 108     -- a largura sai da soma das letras (mais adiante)
local CAP = 40          -- altura das maiúsculas
local TOPO = 12         -- y do topo das letras
local BASE = TOPO + CAP -- linha de base
local QUADROS = 16
local MS = 80
local AMOSTRAS = 4

local raiz = app.fs.filePath(app.fs.filePath(app.params["script"] or debug.getinfo(1, "S").source:sub(2)))
local SAIDA = app.fs.joinPath(raiz, "assets", "ui")

local function cor(hex, a)
  return Color{ r = tonumber(hex:sub(1, 2), 16), g = tonumber(hex:sub(3, 4), 16), b = tonumber(hex:sub(5, 6), 16),
    a = a or 255 }
end

local CONTORNO = cor("1c1520")
local SOMBRA = cor("0b0812", 170)
local OURO = { cor("6e4a1c"), cor("a8742a"), cor("d49a36"), cor("e8b84a"), cor("f6d27a"), cor("fff1b0") }
local BRILHO = cor("fff8e0")
local TERRA = { cor("3a2a1e"), cor("5b4632"), cor("7a5e40") }
local CEU = cor("141c28")

-- ======================================================================
-- geometria das letras (unidades de "em": a altura da maiúscula vale 1; v cresce para baixo)
-- ======================================================================
local T, t, S = 0.17, 0.075, 0.07

local function ret(u0, v0, u1, v1) return { "ret", u0, v0, u1, v1 } end
local function poli(...) return { "poli", { ... } } end
-- anel: elipse de fora menos a de dentro, com um recorte opcional (função que diz se o ponto fica)
local function anel(cu, cv, ru, rv, cu2, cv2, ru2, rv2, fica) return { "anel", cu, cv, ru, rv, cu2, cv2, ru2, rv2, fica } end

local LETRAS = {
  R = { largura = 0.88, formas = {
    ret(0.08, 0, 0.08 + T, 1), ret(0.0, 0, 0.46, t), ret(0.08, 0.5 - t * 0.5, 0.46, 0.5 + t * 0.5),
    anel(0.44, 0.25, 0.31, 0.25, 0.42, 0.25, 0.31 - T * 0.95, 0.25 - t, function(u, v) return u >= 0.44 end),
    poli(0.36, 0.5, 0.36 + T, 0.5, 0.80, 1, 0.80 - T, 1),
    ret(0.0, 1 - S, 0.08 + T + 0.12, 1), ret(0.58, 1 - S, 0.88, 1) } },
  O = { largura = 0.92, formas = {
    anel(0.46, 0.5, 0.46, 0.5, 0.46, 0.5, 0.46 - T, 0.5 - t) } },
  A = { largura = 0.96, formas = {
    poli(0.05, 1, 0.05 + t * 1.5, 1, 0.48, 0.07, 0.42, 0),
    poli(0.42, 0, 0.54, 0, 0.90, 1, 0.90 - T * 1.3, 1),
    ret(0.25, 0.56, 0.72, 0.56 + t), ret(0.0, 1 - S, 0.24, 1), ret(0.66, 1 - S, 0.96, 1) } },
  D = { largura = 0.9, formas = {
    ret(0.08, 0, 0.08 + T, 1), ret(0.0, 0, 0.44, t), ret(0.0, 1 - t, 0.44, 1),
    anel(0.42, 0.5, 0.46, 0.5, 0.40, 0.5, 0.46 - T, 0.5 - t, function(u, v) return u >= 0.42 end) } },
  M = { largura = 1.18, formas = {
    ret(0.08, 0.02, 0.08 + t, 1), poli(0.08, 0, 0.08 + T, 0, 0.62, 1, 0.62 - T, 1),
    poli(0.55, 1, 0.55 + t * 1.3, 1, 1.0, 0, 1.0 - t * 1.3, 0), ret(0.94, 0, 0.94 + T, 1),
    ret(0.0, 0, 0.2, t), ret(0.0, 1 - S, 0.24, 1), ret(0.88, 1 - S, 1.18, 1), ret(0.94, 0, 1.18, t) } },
  N = { largura = 0.98, formas = {
    ret(0.08, 0, 0.08 + t, 1), poli(0.08, 0, 0.08 + T, 0, 0.89, 1, 0.89 - T, 1), ret(0.82, 0, 0.82 + t, 1),
    ret(0.0, 1 - S, 0.26, 1), ret(0.0, 0, 0.2, t), ret(0.72, 0, 0.98, t) } },
  C = { largura = 0.86, formas = {
    anel(0.46, 0.5, 0.46, 0.5, 0.46, 0.5, 0.46 - T, 0.5 - t,
      function(u, v) return not (u > 0.6 and v > 0.25 and v < 0.75) end),
    ret(0.72, 0.05, 0.72 + t, 0.3), ret(0.72, 0.7, 0.72 + t, 0.95) } },
  E = { largura = 0.84, formas = {
    ret(0.08, 0, 0.08 + T, 1), ret(0.0, 0, 0.78, t), ret(0.78 - t, 0, 0.78, 0.2),
    ret(0.08, 0.47, 0.62, 0.47 + t), ret(0.62 - t, 0.4, 0.62, 0.6),
    ret(0.0, 1 - t, 0.82, 1), ret(0.82 - t, 0.78, 0.82, 1), ret(0.0, 0, 0.08 + T + 0.06, t) } },
}

local function dentro_poli(pts, u, v)
  local n = #pts // 2
  local d = false
  local j = n
  for i = 1, n do
    local ui, vi = pts[i * 2 - 1], pts[i * 2]
    local uj, vj = pts[j * 2 - 1], pts[j * 2]
    if ((vi > v) ~= (vj > v)) and (u < (uj - ui) * (v - vi) / (vj - vi) + ui) then d = not d end
    j = i
  end
  return d
end

local function dentro_forma(f, u, v)
  if f[1] == "ret" then
    return u >= f[2] and u <= f[4] and v >= f[3] and v <= f[5]
  elseif f[1] == "poli" then
    return dentro_poli(f[2], u, v)
  else
    local _, cu, cv, ru, rv, cu2, cv2, ru2, rv2, fica = table.unpack(f)
    local fora = ((u - cu) / ru) ^ 2 + ((v - cv) / rv) ^ 2 <= 1
    local miolo = ((u - cu2) / ru2) ^ 2 + ((v - cv2) / rv2) ^ 2 <= 1
    if not fora or miolo then return false end
    if fica and not fica(u, v) then return false end
    return true
  end
end

-- ======================================================================
-- as máscaras (tinta das letras, a estrada do A, a estrada de baixo)
-- ======================================================================
local PALAVRA = { "R", "O", "*", "D", "M", "A", "N", "C", "E", "R" }
local ESPACO = 0.07
do
  local soma = 14
  for _, letra in ipairs(PALAVRA) do
    soma = soma + math.floor(((LETRAS[letra == "*" and "A" or letra].largura) + ESPACO) * CAP + 0.5)
  end
  W = soma + 34 -- espaço para o poste da lanterna no fim da estrada
end

local function mascara() local m = {} for i = 0, W * H - 1 do m[i] = false end return m end
local letras = mascara()   -- o ouro
local estrada = mascara()  -- o chão de terra (dentro do A e a fita de baixo)
local ceu = mascara()      -- o céu dentro do A (acima da estrada)
local banda = {}           -- y relativo de cada pixel de letra (para o degradê)

local x = 14
local A_ESTRADA = {}

local function pintar_letra(letra, x0)
  local L = LETRAS[letra]
  local wpx = math.ceil(L.largura * CAP) + 2
  for py = TOPO - 2, BASE + 2 do
    for px = x0 - 2, x0 + wpx do
      if px >= 0 and px < W and py >= 0 and py < H then
        local conta = 0
        for sy = 0, AMOSTRAS - 1 do
          for sx = 0, AMOSTRAS - 1 do
            local u = (px + (sx + 0.5) / AMOSTRAS - x0) / CAP
            local v = (py + (sy + 0.5) / AMOSTRAS - TOPO) / CAP
            for _, f in ipairs(L.formas) do
              if dentro_forma(f, u, v) then conta = conta + 1 break end
            end
          end
        end
        if conta * 2 >= AMOSTRAS * AMOSTRAS then letras[py * W + px] = true end
      end
    end
  end
  return L.largura
end

for _, letra in ipairs(PALAVRA) do
  if letra == "*" then
    local larg = pintar_letra("A", x)
    A_ESTRADA = { x0 = x, largura = larg }
    x = x + math.floor((larg + ESPACO) * CAP + 0.5)
  else
    local larg = pintar_letra(letra, x)
    x = x + math.floor((larg + ESPACO) * CAP + 0.5)
  end
end

-- o miolo do A da estrada: entre as pernas, o céu em cima da travessa e a estrada embaixo
local function perna_esq(v) return 0.05 + t * 1.5 + (0.48 - (0.05 + t * 1.5)) * (1 - v) end
local function perna_dir(v) return 0.90 - T * 1.3 + (0.42 - (0.90 - T * 1.3)) * (1 - v) end
local AX = A_ESTRADA.x0
for py = TOPO, BASE do
  local v = (py + 0.5 - TOPO) / CAP
  for px = AX, AX + math.ceil(0.96 * CAP) do
    local u = (px + 0.5 - AX) / CAP
    if u > perna_esq(v) and u < perna_dir(v) and not letras[py * W + px] then
      if v > 0.56 + t then estrada[py * W + px] = true
      elseif v > 0.08 then ceu[py * W + px] = true end
    end
  end
end
local A_CENTRO = AX + math.floor(0.47 * CAP)
local A_VERTICE = { x = AX + math.floor(0.47 * CAP), y = TOPO + 3 }

-- a estrada de baixo: sai da base do A, desce um pouco e serpenteia para a direita até a lanterna
local FITA_Y = BASE + 15
local function fita_y(px)
  return FITA_Y + math.floor(math.sin((px - A_CENTRO) / 22) * 3 + 0.5)
end
local FIM = W - 30
for px = A_CENTRO - 8, FIM do
  local yc = fita_y(px)
  local meia = 3
  if px < A_CENTRO + 16 then
    -- a curva que liga a base do A à fita
    local k = (px - (A_CENTRO - 8)) / 24
    yc = math.floor(BASE + 1 + (yc - BASE - 1) * math.min(1, k * 1.2) + 0.5)
    meia = 4
  end
  for py = yc - meia, yc + meia do
    if py >= 0 and py < H and not letras[py * W + px] then estrada[py * W + px] = true end
  end
end
-- e um rabicho para a esquerda, afinando
for px = 16, A_CENTRO - 8 do
  local k = (px - 16) / (A_CENTRO - 24)
  local yc = math.floor(BASE + 8 + (1 - k) * 6 + math.sin(px / 9) * 1.5 + 0.5)
  local meia = math.floor(1 + k * 2.5)
  for py = yc - meia, yc + meia do
    if py >= 0 and py < H and not letras[py * W + px] then estrada[py * W + px] = true end
  end
end
local LANTERNA = { x = FIM + 6, y = fita_y(FIM) - 12 }

-- ======================================================================
-- pintura
-- ======================================================================
local function tem(m, px, py) return px >= 0 and py >= 0 and px < W and py < H and m[py * W + px] end

local function imagem() return Image(W, H, ColorMode.RGB) end

-- contorno: 2 pixels em volta de tudo (letras, estrada, céu do A)
local tudo = mascara()
for i = 0, W * H - 1 do tudo[i] = letras[i] or estrada[i] or ceu[i] end
local contorno = imagem()
local sombra = imagem()
for py = 0, H - 1 do
  for px = 0, W - 1 do
    if not tudo[py * W + px] then
      local perto = false
      for dy = -2, 2 do
        for dx = -2, 2 do
          if math.abs(dx) + math.abs(dy) <= 3 and tem(tudo, px + dx, py + dy) then perto = true end
        end
      end
      if perto then contorno:drawPixel(px, py, CONTORNO) end
    end
    if tem(tudo, px - 3, py - 4) or (tem(tudo, px - 3 + 2, py - 4) and false) then
      sombra:drawPixel(px, py, SOMBRA)
    end
  end
end

-- o ouro: degradê em faixas de cima para baixo, fio claro em cima, sombra embaixo, desgaste fixo
local ouro = imagem()
for py = 0, H - 1 do
  for px = 0, W - 1 do
    if letras[py * W + px] then
      local v = (py - TOPO) / CAP
      local k
      if v < 0.12 then k = 5 elseif v < 0.3 then k = 4 elseif v < 0.55 then k = 3 elseif v < 0.8 then k = 2 else k = 1 end
      if not tem(letras, px, py - 1) then k = 6 end
      if not tem(letras, px, py + 1) then k = math.max(1, k - 2) end
      if not tem(letras, px - 1, py) and k < 6 then k = math.min(6, k + 1) end
      -- desgaste: pontinhos mais escuros num padrão fixo
      if ((px * 7 + py * 13) % 29 == 0) and k > 1 and k < 6 then k = k - 1 end
      ouro:drawPixel(px, py, OURO[k])
    end
  end
end

-- quadro a quadro: a estrada (faixas correndo), a lanterna e o brilho
local function desenhar_estrada(img, q)
  for py = 0, H - 1 do
    for px = 0, W - 1 do
      if ceu[py * W + px] then
        img:drawPixel(px, py, CEU)
      elseif estrada[py * W + px] then
        local c = TERRA[2]
        if not tem(estrada, px, py - 1) then c = TERRA[3] end
        if not tem(estrada, px, py + 1) then c = TERRA[1] end
        img:drawPixel(px, py, c)
      end
    end
  end
  -- estrelas no céu do A (fixas, uma pisca)
  local estrelas = { { 0.40, 0.25 }, { 0.55, 0.33 }, { 0.47, 0.45 } }
  for i, e in ipairs(estrelas) do
    local px, py = AX + math.floor(e[1] * CAP), TOPO + math.floor(e[2] * CAP)
    if ceu[py * W + px] and not (i == 2 and q % 8 < 2) then img:drawPixel(px, py, cor("c8d8ff")) end
  end
  -- as faixas do meio da estrada do A: crescem para perto e correm para baixo
  local fase = q / QUADROS
  for j = 0, 5 do
    local k = ((j + fase) / 6)
    local vy = 0.58 + 0.42 * (k ^ 1.6)
    local comp = math.max(1, math.floor(1 + k * 4))
    local py0 = TOPO + math.floor(vy * CAP)
    for py = py0, math.min(BASE, py0 + comp - 1) do
      local px = A_CENTRO
      if estrada[py * W + px] then
        img:drawPixel(px, py, OURO[5])
        if k > 0.5 and estrada[py * W + px + 1] then img:drawPixel(px + 1, py, OURO[4]) end
      end
    end
  end
  -- as faixas da estrada de baixo, andando para a direita
  for px = A_CENTRO + 18, FIM - 2 do
    if ((px - q * 2) % 9) < 3 then
      local py = fita_y(px)
      if estrada[py * W + px] then img:drawPixel(px, py, OURO[4]) end
    end
  end
end

local function lanterna(img, cx, cy, q, forte)
  local tremor = ({ 0, 1, 1, 0, 1, 0, 0, 1, 1, 1, 0, 1, 0, 1, 1, 0 })[q + 1]
  local r = (forte and 5 or 4) + tremor
  for dy = -r, r do
    for dx = -r, r do
      local d = math.sqrt(dx * dx + dy * dy)
      if d <= r then
        local a = math.floor(90 * (1 - d / r))
        local px, py = cx + dx, cy + dy
        if px >= 0 and py >= 0 and px < W and py < H and a > 10 then
          img:drawPixel(px, py, Color{ r = 255, g = 200, b = 110, a = a })
        end
      end
    end
  end
  img:drawPixel(cx, cy, BRILHO)
  img:drawPixel(cx + 1, cy, cor("ffd27a"))
  img:drawPixel(cx, cy + 1, cor("ffd27a"))
  img:drawPixel(cx + 1, cy + 1, cor("e8b84a"))
end

local function poste(img)
  -- o poste da lanterna do fim da estrada
  for py = LANTERNA.y, fita_y(FIM) + 2 do img:drawPixel(LANTERNA.x - 3, py, CONTORNO) img:drawPixel(LANTERNA.x - 2, py, cor("4a3322")) end
  for px = LANTERNA.x - 3, LANTERNA.x + 1 do img:drawPixel(px, LANTERNA.y - 1, CONTORNO) end
  for py = LANTERNA.y - 1, LANTERNA.y + 3 do
    for px = LANTERNA.x - 1, LANTERNA.x + 2 do img:drawPixel(px, py, CONTORNO) end
  end
end

local function brilho(img, q)
  -- uma faixa diagonal de luz que passa pelas letras nos quadros 3 a 11
  if q >= 3 and q <= 11 then
    local pos = -30 + (q - 3) * (W + 60) / 8
    for py = 0, H - 1 do
      for px = 0, W - 1 do
        if letras[py * W + px] then
          local d = math.abs((px - pos) - (py - TOPO) * 0.5)
          if d < 2.5 then
            img:drawPixel(px, py, Color{ r = 255, g = 250, b = 225, a = d < 1.2 and 230 or 140 })
          end
        end
      end
    end
  end
  -- faíscas andando pela estrada de baixo
  for i = 0, 2 do
    local px = A_CENTRO + 20 + ((q * 6 + i * 70) % (FIM - A_CENTRO - 24))
    local py = fita_y(px) - 1
    if px < W then
      img:drawPixel(px, py, BRILHO)
      if px + 1 < W then img:drawPixel(px + 1, py - 1, cor("ffd27a", 200)) end
    end
  end
  lanterna(img, A_VERTICE.x, A_VERTICE.y, q, false)
  lanterna(img, LANTERNA.x, LANTERNA.y + 1, (q + 5) % QUADROS, true)
end

-- ======================================================================
-- o sprite
-- ======================================================================
local spr = Sprite(W, H, ColorMode.RGB)
local nomes = { "sombra", "contorno", "estrada", "ouro", "brilho" }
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
  local c = contorno:clone()
  poste(c)
  spr:newCel(camada.contorno, f, c, Point(0, 0))
  local e = imagem()
  desenhar_estrada(e, q)
  spr:newCel(camada.estrada, f, e, Point(0, 0))
  spr:newCel(camada.ouro, f, ouro:clone(), Point(0, 0))
  local b = imagem()
  brilho(b, q)
  spr:newCel(camada.brilho, f, b, Point(0, 0))
end
local tag = spr:newTag(1, QUADROS)
tag.name = "loop"
spr:saveAs(app.fs.joinPath(SAIDA, "logo.aseprite"))

local folha = Image(W * QUADROS, H, ColorMode.RGB)
for q = 1, QUADROS do folha:drawSprite(spr, q, Point((q - 1) * W, 0)) end
folha:saveAs(app.fs.joinPath(SAIDA, "logo_sheet.png"))
spr:saveCopyAs(app.fs.joinPath(SAIDA, "logo.gif"))
print("ok: logo " .. W .. "x" .. H .. ", " .. QUADROS .. " quadros")
