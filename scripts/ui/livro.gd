class_name Livro
extends Control
## O livro escuro aberto (o Grimório): capa de couro negro com cantoneiras de ferro, duas páginas de velino
## escurecido com a sombra da dobra no meio e a fita de marcador cor de sangue. A letra é cor de osso e os
## títulos de ouro. O conteúdo de cada página vai em `esquerda` e `direita` (VBoxContainer). `virar(montar)`
## vira a página: a folha da direita levanta, passa pela lombada e assenta na esquerda; o conteúdo novo é
## montado no meio do caminho. Molduras do kit desenhado à mão (Estilo.kit, tools/pixel/molduras.lua).

const MARGEM := Vector4(54, 40, 44, 40) ## de fora, de cima, da lombada, de baixo (pixels da tela)
const OSSO := Color("#d2c4a4") ## a letra
const OSSO_SUAVE := Color("#93876f")
const OURO := Color("#d9b062") ## os títulos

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
	capa.add_theme_stylebox_override("panel", Estilo.kit("capa_escura", 0))
	capa.position = Vector2(-27, -21)
	capa.size = tamanho + Vector2(54, 42)
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(capa)
	var meia := tamanho.x * 0.5
	esquerda = _pagina("pagina_escura_esq", Vector2.ZERO, Vector2(meia, tamanho.y), true)
	direita = _pagina("pagina_escura_dir", Vector2(meia, 0), Vector2(meia, tamanho.y), false)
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
	var de := "pagina_escura_esq" if para_tras else "pagina_escura_dir"
	var para := "pagina_escura_dir" if para_tras else "pagina_escura_esq"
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
# peças que vão nas páginas (letra cor de osso no velino escuro)
# ======================================================================

static func titulo(texto: String, tamanho := Estilo.F_MEDIA) -> Label:
	var l := Estilo.rotulo_sombra(texto, tamanho, OURO, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func texto(t: String, tamanho := Estilo.F_PEQUENA, cor := OSSO_SUAVE, centro := false) -> Label:
	var l := Estilo.rotulo(t, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Um filete cor de osso com um losango no meio (separa as partes da página).
static func filete() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 18)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var y := 9.0
		var w := c.size.x
		c.draw_rect(Rect2(w * 0.12, y - 1.5, w * 0.76, 3), Color(OSSO_SUAVE, 0.5))
		var m := Vector2(w * 0.5, y)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -7), m + Vector2(7, 0), m + Vector2(0, 7), m + Vector2(-7, 0)]),
			OURO)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -3), m + Vector2(3, 0), m + Vector2(0, 3), m + Vector2(-3, 0)]),
			Color("#30262a")))
	return c
