-- Montagem comum dos sprites (a mesma ideia do Last Night Hotel): cada sprite é desenhado em texto, peça
-- por peça (um caractere por pixel, legenda na paleta), e os quadros juntam peças com deslocamentos.
-- Gera o .aseprite (camadas, quadros e tags) e a sprite sheet (uma linha por animação).
--
-- Uso, de dentro do script do personagem:
--   local M = dofile(app.fs.joinPath(app.fs.currentPath, "tools/sprite_comum.lua"))
--   M.montar{ ase = "...", png = "...", w = 24, h = 32, paleta = {...}, camadas = {...}, pecas = P,
--             anims = ANIMS, colunas = 8 }
-- Peça: { camada = "corpo", x = 6, y = 4, rows = {...} }. Quadro: lista de { "peca", dx, dy }.
-- Animação: { tag = "andar", ms = 140 (ou lista), quadros = { quadro1, quadro2, ... } }.

local M = {}

function M.peca(camada, x, y, rows)
  return { camada = camada, x = x, y = y, rows = rows }
end

function M.montar(cfg)
  local W, H = cfg.w, cfg.h
  local cores = {}
  for ch, hex in pairs(cfg.paleta) do
    cores[ch] = Color{ r = tonumber(hex:sub(1, 2), 16), g = tonumber(hex:sub(3, 4), 16),
      b = tonumber(hex:sub(5, 6), 16), a = 255 }
  end
  for nome, pc in pairs(cfg.pecas) do
    pc.nome = nome
    local larg = #pc.rows[1]
    for i, linha in ipairs(pc.rows) do
      if #linha ~= larg then
        error(nome .. ": linha " .. i .. " tem " .. #linha .. " caracteres em vez de " .. larg)
      end
    end
  end

  local function desenhar(img, pc, dx, dy)
    for ry, linha in ipairs(pc.rows) do
      for rx = 1, #linha do
        local ch = linha:sub(rx, rx)
        local cor = cores[ch]
        if cor then
          local px, py = pc.x + rx - 1 + dx, pc.y + ry - 1 + dy
          if px >= 0 and py >= 0 and px < W and py < H then img:drawPixel(px, py, cor) end
        elseif ch ~= "." then
          error("caractere sem cor '" .. ch .. "' em " .. pc.nome)
        end
      end
    end
  end

  local spr = Sprite(W, H, ColorMode.RGB)
  local camada = {}
  for i, nome in ipairs(cfg.camadas) do
    local l = (i == 1) and spr.layers[1] or spr:newLayer()
    l.name = nome
    camada[nome] = l
  end

  local nquadro = 0
  for _, anim in ipairs(cfg.anims) do
    local inicio = nquadro + 1
    for _, quadro in ipairs(anim.quadros) do
      nquadro = nquadro + 1
      if nquadro > 1 then spr:newEmptyFrame() end
      local ms = (type(anim.ms) == "table") and anim.ms[nquadro - inicio + 1] or anim.ms
      spr.frames[nquadro].duration = ms / 1000
      local imgs = {}
      local ordem = {}
      for _, item in ipairs(quadro) do
        local pc = cfg.pecas[item[1]]
        if not pc then error("peça inexistente: " .. item[1]) end
        local img = imgs[pc.camada]
        if not img then
          img = Image(W, H, ColorMode.RGB)
          imgs[pc.camada] = img
          table.insert(ordem, pc.camada)
        end
        desenhar(img, pc, item[2] or 0, item[3] or 0)
      end
      for _, nome in ipairs(ordem) do spr:newCel(camada[nome], nquadro, imgs[nome], Point(0, 0)) end
    end
    anim.inicio, anim.fim = inicio, nquadro
  end
  for _, anim in ipairs(cfg.anims) do
    local tag = spr:newTag(anim.inicio, anim.fim)
    tag.name = anim.tag
  end
  spr:saveAs(cfg.ase)

  local colunas = cfg.colunas or 8
  local folha = Image(W * colunas, H * #spr.tags, ColorMode.RGB)
  for linha, tag in ipairs(spr.tags) do
    for col = 0, tag.frames - 1 do
      folha:drawSprite(spr, tag.fromFrame.frameNumber + col, Point(col * W, (linha - 1) * H))
    end
  end
  folha:saveAs(cfg.png)
  print("ok: " .. nquadro .. " quadros -> " .. cfg.png)
end

return M
