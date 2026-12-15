-- Importa a arte da equipe (arte/sprites e arte/bustos) para o formato do jogo: assets/sprites/<nome>_sheet.png
-- (todos os quadros numa fila) e <nome>.json (w, h, pes, quadros e as animações com o tempo de cada quadro).
--
-- As folhas da equipe têm 8 linhas de 8 quadros: idle e move, de perfil para a direita, de frente, de costas
-- e de perfil para a esquerda (que espelha a direita). O jogo usa a direita (e espelha para a esquerda), a
-- frente (prefixo "frente_") e as costas ("costas_"). As ações que as folhas não trazem (o golpe, o aparo, o
-- bote, a dor, a comemoração...) saem dos próprios quadros, deslocados uns pixels; o clarão e a cor do
-- impacto vêm do shader no jogo. Olhos, lanternas e brasas (amarelo, laranja e ciano bem vivos) vão com alfa
-- 250 na folha, para brilharem sozinhos no escuro (shaders/sprite_pixel.gdshader).
--
-- Rode: aseprite -b --script tools/pixel/importar.lua
local raiz = app.fs.filePath(app.fs.filePath(app.fs.filePath(debug.getinfo(1, "S").source:sub(2))))
local ARTE = app.fs.joinPath(raiz, "arte")
local SAIDA = app.fs.joinPath(raiz, "assets", "sprites")
local NOMES = { guerreiro = "escolta", pato = "mercador" } -- o nome da equipe -> o nome no jogo
local ALFA_BRILHO = 250

local function ler_json(caminho)
  local f = io.open(caminho, "r")
  local t = f:read("a")
  f:close()
  return json.decode(t)
end

-- recorta a célula (x, y, w, h) da folha
local function celula(folha, x, y, w, h)
  local img = Image(w, h, ColorMode.RGB)
  img:drawImage(folha, Point(-x, -y))
  return img
end

-- o quadro deslocado (dx, dy) dentro da mesma célula
local function deslocar(img, dx, dy)
  local out = Image(img.width, img.height, ColorMode.RGB)
  out:drawImage(img, Point(dx, dy))
  return out
end

-- empinar: cada coluna sobe conforme a distância do pivô (as patas de trás ficam no chão)
local function inclinar(img, k, px)
  local out = Image(img.width, img.height, ColorMode.RGB)
  for x = 0, img.width - 1 do
    local sobe = x > px and math.floor((x - px) * k + 0.5) or 0
    for y = 0, img.height - 1 do
      local c = img:getPixel(x, y)
      if app.pixelColor.rgbaA(c) > 0 and y - sobe >= 0 then out:drawPixel(x, y - sobe, c) end
    end
  end
  return out
end

-- os pixels que acendem no escuro: amarelo/laranja ou ciano bem vivos e claros
local function marcar_brilho(img)
  for y = 0, img.height - 1 do
    for x = 0, img.width - 1 do
      local c = img:getPixel(x, y)
      local a = app.pixelColor.rgbaA(c)
      if a > 0 then
        local r, g, b = app.pixelColor.rgbaR(c) / 255, app.pixelColor.rgbaG(c) / 255, app.pixelColor.rgbaB(c) / 255
        local mx, mn = math.max(r, g, b), math.min(r, g, b)
        local s = mx > 0 and (mx - mn) / mx or 0
        local h = 0
        if mx > mn then
          if mx == r then h = 60 * (((g - b) / (mx - mn)) % 6)
          elseif mx == g then h = 60 * ((b - r) / (mx - mn) + 2)
          else h = 60 * ((r - g) / (mx - mn) + 4) end
        end
        local quente = h >= 32 and h <= 58 and mx >= 0.9 and s >= 0.45
        local frio = h >= 165 and h <= 200 and mx >= 0.85 and s >= 0.4
        if quente or frio then
          img:drawPixel(x, y, Color{ r = math.floor(r * 255), g = math.floor(g * 255), b = math.floor(b * 255), a = ALFA_BRILHO })
        end
      end
    end
  end
  return img
end

-- salva a fila de quadros e o .json no formato do jogo
local function salvar(nome, w, h, pes, anims)
  local total = 0
  for _, an in ipairs(anims) do total = total + #an[2] end
  local folha = Image(w * total, h, ColorMode.RGB)
  local indice = {}
  local n = 0
  for _, an in ipairs(anims) do
    local inicio = n
    for _, img in ipairs(an[2]) do
      folha:drawImage(img, Point(n * w, 0))
      n = n + 1
    end
    local ms = an[3]
    local ms_txt = type(ms) == "table" and ("[" .. table.concat(ms, ", ") .. "]") or tostring(ms)
    indice[#indice + 1] = string.format('"%s": [%d, %d, %s]', an[1], inicio, #an[2], ms_txt)
  end
  folha:saveAs(app.fs.joinPath(SAIDA, nome .. "_sheet.png"))
  local f = io.open(app.fs.joinPath(SAIDA, nome .. ".json"), "w")
  f:write(string.format('{"w": %d, "h": %d, "pes": %d, "quadros": %d, "anims": {%s}}\n', w, h, pes, n,
    table.concat(indice, ", ")))
  f:close()
  print(string.format("ok: %s (%d quadros)", nome, n))
end

-- ===================== os personagens e monstros =====================
local dados = ler_json(app.fs.joinPath(ARTE, "sprites", "roadmancer.json"))
local MONSTROS = { lobo = true, goblin = true, esqueleto = true, harpia = true, mimico = true, dragao = true,
  corvo = true, espantalho = true }
for _, c in ipairs(dados.characters) do
  local folha = Image{ fromFile = app.fs.joinPath(ARTE, "sprites", c.sheet) }
  local w, h = c.w, c.h
  local q = {} -- q[tag] = { quadros, ms }
  for _, an in ipairs(c.animations) do
    local lista = {}
    for _, f in ipairs(an.frames) do
      lista[#lista + 1] = marcar_brilho(celula(folha, f.x, f.y, f.w, f.h))
    end
    q[an.tag] = { lista, an.durationMs }
  end
  local nome = NOMES[c.id] or c.id
  local anims = {
    { "parado", q.idle_right[1], q.idle_right[2] },
    { "anda", q.move_right[1], q.move_right[2] },
    { "frente_parado", q.idle_front[1], q.idle_front[2] },
    { "frente_anda", q.move_front[1], q.move_front[2] },
    { "costas_parado", q.idle_back[1], q.idle_back[2] },
    { "costas_anda", q.move_back[1], q.move_back[2] },
  }
  local parado = q.idle_right[1]
  local anda = q.move_right[1]
  local frente = q.idle_front[1]
  local function mais(nome_an, quadros, ms) anims[#anims + 1] = { nome_an, quadros, ms } end
  if nome == "escolta" then
    mais("guarda", { parado[1] }, 200)
    mais("aparo", { deslocar(parado[1], -2, 0), parado[1] }, { 120, 220 })
    mais("golpe", { deslocar(anda[3], -3, 0), deslocar(anda[6], 5, 0), deslocar(anda[7], 3, 0) }, { 170, 90, 260 })
    mais("comemora", { deslocar(frente[1], 0, -3), frente[1] }, 200)
    mais("susto", { deslocar(parado[1], -3, -1) }, 300)
    mais("ferido", { deslocar(parado[1], -4, 0) }, 300)
  elseif nome == "cavalo" then
    mais("relincha", { deslocar(parado[1], 0, -2), parado[3] }, { 220, 380 })
    mais("empina", { inclinar(parado[1], 0.08, c.pivot.x - 20), inclinar(parado[1], 0.16, c.pivot.x - 20),
      inclinar(parado[1], 0.06, c.pivot.x - 20) }, { 150, 300, 200 })
  elseif nome == "mercador" then
    mais("acena", { deslocar(frente[1], 0, -2), frente[2], deslocar(frente[1], 0, -2), frente[2] }, 150)
    mais("comemora", { deslocar(frente[1], 0, -3), frente[1] }, 200)
  elseif MONSTROS[nome] then
    mais("bote", { deslocar(anda[3], -3, 0), deslocar(anda[6], 6, 0) }, { 200, 300 })
    mais("ferido", { deslocar(parado[1], -4, 0) }, 300)
  end
  salvar(nome, w, h, c.pivot.y, anims)
end

-- ===================== os bustos dos guias =====================
local bustos = ler_json(app.fs.joinPath(ARTE, "bustos", "Bustos.json"))
for _, p in ipairs(bustos.portraits) do
  local folha = Image{ fromFile = app.fs.joinPath(ARTE, "bustos", p.sheet) }
  local w, h = bustos.frameWidth, bustos.frameHeight
  local lista = {}
  for _, f in ipairs(p.frames) do lista[#lista + 1] = celula(folha, f.x, f.y, w, h) end
  -- a silhueta (o guia trancado): tudo num roxo-noite só
  local sil = Image(w, h, ColorMode.RGB)
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      if app.pixelColor.rgbaA(lista[1]:getPixel(x, y)) > 0 then sil:drawPixel(x, y, Color{ r = 22, g = 18, b = 30, a = 255 }) end
    end
  end
  salvar("retrato_" .. string.lower(p.name), w, h, h, { { "parado", lista, bustos.frameTimeMs }, { "trancada", { sil }, 1000 } })
end
