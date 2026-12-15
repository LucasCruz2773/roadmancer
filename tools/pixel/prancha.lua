-- Prancha de conferência: junta imagens (ícones, folhas de sprite) ampliadas numa grade, num fundo escuro,
-- para olhar de perto o que foi desenhado. Não entra no jogo.
-- aseprite -b --script-param imagens=<a.png,b.png,...> --script-param saida=<prancha.png>
--   [--script-param escala=4] [--script-param colunas=6] --script tools/pixel/prancha.lua
local lista = {}
for n in string.gmatch(app.params["imagens"], "[^,]+") do table.insert(lista, n) end
local esc = tonumber(app.params["escala"] or "4")
local colunas = tonumber(app.params["colunas"] or "6")
local imgs = {}
local cw, ch = 0, 0
for _, caminho in ipairs(lista) do
  local i = Image{ fromFile = caminho }
  table.insert(imgs, i)
  cw = math.max(cw, i.width * esc)
  ch = math.max(ch, i.height * esc)
end
local margem = 12
local linhas = math.ceil(#imgs / colunas)
local out = Image(math.min(#imgs, colunas) * (cw + margem) + margem, linhas * (ch + margem) + margem, ColorMode.RGB)
out:clear(Color{ r = 34, g = 30, b = 36, a = 255 })
for k, i in ipairs(imgs) do
  local g = Image(i)
  g:resize(i.width * esc, i.height * esc)
  local x = margem + ((k - 1) % colunas) * (cw + margem)
  local y = margem + math.floor((k - 1) / colunas) * (ch + margem)
  out:drawImage(g, Point(x, y))
end
out:saveAs(app.params["saida"])
print("ok: " .. app.params["saida"])
