class_name EscolhaGuia
extends Control
## A escolha do guia (JOGAR): os três guias lado a lado em molduras de ferro (o retrato em pixel art, o nome
## e o estilo; o trancado em silhueta, com o que falta para liberar), e embaixo a habilidade e o baralho
## inicial do escolhido. ← → trocam, Enter parte, Esc volta.

signal voltar
signal partir(guia: String)

const GUIAS := ["mira", "corvin", "morwen"]
const LARGURA := 360.0

var _escolhido := 0
var _cartoes: Array[Control] = []
var _detalhe: VBoxContainer
var _partir: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Painel.titulo("ESCOLHA O GUIA", Estilo.F_GRANDE)
	t.position = Vector2(0, 56)
	t.size = Vector2(1920, 70)
	add_child(t)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 40)
	fila.position = Vector2((1920.0 - (LARGURA * 3 + 80)) * 0.5, 150)
	add_child(fila)
	for k in GUIAS.size():
		var c := _cartao(k)
		fila.add_child(c)
		_cartoes.append(c)
	var caixa := Painel.caixa(30)
	caixa.position = Vector2((1920.0 - 1160.0) * 0.5, 610)
	caixa.custom_minimum_size = Vector2(1160, 240)
	add_child(caixa)
	_detalhe = VBoxContainer.new()
	_detalhe.add_theme_constant_override("separation", 10)
	caixa.add_child(_detalhe)
	var botoes := HBoxContainer.new()
	botoes.position = Vector2((1920.0 - 1160.0) * 0.5, 890)
	botoes.size = Vector2(1160, 60)
	botoes.add_theme_constant_override("separation", 20)
	add_child(botoes)
	var v := Estilo.botao("VOLTAR", Estilo.F_NORMAL)
	v.pressed.connect(func() -> void: voltar.emit())
	botoes.add_child(v)
	var mola := Control.new()
	mola.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(mola)
	_partir = Estilo.botao("PARTIR ▶", Estilo.F_NORMAL, Estilo.FERVOR)
	_partir.pressed.connect(func() -> void: partir.emit(GUIAS[_escolhido]))
	botoes.add_child(_partir)
	escolher(0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_LEFT:
			escolher((_escolhido + GUIAS.size() - 1) % GUIAS.size())
		KEY_RIGHT:
			escolher((_escolhido + 1) % GUIAS.size())
		KEY_ENTER, KEY_KP_ENTER:
			if not _partir.disabled:
				partir.emit(GUIAS[_escolhido])
		KEY_ESCAPE:
			voltar.emit()
		_:
			return
	get_viewport().set_input_as_handled()


static func liberada(id: String) -> bool:
	return Jogo.guia_liberada(id) and not bool(Cartas.GUIAS[id].get("bloqueada", false))


func _cartao(k: int) -> Control:
	var id: String = GUIAS[k]
	var dados: Dictionary = Cartas.GUIAS[id]
	var livre := liberada(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(LARGURA, 410)
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, Estilo.kit("placa", 24))
	b.pressed.connect(func() -> void:
		Som.efeito("ui_clique")
		escolher(k))
	b.mouse_entered.connect(func() -> void: Som.efeito("ui_passa"))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 30
	v.offset_right = -30
	v.offset_top = 34
	v.offset_bottom = -28
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var fundo := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#0d0c12")
	st.border_color = Color("#45424c")
	st.set_border_width_all(3)
	fundo.add_theme_stylebox_override("panel", st)
	fundo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var retrato := SpriteUI.criar("retrato_" + id, "parado", 4)
	if not livre:
		if retrato.anims.has("trancada"):
			retrato.tocar("trancada")
		else:
			retrato.modulate = Color(0.06, 0.05, 0.08)
			retrato.set_process(false)
	fundo.add_child(retrato)
	v.add_child(fundo)
	var nome := Painel.texto(String(dados["nome"]), Estilo.F_PEQUENA, Painel.OURO if livre else Painel.TEXTO_SUAVE, true)
	nome.add_theme_font_override("font", Estilo.negrito())
	v.add_child(nome)
	v.add_child(Painel.texto(String(dados["estilo"]).capitalize() if livre else "Trancado", Estilo.F_PEQUENA,
		Painel.TEXTO_SUAVE, true))
	b.set_meta("livre", livre)
	b.draw.connect(func() -> void:
		if k != _escolhido:
			return
		# o escolhido: o filete de ouro em volta, aceso
		var r := Rect2(Vector2(-9, -9), b.size + Vector2(18, 18))
		var a := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
		b.draw_rect(r, Color(0.89, 0.72, 0.35, a), false, 6.0)
		b.draw_rect(r.grow(6), Color(0.89, 0.72, 0.35, a * 0.3), false, 3.0))
	return b


func _process(_delta: float) -> void:
	if _escolhido < _cartoes.size():
		_cartoes[_escolhido].queue_redraw()


func escolher(k: int) -> void:
	_escolhido = k
	for i in _cartoes.size():
		var c := _cartoes[i]
		c.create_tween().tween_property(c, "position:y", -14.0 if i == k else 0.0, 0.12)
		c.queue_redraw()
	var id: String = GUIAS[k]
	var dados: Dictionary = Cartas.GUIAS[id]
	var livre := liberada(id)
	_partir.disabled = not livre
	for c in _detalhe.get_children():
		c.queue_free()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	_detalhe.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(430, 0)
	esq.add_theme_constant_override("separation", 8)
	h.add_child(esq)
	esq.add_child(Painel.titulo("Habilidade", Estilo.F_NORMAL, false))
	esq.add_child(Painel.texto(String(dados["texto"]), Estilo.F_PEQUENA))
	if not livre:
		esq.add_child(Painel.texto("Para liberar: " + String(dados.get("desbloqueio", "no jogo completo")), Estilo.F_PEQUENA,
			Painel.SANGUE))
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 8)
	h.add_child(dir)
	var baralho: Dictionary = dados["baralho"]
	var total := 0
	for cid in baralho:
		total += int(baralho[cid])
	dir.add_child(Painel.titulo("Baralho inicial" + (" (%d cartas)" % total if total > 0 else ""), Estilo.F_NORMAL, false))
	if baralho.is_empty():
		dir.add_child(Painel.texto("A Druida chega no jogo completo.", Estilo.F_PEQUENA, Painel.TEXTO_SUAVE))
	else:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 10)
		for cid in baralho:
			fila.add_child(_carta_mini(String(cid), int(baralho[cid])))
		dir.add_child(fila)


func _carta_mini(cid: String, n: int) -> Control:
	var esc := 0.36
	var caixa := Control.new()
	caixa.custom_minimum_size = CartaVisual.TAM * esc
	caixa.mouse_filter = Control.MOUSE_FILTER_PASS
	var cv := CartaVisual.new()
	cv.configurar(cid)
	cv.arrastavel = false
	cv.flutuar = false
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.scale = Vector2.ONE * esc
	cv.pivot_offset = Vector2.ZERO
	caixa.add_child(cv)
	var d := Cartas.dados(cid)
	caixa.tooltip_text = "%s\n%s" % [Cartas.nome(cid).to_upper(), String(d.get("regra", d.get("texto", "")))]
	var qtd := Estilo.rotulo_sombra("×%d" % n, Estilo.F_PEQUENA, Painel.OURO, true)
	qtd.position = Vector2(caixa.custom_minimum_size.x - 36, caixa.custom_minimum_size.y - 30)
	caixa.add_child(qtd)
	return caixa
