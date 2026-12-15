class_name Livro
extends Control
## Um livro aberto, o jeito dos menus do jogo (o "livro de fantasia"): capa de couro com cantoneiras de ouro,
## duas páginas de pergaminho com a sombra da dobra no meio e a fita de marcador pendurada. O conteúdo de
## cada página vai em `esquerda` e `direita` (VBoxContainer). `virar(montar)` vira a página: a folha da
## direita levanta, passa pela lombada e assenta na esquerda; o conteúdo novo é montado no meio do caminho.
## Tudo em molduras do kit desenhado à mão (Estilo.kit, tools/pixel/molduras.lua).

const MARGEM := Vector4(54, 40, 44, 40) ## de fora, de cima, da lombada, de baixo (pixels da tela)

var esquerda: VBoxContainer
var direita: VBoxContainer
var virando := false
var _fita: TextureRect
var _t := 0.0


func _init(tamanho := Vector2(1160, 600)) -> void:
	size = tamanho
	custom_minimum_size = tamanho
	mouse_filter = Control.MOUSE_FILTER_STOP
	var capa := Panel.new()
	capa.add_theme_stylebox_override("panel", Estilo.kit("capa", 0))
	capa.position = Vector2(-27, -21)
	capa.size = tamanho + Vector2(54, 42)
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(capa)
	var meia := tamanho.x * 0.5
	esquerda = _pagina("pagina_esq", Vector2.ZERO, Vector2(meia, tamanho.y), true)
	direita = _pagina("pagina_dir", Vector2(meia, 0), Vector2(meia, tamanho.y), false)
	_fita = TextureRect.new()
	_fita.texture = load("res://assets/ui/molduras/fita_3x.png")
	_fita.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fita.stretch_mode = TextureRect.STRETCH_TILE
	_fita.size = Vector2(30, 0)
	_fita.custom_minimum_size = Vector2(30, 120)
	_fita.position = Vector2(meia + 6, -24)
	_fita.size = Vector2(30, 96)
	_fita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fita)


func _pagina(estilo: String, pos: Vector2, tam: Vector2, da_esquerda: bool) -> VBoxContainer:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Estilo.kit(estilo, 0))
	p.position = pos
	p.size = tam
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", int(MARGEM.x if da_esquerda else MARGEM.z))
	m.add_theme_constant_override("margin_right", int(MARGEM.z if da_esquerda else MARGEM.x))
	m.add_theme_constant_override("margin_top", int(MARGEM.y))
	m.add_theme_constant_override("margin_bottom", int(MARGEM.w))
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	return v


func _process(delta: float) -> void:
	_t += delta
	# a fita balança de leve
	_fita.rotation = sin(_t * 1.3) * 0.02


func _draw() -> void:
	# a sombra do livro na mesa
	draw_rect(Rect2(-18, 18, size.x + 36, size.y + 24), Color(0, 0, 0, 0.42))
	draw_rect(Rect2(-6, 30, size.x + 12, size.y + 18), Color(0, 0, 0, 0.25))


func limpar() -> void:
	for v in [esquerda, direita]:
		for c in v.get_children():
			c.queue_free()


## Vira a página (para a frente: da direita para a esquerda; `para_tras`: ao contrário) e chama `montar` no
## meio, com as páginas limpas.
func virar(montar: Callable, para_tras := false) -> void:
	if virando:
		return
	virando = true
	Som.efeito("ui_clique")
	var meia := size.x * 0.5
	var folha := Panel.new()
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.size = Vector2(meia, size.y)
	var de := "pagina_esq" if para_tras else "pagina_dir"
	var para := "pagina_dir" if para_tras else "pagina_esq"
	folha.add_theme_stylebox_override("panel", Estilo.kit(de, 0))
	folha.position = Vector2(0 if para_tras else meia, 0)
	folha.pivot_offset = Vector2(meia if para_tras else 0.0, size.y * 0.5)
	add_child(folha)
	var t := create_tween()
	t.tween_property(folha, "scale:x", 0.0, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(folha, "modulate", Color(0.7, 0.66, 0.6), 0.14)
	t.tween_callback(func() -> void:
		limpar()
		montar.call()
		folha.add_theme_stylebox_override("panel", Estilo.kit(para, 0))
		folha.position = Vector2(meia if para_tras else 0.0, 0)
		folha.pivot_offset = Vector2(0.0 if para_tras else meia, size.y * 0.5))
	t.tween_property(folha, "scale:x", 1.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(folha, "modulate", Color.WHITE, 0.16)
	t.tween_callback(func() -> void:
		folha.queue_free()
		virando = false)


# ======================================================================
# peças que vão nas páginas (tinta no pergaminho)
# ======================================================================

static func titulo(texto: String, tamanho := Estilo.F_MEDIA) -> Label:
	var l := Estilo.rotulo(texto, tamanho, Estilo.TINTA, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func texto(t: String, tamanho := Estilo.F_PEQUENA, cor := Estilo.TINTA_SUAVE, centro := false) -> Label:
	var l := Estilo.rotulo(t, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Um filete de tinta com um losango no meio (separa as partes da página).
static func filete() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 18)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var y := 9.0
		var w := c.size.x
		c.draw_rect(Rect2(w * 0.12, y - 1.5, w * 0.76, 3), Color(Estilo.TINTA_SUAVE, 0.55))
		var m := Vector2(w * 0.5, y)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -7), m + Vector2(7, 0), m + Vector2(0, 7), m + Vector2(-7, 0)]),
			Estilo.TINTA_SUAVE)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -3), m + Vector2(3, 0), m + Vector2(0, 3), m + Vector2(-3, 0)]),
			Estilo.PAPEL))
	return c


## Uma entrada escrita na página (o menu): tinta escura; com o mouse, vira vermelho-sangue, anda um pouco e
## a fitinha do marcador aparece do lado.
static func entrada(t: String, icone := "") -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_override("font", Estilo.negrito())
	b.add_theme_font_size_override("font_size", Estilo.F_MEDIA)
	b.add_theme_color_override("font_color", Estilo.TINTA)
	b.add_theme_color_override("font_hover_color", Color("#7a1a12"))
	b.add_theme_color_override("font_pressed_color", Color("#4a0e0a"))
	b.add_theme_color_override("font_disabled_color", Color(Estilo.TINTA, 0.3))
	b.add_theme_color_override("font_focus_color", Estilo.TINTA)
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	if icone != "":
		b.icon = Estilo.icone_grande(icone, 3)
		b.add_theme_constant_override("h_separation", 18)
		b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.3))
	var marca := TextureRect.new()
	marca.texture = load("res://assets/ui/molduras/fita_3x.png")
	marca.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marca.size = Vector2(30, 72)
	marca.position = Vector2(-46, -6)
	marca.visible = false
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(marca)
	b.mouse_entered.connect(func() -> void:
		if b.disabled:
			return
		Som.efeito("ui_passa")
		marca.visible = true
		b.create_tween().tween_property(b, "position:x", 10.0, 0.08))
	b.mouse_exited.connect(func() -> void:
		marca.visible = false
		b.create_tween().tween_property(b, "position:x", 0.0, 0.1))
	b.pressed.connect(func() -> void: Som.efeito("ui_clique"))
	return b


## Uma opção de ligar e desligar escrita na página: o quadradinho de tinta com o X de sangue quando ligado.
static func chave(t: String, ligado: bool, ao_mudar: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = ligado
	b.text = "     " + t
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_override("font", Estilo.fonte())
	b.add_theme_font_size_override("font_size", Estilo.F_NORMAL)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, Estilo.TINTA if estado != "font_hover_color" else Color("#7a1a12"))
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.draw.connect(func() -> void:
		var r := Rect2(4, (b.size.y - 30) * 0.5, 30, 30)
		b.draw_rect(r, Estilo.TINTA)
		b.draw_rect(r.grow(-3), Estilo.PAPEL_ESCURO)
		if b.button_pressed:
			var c := Color("#8a1c14")
			for k in 5:
				b.draw_rect(Rect2(r.position + Vector2(6 + k * 4, 6 + k * 4), Vector2(6, 6)), c)
				b.draw_rect(Rect2(r.position + Vector2(18 - k * 4 + 0, 6 + k * 4), Vector2(6, 6)), c))
	b.toggled.connect(func(sim: bool) -> void:
		Som.efeito("ui_clique")
		b.queue_redraw()
		ao_mudar.call(sim))
	return b


## A régua de volume: um traço de tinta com a lanterna de ouro que corre por ele.
static func regua(valor: float, ao_mudar: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = valor
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(300, 42)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Estilo.TINTA_SUAVE
	trilho.content_margin_top = 3
	trilho.content_margin_bottom = 3
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = Color("#8a1c14")
	cheio.content_margin_top = 3
	cheio.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", trilho)
	s.add_theme_stylebox_override("grabber_area", cheio)
	s.add_theme_stylebox_override("grabber_area_highlight", cheio)
	var lanterna := Estilo.icone_grande("lanterna", 2)
	s.add_theme_icon_override("grabber", lanterna)
	s.add_theme_icon_override("grabber_highlight", lanterna)
	s.value_changed.connect(ao_mudar)
	return s
