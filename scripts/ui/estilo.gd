class_name Estilo
extends RefCounted
## Identidade visual da interface: dark fantasy de tarô. Placas escuras de madeira e ferro com filete de ouro
## gasto (o HUD, os botões), pergaminho envelhecido onde se lê texto (painéis, dicas), números grandes e
## grossos na hora da pontuação. Paleta, fontes pixel e molduras. A interface é desenhada para 1920x1080;
## o "pixel" da interface tem 3 px de tela (o mesmo do mundo, renderizado em 640x360 e ampliado 3x) e o
## das cartas, 2 px. Tamanhos de fonte múltiplos de 10: a fonte nativa tem 10 px e só escala por inteiro.

const PAPEL := Color("#eadcbf")
const PAPEL_ESCURO := Color("#c9b48c")
const TINTA := Color("#2a1d1b")
const TINTA_SUAVE := Color("#5a4636")
const NOITE := Color("#120d1f")
const NOITE_CLARA := Color("#2a2140")
const BRILHO := Color("#f2a93b") ## âmbar
const BRILHO_CLARO := Color("#ffd27a")
const FERVOR := Color("#d8452f") ## vermelho
const FERVOR_CLARO := Color("#ff7a52")
const LUZ := Color("#fff1c4")
const OURO := Color("#f0c64a")
const BRUMA := Color("#8b7bbd")
const VERDE := Color("#7fbf5a")
## a noite e o ouro do HUD
const UI_NOITE := Color("#15111b")
const UI_NOITE_2 := Color("#231c2b")
const UI_CONTORNO := Color("#0a080d")
const UI_OURO := Color("#c49a45")
const UI_OURO_CLARO := Color("#ecc76a")
const UI_OURO_ESCURO := Color("#7d5c26")
const PERGAMINHO := Color("#e3d3ad")
const BRASA := Color("#5c2a12")

const F_PEQUENA := 20
const F_NORMAL := 30
const F_MEDIA := 40
const F_GRANDE := 60
const F_ENORME := 90

static var _fonte: FontFile
static var _negrito: FontFile


static func fonte() -> FontFile:
	if _fonte == null:
		_fonte = load("res://assets/ui/fonte_pixel.fnt") as FontFile
		_fonte.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
		_fonte.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	return _fonte


static func negrito() -> FontFile:
	if _negrito == null:
		_negrito = load("res://assets/ui/fonte_negrito.fnt") as FontFile
		_negrito.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
		_negrito.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	return _negrito


static func rotulo(texto: String, tamanho := F_NORMAL, cor := TINTA, grosso := false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", negrito() if grosso else fonte())
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Rótulo com sombra de tinta (para texto claro em cima do mundo).
static func rotulo_sombra(texto: String, tamanho := F_NORMAL, cor := LUZ, grosso := true) -> Label:
	var l := rotulo(texto, tamanho, cor, grosso)
	var passo := maxi(2, tamanho / 10)
	l.add_theme_color_override("font_shadow_color", TINTA)
	l.add_theme_constant_override("shadow_offset_x", passo)
	l.add_theme_constant_override("shadow_offset_y", passo)
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l


static var _molduras := {}


## Moldura de 9 partes desenhada em pixels de 3 px: contorno escuro, filete de ouro (claro em cima e à
## esquerda, escuro embaixo e à direita), outro contorno e o fundo; rebites de ouro nos cantos.
## `ouro` falso: só o contorno (caixas pequenas). Guardada por combinação (cria uma vez).
static func moldura(fundo := UI_NOITE, ouro := true, margem := 18) -> StyleBoxTexture:
	var chave := "%s_%s_%d" % [fundo.to_html(), ouro, margem]
	if _molduras.has(chave):
		return _molduras[chave]
	var n := 12
	var img := Image.create(n * 3, n * 3, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var borda := mini(mini(x, y), mini(n - 1 - x, n - 1 - y))
			var c := fundo
			if borda == 0:
				c = UI_CONTORNO
			elif borda == 1:
				c = (UI_OURO_CLARO if (x == 1 or y == 1) and not (x == n - 2 or y == n - 2) else UI_OURO_ESCURO) if ouro \
					else fundo.darkened(0.35)
			elif borda == 2 and ouro:
				c = UI_CONTORNO
			if ouro and (x == 3 or x == n - 4) and (y == 3 or y == n - 4):
				c = UI_OURO
			img.fill_rect(Rect2i(x * 3, y * 3, 3, 3), c)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_texture_margin(lado, 15)
	s.content_margin_left = margem
	s.content_margin_right = margem
	s.content_margin_top = margem * 0.7
	s.content_margin_bottom = margem * 0.7
	_molduras[chave] = s
	return s


## Caixa de pergaminho com moldura de ouro gasto (os painéis onde se lê).
static func papel(fundo := PAPEL, _borda := TINTA, margem := 18) -> StyleBox:
	return moldura(fundo, true, margem)


static func caixa(fundo: Color, _borda: Color, _largura := 6, margem := 12) -> StyleBox:
	return moldura(fundo, false, margem)


static func painel(fundo := PAPEL, borda := TINTA, margem := 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", papel(fundo, borda, margem))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Botão de placa escura com filete de ouro; com `cor_fundo`, a placa puxa para essa cor (o PARTIR, que
## arde em brasa). Passa o mouse: clareia e o texto fica dourado; apertado: afunda.
static func botao(texto: String, tamanho := F_NORMAL, cor_fundo := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", negrito())
	b.add_theme_font_size_override("font_size", tamanho)
	var base := UI_NOITE_2 if cor_fundo.a == 0.0 else cor_fundo.darkened(0.62).lerp(BRASA, 0.35)
	b.add_theme_color_override("font_color", PERGAMINHO)
	b.add_theme_color_override("font_hover_color", UI_OURO_CLARO)
	b.add_theme_color_override("font_pressed_color", UI_OURO)
	b.add_theme_color_override("font_focus_color", PERGAMINHO)
	b.add_theme_color_override("font_disabled_color", Color(PERGAMINHO, 0.35))
	b.add_theme_color_override("font_shadow_color", UI_CONTORNO)
	b.add_theme_constant_override("shadow_offset_x", 3)
	b.add_theme_constant_override("shadow_offset_y", 3)
	b.add_theme_stylebox_override("normal", moldura(base, true, 22))
	b.add_theme_stylebox_override("hover", moldura(base.lightened(0.16), true, 22))
	b.add_theme_stylebox_override("pressed", moldura(base.darkened(0.25), true, 22))
	b.add_theme_stylebox_override("disabled", moldura(UI_NOITE.darkened(0.2), false, 22))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			Som.efeito("ui_passa"))
	b.pressed.connect(func() -> void: Som.efeito("ui_clique"))
	return b


static var _icones_grandes := {}


## O ícone ampliado sem borrar (para o ícone de um botão, que o Godot mostra do tamanho da textura).
static func icone_grande(nome: String, vezes := 3) -> Texture2D:
	var chave := "%s:%d" % [nome, vezes]
	if not _icones_grandes.has(chave):
		var caminho := "res://assets/ui/icones/%s.png" % nome
		if not ResourceLoader.exists(caminho):
			return null
		var img := (load(caminho) as Texture2D).get_image()
		img.resize(img.get_width() * vezes, img.get_height() * vezes, Image.INTERPOLATE_NEAREST)
		_icones_grandes[chave] = ImageTexture.create_from_image(img)
	return _icones_grandes[chave]


static func icone(nome: String, tamanho := 48) -> TextureRect:
	var t := TextureRect.new()
	var caminho := "res://assets/ui/icones/%s.png" % nome
	if ResourceLoader.exists(caminho):
		t.texture = load(caminho)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(tamanho, tamanho)
	t.size = Vector2(tamanho, tamanho)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
