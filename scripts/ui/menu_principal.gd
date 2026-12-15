extends Control
## A tela de início: o Vale das Lanternas em 3D (Vale), o logo animado feito no Aseprite (letras de pixel
## no ouro das lanternas; o O de ROAD é uma lanterna acesa), o menu em molduras de pergaminho com ouro gasto (JOGAR, CONTINUAR, OPÇÕES, SAIR),
## cartas de tarô flutuando dos lados e a moldura de madeira do diorama nos cantos de baixo.
## JOGAR começa com a Mira (ou deixa escolher o Corvin, quando liberado); CONTINUAR volta para a jornada
## salva no começo da última Etapa; OPÇÕES: volume, tela cheia, prévia da Luz e o tutorial da Mira.

const LOGO := preload("res://assets/ui/logo_sheet.png")
const LOGO_QUADROS := 8
const LOGO_MS := 100.0
const LOGO_ESCALA := 6.0 ## o pixel do logo vale 2 pixels da interface

var vale: Vale
var _logo: TextureRect
var _atlas: AtlasTexture
var _t := 0.0
var _menu: VBoxContainer
var _painel: Control
var _cartas: Array[CartaVisual] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cont := SubViewportContainer.new()
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	cont.stretch = true
	cont.stretch_shrink = 3
	cont.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cont)
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	cont.add_child(vp)
	vale = Vale.new()
	vp.add_child(vale)
	var arte := ArteCartas.new()
	add_child(arte)
	arte.preparar(["floresta", "lobos"])
	var vinheta := Vinheta.new()
	vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vinheta)
	_montar_cartas()
	add_child(Moldura.new())
	_montar_logo()
	_montar_menu()
	_avisar_pronto()
	var pasta := Entrada.argumento("--captura=")
	if pasta != "":
		await get_tree().create_timer(2.4).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(pasta)
		get_viewport().get_texture().get_image().save_png(pasta.path_join("m01_menu.png"))
		print("captura: m01_menu")
		_opcoes()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("m02_opcoes.png"))
		print("captura: m02_opcoes")
		get_tree().quit()


## Dois quadros desenhados depois: a tela de carregamento pode sumir.
func _avisar_pronto() -> void:
	for k in 3:
		await RenderingServer.frame_post_draw
	Carregando.pronto()


func _process(delta: float) -> void:
	_t += delta
	var q := int(_t * 1000.0 / LOGO_MS) % LOGO_QUADROS
	_atlas.region = Rect2(q * _largura_logo(), 0, _largura_logo(), LOGO.get_height())
	for k in _cartas.size():
		var cv := _cartas[k]
		cv.rotation = sin(_t * 0.5 + k * 1.3) * 0.12 + [-0.25, 0.2, -0.12, 0.3][k % 4]
		cv.position.y = cv.get_meta("y") + sin(_t * 0.8 + k * 2.0) * 14.0


func _largura_logo() -> float:
	return float(LOGO.get_width()) / LOGO_QUADROS


func _montar_logo() -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = LOGO
	_atlas.region = Rect2(0, 0, _largura_logo(), LOGO.get_height())
	_logo = TextureRect.new()
	_logo.texture = _atlas
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_SCALE
	var tam := Vector2(_largura_logo(), LOGO.get_height()) * LOGO_ESCALA
	_logo.size = tam
	_logo.position = Vector2((1920.0 - tam.x) * 0.5, 96)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	var sub := Estilo.rotulo_sombra("Cartas que viram caminho", Estilo.F_NORMAL, Estilo.PERGAMINHO, false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 96 + tam.y + 6)
	sub.size = Vector2(1920, 40)
	add_child(sub)


func _botao_menu(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(440, 84)
	b.add_theme_font_override("font", Estilo.negrito())
	b.add_theme_font_size_override("font_size", Estilo.F_MEDIA)
	b.add_theme_color_override("font_color", Estilo.TINTA)
	b.add_theme_color_override("font_hover_color", Color("#7a2a12"))
	b.add_theme_color_override("font_pressed_color", Estilo.TINTA)
	b.add_theme_color_override("font_disabled_color", Color(Estilo.TINTA, 0.35))
	b.add_theme_stylebox_override("normal", Estilo.moldura(Estilo.PAPEL, true, 20))
	b.add_theme_stylebox_override("hover", Estilo.moldura(Estilo.PAPEL.lightened(0.12), true, 20))
	b.add_theme_stylebox_override("pressed", Estilo.moldura(Estilo.PAPEL_ESCURO, true, 20))
	b.add_theme_stylebox_override("disabled", Estilo.moldura(Estilo.PAPEL.darkened(0.35), false, 20))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pivot_offset = b.custom_minimum_size * 0.5
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			Som.efeito("ui_passa")
			b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.05, 0.08))
	b.mouse_exited.connect(func() -> void: b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	b.pressed.connect(func() -> void: Som.efeito("ui_clique"))
	return b


func _montar_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 14)
	_menu.position = Vector2(740, 452)
	add_child(_menu)
	var jogar := _botao_menu("JOGAR")
	jogar.pressed.connect(_jogar)
	_menu.add_child(jogar)
	var continuar := _botao_menu("CONTINUAR")
	continuar.disabled = not Jogo.tem_jornada()
	continuar.tooltip_text = "Volta para o começo da última Etapa" if Jogo.tem_jornada() else "Nenhuma jornada salva"
	continuar.pressed.connect(_continuar)
	_menu.add_child(continuar)
	var opcoes := _botao_menu("OPÇÕES")
	opcoes.pressed.connect(_opcoes)
	_menu.add_child(opcoes)
	var sair := _botao_menu("SAIR")
	sair.pressed.connect(func() -> void: get_tree().quit())
	_menu.add_child(sair)
	var rodape := Estilo.rotulo_sombra("Demo em construção · v0.2 · F11: tela cheia · Q/E giram a câmera · roda: zoom",
		Estilo.F_PEQUENA, Color("#9fb0bd"), false)
	rodape.position = Vector2(30, 1034)
	add_child(rodape)
	if int(Jogo.progresso["recorde_luz"]) > 0:
		var rec := Estilo.rotulo_sombra("Maior Luz: " + Cartas.numero(Jogo.progresso["recorde_luz"]), Estilo.F_PEQUENA,
			Estilo.BRILHO_CLARO, false)
		rec.position = Vector2(1580, 1034)
		add_child(rec)


func _montar_cartas() -> void:
	# cartas de tarô flutuando dos lados do menu (duas viradas, duas de frente)
	var ids := ["", "floresta", "lobos", ""]
	var lugares := [Vector2(250, 470), Vector2(430, 640), Vector2(1310, 470), Vector2(1500, 650)]
	for k in 4:
		var cv := CartaVisual.new()
		if ids[k] != "":
			cv.configurar(ids[k])
		else:
			cv.virada = true
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.flutuar = false
		cv.scale = Vector2.ONE * 0.62
		cv.position = lugares[k]
		cv.set_meta("y", lugares[k].y)
		cv.modulate = Color(1, 1, 1, 0.92)
		add_child(cv)
		_cartas.append(cv)


func _jogar() -> void:
	if not Jogo.guia_liberada("corvin"):
		_comecar("mira")
		return
	_abrir_painel("ESCOLHA O GUIA")
	var v: VBoxContainer = _painel.get_meta("v")
	var mira := Estilo.botao("MIRA, A CARTÓGRAFA", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	mira.pressed.connect(_comecar.bind("mira"))
	v.add_child(mira)
	v.add_child(Estilo.rotulo(Cartas.GUIAS["mira"]["texto"], Estilo.F_PEQUENA, Estilo.TINTA_SUAVE))
	var corvin := Estilo.botao("CORVIN, O MERCADOR", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	corvin.pressed.connect(_comecar.bind("corvin"))
	v.add_child(corvin)
	v.add_child(Estilo.rotulo(Cartas.GUIAS["corvin"]["texto"], Estilo.F_PEQUENA, Estilo.TINTA_SUAVE))
	var morwen := Estilo.botao("MORWEN, A DRUIDA (NO JOGO COMPLETO)", Estilo.F_PEQUENA)
	morwen.disabled = true
	v.add_child(morwen)
	_voltar(v)


func _continuar() -> void:
	if Jogo.continuar_jornada():
		Carregando.ir_para(Jogo.CENA_PARTIDA)


func _comecar(guia: String) -> void:
	Jogo.apagar_jornada()
	Jogo.nova_run(guia)
	Carregando.ir_para(Jogo.CENA_PARTIDA)


func _opcoes() -> void:
	_abrir_painel("OPÇÕES")
	var v: VBoxContainer = _painel.get_meta("v")
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 16)
	hv.add_child(Estilo.rotulo("Volume", Estilo.F_NORMAL, Estilo.TINTA, true))
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = float(Jogo.pref("volume"))
	vol.custom_minimum_size = Vector2(360, 40)
	vol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vol.value_changed.connect(func(x: float) -> void: Jogo.preferencia("volume", x))
	hv.add_child(vol)
	v.add_child(hv)
	v.add_child(_chave("Tela cheia (F11)", "tela_cheia"))
	v.add_child(_chave("Prévia da Luz na barra do Limiar", "previa"))
	v.add_child(_chave("A Mira ensina na primeira jornada", "tutorial"))
	var rever := Estilo.botao("REVER O TUTORIAL", Estilo.F_PEQUENA)
	rever.pressed.connect(func() -> void:
		Jogo.preferencia("tutorial", true)
		Jogo.preferencia("tutorial_visto", false)
		rever.text = "O TUTORIAL VOLTA NA PRÓXIMA JORNADA")
	v.add_child(rever)
	_voltar(v)


func _chave(texto: String, pref: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = texto
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = bool(Jogo.pref(pref))
	c.add_theme_font_override("font", Estilo.fonte())
	c.add_theme_font_size_override("font_size", Estilo.F_NORMAL)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		c.add_theme_color_override(estado, Estilo.TINTA)
	c.toggled.connect(func(sim: bool) -> void: Jogo.preferencia(pref, sim))
	return c


func _abrir_painel(titulo: String) -> void:
	if _painel:
		_painel.queue_free()
	_menu.visible = false
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.03, 0.05, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_painel = fundo
	var p := Estilo.painel(Estilo.PAPEL, Estilo.TINTA, 34)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.custom_minimum_size = Vector2(760, 0)
	fundo.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	var t := Estilo.rotulo(titulo, Estilo.F_GRANDE, Estilo.TINTA, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	p.resized.connect(func() -> void: p.position = Vector2((1920 - p.size.x) * 0.5, 430))
	fundo.set_meta("v", v)


func _voltar(v: VBoxContainer) -> void:
	var b := Estilo.botao("VOLTAR", Estilo.F_NORMAL)
	b.pressed.connect(func() -> void:
		_painel.queue_free()
		_painel = null
		_menu.visible = true)
	v.add_child(b)


## As bordas da tela escurecem (o olho vai para o meio, como na foto de um diorama).
class Vinheta extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for k in 10:
			var a := 0.05
			draw_rect(Rect2(0, 0, 60 + k * 26, size.y), Color(0.01, 0.02, 0.03, a))
			draw_rect(Rect2(size.x - 60 - k * 26, 0, 60 + k * 26, size.y), Color(0.01, 0.02, 0.03, a))
			draw_rect(Rect2(0, 0, size.x, 30 + k * 12), Color(0.01, 0.02, 0.03, a * 0.8))


## A moldura de madeira do diorama nos cantos de baixo (a maquete em cima da mesa).
class Moldura extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var h := 1080.0
		var madeira := Color("#4a3322")
		var clara := Color("#6b4a30")
		var escura := Color("#2c1f15")
		for lado in [0, 1]:
			var x0 := 0.0 if lado == 0 else 1920.0 - 330.0
			# a tábua de baixo e o pé do canto, em pixels de 3 px
			draw_rect(Rect2(x0, h - 51, 330, 51), Estilo.UI_CONTORNO)
			draw_rect(Rect2(x0 + 3, h - 48, 324, 42), madeira)
			draw_rect(Rect2(x0 + 3, h - 48, 324, 6), clara)
			for k in 6:
				draw_rect(Rect2(x0 + 30 + k * 54, h - 36, 24, 3), escura)
			var px := x0 + (0.0 if lado == 0 else 330.0 - 63.0)
			draw_rect(Rect2(px, h - 150, 63, 150), Estilo.UI_CONTORNO)
			draw_rect(Rect2(px + 3, h - 147, 57, 144), madeira)
			draw_rect(Rect2(px + 3, h - 147, 9, 144), clara)
			# a cantoneira de ferro com rebites
			draw_rect(Rect2(px - 6, h - 72, 75, 30), Estilo.UI_CONTORNO)
			draw_rect(Rect2(px - 3, h - 69, 69, 24), Color("#3a3540"))
			for r in 3:
				draw_rect(Rect2(px + 6 + r * 21, h - 60, 6, 6), Estilo.UI_OURO)
