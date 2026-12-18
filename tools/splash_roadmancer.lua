-- Rode: aseprite -b --script-param raiz=<pasta do projeto> --script tools/splash_roadmancer.lua
-- A imagem do boot do Godot: o logo ainda apagado (só a chama da lanterna acesa), ampliado 6x, no mesmo lugar e
-- no mesmo fundo da tela de carregamento (LogoDeLuz: a luz nasce na lanterna e enche as letras), para a troca
-- entre as duas não piscar.
local raiz = app.params["raiz"]
local pc = app.pixelColor
local folha = Image{ fromFile = app.fs.joinPath(raiz, "assets/ui/logo_sheet.png") }
local w = folha.width // 8
local h = folha.height
local ESCALA, Y = 6, 402
local CHAMA, RAIO = { 25, 16 }, 14 / 6 -- o centro da chama e o raio aceso (em pixels do logo)
local quadro = Image(w, h, ColorMode.RGB)
quadro:clear(pc.rgba(0, 0, 0, 0))
for y = 0, h - 1 do
  for x = 0, w - 1 do
    local v = folha:getPixel(x, y)
    local a = pc.rgbaA(v)
    if a > 0 then
      local r, g, b = pc.rgbaR(v), pc.rgbaG(v), pc.rgbaB(v)
      local d = math.sqrt((x + 0.5 - CHAMA[1]) ^ 2 + (y + 0.5 - CHAMA[2]) ^ 2)
      if d > RAIO then
        r = math.floor(r * 0.08 + 4); g = math.floor(g * 0.08 + 3); b = math.floor(b * 0.08 + 6)
      end
      quadro:drawPixel(x, y, pc.rgba(r, g, b, a))
    end
  end
end
quadro:resize(w * ESCALA, h * ESCALA)
local tela = Image(1920, 1080, ColorMode.RGB)
tela:clear(Color{ r = 5, g = 6, b = 10, a = 255 })
tela:drawImage(quadro, Point(math.floor((1920 - w * ESCALA) / 2 / 3) * 3, Y))
tela:saveAs(app.fs.joinPath(raiz, "assets/ui/splash.png"))
print("ok splash")
