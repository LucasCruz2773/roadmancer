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


## O kit de molduras desenhado à mão (tools/pixel/molduras.lua, assets/ui/molduras): nome -> [margem das 9
## partes, grossura da borda] em pixels da arte (a imagem _3x já vem ampliada para o pixel de 3 px).
const KIT := {
	"placa": [8, 7], "placa_simples": [4, 4], "pergaminho": [5, 4], "botao": [6, 4], "botao_sobre": [6, 4],
	"botao_apertado": [6, 4], "botao_desligado": [6, 4], "dica": [3, 3], "pagina_esq": [4, 3], "pagina_dir": [4, 3],
	"capa": [10, 6], "capa_escura": [10, 6], "pagina_escura_esq": [4, 3], "pagina_escura_dir": [4, 3],
}
static var _kit := {}


## Uma moldura do kit em 9 partes: os cantos ficam, as bordas e o meio se repetem (a textura não estica).
## `cor` tinge a peça inteira (a placa cor de brasa do PARTIR, o roxo dos amuletos).
static func kit(nome: String, margem := 18.0, cor := Color.WHITE) -> StyleBoxTexture:
	var chave := "%s_%s_%s" % [nome, margem, cor.to_html()]
	if _kit.has(chave):
		return _kit[chave]
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/molduras/%s_3x.png" % nome)
	var dados: Array = KIT[nome]
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_texture_margin(lado, int(dados[0]) * 3)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.modulate_color = cor
	var borda := float(dados[1]) * 3.0 + 3.0
	s.content_margin_left = maxf(margem, borda)
	s.content_margin_right = maxf(margem, borda)
	s.content_margin_top = maxf(margem * 0.7, borda)
	s.content_margin_bottom = maxf(margem * 0.7, borda)
	_kit[chave] = s
	return s


## As molduras da interface: no claro, pergaminho; no escuro, a placa de madeira com moldura de ferro e
## filete de ouro (`ouro` falso: só o ferro, para caixas pequenas). Outras cores tingem a placa de leve.
static func moldura(fundo := UI_NOITE, ouro := true, margem := 18) -> StyleBoxTexture:
	var claro := fundo.get_luminance() > 0.5
	var nome := "pergaminho" if claro else ("placa" if ouro else "placa_simples")
	var cor := Color.WHITE
	if not claro and fundo.to_html(false) not in [UI_NOITE.to_html(false), UI_NOITE_2.to_html(false), NOITE.to_html(false)]:
		cor = Color.WHITE.lerp(fundo.lightened(0.55), 0.45)
	return kit(nome, margem, cor)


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


## Botão de couro com cantoneiras de ferro e filete de ouro (o kit de molduras); com `cor_fundo`, o couro
## puxa para essa cor (o PARTIR, que arde em brasa). Passa o mouse: o ouro acende e o texto fica dourado;
## apertado: afunda.
static func botao(texto: String, tamanho := F_NORMAL, cor_fundo := Color.TRANSPARENT) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", negrito())
	b.add_theme_font_size_override("font_size", tamanho)
	var tinta := Color.WHITE if cor_fundo.a == 0.0 else Color.WHITE.lerp(cor_fundo.lightened(0.3), 0.4)
	b.add_theme_color_override("font_color", PERGAMINHO)
	b.add_theme_color_override("font_hover_color", UI_OURO_CLARO)
	b.add_theme_color_override("font_pressed_color", UI_OURO)
	b.add_theme_color_override("font_focus_color", PERGAMINHO)
	b.add_theme_color_override("font_disabled_color", Color(PERGAMINHO, 0.35))
	b.add_theme_color_override("font_shadow_color", UI_CONTORNO)
	b.add_theme_constant_override("shadow_offset_x", 3)
	b.add_theme_constant_override("shadow_offset_y", 3)
	b.add_theme_stylebox_override("normal", kit("botao", 22, tinta))
	b.add_theme_stylebox_override("hover", kit("botao_sobre", 22, tinta))
	b.add_theme_stylebox_override("pressed", kit("botao_apertado", 22, tinta))
	b.add_theme_stylebox_override("disabled", kit("botao_desligado", 22))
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
