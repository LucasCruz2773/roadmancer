class_name HUD
extends Control
## O placar e os botões da partida (GDD: "Brilho e Fervor sempre nos mesmos cantos e cores", "números
## grandes e grossos", "os totais sempre visíveis"). Em cima: a Etapa e o Limiar (esquerda), Brilho × Fervor
## = Luz (meio), as Lanternas, o Ouro, a Escolta e o baralho (direita), os amuletos embaixo deles. Embaixo:
## a dica, os botões de redesenhar e de partir, a velocidade da Procissão. No meio: as faixas (Constelações,
## "PERFEITO", "A BRUMA RECUA").

signal partir
signal pular
signal velocidade_mudou(v: float)
signal habilidade

var _etapa: Label
var _regiao: Label
var _limiar: Label
var _brilho: Label
var _fervor: Label
var _luz: Label
var _caixa_brilho: PanelContainer
var _caixa_fervor: PanelContainer
var _caixa_luz: PanelContainer
var _lanternas: HBoxContainer
var _ouro: Label
var _escolta: Label
var _baralho: Label
var _amuletos: HBoxContainer
var _impeto: HBoxContainer
var _dica: Label
var _jogadas: Label
var botao_partir: Button
var botao_redesenhar: Button
var botao_habilidade: Button
var _botoes_vel: Array[Button] = []
var botao_pular: Button
var _faixa: Control
var _velocidade := 1.0
var _tracando := false
var _valores := {"brilho": 0.0, "fervor": 1.0, "luz": 0.0}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_montar_etapa()
	_montar_placar()
	_montar_recursos()
	_montar_baixo()


# ======================================================================
# montagem
# ======================================================================

func _montar_etapa() -> void:
	var p := Estilo.painel()
	p.position = Vector2(24, 18)
	p.custom_minimum_size = Vector2(380, 0)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	_etapa = Estilo.rotulo("ETAPA 1 / 5", Estilo.F_MEDIA, Estilo.TINTA, true)
	_regiao = Estilo.rotulo(Run.REGIAO, Estilo.F_PEQUENA, Estilo.TINTA_SUAVE)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(Estilo.icone("luz", 42))
	_limiar = Estilo.rotulo("LIMIAR 100", Estilo.F_NORMAL, Estilo.TINTA, true)
	h.add_child(_limiar)
	v.add_child(_etapa)
	v.add_child(_regiao)
	v.add_child(h)


func _caixa_numero(cor: Color, icone: String, legenda: String) -> Array:
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", Estilo.caixa(cor, Estilo.TINTA, 6, 14))
	caixa.custom_minimum_size = Vector2(230, 96)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	caixa.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 6)
	topo.add_child(Estilo.icone(icone, 30))
	topo.add_child(Estilo.rotulo(legenda, Estilo.F_PEQUENA, Estilo.TINTA, true))
	v.add_child(topo)
	var n := Estilo.rotulo_sombra("0", Estilo.F_GRANDE, Color("#fff8e6"))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(n)
	return [caixa, n]


func _montar_placar() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.position = Vector2(560, 18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	var b := _caixa_numero(Estilo.BRILHO, "brilho", "BRILHO")
	_caixa_brilho = b[0]
	_brilho = b[1]
	h.add_child(_caixa_brilho)
	var x := Estilo.rotulo_sombra("×", Estilo.F_GRANDE, Estilo.LUZ)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(x)
	var f := _caixa_numero(Estilo.FERVOR, "chama", "FERVOR")
	_caixa_fervor = f[0]
	_fervor = f[1]
	h.add_child(_caixa_fervor)
	var ig := Estilo.rotulo_sombra("=", Estilo.F_GRANDE, Estilo.LUZ)
	ig.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ig)
	var l := _caixa_numero(Estilo.PAPEL, "luz", "LUZ")
	_caixa_luz = l[0]
	_luz = l[1]
	_luz.add_theme_color_override("font_color", Estilo.TINTA)
	_luz.add_theme_color_override("font_shadow_color", Estilo.PAPEL_ESCURO)
	h.add_child(_caixa_luz)
	_impeto = HBoxContainer.new()
	_impeto.position = Vector2(860, 128)
	_impeto.add_theme_constant_override("separation", 4)
	_impeto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_impeto)
	_impeto.add_child(Estilo.rotulo_sombra("ÍMPETO", Estilo.F_PEQUENA, Color("#bfe6ff")))
	for k in 5:
		var pip := Estilo.icone("impeto", 30)
		pip.modulate = Color(1, 1, 1, 0.25)
		_impeto.add_child(pip)
	_impeto.visible = false


func _montar_recursos() -> void:
	var p := Estilo.painel()
	p.position = Vector2(1466, 18)
	p.custom_minimum_size = Vector2(430, 0)
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	_lanternas = HBoxContainer.new()
	_lanternas.add_theme_constant_override("separation", 4)
	v.add_child(_lanternas)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	h.add_child(Estilo.icone("moeda", 40))
	_ouro = Estilo.rotulo("4", Estilo.F_MEDIA, Estilo.TINTA, true)
	_ouro.custom_minimum_size.x = 70
	h.add_child(_ouro)
	h.add_child(Estilo.icone("escudo", 40))
	_escolta = Estilo.rotulo("3", Estilo.F_MEDIA, Estilo.TINTA, true)
	_escolta.custom_minimum_size.x = 50
	h.add_child(_escolta)
	h.add_child(Estilo.icone("baralho", 40))
	_baralho = Estilo.rotulo("12", Estilo.F_MEDIA, Estilo.TINTA, true)
	h.add_child(_baralho)
	_amuletos = HBoxContainer.new()
	_amuletos.position = Vector2(1478, 178)
	_amuletos.add_theme_constant_override("separation", 8)
	add_child(_amuletos)


func _montar_baixo() -> void:
	_dica = Estilo.rotulo_sombra("", Estilo.F_NORMAL, Estilo.LUZ, false)
	_dica.position = Vector2(0, 742)
	_dica.size = Vector2(1920, 40)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_dica)
	_jogadas = Estilo.rotulo_sombra("", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	_jogadas.position = Vector2(30, 700)
	add_child(_jogadas)
	botao_redesenhar = Estilo.botao("REDESENHAR (2)", Estilo.F_PEQUENA)
	botao_redesenhar.position = Vector2(30, 760)
	botao_redesenhar.tooltip_text = "Clique numa carta da mão com o botão direito para trocá-la."
	add_child(botao_redesenhar)
	botao_habilidade = Estilo.botao("DEVOLVER CARTA", Estilo.F_PEQUENA, Estilo.VERDE.lightened(0.3))
	botao_habilidade.position = Vector2(30, 830)
	botao_habilidade.pressed.connect(func() -> void: habilidade.emit())
	add_child(botao_habilidade)
	botao_partir = Estilo.botao("PARTIR ▶", Estilo.F_MEDIA, Estilo.BRILHO_CLARO)
	botao_partir.position = Vector2(1620, 900)
	botao_partir.custom_minimum_size = Vector2(270, 90)
	botao_partir.pressed.connect(func() -> void: partir.emit())
	add_child(botao_partir)
	var vel := HBoxContainer.new()
	vel.position = Vector2(1600, 1000)
	vel.add_theme_constant_override("separation", 6)
	add_child(vel)
	for v in [1.0, 2.0, 4.0]:
		var b := Estilo.botao("%dx" % int(v), Estilo.F_PEQUENA)
		b.toggle_mode = true
		b.button_pressed = v == 1.0
		b.pressed.connect(_mudar_velocidade.bind(v))
		vel.add_child(b)
		_botoes_vel.append(b)
	botao_pular = Estilo.botao("PULAR", Estilo.F_PEQUENA)
	botao_pular.pressed.connect(func() -> void: pular.emit())
	vel.add_child(botao_pular)


# ======================================================================
# o que a partida manda
# ======================================================================

func atualizar(r: Run) -> void:
	_etapa.text = ("GUARDIÃO" if r.eh_guardiao() else "ETAPA %d / 5" % r.etapa)
	_regiao.text = (Run.GUARDIAO + " · " + Run.REGIAO) if r.eh_guardiao() else Run.REGIAO
	_limiar.text = "LIMIAR " + Cartas.numero(r.limiar())
	_ouro.text = str(r.ouro)
	_escolta.text = str(r.escolta_total())
	_baralho.text = str(r.baralho.size())
	for c in _lanternas.get_children():
		c.queue_free()
	for k in r.lanternas_max:
		_lanternas.add_child(Estilo.icone("lanterna" if k < r.lanternas else "lanterna_apagada", 56))
	for c in _amuletos.get_children():
		c.queue_free()
	for a in r.amuletos:
		var i := Estilo.icone(a, 48)
		i.mouse_filter = Control.MOUSE_FILTER_PASS
		i.tooltip_text = "%s: %s" % [Cartas.AMULETOS[a]["nome"], Cartas.AMULETOS[a]["texto"]]
		var moldura := PanelContainer.new()
		moldura.add_theme_stylebox_override("panel", Estilo.caixa(Estilo.NOITE_CLARA, Estilo.TINTA, 4, 4))
		moldura.add_child(i)
		moldura.tooltip_text = i.tooltip_text
		_amuletos.add_child(moldura)
	botao_redesenhar.text = "REDESENHAR (%d)" % r.redesenhos
	botao_redesenhar.disabled = not r.pode_redesenhar()
	botao_habilidade.visible = r.guia == "mira" and _tracando
	botao_habilidade.disabled = not r.pode_usar_habilidade()
	_jogadas.text = "Cartas para pôr: %d" % r.jogadas


func modo_tracar(sim: bool) -> void:
	_tracando = sim
	botao_partir.visible = sim
	botao_redesenhar.visible = sim
	botao_habilidade.visible = sim and botao_habilidade.visible
	_jogadas.visible = sim
	for b in _botoes_vel:
		b.get_parent().visible = not sim


func dica(texto: String) -> void:
	_dica.text = texto


func placar(brilho: float, fervor: float, pulsar := "") -> void:
	_valores["brilho"] = brilho
	_valores["fervor"] = fervor
	_brilho.text = Cartas.numero(brilho)
	_fervor.text = Cartas.numero(fervor)
	if pulsar == "brilho" or pulsar == "ambos":
		_pulsar(_caixa_brilho)
	if pulsar == "fervor" or pulsar == "ambos":
		_pulsar(_caixa_fervor)


func luz(valor: float, pulsar := false) -> void:
	_valores["luz"] = valor
	_luz.text = Cartas.numero(valor)
	if pulsar:
		_pulsar(_caixa_luz, 1.35)


func limpar_placar() -> void:
	placar(0, 1)
	luz(0)
	impeto(0, false)


func impeto(n: int, mostrar := true) -> void:
	_impeto.visible = mostrar
	for k in 5:
		var pip := _impeto.get_child(k + 1) as Control
		var aceso := k < n
		if aceso and pip.modulate.a < 0.9:
			pip.pivot_offset = pip.size * 0.5
			var t := pip.create_tween()
			t.tween_property(pip, "scale", Vector2.ONE * 1.6, 0.08)
			t.tween_property(pip, "scale", Vector2.ONE, 0.12)
		pip.modulate = Color(1, 1, 1, 1.0 if aceso else 0.25)


func _pulsar(c: Control, forca := 1.18) -> void:
	c.pivot_offset = c.size * 0.5
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE * forca, 0.05)
	t.tween_property(c, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Onde fica cada número do placar na tela (as faíscas voam para lá).
func posicao_de(qual: String) -> Vector2:
	var c: Control = {"brilho": _caixa_brilho, "fervor": _caixa_fervor, "luz": _caixa_luz}[qual]
	return c.global_position + c.size * 0.5


func posicao_ouro() -> Vector2:
	return _ouro.global_position + Vector2(20, 20)


func _mudar_velocidade(v: float) -> void:
	_velocidade = v
	for k in _botoes_vel.size():
		_botoes_vel[k].button_pressed = [1.0, 2.0, 4.0][k] == v
	velocidade_mudou.emit(v)


func proxima_velocidade() -> void:
	var lista := [1.0, 2.0, 4.0]
	_mudar_velocidade(lista[(lista.find(_velocidade) + 1) % 3])


## Faixa no meio da tela (Constelação, resultado). `cor`: a cor da faixa de papel.
func faixa(texto: String, cor := Estilo.PAPEL, duracao := 0.9, tamanho := Estilo.F_ENORME, sub := "") -> void:
	if _faixa:
		_faixa.queue_free()
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", Estilo.caixa(cor, Estilo.TINTA, 9, 36))
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	f.add_child(v)
	var l := Estilo.rotulo(texto, tamanho, Estilo.TINTA, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if sub != "":
		var s := Estilo.rotulo(sub, Estilo.F_NORMAL, Estilo.TINTA_SUAVE)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	add_child(f)
	f.reset_size()
	f.position = Vector2(960 - f.size.x * 0.5, 330)
	f.pivot_offset = f.size * 0.5
	f.scale = Vector2(1.6, 0.2)
	_faixa = f
	var t := f.create_tween()
	t.tween_property(f, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(duracao)
	t.tween_property(f, "modulate:a", 0.0, 0.2)
	t.tween_callback(func() -> void:
		if is_instance_valid(f):
			f.queue_free())


## Texto que salta de um ponto da tela e some (o "PERFEITO", os números que voam para o placar).
func pipoca(texto: String, pos: Vector2, cor: Color, tamanho := Estilo.F_MEDIA, subir := 60.0, duracao := 0.7) -> void:
	var l := Estilo.rotulo_sombra(texto, tamanho, cor)
	add_child(l)
	l.reset_size()
	l.position = pos - l.size * 0.5
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2.ONE * 0.4
	var t := l.create_tween().set_parallel(true)
	t.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "position:y", l.position.y - subir, duracao).set_ease(Tween.EASE_OUT)
	t.chain().tween_property(l, "modulate:a", 0.0, 0.18)
	t.chain().tween_callback(l.queue_free)


## Uma faísca que voa de `de` até `ate` (o número saindo da casa para o placar).
func voar(texto: String, de: Vector2, ate: Vector2, cor: Color, duracao := 0.35) -> void:
	var l := Estilo.rotulo_sombra(texto, Estilo.F_NORMAL, cor)
	add_child(l)
	l.reset_size()
	l.position = de - l.size * 0.5
	var t := l.create_tween()
	t.tween_property(l, "position", ate - l.size * 0.5, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)


## Chuva de moedas do Excedente: uma por Ouro, do centro até o contador de Ouro.
func chuva_de_moedas(n: int) -> void:
	for k in n:
		var m := Estilo.icone("moeda", 40)
		add_child(m)
		m.position = Vector2(960 + (k - n * 0.5) * 50.0, 300)
		var t := m.create_tween()
		t.tween_interval(k * 0.1)
		t.tween_callback(func() -> void: Som.efeito("moeda", 0.0, 1.0 + 0.05 * k))
		t.tween_property(m, "position", posicao_ouro(), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)
