class_name Feira
extends Control
## A Feira da Estrada, entre as Etapas (GDD, "Economia"): 3 cartas e 2 amuletos à venda (a primeira Feira,
## depois da Etapa 1, só vende cartas); trocar as ofertas por 2 Ouro (+1 a cada uso); remover uma carta do
## baralho por 4; melhorar uma carta (+50% nos números) por 5. Comprar é clicar na oferta.

signal terminou

var run: Run
var _ouro: Label
var _ofertas: HBoxContainer
var _amuletos: HBoxContainer
var _b_trocar: Button
var _b_remover: Button
var _b_melhorar: Button
var _aviso: Label
var _escolha: Control
var _modo := ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func abrir(p_run: Run) -> void:
	run = p_run
	for c in get_children():
		c.queue_free()
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.1, 0.72)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var p := Estilo.painel(Estilo.PAPEL, Estilo.TINTA, 30)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.position = Vector2(150, 70)
	p.custom_minimum_size = Vector2(1620, 940)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 16)
	v.add_child(topo)
	var titulo := Estilo.rotulo("FEIRA DA ESTRADA", Estilo.F_GRANDE, Estilo.TINTA, true)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	topo.add_child(Estilo.icone("moeda", 54))
	_ouro = Estilo.rotulo("0", Estilo.F_GRANDE, Estilo.TINTA, true)
	topo.add_child(_ouro)
	var sub := "Cartas e amuletos para a estrada." if run.feira_completa() else \
		"A primeira Feira só vende cartas. A Feira completa abre depois da Etapa 2."
	v.add_child(Estilo.rotulo(sub, Estilo.F_PEQUENA, Estilo.TINTA_SUAVE))
	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 40)
	v.add_child(meio)
	_ofertas = HBoxContainer.new()
	_ofertas.add_theme_constant_override("separation", 34)
	var caixa_ofertas := MarginContainer.new()
	caixa_ofertas.add_theme_constant_override("margin_top", 54)
	caixa_ofertas.add_child(_ofertas)
	meio.add_child(caixa_ofertas)
	_amuletos = HBoxContainer.new()
	_amuletos.add_theme_constant_override("separation", 20)
	var va := VBoxContainer.new()
	va.add_theme_constant_override("separation", 14)
	va.add_child(Estilo.rotulo("AMULETOS", Estilo.F_NORMAL, Estilo.TINTA, true))
	va.add_child(_amuletos)
	meio.add_child(va)
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 18)
	v.add_child(baixo)
	_b_trocar = Estilo.botao("TROCAR OFERTAS", Estilo.F_PEQUENA)
	_b_trocar.pressed.connect(_trocar)
	baixo.add_child(_b_trocar)
	_b_remover = Estilo.botao("REMOVER CARTA (%d)" % Run.PRECO_REMOVER, Estilo.F_PEQUENA)
	_b_remover.pressed.connect(_escolher_do_baralho.bind("remover"))
	baixo.add_child(_b_remover)
	_b_melhorar = Estilo.botao("MELHORAR CARTA (%d)" % Run.PRECO_MELHORAR, Estilo.F_PEQUENA)
	_b_melhorar.pressed.connect(_escolher_do_baralho.bind("melhorar"))
	baixo.add_child(_b_melhorar)
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	baixo.add_child(espaco)
	var seguir := Estilo.botao("SEGUIR VIAGEM ▶", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	seguir.pressed.connect(func() -> void: terminou.emit())
	baixo.add_child(seguir)
	_aviso = Estilo.rotulo("", Estilo.F_PEQUENA, Estilo.FERVOR)
	v.add_child(_aviso)
	_atualizar()


func _atualizar() -> void:
	_ouro.text = str(run.ouro)
	for c in _ofertas.get_children():
		c.queue_free()
	for k in run.feira_cartas.size():
		var id := run.feira_cartas[k]
		var cv := CartaVisual.new().configurar(id)
		cv.preco = Cartas.preco(id)
		cv.apagada = run.ouro < cv.preco
		cv.clicada.connect(func(_c: CartaVisual) -> void: _comprar_carta(k))
		cv.passou.connect(func(_c: CartaVisual, dentro: bool) -> void:
			_aviso.text = Cartas.dados(id)["regra"] if dentro else "")
		_ofertas.add_child(cv)
	for c in _amuletos.get_children():
		c.queue_free()
	if run.feira_amuletos.is_empty():
		_amuletos.add_child(Estilo.rotulo("—", Estilo.F_NORMAL, Estilo.TINTA_SUAVE))
	for k in run.feira_amuletos.size():
		_amuletos.add_child(_cartao_amuleto(k))
	_b_trocar.text = "TROCAR OFERTAS (%d)" % run.custo_troca
	_b_trocar.disabled = run.ouro < run.custo_troca
	_b_remover.disabled = run.ouro < Run.PRECO_REMOVER or run.baralho.is_empty()
	_b_melhorar.disabled = run.ouro < Run.PRECO_MELHORAR or run.baralho.is_empty()


func _cartao_amuleto(k: int) -> Control:
	var id := run.feira_amuletos[k]
	var d: Dictionary = Cartas.AMULETOS[id]
	var preco := run.preco_oferta_amuleto(k)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(250, 330)
	var cor: Color = Cartas.COR_RARIDADE[d["rar"]]
	b.add_theme_stylebox_override("normal", Estilo.caixa(Estilo.PAPEL.darkened(0.05), Estilo.TINTA, 6, 14))
	b.add_theme_stylebox_override("hover", Estilo.caixa(Estilo.PAPEL.lightened(0.1), cor.darkened(0.3), 6, 14))
	b.add_theme_stylebox_override("pressed", Estilo.caixa(Estilo.PAPEL.darkened(0.15), Estilo.TINTA, 6, 14))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -14
	v.offset_top = 12
	v.offset_bottom = -12
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	b.add_child(v)
	var ic := Estilo.icone(id, 96)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var nome := Estilo.rotulo(d["nome"], Estilo.F_PEQUENA, Estilo.TINTA, true)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD
	nome.custom_minimum_size.x = 220
	v.add_child(nome)
	var raridade := Estilo.rotulo(Cartas.NOME_RARIDADE[d["rar"]].to_upper(), Estilo.F_PEQUENA, cor.darkened(0.35))
	v.add_child(raridade)
	var texto := Estilo.rotulo(d["texto"], Estilo.F_PEQUENA, Estilo.TINTA_SUAVE)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD
	texto.custom_minimum_size.x = 220
	v.add_child(texto)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Estilo.icone("moeda", 32))
	h.add_child(Estilo.rotulo(str(preco) + (" (metade!)" if k == run.feira_desconto else ""), Estilo.F_NORMAL,
		Estilo.TINTA, true))
	v.add_child(h)
	b.disabled = run.ouro < preco or run.amuletos.size() >= Run.MAX_AMULETOS
	b.modulate = Color(0.6, 0.6, 0.65) if b.disabled else Color.WHITE
	b.pressed.connect(func() -> void: _comprar_amuleto(k))
	return b


func _comprar_carta(k: int) -> void:
	if run.comprar_carta_da_feira(k):
		Som.efeito("moeda")
		Som.efeito("carta_voa")
		_aviso.text = ""
	else:
		_aviso.text = "Ouro insuficiente."
	_atualizar()


func _comprar_amuleto(k: int) -> void:
	if run.comprar_amuleto_da_feira(k):
		Som.efeito("moeda")
		Som.efeito("coro", -6.0)
	_atualizar()


func _trocar() -> void:
	if run.trocar_ofertas():
		Som.efeito("carta_voa")
	_atualizar()


func _escolher_do_baralho(modo: String) -> void:
	_modo = modo
	if _escolha:
		_escolha.queue_free()
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.1, 0.85)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_escolha = fundo
	var titulo := Estilo.rotulo_sombra("Escolha a carta para %s" % ("remover do baralho" if modo == "remover" else
		"melhorar (+50% nos números)"), Estilo.F_MEDIA, Estilo.LUZ)
	titulo.position = Vector2(80, 40)
	fundo.add_child(titulo)
	var grade := GridContainer.new()
	grade.columns = 9
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 12)
	grade.position = Vector2(80, 120)
	fundo.add_child(grade)
	for c in run.baralho:
		var cv := CartaVisual.new().configurar(c.id, c)
		cv.scale = Vector2(0.75, 0.75)
		var envolve := Control.new()
		envolve.custom_minimum_size = CartaVisual.TAM * 0.75
		envolve.add_child(cv)
		cv.position = Vector2.ZERO
		if modo == "melhorar" and c.melhorada:
			cv.apagada = true
		cv.clicada.connect(func(_x: CartaVisual) -> void: _aplicar_escolha(c))
		grade.add_child(envolve)
	var voltar := Estilo.botao("VOLTAR", Estilo.F_NORMAL)
	voltar.position = Vector2(1700, 980)
	voltar.pressed.connect(func() -> void:
		_escolha.queue_free()
		_escolha = null)
	fundo.add_child(voltar)


func _aplicar_escolha(c: CartaMao) -> void:
	var ok := run.remover_do_baralho(c.uid) if _modo == "remover" else run.melhorar_carta(c.uid)
	if ok:
		Som.efeito("moeda")
		Som.efeito("popup" if _modo == "melhorar" else "devora", -4.0)
	if _escolha:
		_escolha.queue_free()
		_escolha = null
	_atualizar()
