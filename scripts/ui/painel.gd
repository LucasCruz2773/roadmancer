class_name Painel
extends RefCounted
## As peças das telas escuras (o menu, a escolha do guia, o Diário, as opções): títulos de ouro, texto cor de
## pergaminho, filetes, as entradas do menu (com os losangos de ouro e o brilho quando o mouse passa), a chave
## de ligar e desligar e a régua de volume. Ficam em cima das placas do kit (Estilo.kit).

const OURO := Color("#e2b85a")
const TEXTO := Color("#e3d3ad")
const TEXTO_SUAVE := Color("#a89a80")
const SANGUE := Color("#c0503a")


static func caixa(margem := 30.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.kit("placa", margem))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


static func titulo(t: String, tamanho := Estilo.F_GRANDE, centro := true) -> Label:
	var l := Estilo.rotulo_sombra(t, tamanho, OURO, true)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func texto(t: String, tamanho := Estilo.F_PEQUENA, cor := TEXTO, centro := false) -> Label:
	var l := Estilo.rotulo_sombra(t, tamanho, cor, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(160, 0)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Um filete de ouro com um losango no meio.
static func filete(largura := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(largura, 18)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var w := c.size.x
		var y := 9.0
		c.draw_rect(Rect2(w * 0.1, y - 1.5, w * 0.8, 3), Color(OURO, 0.45))
		var m := Vector2(w * 0.5, y)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -7), m + Vector2(7, 0), m + Vector2(0, 7), m + Vector2(-7, 0)]), OURO)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -3), m + Vector2(3, 0), m + Vector2(0, 3), m + Vector2(-3, 0)]),
			Estilo.UI_NOITE))
	return c


## Uma entrada do menu: letra grande cor de pergaminho; com o mouse, fica de ouro, ganha um losango de cada
## lado e uma faixa de brilho atrás.
static func entrada_menu(t: String, altura := 64) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, altura)
	b.add_theme_font_override("font", Estilo.negrito())
	b.add_theme_font_size_override("font_size", Estilo.F_MEDIA)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_hover_color", OURO)
	b.add_theme_color_override("font_pressed_color", Color("#fff0b8"))
	b.add_theme_color_override("font_disabled_color", Color(TEXTO, 0.28))
	b.add_theme_color_override("font_shadow_color", Estilo.UI_CONTORNO)
	b.add_theme_constant_override("shadow_offset_x", 3)
	b.add_theme_constant_override("shadow_offset_y", 3)
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.set_meta("sobre", false)
	b.draw.connect(func() -> void:
		if not bool(b.get_meta("sobre")) or b.disabled:
			return
		var fn := Estilo.negrito()
		var largura := fn.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.F_MEDIA).x
		var meio := b.size * 0.5
		# a faixa de brilho
		for k in 6:
			var w := largura + 140.0 - k * 18.0
			b.draw_rect(Rect2(meio.x - w * 0.5, meio.y - 21 + k * 0.0, w, 42), Color(1.0, 0.75, 0.35, 0.025))
		# os losangos
		for lado in [-1.0, 1.0]:
			var p := Vector2(meio.x + lado * (largura * 0.5 + 34.0), meio.y)
			b.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(9, 0), p + Vector2(0, 9), p + Vector2(-9, 0)]),
				Estilo.UI_CONTORNO)
			b.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), OURO))
	b.mouse_entered.connect(func() -> void:
		b.set_meta("sobre", true)
		b.queue_redraw()
		if not b.disabled:
			Som.efeito("ui_passa"))
	b.mouse_exited.connect(func() -> void:
		b.set_meta("sobre", false)
		b.queue_redraw())
	b.pressed.connect(func() -> void: Som.efeito("ui_clique"))
	return b


## Ligar e desligar: o quadradinho de ferro com o X de ouro quando ligado.
static func chave(t: String, ligado: bool, ao_mudar: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = ligado
	b.text = "      " + t
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_font_override("font", Estilo.fonte())
	b.add_theme_font_size_override("font_size", Estilo.F_NORMAL)
	for estado in ["font_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, TEXTO)
	for estado in ["font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(estado, OURO)
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.draw.connect(func() -> void:
		var r := Rect2(3, (b.size.y - 33) * 0.5, 33, 33)
		b.draw_rect(r, Estilo.UI_CONTORNO)
		b.draw_rect(r.grow(-3), Color("#45424c"))
		b.draw_rect(r.grow(-6), Color("#1c1a20"))
		if b.button_pressed:
			for k in 5:
				b.draw_rect(Rect2(r.position + Vector2(7 + k * 4, 7 + k * 4), Vector2(5, 5)), OURO)
				b.draw_rect(Rect2(r.position + Vector2(23 - k * 4, 7 + k * 4), Vector2(5, 5)), OURO))
	b.toggled.connect(func(sim: bool) -> void:
		Som.efeito("ui_clique")
		b.queue_redraw()
		ao_mudar.call(sim))
	return b


## A régua de volume: o trilho de ferro, o ouro até onde está e a lanterna que corre por ele.
static func regua(valor: float, ao_mudar: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = valor
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(300, 48)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color("#1c1a20")
	trilho.border_color = Color("#45424c")
	trilho.set_border_width_all(3)
	trilho.content_margin_top = 6
	trilho.content_margin_bottom = 6
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = Color("#c49a45")
	cheio.content_margin_top = 6
	cheio.content_margin_bottom = 6
	s.add_theme_stylebox_override("slider", trilho)
	s.add_theme_stylebox_override("grabber_area", cheio)
	s.add_theme_stylebox_override("grabber_area_highlight", cheio)
	var lanterna := Estilo.icone_grande("lanterna", 3)
	s.add_theme_icon_override("grabber", lanterna)
	s.add_theme_icon_override("grabber_highlight", lanterna)
	s.value_changed.connect(ao_mudar)
	return s


## Uma linha de ícone, nome e valor (o Diário).
static func linha(icone: String, nome: String, valor: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(Estilo.icone(icone, 48))
	var n := texto(nome, Estilo.F_PEQUENA, TEXTO)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(n)
	var v := Estilo.rotulo_sombra(valor, Estilo.F_NORMAL, OURO, true)
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(v)
	return h


## O fundo do menu do meio: uma faixa escura que some nas bordas (sem caixa dura), com o filete de ouro em
## cima e embaixo, losangos nas pontas e a lanterna pequena no meio do filete de cima.
class FundoMenu extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		for k in 10:
			var recuo := k * 15.0
			draw_rect(Rect2(recuo, 0, w - recuo * 2.0, h), Color(0.02, 0.02, 0.04, 0.17))
		for y in [0.0, h - 3.0]:
			draw_rect(Rect2(w * 0.08, y, w * 0.84, 3), Painel.OURO)
			draw_rect(Rect2(w * 0.08, y + 3, w * 0.84, 3), Color("#5a4320"))
			for x in [w * 0.08, w * 0.92]:
				var p := Vector2(x, y + 3)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(9, 0), p + Vector2(0, 9), p + Vector2(-9, 0)]),
					Painel.OURO)
		var meio := Vector2(w * 0.5, 3)
		draw_colored_polygon(PackedVector2Array([meio + Vector2(0, -15), meio + Vector2(15, 0), meio + Vector2(0, 15),
			meio + Vector2(-15, 0)]), Estilo.UI_CONTORNO)
		draw_colored_polygon(PackedVector2Array([meio + Vector2(0, -11), meio + Vector2(11, 0), meio + Vector2(0, 11),
			meio + Vector2(-11, 0)]), Painel.OURO)
		draw_colored_polygon(PackedVector2Array([meio + Vector2(0, -5), meio + Vector2(5, 0), meio + Vector2(0, 5),
			meio + Vector2(-5, 0)]), Color("#fff0b8"))
