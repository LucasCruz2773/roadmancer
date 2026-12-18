-- Recolore um ícone da folha da equipe numa rampa nova, mantendo o desenho (o contorno escuro fica): cada pixel
-- vai para a cor da rampa pela claridade dele. Para ícones novos que são variações de um da folha.
--   aseprite -b --script-param de=assets/ui/icones/hud_moeda.png --script-param para=assets/ui/icones/hud_centelha.png \
--     --script-param rampa=0d1424,1d2f5a,2f5a9a,4f8fd8,9fd0ff,e8f6ff --script tools/pixel/recolorir.lua
local pc = app.pixelColor
local img = Image{ fromFile = app.params["de"] }
local rampa = {}
for h in string.gmatch(app.params["rampa"], "[^,]+") do
  table.insert(rampa, { tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16) })
end
for y = 0, img.height - 1 do
  for x = 0, img.width - 1 do
    local v = img:getPixel(x, y)
    local a = pc.rgbaA(v)
    if a > 0 then
      local r, g, b = pc.rgbaR(v), pc.rgbaG(v), pc.rgbaB(v)
      local l = (r * 0.3 + g * 0.59 + b * 0.11) / 255
      if l > 0.14 then
        local k = math.min(#rampa, math.max(1, math.floor(l * #rampa) + 1))
        local c = rampa[k]
        img:drawPixel(x, y, pc.rgba(c[1], c[2], c[3], a))
      end
    end
  end
end
img:saveAs(app.params["para"])
