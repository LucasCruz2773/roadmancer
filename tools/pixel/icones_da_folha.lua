-- Recorta a folha de ícones da equipe (arte/icones/folha_amuletos_hud.png: 6 colunas x 4 linhas, células de
-- 256x256, fundo verde liso) e grava cada ícone em 32x32 em assets/ui/icones.
--
-- Para cada célula: tira o fundo verde; reduz 8x escolhendo, em cada bloco de 8x8, a cor que mais aparece
-- (cores parecidas contam juntas; a cor final é a média delas), para o pixel ficar duro, sem mistura; põe o
-- contorno escuro onde a redução comeu a borda; e centraliza no quadro de 32x32.
--
--   aseprite -b --script-param folha=arte/icones/folha_amuletos_hud.png --script-param saida=assets/ui/icones \
--     --script tools/pixel/icones_da_folha.lua
--
-- Ícone novo segue esta folha (é o padrão de design): 32x32, contorno escuro de 1 pixel puxado para o roxo,
-- três tons por material, luz de cima à esquerda, sombra azul-marinho, o calor só no que brilha.

local NOMES = {
  "amuleto_bussola", "amuleto_lanterna_eterna", "amuleto_mapa", "amuleto_broquel", "amuleto_bota", "amuleto_dado",
  "amuleto_cantil", "amuleto_moeda", "amuleto_tambor", "amuleto_sino", "amuleto_coroa", "amuleto_coracao",
  "hud_brilho", "hud_fervor", "hud_luz", "hud_impeto", "hud_ouro", "hud_moeda",
  "hud_escudo", "hud_lanterna", "hud_lanterna_apagada", "hud_baralho", "hud_forca", "hud_golpe",
}
local COLUNAS, LINHAS = 6, 4
local LADO = 32
local CONTORNO = { 26, 16, 32 }

local pc = app.pixelColor
local folha = Image{ fromFile = app.params["folha"] }
local saida = app.params["saida"]
local cw = folha.width // COLUNAS
local ch = folha.height // LINHAS
local passo = cw / LADO

local function verde(r, g, b)
  return g > 120 and g - math.max(r, b) > 55
end

local function escuro(c)
  return (c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11) < 60
end

for k = 0, #NOMES - 1 do
  local cx = (k % COLUNAS) * cw
  local cy = (k // COLUNAS) * ch
  -- 1) a redução: um pixel por bloco
  local px = {}
  for y = 0, LADO - 1 do
    px[y] = {}
    for x = 0, LADO - 1 do
      local caixas = {}
      local total, cheios = 0, 0
      local x0 = math.floor(cx + x * passo)
      local x1 = math.floor(cx + (x + 1) * passo) - 1
      local y0 = math.floor(cy + y * passo)
      local y1 = math.floor(cy + (y + 1) * passo) - 1
      for sy = y0, y1 do
        for sx = x0, x1 do
          local v = folha:getPixel(sx, sy)
          local r, g, b = pc.rgbaR(v), pc.rgbaG(v), pc.rgbaB(v)
          total = total + 1
          if not verde(r, g, b) then
            cheios = cheios + 1
            local chave = (r // 24) * 10000 + (g // 24) * 100 + (b // 24)
            local cx2 = caixas[chave]
            if cx2 == nil then
              cx2 = { 0, 0, 0, 0 }
              caixas[chave] = cx2
            end
            cx2[1] = cx2[1] + 1
            cx2[2] = cx2[2] + r
            cx2[3] = cx2[3] + g
            cx2[4] = cx2[4] + b
          end
        end
      end
      if cheios / total >= 0.38 then
        local melhor = nil
        for _, c in pairs(caixas) do
          if melhor == nil or c[1] > melhor[1] then
            melhor = c
          end
        end
        px[y][x] = { melhor[2] // melhor[1], melhor[3] // melhor[1], melhor[4] // melhor[1] }
      end
    end
  end
  -- 2) o contorno: onde a borda clara encosta no vazio, o vazio vira contorno escuro
  local novos = {}
  for y = 0, LADO - 1 do
    for x = 0, LADO - 1 do
      if px[y][x] == nil then
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local nx, ny = x + d[1], y + d[2]
          if nx >= 0 and ny >= 0 and nx < LADO and ny < LADO and px[ny][nx] and not escuro(px[ny][nx]) then
            table.insert(novos, { x, y })
            break
          end
        end
      end
    end
  end
  for _, p in ipairs(novos) do
    px[p[2]][p[1]] = CONTORNO
  end
  -- 3) centraliza
  local minx, miny, maxx, maxy = LADO, LADO, -1, -1
  for y = 0, LADO - 1 do
    for x = 0, LADO - 1 do
      if px[y][x] then
        minx = math.min(minx, x); maxx = math.max(maxx, x)
        miny = math.min(miny, y); maxy = math.max(maxy, y)
      end
    end
  end
  local dx = (LADO - (maxx - minx + 1)) // 2 - minx
  local dy = (LADO - (maxy - miny + 1)) // 2 - miny
  local img = Image(LADO, LADO, ColorMode.RGB)
  img:clear(pc.rgba(0, 0, 0, 0))
  for y = 0, LADO - 1 do
    for x = 0, LADO - 1 do
      local c = px[y][x]
      if c then
        img:drawPixel(x + dx, y + dy, pc.rgba(c[1], c[2], c[3], 255))
      end
    end
  end
  img:saveAs(saida .. "/" .. NOMES[k + 1] .. ".png")
  print(NOMES[k + 1] .. string.format("  %dx%d", maxx - minx + 1, maxy - miny + 1))
end
