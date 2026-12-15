-- Base dos personagens em pixel art (tools/pixel/*.lua): cada personagem é desenhado em texto, uma letra
-- por pixel, e a letra diz o MATERIAL (aço, pele, túnica, pelo...). O sombreado sai sozinho, com a luz de
-- cima à esquerda (borda de cima/esquerda clara, de baixo/direita escura, o canto de cima com brilho), e o
-- contorno escuro também (só por fora: entre um material e outro quem separa é a sombra, o contorno seletivo
-- do pixel art). Algumas letras são cores fixas (olho, olho aceso, contorno).
local M = {}

local function c(hex) return Color{ r = tonumber(hex:sub(1,2),16), g = tonumber(hex:sub(3,4),16), b = tonumber(hex:sub(5,6),16), a = 255 } end
M.c = c

-- rampas: escuro, meio, claro, brilho
M.RAMPAS = {
  H = { c("3e4550"), c("6b7682"), c("a7b2bd"), c("e4ecf0") }, -- aço do elmo
  F = { c("8a4c3a"), c("c27f60"), c("e3a882"), c("f4c9a4") }, -- pele
  B = { c("2e1c14"), c("4e3020"), c("6e4630"), c("8a5c3e") }, -- barba
  T = { c("4a1418"), c("7a2024"), c("a83a2c"), c("c85a3c") }, -- túnica vermelha
  C = { c("2a0a0e"), c("481418"), c("62201e"), c("7a2c24") }, -- capa
  M = { c("2e333c"), c("4f5763"), c("7a838e"), c("a0a8b2") }, -- cota de malha
  S = { c("172238"), c("2c446a"), c("46689a"), c("6a8cbc") }, -- escudo
  R = { c("6a4a14"), c("a8782a"), c("d8a83c"), c("ffe08a") }, -- aro / ouro
  G = { c("6a4a14"), c("a8782a"), c("d8a83c"), c("ffe08a") }, -- ouro
  L = { c("1e1410"), c("3e2a1e"), c("5e4230"), c("7e5a40") }, -- couro
  P = { c("1e1a24"), c("2e2836"), c("443c4c"), c("5a5064") }, -- calça
  W = { c("5a636e"), c("9aa4ae"), c("d0d8de"), c("ffffff") }, -- lâmina
  V = { c("141118"), c("221d28"), c("302a38"), c("3e3648") }, -- calça da perna de trás
  A = { c("3a2418"), c("5e3c26"), c("7e5434"), c("9a6c44") }, -- pelo do cavalo
  N = { c("1a1210"), c("2a1e18"), c("3e2c22"), c("52382a") }, -- crina e rabo
  I = { c("2a1c14"), c("4a3224"), c("6a4a34"), c("8a6448") }, -- pernas de trás do cavalo (mais escuras)
  J = { c("2e4a1e"), c("4a6e2a"), c("6e9238"), c("94b450") }, -- pele de goblin
  o = { c("6e6656"), c("a49a82"), c("cfc6ae"), c("eee8d4") }, -- osso
  r = { c("4a2a1a"), c("7a4426"), c("a0602e"), c("c07a3a") }, -- ferrugem
  f = { c("221a2a"), c("3a2c46"), c("54406a"), c("6e5888") }, -- penas (harpia)
  h = { c("3a2416"), c("5e3c22"), c("845632"), c("a8744a") }, -- madeira (mímico, cabo)
  m = { c("2a2530"), c("443c4e"), c("5e546a"), c("7a6e88") }, -- manto roxo (mercador)
  e = { c("8a8478"), c("b8b2a4"), c("dcd6c8"), c("f4f0e6") }, -- barba grisalha, pele pálida
  p = { c("6a3a1e"), c("a05a28"), c("c8843a"), c("e8b060") }, -- palha (espantalho)
  s = { c("3e3424"), c("5e5038"), c("7e6c4c"), c("9a8862") }, -- saco de estopa (espantalho)
  t = { c("1a1418"), c("2a2228"), c("3c3238"), c("504448") }, -- corvo (preto azulado)
  u = { c("16302e"), c("24504a"), c("387066"), c("5a9a88") }, -- capuz verde-azulado (Mira)
  i = { c("8a3c12"), c("b85a1a"), c("d8802a"), c("f0a848") }, -- cabelo ruivo
  n = { c("2a4a1a"), c("3e6a26"), c("5a8a34"), c("7aac48") }, -- folhas (Sálvia)
  a = { c("5a1a1a"), c("8a2a22"), c("b03e2c"), c("d05a3c") }, -- turbante vermelho (Bento)
  U = { c("140e0a"), c("2a1c14"), c("3e2c20"), c("543c2c") }, -- bota da perna de trás
  -- lobo
  Z = { c("32353c"), c("525760"), c("737983"), c("9aa0a8") }, -- pelo escuro (dorso)
  Y = { c("4a4e56"), c("6e737c"), c("959aa3"), c("b8bdc4") }, -- pelo claro (barriga, peito)
  K = { c("101014"), c("1c1c22"), c("2a2a30"), c("3a3a42") }, -- focinho, pata
  D = { c("c8c0b0"), c("e8e0cc"), c("fff8e8"), c("ffffff") }, -- dentes
}
M.FIXAS = { E = c("120e10"), X = c("ff5a2a"), Q = c("ffd23f"), O = c("1c1520"), -- olho, olho aceso, brilho, contorno
  k = c("2a0a0e"), -- dobra da capa
  w = c("fff6dc"), -- brilho branco (reflexo no metal, no olho)
  q = c("7a1a18"), -- boca, sangue
}
M.CONTORNO = c("1c1520")

-- a partir de linhas de texto (material por letra), pinta com sombreado e contorno numa Image
function M.pintar(img, linhas, ox, oy, opcoes)
  opcoes = opcoes or {}
  local h = #linhas
  local w = 0
  for _, l in ipairs(linhas) do w = math.max(w, #l) end
  local function at(x, y)
    if y < 1 or y > h or x < 1 then return "." end
    local l = linhas[y]
    if x > #l then return "." end
    return l:sub(x, x)
  end
  local function cheio(ch) return ch ~= "." and ch ~= " " end
  for y = 1, h do
    for x = 1, w do
      local ch = at(x, y)
      local px, py = ox + x - 1, oy + y - 1
      if cheio(ch) then
        local cor
        local extras = opcoes.fixas or {}
        if extras[ch] then
          cor = extras[ch]
        elseif M.FIXAS[ch] then
          cor = M.FIXAS[ch]
        elseif M.RAMPAS[ch] then
          local r = M.RAMPAS[ch]
          local cima, esq = at(x, y - 1), at(x - 1, y)
          local baixo, dir = at(x, y + 1), at(x + 1, y)
          local k = 2
          local fora_c = cima ~= ch
          local fora_e = esq ~= ch
          local fora_b = baixo ~= ch
          local fora_d = dir ~= ch
          if fora_c and fora_e then k = 4
          elseif fora_c or fora_e then k = 3
          elseif fora_b or fora_d then k = 1 end
          -- textura da malha: xadrez
          if ch == "M" and k == 2 and ((x + y) % 2 == 0) then k = 1 end
          if opcoes.sem_brilho and k == 4 then k = 3 end
          cor = r[k]
        end
        if cor and px >= 0 and py >= 0 and px < img.width and py < img.height then img:drawPixel(px, py, cor) end
      else
        -- contorno: vazio colado (4 vizinhos) em algo cheio
        local perto = cheio(at(x - 1, y)) or cheio(at(x + 1, y)) or cheio(at(x, y - 1)) or cheio(at(x, y + 1))
        if perto and px >= 0 and py >= 0 and px < img.width and py < img.height then
          img:drawPixel(px, py, M.CONTORNO)
        end
      end
    end
  end
  -- contorno também na borda de fora da grade
  for y = 1, h do
    local px1, py = ox - 1, oy + y - 1
    if cheio(at(1, y)) and px1 >= 0 then img:drawPixel(px1, py, M.CONTORNO) end
    local px2 = ox + w
    if cheio(at(w, y)) and px2 < img.width then img:drawPixel(px2, py, M.CONTORNO) end
  end
  for x = 1, w do
    local px, py1 = ox + x - 1, oy - 1
    if cheio(at(x, 1)) and py1 >= 0 then img:drawPixel(px, py1, M.CONTORNO) end
    local py2 = oy + h
    if cheio(at(x, h)) and py2 < img.height then img:drawPixel(px, py2, M.CONTORNO) end
  end
end



-- monta um sprite com camadas e tags a partir de animações {nome, {quadros}, ms} e salva .aseprite + folha
-- (todos os quadros numa fila, na ordem das animações) + um .json pequeno com onde começa cada animação
function M.salvar(cfg)
  local W, H = cfg.w, cfg.h
  local spr = Sprite(W, H, ColorMode.RGB)
  spr.layers[1].name = "personagem"
  local n = 0
  local indice = {}
  for _, anim in ipairs(cfg.anims) do
    local inicio = n + 1
    for _, img in ipairs(anim[2]) do
      n = n + 1
      if n > 1 then spr:newEmptyFrame() end
      spr.frames[n].duration = (type(anim[3]) == "table" and anim[3][n - inicio + 1] or anim[3]) / 1000
      spr:newCel(spr.layers[1], n, img, Point(0, 0))
    end
    local tag = spr:newTag(inicio, n)
    tag.name = anim[1]
    local ms = anim[3]
    local ms_txt = type(ms) == "table" and ("[" .. table.concat(ms, ", ") .. "]") or tostring(ms)
    indice[#indice + 1] = string.format('"%s": [%d, %d, %s]', anim[1], inicio - 1, n - inicio + 1, ms_txt)
  end
  spr:saveAs(cfg.ase)
  local folha = Image(W * n, H, ColorMode.RGB)
  for q = 1, n do folha:drawSprite(spr, q, Point((q - 1) * W, 0)) end
  folha:saveAs(cfg.png)
  local f = io.open(cfg.json, "w")
  f:write(string.format('{"w": %d, "h": %d, "pes": %d, "quadros": %d, "anims": {%s}}\n', W, H, cfg.pes or (H - 2), n,
    table.concat(indice, ", ")))
  f:close()
  print("ok: " .. cfg.png .. " (" .. n .. " quadros)")
end


-- ===================================================================================================
-- Modo "à mão" (o jeito do Hotel): cada letra é uma cor exata da paleta do personagem, e o sombreado é
-- desenhado pixel a pixel. As peças (capuz, tronco, braço, pernas...) são carimbadas umas sobre as outras,
-- na ordem de trás para a frente, e o contorno de fora sai sozinho no fim de cada quadro. As mesmas peças,
-- só deslocadas ou trocadas, montam todos os quadros, para o desenho não "ferver" na animação.
-- ===================================================================================================
function M.paleta(t)
  local p = {}
  for k, v in pairs(t) do p[k] = c(v) end
  return p
end

-- `brilham`: as letras que acendem no escuro (lanterna, olhos, fogo). Vão com alfa 250 na folha, e o shader
-- (sprite_pixel.gdshader) as mostra com a luz própria, sem depender da luz da cena.
M.ALFA_BRILHO = 250
function M.carimbar(img, linhas, ox, oy, paleta, brilham)
  for y, l in ipairs(linhas) do
    for x = 1, #l do
      local ch = l:sub(x, x)
      if ch ~= "." and ch ~= " " then
        local cor = paleta[ch]
        if not cor then error("letra sem cor na paleta: '" .. ch .. "'") end
        if brilham and brilham[ch] then cor = Color{ r = cor.red, g = cor.green, b = cor.blue, a = M.ALFA_BRILHO } end
        local px, py = ox + x - 1, oy + y - 1
        if px >= 0 and py >= 0 and px < img.width and py < img.height then img:drawPixel(px, py, cor) end
      end
    end
  end
end

-- contorno de 1 pixel por fora da silhueta (4 vizinhos)
function M.contornar(img, cor)
  local W, H = img.width, img.height
  local cheio = {}
  for y = 0, H - 1 do
    for x = 0, W - 1 do cheio[y * W + x] = app.pixelColor.rgbaA(img:getPixel(x, y)) > 0 end
  end
  local function ch(x, y) return x >= 0 and y >= 0 and x < W and y < H and cheio[y * W + x] end
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      if not cheio[y * W + x] and (ch(x - 1, y) or ch(x + 1, y) or ch(x, y - 1) or ch(x, y + 1)) then
        img:drawPixel(x, y, cor)
      end
    end
  end
end

-- um quadro: {peça, x, y} na ordem de trás para a frente
function M.quadro(W, H, pecas, paleta, contorno, brilham)
  local img = Image(W, H, ColorMode.RGB)
  for _, p in ipairs(pecas) do
    if p[1] then M.carimbar(img, p[1], p[2], p[3], paleta, brilham) end
  end
  M.contornar(img, contorno or M.CONTORNO)
  return img
end

-- espelha as linhas (para a esquerda vira direita), completando com "." até a maior largura
function M.espelhar(linhas)
  local w = 0
  for _, l in ipairs(linhas) do w = math.max(w, #l) end
  local t = {}
  for i, l in ipairs(linhas) do t[i] = (l .. string.rep(".", w - #l)):reverse() end
  return t
end

-- troca letras (outra cor, a mesma forma): mapa = { ["a"] = "b", ... }
function M.recolorir(linhas, mapa)
  local t = {}
  for i, l in ipairs(linhas) do t[i] = (l:gsub(".", function(ch) return mapa[ch] or ch end)) end
  return t
end

return M
