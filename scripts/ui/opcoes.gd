class_name TelaOpcoes
extends Control
## As opções (volume, tela cheia, a prévia da Luz, o tutorial da Mira) e a lista dos controles, numa placa
## escura no meio da tela.

signal voltar


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Painel.titulo("OPÇÕES", Estilo.F_GRANDE)
	t.position = Vector2(0, 56)
	t.size = Vector2(1920, 70)
	add_child(t)
	var caixa := Painel.caixa(44)
	caixa.position = Vector2(330, 170)
	caixa.custom_minimum_size = Vector2(1260, 640)
	add_child(caixa)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 60)
	caixa.add_child(h)
	var e := VBoxContainer.new()
	e.custom_minimum_size = Vector2(560, 0)
	e.add_theme_constant_override("separation", 16)
	h.add_child(e)
	e.add_child(Painel.titulo("Jogo", Estilo.F_MEDIA, false))
	e.add_child(Painel.filete())
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 20)
	var rv := Painel.texto("Volume", Estilo.F_NORMAL)
	rv.custom_minimum_size = Vector2(140, 0)
	hv.add_child(rv)
	hv.add_child(Painel.regua(float(Jogo.pref("volume")), func(x: float) -> void: Jogo.preferencia("volume", x)))
	e.add_child(hv)
	e.add_child(Painel.chave("Tela cheia (F11)", bool(Jogo.pref("tela_cheia")),
		func(sim: bool) -> void: Jogo.preferencia("tela_cheia", sim)))
	e.add_child(Painel.chave("Prévia da Luz na barra do Limiar", bool(Jogo.pref("previa")),
		func(sim: bool) -> void: Jogo.preferencia("previa", sim)))
	e.add_child(Painel.chave("A Mira ensina na primeira jornada", bool(Jogo.pref("tutorial")),
		func(sim: bool) -> void: Jogo.preferencia("tutorial", sim)))
	var rever := Estilo.botao("REVER O TUTORIAL", Estilo.F_PEQUENA)
	rever.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rever.pressed.connect(func() -> void:
		Jogo.preferencia("tutorial", true)
		Jogo.preferencia("tutorial_visto", false)
		rever.text = "VOLTA NA PRÓXIMA JORNADA")
	e.add_child(rever)
	var d := VBoxContainer.new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.add_theme_constant_override("separation", 10)
	h.add_child(d)
	d.add_child(Painel.titulo("Controles", Estilo.F_MEDIA, false))
	d.add_child(Painel.filete())
	for par in [["Arrastar a carta", "põe na estrada"], ["Clique direito", "vira a carta"], ["Q / E", "giram a câmera"],
			["Roda do mouse", "aproxima"], ["Espaço", "apara o golpe"], ["W", "salta no Covil"], ["Ctrl + Z", "desfaz"],
			["Enter", "PARTIR"], ["F11", "tela cheia"]]:
		var linha := HBoxContainer.new()
		var k := Estilo.rotulo_sombra(String(par[0]), Estilo.F_PEQUENA, Painel.OURO, true)
		k.custom_minimum_size = Vector2(250, 0)
		linha.add_child(k)
		linha.add_child(Estilo.rotulo_sombra(String(par[1]), Estilo.F_PEQUENA, Painel.TEXTO, false))
		d.add_child(linha)
	var vol := Estilo.botao("VOLTAR", Estilo.F_NORMAL)
	vol.position = Vector2((1920 - 220) * 0.5, 850)
	vol.custom_minimum_size = Vector2(220, 0)
	vol.pressed.connect(func() -> void: voltar.emit())
	add_child(vol)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		voltar.emit()
		get_viewport().set_input_as_handled()
