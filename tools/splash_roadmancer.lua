-- Rode: aseprite -b --script-param raiz=<pasta do projeto> --script tools/splash_roadmancer.lua
-- A imagem do boot do Godot: o primeiro quadro do logo, ampliado 3x, no fundo da noite (igual à tela de
-- carregamento, para a troca entre as duas não piscar)
local raiz = app.params["raiz"]
local folha = Image{ fromFile = app.fs.joinPath(raiz, "assets/ui/logo_sheet.png") }
local w = folha.width // 16
local h = folha.height
local quadro = Image(folha, Rectangle(0, 0, w, h))
quadro:resize(w * 3, h * 3)
local tela = Image(1920, 1080, ColorMode.RGB)
tela:clear(Color{ r = 10, g = 17, b = 22, a = 255 })
tela:drawImage(quadro, Point((1920 - w * 3) // 2, 230))
tela:saveAs(app.fs.joinPath(raiz, "assets/ui/splash.png"))
print("ok splash")
