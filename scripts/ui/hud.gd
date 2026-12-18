class_name HUD
extends Control
## O placar e os botões da partida, na identidade do jogo (placas escuras com filete de ouro gasto, como a
## moldura das cartas) e meio dentro do mundo: as Lanternas são lanternas de verdade penduradas numa viga no
## canto, acesas ou apagadas, balançando; o Ouro é uma pilha de moedas que cresce; o Limiar é uma barra de
## luz que enche (na hora de traçar, mostra a Luz prevista da estrada; na Procissão, a Luz de verdade).
##
## Em cima: a Etapa (esquerda), Brilho × Fervor = Luz e a barra do Limiar (meio), as Lanternas, o Ouro, a
## Escolta e os amuletos (direita). Embaixo: os botões de redesenhar, desfazer e devolver (perto do baralho),
## as cartas que ainda dá para pôr e o PARTIR (direita), a velocidade da Procissão. No meio: as fitas
## (Constelações, "PERFEITO", "A BRUMA RECUA").

signal partir
signal pular
signal velocidade_mudou(v: float)
signal habilidade
signal desfazer
signal redesenhar

var _etapa: Label
var _regiao: Label
var _brilho: Label
var _fervor: Label
var _luz: Label
var _caixa_brilho: PanelContainer
var _caixa_fervor: PanelContainer
var _caixa_luz: PanelContainer
var _barra: BarraLimiar
var _lanternas: Lanternas
var _moedas: Moedas
var _escolta: Label
var _amuletos: HBoxContainer
var _impeto: HBoxContainer
var _dica: Dica
var _jogadas: Jogadas
var botao_partir: Button
var botao_redesenhar: Button
var botao_desfazer: Button
var botao_habilidade: Button
var _botoes_vel: Array[Button] = []
var botao_pular: Button
var _faixa: Control
var _painel_etapa: Control
var _placar_linha: Control
var _velocidade := 1.0
var _tracando := false
var _valores := {"brilho": 0.0, "fervor": 1.0, "luz": 0.0}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_montar_etapa()
	_montar_placar()
	_montar_recursos()
	_montar_baixo()


# ======================================================================
# montagem
# ======================================================================

func _montar_etapa() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Estilo.moldura(Estilo.UI_NOITE, true, 24))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = Vector2(24, 18)
	p.custom_minimum_size = Vector2(400, 0)
	add_child(p)
	_painel_etapa = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	_etapa = Estilo.rotulo_sombra("ETAPA 1 / 5", Estilo.F_MEDIA, Estilo.PERGAMINHO)
	_regiao = Estilo.rotulo(Run.REGIAO, Estilo.F_PEQUENA, Estilo.UI_OURO)
	v.add_child(_etapa)
	v.add_child(_regiao)


func _caixa_numero(fundo: Color, cor_numero: Color, icone: String, largura: float) -> Array:
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", Estilo.moldura(fundo, true, 16))
	caixa.custom_minimum_size = Vector2(largura, 100)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	caixa.add_child(h)
	var i := Estilo.icone(icone, 64)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(i)
	var n := Estilo.rotulo_sombra("0", Estilo.F_GRANDE, cor_numero)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	return [caixa, n]


func _montar_placar() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.position = Vector2(548, 18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	_placar_linha = h
	var b := _caixa_numero(Color("#2a1e10"), Color("#ffc35a"), "hud_brilho", 220)
	_caixa_brilho = b[0]
	_brilho = b[1]
	h.add_child(_caixa_brilho)
	var x := Estilo.rotulo_sombra("×", Estilo.F_GRANDE, Estilo.UI_OURO_CLARO)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(x)
	var f := _caixa_numero(Color("#2c1310"), Color("#ff7a52"), "hud_fervor", 220)
	_caixa_fervor = f[0]
	_fervor = f[1]
	h.add_child(_caixa_fervor)
	var ig := Estilo.rotulo_sombra("=", Estilo.F_GRANDE, Estilo.UI_OURO_CLARO)
	ig.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ig)
	var l := _caixa_numero(Color("#29261a"), Color("#fff1c4"), "hud_luz", 280)
	_caixa_luz = l[0]
	_luz = l[1]
	h.add_child(_caixa_luz)
	_barra = BarraLimiar.new()
	_barra.position = Vector2(548, 126)
	_barra.size = Vector2(822, 48)
	add_child(_barra)
	_impeto = HBoxContainer.new()
	_impeto.position = Vector2(820, 180)
	_impeto.add_theme_constant_override("separation", 4)
	_impeto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_impeto)
	_impeto.add_child(Estilo.rotulo_sombra("ÍMPETO", Estilo.F_PEQUENA, Color("#bfe6ff")))
	for k in 5:
		var pip := Estilo.icone("hud_impeto", 32)
		pip.modulate = Color(1, 1, 1, 0.25)
		_impeto.add_child(pip)
	_impeto.visible = false


func _montar_recursos() -> void:
	_lanternas = Lanternas.new()
	_lanternas.position = Vector2(1490, 0)
	_lanternas.size = Vector2(410, 150)
	add_child(_lanternas)
	_moedas = Moedas.new()
	_moedas.position = Vector2(1500, 146)
	_moedas.size = Vector2(220, 78)
	add_child(_moedas)
	var h := HBoxContainer.new()
	h.position = Vector2(1740, 158)
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	var esc := Estilo.icone("hud_escudo", 64)
	esc.tooltip_text = "Escolta: a força da caravana contra os Covis"
	esc.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(esc)
	_escolta = Estilo.rotulo_sombra("3", Estilo.F_MEDIA, Color("#cfe0ff"))
	h.add_child(_escolta)
	_amuletos = HBoxContainer.new()
	_amuletos.position = Vector2(1500, 226)
	_amuletos.add_theme_constant_override("separation", 8)
	add_child(_amuletos)


func _botao_icone(icone: String, dica_texto: String) -> Button:
	var b := Estilo.botao("", Estilo.F_PEQUENA)
	b.custom_minimum_size = Vector2(84, 84)
	b.tooltip_text = dica_texto
	var i := Estilo.icone(icone, 48)
	i.position = Vector2(18, 15)
	b.add_child(i)
	return b


func _montar_baixo() -> void:
	_dica = Dica.new()
	_dica.position = Vector2(0, 628)
	_dica.size = Vector2(1920, 48)
	add_child(_dica)
	botao_redesenhar = _botao_icone("repete", "Redesenhar: troca a carta escolhida por outra do baralho (ou clique com o botão direito na carta)")
	botao_redesenhar.position = Vector2(196, 846)
	botao_redesenhar.pressed.connect(func() -> void: redesenhar.emit())
	add_child(botao_redesenhar)
	botao_desfazer = _botao_icone("anterior", "Desfazer a última carta (Z)")
	botao_desfazer.position = Vector2(196, 940)
	botao_desfazer.pressed.connect(func() -> void: desfazer.emit())
	add_child(botao_desfazer)
	botao_habilidade = _botao_icone("t_terreno", "Mira: devolve uma carta da estrada para a mão (uma vez por Etapa)")
	botao_habilidade.position = Vector2(290, 940)
	botao_habilidade.pressed.connect(func() -> void: habilidade.emit())
	add_child(botao_habilidade)
	_jogadas = Jogadas.new()
	_jogadas.position = Vector2(1640, 820)
	_jogadas.size = Vector2(250, 70)
	add_child(_jogadas)
	botao_partir = Estilo.botao("PARTIR ▶", Estilo.F_MEDIA, Estilo.BRILHO_CLARO)
	botao_partir.position = Vector2(1620, 900)
	botao_partir.custom_minimum_size = Vector2(270, 96)
	botao_partir.tooltip_text = "Começa a Procissão (Enter)"
	botao_partir.pressed.connect(func() -> void: partir.emit())
	add_child(botao_partir)
	var vel := HBoxContainer.new()
	vel.position = Vector2(1560, 990)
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
	_barra.limiar = float(r.limiar())
	_lanternas.definir(r.lanternas, r.lanternas_max)
	_moedas.definir(r.ouro)
	_escolta.text = str(r.escolta_total())
	for c in _amuletos.get_children():
		c.queue_free()
	for a in r.amuletos:
		var moldura := PanelContainer.new()
		moldura.add_theme_stylebox_override("panel", Estilo.kit("placa_simples", 6))
		moldura.tooltip_text = "%s\n%s" % [String(Cartas.AMULETOS[a]["nome"]).to_upper(), Cartas.AMULETOS[a]["texto"]]
		moldura.add_child(Estilo.icone("amuleto_" + a, 64))
		_amuletos.add_child(moldura)
	# os slots crescem para a esquerda a partir da borda da direita
	_amuletos.position.x = 1892.0 - r.amuletos.size() * 102.0
	botao_redesenhar.disabled = not r.pode_redesenhar()
	_contador(botao_redesenhar, r.redesenhos)
	botao_habilidade.visible = r.guia == "mira" and _tracando
	botao_habilidade.disabled = not r.pode_usar_habilidade()
	_jogadas.definir(r.jogadas, Run.JOGADAS)


func _contador(b: Button, n: int) -> void:
	var l: Label = b.get_node_or_null("Contador")
	if l == null:
		l = Estilo.rotulo_sombra("", Estilo.F_PEQUENA, Estilo.UI_OURO_CLARO)
		l.name = "Contador"
		l.position = Vector2(60, 52)
		b.add_child(l)
	l.text = str(n)


func pode_desfazer(sim: bool) -> void:
	botao_desfazer.disabled = not sim


func modo_tracar(sim: bool) -> void:
	_tracando = sim
	botao_partir.visible = sim
	botao_redesenhar.visible = sim
	botao_desfazer.visible = sim
	botao_habilidade.visible = sim and botao_habilidade.visible
	_jogadas.visible = sim
	_barra.modo = "previa" if sim else "luz"
	for b in _botoes_vel:
		b.get_parent().visible = not sim


## Na Feira só ficam as Lanternas, o Ouro, a Escolta e os amuletos (o placar some).
func modo_feira(sim: bool) -> void:
	for c: Control in [_painel_etapa, _placar_linha, _barra]:
		c.visible = not sim
	if sim:
		_impeto.visible = false
		_dica.texto = ""
		for b in _botoes_vel:
			b.get_parent().visible = false


## A Luz prevista da estrada como está (a barra mostra a sombra do quanto vai encher).
func previa(luz_prevista: float) -> void:
	_barra.previa = luz_prevista


## O PARTIR brilha quando não sobra carta para pôr (a estrada está pronta).
func estrada_pronta(sim: bool) -> void:
	if sim and not botao_partir.has_meta("pulsando"):
		botao_partir.set_meta("pulsando", true)
		botao_partir.pivot_offset = botao_partir.custom_minimum_size * 0.5
		var t := botao_partir.create_tween().set_loops()
		t.tween_property(botao_partir, "scale", Vector2.ONE * 1.06, 0.45).set_trans(Tween.TRANS_SINE)
		t.tween_property(botao_partir, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
		botao_partir.set_meta("tween", t)
	elif not sim and botao_partir.has_meta("pulsando"):
		var t: Tween = botao_partir.get_meta("tween")
		t.kill()
		botao_partir.remove_meta("pulsando")
		botao_partir.remove_meta("tween")
		botao_partir.scale = Vector2.ONE


func dica(texto: String) -> void:
	_dica.texto = texto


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
	_barra.luz = valor
	if pulsar:
		_pulsar(_caixa_luz, 1.35)


func limpar_placar() -> void:
	placar(0, 1)
	luz(0)
	impeto(0, false)
	combo(0)


var _combo: Label
var _combo_n := 0

## O COMBO da volta: quantas cartas dispararam uma atrás da outra (some quando quebra). `marco`: chegou a um
## múltiplo de 4 (a Procissão ganhou Fervor): a faixa pula e brilha.
func combo(n: int, marco := false) -> void:
	if _combo == null:
		_combo = Estilo.rotulo_sombra("", Estilo.F_MEDIA, Estilo.UI_OURO_CLARO, true)
		_combo.position = Vector2(560, 172)
		_combo.size = Vector2(250, 48)
		_combo.pivot_offset = Vector2(60, 24)
		_combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_combo)
	if n <= 1:
		if _combo_n > 1:
			var t := _combo.create_tween()
			t.tween_property(_combo, "modulate:a", 0.0, 0.25)
		_combo_n = n
		return
	_combo_n = n
	_combo.text = "COMBO ×%d" % n
	_combo.modulate = Color(1, 1, 1, 1)
	var cor := Color("#ffe49a") if marco else Estilo.UI_OURO_CLARO
	_combo.add_theme_color_override("font_color", cor)
	var t2 := _combo.create_tween()
	t2.tween_property(_combo, "scale", Vector2.ONE * (1.5 if marco else 1.15), 0.06)
	t2.tween_property(_combo, "scale", Vector2.ONE, 0.12)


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
	return _moedas.global_position + Vector2(36, _moedas.size.y - 36)


func _mudar_velocidade(v: float) -> void:
	_velocidade = v
	for k in _botoes_vel.size():
		_botoes_vel[k].button_pressed = [1.0, 2.0, 4.0][k] == v
	velocidade_mudou.emit(v)


func proxima_velocidade() -> void:
	var lista := [1.0, 2.0, 4.0]
	_mudar_velocidade(lista[(lista.find(_velocidade) + 1) % 3])


## Fita no meio da tela (Constelação, resultado): pano escuro na cor pedida, com bordas de ouro e as
## pontas cortadas em V.
func faixa(texto: String, cor := Estilo.PAPEL, duracao := 0.9, tamanho := Estilo.F_ENORME, sub := "") -> void:
	if _faixa:
		_faixa.queue_free()
	var f := Fita.new()
	f.configurar(texto, cor, tamanho, sub)
	add_child(f)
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


## Chuva de moedas do Excedente: uma por Ouro, do centro até a pilha de moedas.
func chuva_de_moedas(n: int) -> void:
	for k in n:
		var m := Estilo.icone("hud_moeda", 64)
		add_child(m)
		m.position = Vector2(960 + (k - n * 0.5) * 50.0, 300)
		var t := m.create_tween()
		t.tween_interval(k * 0.1)
		t.tween_callback(func() -> void: Som.efeito("moeda", 0.0, 1.0 + 0.05 * k))
		t.tween_property(m, "position", posicao_ouro(), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)


# ======================================================================
# as peças desenhadas
# ======================================================================

## A barra do Limiar: um sulco escuro com moldura de ouro que enche de luz até a estrela do Limiar.
## Na hora de traçar mostra a Luz prevista (sombra listrada); na Procissão, a Luz que já se fez.
class BarraLimiar extends Control:
	var limiar := 100.0
	var luz := 0.0
	var previa := -1.0
	var modo := "previa"
	var _vis := 0.0
	var _vis_previa := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "Limiar da Bruma: a Luz da volta tem que chegar até a estrela"

	func _process(d: float) -> void:
		_t += d
		_vis = lerpf(_vis, luz, 1.0 - exp(-d * 7.0))
		_vis_previa = lerpf(_vis_previa, maxf(previa, 0.0), 1.0 - exp(-d * 6.0))
		queue_redraw()

	func _draw() -> void:
		draw_style_box(Estilo.moldura(Estilo.UI_NOITE, true, 12), Rect2(Vector2.ZERO, size))
		var sulco := Rect2(15, 15, size.x - 84, size.y - 30)
		draw_rect(sulco, Color("#07060a"))
		var valor := _vis if modo == "luz" else _vis_previa
		var r := clampf(valor / maxf(limiar, 1.0), 0.0, 1.0)
		var w := floorf(sulco.size.x * r / 3.0) * 3.0
		# luz enchendo em colunas de 3 px, do âmbar escuro ao ouro claro
		var passou := valor >= limiar
		for x in range(0, int(w), 3):
			var k := float(x) / maxf(sulco.size.x, 1.0)
			var c := Color("#7a3c10").lerp(Color("#ffd27a"), k)
			if modo == "previa":
				c = c.darkened(0.15) if (x / 3) % 4 != 0 else c.darkened(0.45)
			if passou:
				c = c.lerp(Color("#fff6d8"), 0.25 + 0.15 * sin(_t * 6.0))
			draw_rect(Rect2(sulco.position + Vector2(x, 0), Vector2(3, sulco.size.y)), c)
		if w > 0:
			draw_rect(Rect2(sulco.position + Vector2(0, 0), Vector2(w, 3)), Color(1, 1, 1, 0.25))
		# a estrela do Limiar na ponta
		var estrela := CartaVisual.icone("hud_luz")
		var ce := Vector2(size.x - 40, size.y * 0.5)
		if passou:
			draw_circle(ce, 26.0 + 3.0 * sin(_t * 5.0), Color(1.0, 0.85, 0.4, 0.25))
		if estrela:
			draw_texture_rect(estrela, Rect2(ce - Vector2(32, 32), Vector2(64, 64)), false,
				Color.WHITE if passou else Color(0.75, 0.75, 0.8))
		# o texto: quanto já tem (ou o previsto) e o Limiar
		var fn := Estilo.negrito()
		var texto := ("%s / %s" if modo == "luz" else "≈ %s / %s") % [Cartas.numero(roundf(valor)), Cartas.numero(limiar)]
		if modo == "previa" and previa < 0.0:
			texto = "LIMIAR %s" % Cartas.numero(limiar)
		var pos := Vector2(sulco.position.x, sulco.position.y + 23)
		draw_string(fn, pos + Vector2(3, 3), texto, HORIZONTAL_ALIGNMENT_CENTER, sulco.size.x, 20, Estilo.UI_CONTORNO)
		draw_string(fn, pos, texto, HORIZONTAL_ALIGNMENT_CENTER, sulco.size.x, 20,
			Estilo.LUZ if not passou else Color("#fff6d8"))


## As Lanternas (as vidas da caravana): lanternas de verdade penduradas numa viga, balançando. Acesas,
## tremulam e têm halo; apagadas, ficam escuras.
class Lanternas extends Control:
	var acesas := 3
	var total := 3
	var _t := 0.0
	var _tex_acesa: Texture2D
	var _tex_apagada: Texture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "Lanternas: as vidas da caravana. Falhar o Limiar apaga uma."
		_tex_acesa = CartaVisual.icone("hud_lanterna")
		_tex_apagada = CartaVisual.icone("hud_lanterna_apagada")

	func definir(a: int, t: int) -> void:
		if a < acesas:
			_apagou = 1.0
		acesas = a
		total = t

	var _apagou := 0.0

	func _process(d: float) -> void:
		_t += d
		_apagou = maxf(0.0, _apagou - d * 1.5)
		queue_redraw()

	func _draw() -> void:
		# a viga de madeira com o suporte na parede
		draw_rect(Rect2(0, 12, size.x, 18), Color("#0a080d"))
		draw_rect(Rect2(3, 15, size.x - 3, 12), Color("#4a3322"))
		draw_rect(Rect2(3, 15, size.x - 3, 3), Color("#6b4a30"))
		for x in range(24, int(size.x), 72):
			draw_rect(Rect2(x, 18, 6, 3), Color("#2c1f15"))
		for k in total:
			var gancho := Vector2(size.x - 54 - k * 88, 27)
			var corda := 24.0 + float(k % 2) * 15.0
			var giro := sin(_t * 1.2 + k * 1.9) * 0.07
			draw_set_transform(gancho, giro, Vector2.ONE)
			for j in int(corda / 6.0):
				draw_rect(Rect2(-3, j * 6, 6, 3), Color("#3a3540"))
				draw_rect(Rect2(-3, j * 6 + 3, 3, 3), Color("#5a5560"))
			var acesa := k < acesas
			var centro := Vector2(0, corda + 36)
			if acesa:
				var tremor := 0.85 + 0.15 * sin(_t * 9.0 + k * 3.1) * sin(_t * 4.3 + k)
				draw_circle(centro, 54.0, Color(1.0, 0.7, 0.3, 0.07 * tremor))
				draw_circle(centro, 36.0, Color(1.0, 0.75, 0.35, 0.12 * tremor))
				draw_circle(centro, 22.0, Color(1.0, 0.85, 0.5, 0.18 * tremor))
			elif k == acesas and _apagou > 0.0:
				draw_circle(centro, 40.0 * _apagou, Color(0.8, 0.85, 1.0, 0.3 * _apagou))
			var tex := _tex_acesa if acesa else _tex_apagada
			if tex:
				draw_texture_rect(tex, Rect2(centro - Vector2(32, 34), Vector2(64, 64)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## O Ouro: uma pilha de moedas que cresce (até 3 montinhos) e o número ao lado.
class Moedas extends Control:
	## O Ouro: a bolsa de couro cheia de moedas (o ícone da folha da equipe, em 2x) e o número; a bolsa
	## dá um pulinho quando o Ouro muda, e o número corre até o valor novo.
	const BOLSA := preload("res://assets/ui/icones/hud_ouro.png")
	var ouro := 0
	var _vis := 0.0
	var _pulo := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "OURO\nGasta na Feira (cartas, amuletos e serviços)."

	func definir(n: int) -> void:
		if n != ouro:
			_pulo = 1.0
		ouro = n

	func _process(d: float) -> void:
		_vis = lerpf(_vis, float(ouro), 1.0 - exp(-d * 8.0))
		_pulo = maxf(0.0, _pulo - d * 3.2)
		queue_redraw()

	func _draw() -> void:
		var sobe := floorf(sin(_pulo * PI) * 4.0) * 3.0
		draw_texture_rect(BOLSA, Rect2(Vector2(0, size.y - 70 - sobe), Vector2(64, 64)), false)
		var fn := Estilo.negrito()
		var texto := str(int(round(_vis)))
		draw_string(fn, Vector2(78 + 3, size.y - 13), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Estilo.UI_CONTORNO)
		draw_string(fn, Vector2(78, size.y - 16), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Estilo.UI_OURO_CLARO)


## Quantas cartas ainda dá para pôr na Etapa: cartinhas acesas e apagadas.
class Jogadas extends Control:
	var resta := 3
	var total := 3

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "Cartas que ainda dá para pôr na estrada nesta Etapa"

	func definir(r: int, t: int) -> void:
		resta = r
		total = maxi(t, r)
		queue_redraw()

	func _draw() -> void:
		for k in total:
			var p := Vector2(size.x - 54 - k * 48, 6)
			var viva := k < resta
			draw_rect(Rect2(p, Vector2(39, 57)), Estilo.UI_CONTORNO)
			draw_rect(Rect2(p + Vector2(3, 3), Vector2(33, 51)), Estilo.UI_OURO if viva else Color("#3a3440"))
			draw_rect(Rect2(p + Vector2(6, 6), Vector2(27, 45)), Color("#1b1622") if viva else Color("#16131a"))
			if viva:
				draw_rect(Rect2(p + Vector2(15, 21), Vector2(9, 15)), Estilo.UI_OURO_CLARO)


## A dica embaixo do tabuleiro: texto claro numa faixa de sombra (só aparece quando tem o que dizer).
class Dica extends Control:
	var texto := "":
		set(v):
			texto = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if texto == "":
			return
		var f := Estilo.fonte()
		var w := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var x0 := (size.x - w) * 0.5
		for k in 4:
			var a := 0.5 - k * 0.11
			draw_rect(Rect2(x0 - 40 - k * 24, 0, w + 80 + k * 48, size.y), Color(0.03, 0.03, 0.05, a))
		draw_string(f, Vector2(x0 + 3, 36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Estilo.UI_CONTORNO)
		draw_string(f, Vector2(x0, 33), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Estilo.LUZ)


## A fita das faixas: pano escuro tingido com a cor pedida, filete de ouro, pontas em V.
class Fita extends Control:
	var _titulo := ""
	var _sub := ""
	var _cor := Color.WHITE
	var _tam := 90

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configurar(texto: String, cor: Color, tamanho: int, sub: String) -> void:
		_titulo = texto
		_sub = sub
		_cor = cor
		_tam = tamanho
		var fn := Estilo.negrito()
		var w := maxf(fn.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x,
			Estilo.fonte().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x)
		size = Vector2(w + 180, tamanho + (60 if sub != "" else 30))

	func _draw() -> void:
		var pano := _cor.darkened(0.72).lerp(Estilo.UI_NOITE, 0.35)
		var h := size.y
		var corpo := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x - 36, h * 0.5),
			Vector2(size.x, h), Vector2(0, h), Vector2(36, h * 0.5)])
		var fora := PackedVector2Array()
		for p in corpo:
			fora.append(p + (p - size * 0.5).normalized() * 6.0)
		draw_colored_polygon(fora, Estilo.UI_CONTORNO)
		draw_colored_polygon(corpo, pano)
		draw_rect(Rect2(30, 6, size.x - 60, 3), Estilo.UI_OURO)
		draw_rect(Rect2(30, h - 9, size.x - 60, 3), Estilo.UI_OURO_ESCURO)
		var fn := Estilo.negrito()
		var cor_texto := _cor.lightened(0.35) if _cor.get_luminance() < 0.75 else Estilo.UI_OURO_CLARO
		var y := 12.0 + _tam * 0.92
		var passo := maxi(3, _tam / 15)
		draw_string(fn, Vector2(0, y) + Vector2(passo, passo), _titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, _tam,
			Estilo.UI_CONTORNO)
		draw_string(fn, Vector2(0, y), _titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, _tam, cor_texto)
		if _sub != "":
			draw_string(Estilo.fonte(), Vector2(0, y + 42), _sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Estilo.PERGAMINHO)
