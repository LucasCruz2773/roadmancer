class_name Estilo
extends RefCounted
## Identidade visual da interface (GDD: "papel envelhecido e tinta, com números grandes e grossos na hora da
## pontuação"). Paleta, fontes pixel e caixas. A interface é desenhada para 1920x1080; o "pixel" da
## interface tem 3 px de tela (o mesmo do mundo, renderizado em 640x360 e ampliado 3x) e o das cartas, 2 px.
## Tamanhos de fonte múltiplos de 10: a fonte nativa tem 10 px e só escala por inteiro.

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


## Caixa de papel com borda de tinta (dupla, em pixels de 3 px).
static func papel(fundo := PAPEL, borda := TINTA, margem := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(6)
	s.set_corner_radius_all(0)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 0
	s.shadow_offset = Vector2(6, 6)
	s.content_margin_left = margem
	s.content_margin_right = margem
	s.content_margin_top = margem * 0.7
	s.content_margin_bottom = margem * 0.7
	s.anti_aliasing = false
	return s


static func caixa(fundo: Color, borda: Color, largura := 6, margem := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(0)
	s.content_margin_left = margem
	s.content_margin_right = margem
	s.content_margin_top = margem * 0.6
	s.content_margin_bottom = margem * 0.6
	s.anti_aliasing = false
	return s


static func painel(fundo := PAPEL, borda := TINTA, margem := 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", papel(fundo, borda, margem))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Botão de papel e tinta (passa o mouse: clareia; apertado: afunda).
static func botao(texto: String, tamanho := F_NORMAL, cor_fundo := PAPEL) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", negrito())
	b.add_theme_font_size_override("font_size", tamanho)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, TINTA)
	b.add_theme_color_override("font_disabled_color", Color(TINTA, 0.4))
	b.add_theme_stylebox_override("normal", caixa(cor_fundo, TINTA, 6, 18))
	b.add_theme_stylebox_override("hover", caixa(cor_fundo.lightened(0.18), TINTA, 6, 18))
	b.add_theme_stylebox_override("pressed", caixa(cor_fundo.darkened(0.15), TINTA, 6, 18))
	b.add_theme_stylebox_override("disabled", caixa(cor_fundo.darkened(0.35), Color(TINTA, 0.6), 6, 18))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			Som.efeito("ui_passa"))
	b.pressed.connect(func() -> void: Som.efeito("ui_clique"))
	return b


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
