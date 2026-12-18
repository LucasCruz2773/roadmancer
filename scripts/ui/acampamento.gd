class_name Acampamento
extends Control
## O Acampamento, entre uma jornada e outra: onde se gastam as Centelhas (a moeda de fora da jornada, ganha a
## cada Limiar vencido, Covil vencido e Guardião derrotado; Jogo.centelhas_da_jornada). Na esquerda, as
## melhorias que ficam para sempre (Jogo.MELHORIAS: mais terreno já na estrada, mais cartas por Etapa, Ouro de
## partida, um redesenho a mais); na direita, o amuleto para levar na próxima jornada (pago a cada jornada,
## gasto quando ela começa; os Lendários não vão).

signal voltar

var _saldo: Label
var _melhorias: VBoxContainer
var _amuletos: GridContainer
var _aviso: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Painel.titulo("ACAMPAMENTO", Estilo.F_GRANDE)
	t.position = Vector2(0, 40)
	t.size = Vector2(1920, 70)
	add_child(t)
	var saldo := HBoxContainer.new()
	saldo.add_theme_constant_override("separation", 12)
	saldo.position = Vector2(0, 118)
	saldo.size = Vector2(1920, 64)
	saldo.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(saldo)
	saldo.add_child(Estilo.icone("hud_centelha", 64))
	_saldo = Estilo.rotulo_sombra("0", Estilo.F_GRANDE, Color("#bfe6ff"), true)
	saldo.add_child(_saldo)
	saldo.add_child(Painel.texto("Centelhas", Estilo.F_NORMAL, Painel.TEXTO_SUAVE))
	var esq := Painel.caixa(30)
	esq.position = Vector2(150, 210)
	esq.custom_minimum_size = Vector2(800, 690)
	add_child(esq)
	var ve := VBoxContainer.new()
	ve.add_theme_constant_override("separation", 14)
	esq.add_child(ve)
	ve.add_child(Painel.titulo("Para sempre", Estilo.F_NORMAL, false))
	ve.add_child(Painel.texto("O que se compra aqui vale para todas as jornadas.", Estilo.F_PEQUENA, Painel.TEXTO_SUAVE))
	_melhorias = VBoxContainer.new()
	_melhorias.add_theme_constant_override("separation", 14)
	ve.add_child(_melhorias)
	var dir := Painel.caixa(30)
	dir.position = Vector2(990, 210)
	dir.custom_minimum_size = Vector2(780, 690)
	add_child(dir)
	var vd := VBoxContainer.new()
	vd.add_theme_constant_override("separation", 14)
	dir.add_child(vd)
	vd.add_child(Painel.titulo("Amuleto para levar", Estilo.F_NORMAL, false))
	vd.add_child(Painel.texto("Pago a cada jornada: vai na próxima e é gasto quando ela começa.", Estilo.F_PEQUENA,
		Painel.TEXTO_SUAVE))
	_amuletos = GridContainer.new()
	_amuletos.columns = 4
	_amuletos.add_theme_constant_override("h_separation", 18)
	_amuletos.add_theme_constant_override("v_separation", 12)
	vd.add_child(_amuletos)
	_aviso = Painel.texto("", Estilo.F_PEQUENA, Painel.OURO)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.custom_minimum_size = Vector2(700, 0)
	vd.add_child(_aviso)
	var vol := Estilo.botao("VOLTAR", Estilo.F_NORMAL)
	vol.position = Vector2((1920 - 220) * 0.5, 940)
	vol.custom_minimum_size = Vector2(220, 0)
	vol.pressed.connect(func() -> void: voltar.emit())
	add_child(vol)
	_montar()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		voltar.emit()
		get_viewport().set_input_as_handled()


func _montar() -> void:
	_saldo.text = str(int(Jogo.progresso["centelhas"]))
	for c in _melhorias.get_children():
		c.queue_free()
	for id: String in Jogo.MELHORIAS:
		_melhorias.add_child(_linha_melhoria(id))
	for c in _amuletos.get_children():
		c.queue_free()
	var levar := String(Jogo.progresso["amuleto_partida"])
	for id: String in Cartas.AMULETOS:
		if Jogo.preco_amuleto_partida(id) < 0:
			continue
		_amuletos.add_child(_slot_amuleto(id, id == levar))
	if levar != "":
		_aviso.text = "Vai na próxima jornada: %s." % String(Cartas.AMULETOS[levar]["nome"])
	else:
		_aviso.text = "Nenhum amuleto escolhido."


func _linha_melhoria(id: String) -> Control:
	var d: Dictionary = Jogo.MELHORIAS[id]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	v.add_child(topo)
	topo.add_child(Estilo.rotulo(String(d["nome"]), Estilo.F_NORMAL, Painel.OURO, true))
	var niveis: int = (d["custos"] as Array).size()
	var tem := Jogo.nivel_melhoria(id)
	topo.add_child(Pips.new(tem, niveis))
	var texto := Painel.texto(String(d["texto"]), Estilo.F_PEQUENA)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(520, 0)
	v.add_child(texto)
	var custo := Jogo.custo_melhoria(id)
	if custo < 0:
		var ok := Painel.texto("COMPLETO", Estilo.F_PEQUENA, Painel.TEXTO_SUAVE)
		ok.custom_minimum_size = Vector2(170, 0)
		ok.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(ok)
	else:
		var b := Estilo.botao("%d" % custo, Estilo.F_NORMAL)
		b.icon = CartaVisual.icone("hud_centelha")
		b.expand_icon = false
		b.custom_minimum_size = Vector2(170, 0)
		b.tooltip_text = "Comprar o nível %d por %d Centelhas" % [tem + 1, custo]
		b.disabled = int(Jogo.progresso["centelhas"]) < custo
		b.pressed.connect(func() -> void:
			if Jogo.comprar_melhoria(id):
				Som.efeito("moeda")
				_montar())
		h.add_child(b)
	return h


func _slot_amuleto(id: String, escolhido: bool) -> Control:
	var d: Dictionary = Cartas.AMULETOS[id]
	var preco := Jogo.preco_amuleto_partida(id)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(152, 100)
	b.add_theme_stylebox_override("normal", Estilo.kit("placa_simples", 6, Color("#fff0b8") if escolhido else Color.WHITE))
	b.add_theme_stylebox_override("hover", Estilo.kit("placa_simples", 6, Color("#fff0b8")))
	b.add_theme_stylebox_override("pressed", Estilo.kit("placa_simples", 6))
	b.icon = CartaVisual.icone("amuleto_" + id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 64)
	b.tooltip_text = "%s\n%s\nLevar na próxima jornada: %d Centelhas" % [String(d["nome"]).to_upper(), String(d["texto"]), preco]
	var saldo := int(Jogo.progresso["centelhas"])
	var levar := String(Jogo.progresso["amuleto_partida"])
	var devolve := Jogo.preco_amuleto_partida(levar) if levar != "" else 0
	b.disabled = not escolhido and saldo + devolve < preco
	b.pressed.connect(func() -> void:
		if not escolhido and Jogo.comprar_amuleto_partida(id):
			Som.efeito("moeda")
			_montar())
	v.add_child(b)
	var rot := Estilo.rotulo("ESCOLHIDO" if escolhido else "%d Centelhas" % preco, Estilo.F_PEQUENA,
		Painel.OURO if escolhido else Color("#bfe6ff"))
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rot)
	return v


## Os níveis de uma melhoria em losangos (acesos os comprados).
class Pips extends Control:
	var tem := 0
	var total := 1

	func _init(p_tem: int, p_total: int) -> void:
		tem = p_tem
		total = p_total
		custom_minimum_size = Vector2(p_total * 30, 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for k in total:
			var c := Vector2(15 + k * 30, 15)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(12, 0), c + Vector2(0, 12), c + Vector2(-12, 0)]),
				Estilo.UI_CONTORNO)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)]),
				Color("#9fd0ff") if k < tem else Color("#2b2f3a"))
