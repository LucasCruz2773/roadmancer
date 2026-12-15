-- O kit de molduras da interface em pixel art (o estilo "livro de fantasia"): placa de madeira escura com
-- moldura de ferro e filete de ouro (painéis do HUD), pergaminho envelhecido (onde se lê), botões de couro
-- com cantoneiras de ferro (normal, com o mouse, apertado, desligado), a dica do mouse, as páginas e a capa
-- do livro (menus, escolha do guia, Grimório), a fita de marcador e o verso das cartas.
-- Cada moldura é uma imagem pequena feita para 9 partes (as bordas e o meio se repetem, os cantos ficam);
-- sai em 1x e já ampliada 3x (o pixel da interface vale 3 pixels da tela).
-- Rode: aseprite -b --script tools/pixel/molduras.lua
local raiz = app.fs.filePath(app.fs.filePath(app.fs.filePath(debug.getinfo(1, "S").source:sub(2))))
local pasta = app.fs.joinPath(raiz, "assets", "ui", "molduras")
local function c(hex, a) return Color{ r = tonumber(hex:sub(1,2),16), g = tonumber(hex:sub(3,4),16), b = tonumber(hex:sub(5,6),16), a = a or 255 } end

local COR = {
  O = c("0a080d"),
  -- ferro enegrecido
  a = c("1c1a20"), b = c("2c2a32"), ["c"] = c("45424c"), d = c("66626e"), e = c("8e8a96"),
  -- ouro gasto
  y = c("5a4320"), z = c("8c6a30"), Z = c("c49a45"), W = c("ecc76a"),
  -- madeira escura
  k = c("17110d"), K = c("211813"), q = c("2b1f18"), Q = c("36281e"),
  -- pergaminho
  ["1"] = c("6a4a2e"), ["2"] = c("9c8460"), ["3"] = c("c4ad84"), ["4"] = c("dccaa2"), ["5"] = c("eadcbf"), ["6"] = c("f4ead2"),
  -- couro (botões e capa)
  l = c("1e0f0e"), m = c("2e1614"), n = c("42201c"), N = c("5a2c24"), p = c("6e3a2c"),
  -- fita
  r = c("4a1012"), R = c("6e1a1a"), s = c("922a24"), S = c("b8402e"),
  -- noite (verso da carta)
  v = c("0d0b14"), V = c("15111f"), x = c("1f1a2c"), X = c("2a2340"),
  -- luz da lanterna
  L = c("ffcf73"), M = c("fff3c8"), F = c("d9822c"),
}

-- hash determinístico (textura que não muda de um jeito para outro; nada de sorteio)
local function h(x, y, s) local n = (x * 374761393 + y * 668265263 + (s or 0) * 2147483647) % 4294967296; n = (n ~ (n >> 13)) * 1274126177 % 4294967296; return (n ~ (n >> 16)) % 1000 / 1000 end

local function img_de(W, H) return Image(W, H, ColorMode.RGB) end
local function px(img, x, y, ch) if ch and ch ~= "." and x >= 0 and y >= 0 and x < img.width and y < img.height then img:drawPixel(x, y, COR[ch] or ch) end end
local function texto(img, x0, y0, linhas)
  for j, l in ipairs(linhas) do for i = 1, #l do px(img, x0 + i - 1, y0 + j - 1, l:sub(i, i)) end end
end
local function espelha_h(linhas) local t = {} for i, l in ipairs(linhas) do t[i] = l:reverse() end return t end
local function espelha_v(linhas) local t = {} for i = #linhas, 1, -1 do t[#t + 1] = linhas[i] end return t end
-- carimba o canto nos 4 cantos (espelhado)
local function cantos(img, canto)
  local w, hh = #canto[1], #canto
  texto(img, 0, 0, canto)
  texto(img, img.width - w, 0, espelha_h(canto))
  texto(img, 0, img.height - hh, espelha_v(canto))
  texto(img, img.width - w, img.height - hh, espelha_v(espelha_h(canto)))
end
-- anéis da borda: aneis[d] = {cor de cima/esquerda, cor de baixo/direita}; meio(x, y) = letra
local function nove(W, H, aneis, meio)
  local img = img_de(W, H)
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local d = math.min(x, y, W - 1 - x, H - 1 - y)
      local ch
      if aneis[d + 1] then
        local claro = (x == d or y == d) and not (x == W - 1 - d or y == H - 1 - d)
        local par = aneis[d + 1]
        ch = claro and par[1] or par[2]
      else
        ch = meio(x, y)
      end
      px(img, x, y, ch)
    end
  end
  return img
end
local function salvar(img, nome)
  img:saveAs(app.fs.joinPath(pasta, nome .. ".png"))
  local g = Image(img)
  g:resize(img.width * 3, img.height * 3)
  g:saveAs(app.fs.joinPath(pasta, nome .. "_3x.png"))
  print("ok: " .. nome)
end

-- ===================== placa: madeira escura, ferro e filete de ouro =====================
local function madeira(x, y)
  local tabua = (y % 6 == 0) and "k" or ((y % 6 == 1) and "Q" or "q")
  if tabua == "q" and h(x, y, 1) < 0.18 then tabua = "K" end
  if tabua == "q" and h(x // 3, y, 2) < 0.08 then tabua = "Q" end
  return tabua
end
local placa = nove(24, 24, {
  { "O", "O" }, { "d", "b" }, { "c", "b" }, { "c", "a" }, { "a", "a" }, { "Z", "y" }, { "O", "O" },
}, madeira)
cantos(placa, {
  "OOOOOOOO",
  "OeddcbbO",
  "OdZWZzbO",
  "OdWMZzaO",
  "OcZZzyaO",
  "ObzzyyaO",
  "ObbaaaOO",
  "OOOOOOO.",
})
salvar(placa, "placa")

-- placa simples (caixas pequenas): só ferro
local simples = nove(12, 12, { { "O", "O" }, { "d", "b" }, { "b", "a" }, { "O", "O" } }, madeira)
salvar(simples, "placa_simples")

-- ===================== pergaminho envelhecido =====================
local function papel(x, y)
  local v = h(x, y, 3)
  if v < 0.06 then return "4" end
  if v > 0.97 then return "6" end
  return "5"
end
local perg = nove(24, 24, { { "O", "O" }, { "2", "1" }, { "3", "2" }, { "4", "3" }, { "5", "4" } }, papel)
cantos(perg, {
  "OOOOOO",
  "O1223.",
  "O24...",
  "O2....",
  "O3....",
  "O.....",
})
-- marcas de queimado nas bordas, em lugares fixos
for _, p in ipairs({ { 9, 1 }, { 10, 1 }, { 14, 22 }, { 1, 13 }, { 22, 8 } }) do px(perg, p[1], p[2], "1") end
salvar(perg, "pergaminho")

-- ===================== botões de couro com cantoneiras de ferro =====================
local function couro(base, escuro)
  return function(x, y)
    local v = h(x, y, 4)
    if v < 0.12 then return escuro end
    return base
  end
end
local canto_botao = {
  "OOOOOO",
  "OedcbO",
  "OdcbO.",
  "OcbO..",
  "ObO...",
  "OO....",
}
local function botao(nome, aneis, base, escuro, canto)
  local b = nove(24, 24, aneis, couro(base, escuro))
  cantos(b, canto or canto_botao)
  salvar(b, nome)
end
botao("botao", { { "O", "O" }, { "N", "l" }, { "n", "m" }, { "Z", "y" } }, "n", "m")
botao("botao_sobre", { { "O", "O" }, { "W", "z" }, { "p", "n" }, { "W", "Z" } }, "N", "n")
botao("botao_apertado", { { "O", "O" }, { "m", "N" }, { "l", "n" }, { "y", "Z" } }, "m", "l")
botao("botao_desligado", { { "O", "O" }, { "b", "a" }, { "a", "a" }, { "b", "a" } }, "a", "O",
  { "OOOOOO", "ObbaaO", "ObaaO.", "OaaO..", "OaO...", "OO...." })

-- ===================== a dica do mouse: um retalho de pergaminho =====================
local dica = nove(14, 14, { { "O", "O" }, { "3", "1" }, { "4", "2" } }, papel)
cantos(dica, { "OOO", "O3.", "O.." })
salvar(dica, "dica")

-- ===================== páginas e capa do livro =====================
-- página da esquerda: a lombada (com a sombra da dobra) fica na borda direita
local function pagina(esquerda)
  local W, H = 32, 32
  local img = img_de(W, H)
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local dx_lomb = esquerda and (W - 1 - x) or x
      local d = math.min(x, y, W - 1 - x, H - 1 - y)
      local ch = papel(x, y)
      if dx_lomb <= 0 then ch = "2"
      elseif dx_lomb == 1 then ch = "3"
      elseif dx_lomb <= 3 then ch = "4"
      elseif d == 0 then ch = "O"
      elseif d == 1 then ch = (y == 1 or (esquerda and x == 1) or (not esquerda and x == W - 2)) and "3" or "2"
      elseif d == 2 then ch = "4" end
      if y == 0 or y == H - 1 then ch = "O" end
      px(img, x, y, ch)
    end
  end
  -- folhas de baixo (a grossura do livro) na borda de fora
  for y = 2, H - 3 do px(img, esquerda and 0 or W - 1, y, "O") end
  return img
end
salvar(pagina(true), "pagina_esq")
salvar(pagina(false), "pagina_dir")
local capa = nove(32, 32, { { "O", "O" }, { "p", "m" }, { "N", "l" }, { "n", "l" }, { "y", "y" }, { "n", "m" } },
  function(x, y) return (h(x, y, 5) < 0.15) and "m" or "n" end)
cantos(capa, {
  "OOOOOOOOOO",
  "OWZZZzzyO.",
  "OZWZzzyO..",
  "OZZMZyO...",
  "OZzZyO....",
  "OzzyO.....",
  "OzyO......",
  "OyO.......",
  "OO........",
  "O.........",
})
salvar(capa, "capa")

-- ===================== o livro escuro (o Grimório) =====================
-- velino escurecido (quase couro), com a sombra da dobra; a capa de couro negro com cantoneiras de ferro
local ESC = {
  A = c("120e12"), B = c("1c1619"), C = c("261e20"), D = c("30262a"), E = c("3a2e30"), G = c("46383a"),
}
for k, v in pairs(ESC) do COR[k] = v end
local function velino(x, y)
  local v = h(x, y, 8)
  if v < 0.07 then return "C" end
  if v > 0.96 then return "E" end
  return "D"
end
local function pagina_escura(esquerda)
  local W, H = 32, 32
  local img = img_de(W, H)
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local dx_lomb = esquerda and (W - 1 - x) or x
      local d = math.min(x, y, W - 1 - x, H - 1 - y)
      local ch = velino(x, y)
      if dx_lomb <= 0 then ch = "A"
      elseif dx_lomb == 1 then ch = "B"
      elseif dx_lomb <= 3 then ch = "C"
      elseif d == 0 then ch = "O"
      elseif d == 1 then ch = "B"
      elseif d == 2 then ch = "C" end
      if y == 0 or y == H - 1 then ch = "O" end
      px(img, x, y, ch)
    end
  end
  return img
end
salvar(pagina_escura(true), "pagina_escura_esq")
salvar(pagina_escura(false), "pagina_escura_dir")
local capa_escura = nove(32, 32, { { "O", "O" }, { "b", "a" }, { "A", "A" }, { "B", "A" }, { "c", "a" }, { "B", "A" } },
  function(x, y) return (h(x, y, 9) < 0.12) and "A" or "B" end)
cantos(capa_escura, {
  "OOOOOOOOOO",
  "OeddcccbO.",
  "OdeddcbO..",
  "OddWdbO...",
  "OcddbO....",
  "OccbO.....",
  "OcbO......",
  "ObO.......",
  "OO........",
  "O.........",
})
salvar(capa_escura, "capa_escura")

-- ===================== a fita de marcador =====================
local fita = img_de(10, 24)
texto(fita, 0, 0, {
  "OOOOOOOOOO", "ORsSSSSsRO", "ORsSSSSsRO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO",
  "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO", "OrRsSSsRrO",
  "OrRsSSsRrO", "OrRsSSsRrO", "OrRssssRrO", "OrRRsRRRrO", "OrrRRRRrrO", "OrrrOOrrrO", "OrrO..OrrO", "OOO....OOO",
})
salvar(fita, "fita")

-- ===================== o verso das cartas =====================
-- couro de noite com o filete de ouro e, no meio, o selo: a lanterna do logo acesa dentro de um anel, a
-- Bruma embaixo e as estrelas em cima. 120x180 (a carta mostra em 2x).
local VW, VH = 120, 180
local verso = img_de(VW, VH)
for y = 0, VH - 1 do
  for x = 0, VW - 1 do
    -- couro gravado: losangos finos, mais escuros nas bordas
    local d = math.min(x, y, VW - 1 - x, VH - 1 - y)
    local ch = "V"
    if (x + y) % 12 == 0 or (x - y) % 12 == 0 then ch = "x" end
    if h(x, y, 6) < 0.08 then ch = "v" end
    if d < 14 then ch = (ch == "x") and "V" or "v" end
    px(verso, x, y, ch)
  end
end
-- molduras: contorno, ouro, escuro, ouro fino
for d, par in ipairs({ { "O", "O" }, { "W", "z" }, { "Z", "y" }, { "O", "O" }, { "v", "v" }, { "v", "v" }, { "z", "y" }, { "O", "O" } }) do
  local k = d - 1
  for x = k, VW - 1 - k do
    px(verso, x, k, par[1]); px(verso, x, VH - 1 - k, par[2])
  end
  for y = k, VH - 1 - k do
    px(verso, k, y, par[1]); px(verso, VW - 1 - k, y, par[2])
  end
end
local canto_verso = {
  "OOOOOOOOOOOO",
  "OWZZZzzzyyO.",
  "OZWZzO......",
  "OZZO........",
  "OZz.Z.......",
  "Ozz.ZZ......",
  "OzO..ZZ.....",
  "Oz....ZzO...",
  "Oy.....zO...",
  "Oy......O...",
  "O...........",
  "............",
}
texto(verso, 7, 7, canto_verso)
texto(verso, VW - 7 - 12, 7, espelha_h(canto_verso))
texto(verso, 7, VH - 7 - 12, espelha_v(canto_verso))
texto(verso, VW - 7 - 12, VH - 7 - 12, espelha_v(espelha_h(canto_verso)))
-- estrelas fixas no alto
for _, p in ipairs({ { 30, 30 }, { 44, 22 }, { 78, 26 }, { 92, 36 }, { 60, 18 }, { 24, 48 }, { 98, 52 } }) do
  px(verso, p[1], p[2], "6"); px(verso, p[1] + 1, p[2], "4"); px(verso, p[1] - 1, p[2], "4"); px(verso, p[1], p[2] - 1, "4"); px(verso, p[1], p[2] + 1, "4")
end
-- o anel do selo (círculo de ouro duplo) e o halo
local cx, cy, R = 60, 92, 30
for y = 0, VH - 1 do
  for x = 0, VW - 1 do
    local dd = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
    if dd < R - 3 and h(x, y, 7) < (1 - dd / R) * 0.35 then px(verso, x, y, "X") end
    if math.abs(dd - R) < 0.7 then px(verso, x, y, (y < cy) and "Z" or "z")
    elseif math.abs(dd - (R + 1.4)) < 0.5 then px(verso, x, y, "O")
    elseif math.abs(dd - (R - 3)) < 0.55 then px(verso, x, y, (y < cy) and "z" or "y") end
  end
end
-- raios curtos em volta (12, iguais)
for k = 0, 11 do
  local ang = k * math.pi / 6
  for r = R + 3, R + 7 do
    px(verso, math.floor(cx + math.cos(ang) * r + 0.5), math.floor(cy + math.sin(ang) * r + 0.5), (r < R + 6) and "z" or "y")
  end
end
-- a lanterna (a mesma do logo), acesa, em pixel dobrado
local function texto2(img, x0, y0, linhas)
  for j, l in ipairs(linhas) do
    for i = 1, #l do
      local ch = l:sub(i, i)
      for dy = 0, 1 do for dx = 0, 1 do px(img, x0 + (i - 1) * 2 + dx, y0 + (j - 1) * 2 + dy, ch) end end
    end
  end
end
texto2(verso, cx - 16, cy - 19, {
  ".......OO.......",
  "......OZZO......",
  ".....OZOOZO.....",
  "....OOZZZZOO....",
  "...OZWWZZZZzO...",
  "..OOOOOOOOOOOO..",
  "..OzO.LLLL.OyO..",
  "..OzOLLMMLLOyO..",
  "..OZOLMMMMLOzO..",
  "..OZOLMMMMLOzO..",
  "..OzOLLMMLLOyO..",
  "..OzO.LFFL.OyO..",
  "..OzOF.LL.FOyO..",
  "..OOOOOOOOOOOO..",
  "...OZWZZZZzyO...",
  "....OOOOOOOO....",
  ".....OzzzyO.....",
  "......OOOO......",
})
-- a Bruma: três ondas embaixo do selo
for k = 0, 2 do
  local yb = cy + R + 14 + k * 7
  for x = 22, VW - 23 do
    local yy = yb + math.floor(math.sin((x + k * 9) * 0.21) * 2 + 0.5)
    px(verso, x, yy, (k == 0) and "X" or "x")
    if (x + k) % 3 == 0 then px(verso, x, yy + 1, "x") end
  end
end
-- losangos de ouro no alto e embaixo
for _, yy in ipairs({ 22, VH - 23 }) do
  texto(verso, cx - 4, yy - 4, { "....O....", "...OZO...", "..OZWZO..", ".OZWMWZO.", "..OzZyO..", "...OyO...", "....O...." })
end
verso:saveAs(app.fs.joinPath(pasta, "verso_carta.png"))
print("ok: verso_carta")
