class_name Feira
extends Control
## A Feira da Estrada, entre as Etapas (GDD, "Economia"), dentro do mundo: a barraca do Mercador Errante sobe
## da Bruma na praça e a câmera chega perto. As cartas à venda ficam penduradas num varal com pregadores e
## etiqueta de preço; os amuletos, numa bandeja de veludo; o mercador fala e reage (acena, comemora a venda,
## reclama de quem não tem ouro). Os serviços são objetos da barraca: o sino (trocar as ofertas), o braseiro
## (remover uma carta do baralho) e a bigorna (melhorar uma carta).
##
## Regras: 3 cartas e 2 amuletos (a primeira Feira só vende cartas); trocar as ofertas por 2 Ouro (+1 a cada
## uso); remover uma carta por 4; melhorar uma carta (+50% nos números) por 5. Comprar é clicar na oferta.

signal terminou

const ESCALA_CARTA := 0.85
const VARAL_Y := 92.0
const FALAS := {
	"abrir": ["Bem-vindos à minha barraca, viajantes!", "Ah, a caravana voltou! Vejam o que eu trouxe."],
	"so_cartas": ["Hoje só tenho cartas. Amuletos, depois da Etapa 2!"],
	"carta": ["Ótima escolha!", "Essa vai longe na estrada.", "Negócio fechado!"],
	"amuleto": ["Cuide bem dele.", "Um tesouro raro, esse aí!"],
	"sem_ouro": ["Sem ouro, sem negócio...", "Volte com a bolsa mais pesada!"],
	"trocar": ["Deixa eu ver o que mais tenho aqui...", "Mercadoria nova, quentinha!"],
	"remover": ["Jogue no braseiro. Ninguém vai sentir falta."],
	"melhorar": ["Um pouco de martelo e fica nova!"],
	"seguir": ["Boa viagem! Cuidado com a Bruma."],
}

var run: Run
var tabuleiro: Tabuleiro
var hud: HUD
var _barraca: Barraca
var _ofertas: Array[CartaVisual] = []
var _amuletos: Array[Control] = []
var _balao: Balao
var _b_trocar: Button
var _b_remover: Button
var _b_melhorar: Button
var _dica: Control
var _escolha: Control
var _modo := ""
var _t := 0.0
var _falas_ditas := {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func abrir(p_run: Run, p_tabuleiro: Tabuleiro = null, p_hud: HUD = null) -> void:
	run = p_run
	tabuleiro = p_tabuleiro
	hud = p_hud
	for c in get_children():
		c.queue_free()
	var vinheta := Vinheta.new()
	vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vinheta)
	if hud:
		hud.modo_feira(true)
	if tabuleiro:
		tabuleiro.fogueira.definir_fervor(1.0)
		_barraca = Barraca.new()
		var cam := tabuleiro.camera
		var g := deg_to_rad(cam.giro)
		var para_camera := Vector3(sin(g), 0, cos(g))
		_barraca.position = para_camera * 1.7 + Vector3(0, 0.02, 0)
		_barraca.rotation.y = g
		tabuleiro.add_child(_barraca)
		cam.focar(_barraca.global_position + Vector3(0, 1.45, 0), 8.2)
		_barraca.surgir()
	add_child(Varal.new())
	_montar_servicos()
	_balao = Balao.new()
	add_child(_balao)
	_dica = Control.new()
	add_child(_dica)
	_atualizar()
	await get_tree().create_timer(0.5).timeout
	_falar("abrir" if run.feira_completa() else "so_cartas")


func _montar_servicos() -> void:
	var h := HBoxContainer.new()
	h.position = Vector2(40, 958)
	h.add_theme_constant_override("separation", 16)
	add_child(h)
	_b_trocar = _servico("sino", "TROCAR", "Trocar as ofertas: o mercador busca outras")
	_b_trocar.pressed.connect(_trocar)
	h.add_child(_b_trocar)
	_b_remover = _servico("chama", "QUEIMAR (%d)" % Run.PRECO_REMOVER, "Remover uma carta do baralho (vai para o braseiro)")
	_b_remover.pressed.connect(_escolher_do_baralho.bind("remover"))
	h.add_child(_b_remover)
	_b_melhorar = _servico("cresce", "MELHORAR (%d)" % Run.PRECO_MELHORAR, "Melhorar uma carta: +50% nos números")
	_b_melhorar.pressed.connect(_escolher_do_baralho.bind("melhorar"))
	h.add_child(_b_melhorar)
	var seguir := Estilo.botao("SEGUIR VIAGEM ▶", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	seguir.position = Vector2(1560, 968)
	seguir.custom_minimum_size = Vector2(330, 84)
	seguir.pressed.connect(_seguir)
	add_child(seguir)


func _servico(icone: String, texto: String, dica_texto: String) -> Button:
	var b := Estilo.botao(texto, Estilo.F_PEQUENA)
	b.custom_minimum_size = Vector2(0, 84)
	b.tooltip_text = dica_texto
	b.icon = Estilo.icone_grande(icone, 3)
	b.add_theme_constant_override("h_separation", 12)
	return b


func _process(delta: float) -> void:
	_t += delta
	for k in _ofertas.size():
		var cv := _ofertas[k]
		if is_instance_valid(cv) and not cv.has_meta("saindo"):
			cv.rotation = sin(_t * 1.2 + k * 1.7) * 0.035
	if _barraca and tabuleiro and is_instance_valid(_barraca):
		var p := tabuleiro.camera.unproject_position(_barraca.cabeca()) * 3.0
		_balao.ancora = p


func _atualizar() -> void:
	if hud:
		hud.atualizar(run)
	# o varal: as cartas penduradas, cada uma com o pregador e a etiqueta de preço
	for cv in _ofertas:
		if is_instance_valid(cv) and not cv.has_meta("saindo"):
			cv.queue_free()
	_ofertas.clear()
	for k in run.feira_cartas.size():
		var id := run.feira_cartas[k]
		var cv := CartaVisual.new().configurar(id)
		cv.flutuar = false
		cv.arrastavel = false
		cv.scale = Vector2.ONE * ESCALA_CARTA
		cv.pivot_offset = Vector2(CartaVisual.TAM.x * 0.5, 0)
		cv.position = Vector2(120 + k * 290, VARAL_Y + 28 - 0.0)
		cv.apagada = run.ouro < run.preco_carta(id)
		cv.clicada.connect(func(_c: CartaVisual) -> void: _comprar_carta(k))
		add_child(cv)
		var etiqueta := Etiqueta.new()
		etiqueta.preco = run.preco_carta(id)
		etiqueta.cara = run.ouro < etiqueta.preco
		etiqueta.position = Vector2(CartaVisual.TAM.x * 0.5 - 50, CartaVisual.TAM.y + 6)
		cv.add_child(etiqueta)
		var pregador := Pregador.new()
		pregador.position = Vector2(CartaVisual.TAM.x * 0.5 - 12, -34)
		cv.add_child(pregador)
		_ofertas.append(cv)
	# a bandeja de veludo dos amuletos
	for a in _amuletos:
		a.queue_free()
	_amuletos.clear()
	var bandeja := Bandeja.new()
	bandeja.position = Vector2(1000, 132)
	bandeja.size = Vector2(470, 300)
	add_child(bandeja)
	_amuletos.append(bandeja)
	if run.feira_amuletos.is_empty():
		var vazio := Estilo.rotulo_sombra("vazia por enquanto", Estilo.F_PEQUENA, Estilo.UI_OURO)
		vazio.position = Vector2(150, 136)
		bandeja.add_child(vazio)
	for k in run.feira_amuletos.size():
		bandeja.add_child(_amuleto(k))
	_b_trocar.text = "TROCAR (%d)" % run.custo_troca
	_b_trocar.disabled = run.ouro < run.custo_troca
	_b_remover.disabled = run.ouro < Run.PRECO_REMOVER or run.baralho.is_empty()
	_b_melhorar.disabled = run.ouro < Run.PRECO_MELHORAR or run.baralho.is_empty()


func _amuleto(k: int) -> Control:
	var id := run.feira_amuletos[k]
	var d: Dictionary = Cartas.AMULETOS[id]
	var preco := run.preco_oferta_amuleto(k)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.position = Vector2(30 + k * 220, 36)
	b.size = Vector2(190, 240)
	b.custom_minimum_size = b.size
	b.tooltip_text = "%s  (%s)\n%s" % [String(d["nome"]).to_upper(), Cartas.NOME_RARIDADE[d["rar"]], d["texto"]]
	var medalha := Medalha.new()
	medalha.id = id
	medalha.cor = Cartas.COR_RARIDADE[d["rar"]]
	medalha.position = Vector2(35, 0)
	b.add_child(medalha)
	var nome := Estilo.rotulo_sombra(String(d["nome"]), Estilo.F_PEQUENA, Estilo.PERGAMINHO)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.position = Vector2(0, 128)
	nome.size = Vector2(190, 60)
	b.add_child(nome)
	var etiqueta := Etiqueta.new()
	etiqueta.preco = preco
	etiqueta.cara = run.ouro < preco
	etiqueta.metade = k == run.feira_desconto
	etiqueta.position = Vector2(45, 186)
	b.add_child(etiqueta)
	b.disabled = run.amuletos.size() >= Run.MAX_AMULETOS
	b.mouse_entered.connect(func() -> void: medalha.acesa = true)
	b.mouse_exited.connect(func() -> void: medalha.acesa = false)
	b.pressed.connect(func() -> void: _comprar_amuleto(k, medalha.global_position + Vector2(60, 60)))
	return b


func _falar(chave: String) -> void:
	var lista: Array = FALAS[chave]
	var n: int = _falas_ditas.get(chave, 0)
	_falas_ditas[chave] = n + 1
	_balao.dizer(String(lista[n % lista.size()]))


# ======================================================================
# comprar e os serviços
# ======================================================================

func _comprar_carta(k: int) -> void:
	if k >= _ofertas.size():
		return
	var cv := _ofertas[k]
	var id := run.feira_cartas[k] if k < run.feira_cartas.size() else ""
	if run.comprar_carta_da_feira(k):
		Som.efeito("moeda")
		Som.efeito("carta_voa")
		_falar("carta")
		if _barraca:
			_barraca.mercador.tocar("comemora", false, "parado")
		# a carta sai do varal e voa para o baralho
		cv.set_meta("saindo", true)
		_ofertas.remove_at(k)
		cv.reparent(self)
		var t := cv.create_tween().set_parallel(true)
		t.tween_property(cv, "position", Vector2(36, 1080 - 230), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(cv, "scale", Vector2.ONE * 0.45, 0.45)
		t.tween_property(cv, "rotation", -0.4, 0.45)
		t.chain().tween_callback(cv.queue_free)
		if tabuleiro and _barraca:
			Efeitos.faiscas(tabuleiro, _barraca.global_position + Vector3(0, 0.6, 0), Color("#ffd27a"), 18)
	else:
		_falar("sem_ouro")
		_balancar(cv)
		Som.efeito("acerto", -8.0)
	_atualizar()


func _balancar(c: Control) -> void:
	var x := c.position.x
	var t := c.create_tween()
	for k in 3:
		t.tween_property(c, "position:x", x - 10, 0.04)
		t.tween_property(c, "position:x", x + 10, 0.04)
	t.tween_property(c, "position:x", x, 0.04)


func _comprar_amuleto(k: int, de: Vector2) -> void:
	if run.comprar_amuleto_da_feira(k):
		Som.efeito("moeda")
		Som.efeito("coro", -6.0)
		_falar("amuleto")
		if _barraca:
			_barraca.mercador.tocar("comemora", false, "parado")
		var brilho := Estilo.icone("hud_brilho", 64)
		add_child(brilho)
		brilho.position = de - Vector2(32, 32)
		var t := brilho.create_tween()
		t.tween_property(brilho, "position", Vector2(1520, 230), 0.5).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(brilho.queue_free)
	else:
		_falar("sem_ouro")
		Som.efeito("acerto", -8.0)
	_atualizar()


func _trocar() -> void:
	if run.trocar_ofertas():
		Som.efeito("carta_voa")
		_falar("trocar")
		if _barraca:
			_barraca.mercador.tocar("acena", false, "parado")
		for cv in _ofertas:
			cv.set_meta("saindo", true)
			var t := cv.create_tween().set_parallel(true)
			t.tween_property(cv, "position:y", -400.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.chain().tween_callback(cv.queue_free)
		_ofertas.clear()
	_atualizar()
	for k in _ofertas.size():
		var cv := _ofertas[k]
		var y := cv.position.y
		cv.position.y = -400.0
		cv.create_tween().tween_property(cv, "position:y", y, 0.35).set_delay(0.25 + k * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _seguir() -> void:
	_falar("seguir")
	if _barraca:
		_barraca.mercador.tocar("acena", false, "parado")
	await get_tree().create_timer(0.5).timeout
	terminou.emit()


## Some a barraca, volta a câmera e o placar (a partida chama ao fechar a Feira).
func fechar() -> void:
	if hud:
		hud.modo_feira(false)
	if tabuleiro:
		tabuleiro.camera.voltar()
	if _barraca and is_instance_valid(_barraca):
		await _barraca.sumir()


func _escolher_do_baralho(modo: String) -> void:
	_modo = modo
	_falar(modo)
	if _escolha:
		_escolha.queue_free()
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.03, 0.06, 0.86)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_escolha = fundo
	var titulo := Estilo.rotulo_sombra("Qual carta vai %s?" % ("para o braseiro" if modo == "remover" else
		"para a bigorna (+50% nos números)"), Estilo.F_MEDIA, Estilo.UI_OURO_CLARO)
	titulo.position = Vector2(80, 40)
	fundo.add_child(titulo)
	var grade := GridContainer.new()
	grade.columns = 9
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 18)
	grade.position = Vector2(80, 130)
	fundo.add_child(grade)
	for c in run.baralho:
		var cv := CartaVisual.new().configurar(c.id, c)
		cv.scale = Vector2(0.75, 0.75)
		cv.pivot_offset = Vector2.ZERO
		cv.arrastavel = false
		var envolve := Control.new()
		envolve.custom_minimum_size = CartaVisual.TAM * 0.75
		envolve.add_child(cv)
		cv.position = Vector2.ZERO
		if modo == "melhorar" and c.melhorada:
			cv.apagada = true
		cv.clicada.connect(func(_x: CartaVisual) -> void: _aplicar_escolha(c, cv))
		grade.add_child(envolve)
	var voltar := Estilo.botao("VOLTAR", Estilo.F_NORMAL)
	voltar.position = Vector2(1680, 980)
	voltar.pressed.connect(func() -> void:
		_escolha.queue_free()
		_escolha = null)
	fundo.add_child(voltar)


func _aplicar_escolha(c: CartaMao, cv: CartaVisual) -> void:
	var ok := run.remover_do_baralho(c.uid) if _modo == "remover" else run.melhorar_carta(c.uid)
	if ok:
		Som.efeito("moeda")
		Som.efeito("popup" if _modo == "melhorar" else "devora", -4.0)
		var t := cv.create_tween()
		if _modo == "remover":
			t.tween_property(cv, "modulate", Color(1.6, 0.5, 0.3, 1.0), 0.15)
			t.tween_property(cv, "modulate", Color(0.2, 0.1, 0.1, 0.0), 0.35)
		else:
			t.tween_property(cv, "modulate", Color(1.8, 1.6, 1.0, 1.0), 0.15)
			t.tween_property(cv, "modulate", Color.WHITE, 0.25)
		await t.finished
	if _escolha:
		_escolha.queue_free()
		_escolha = null
	_atualizar()


# ======================================================================
# peças desenhadas
# ======================================================================

## Escurece as bordas da tela (a Feira é um momento mais íntimo, à luz das lanternas da barraca).
class Vinheta extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for k in 8:
			var a := 0.07
			var m := k * 26.0
			draw_rect(Rect2(0, 0, size.x, 70 + m * 0.5), Color(0.02, 0.02, 0.04, a))
			draw_rect(Rect2(0, size.y - 60 - m * 0.4, size.x, 60 + m * 0.4), Color(0.02, 0.02, 0.04, a))


## O varal: uma corda que cai um pouco no meio, presa em dois ganchos.
class Varal extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var a := Vector2(40, Feira.VARAL_Y)
		var b := Vector2(960, Feira.VARAL_Y)
		for x in range(int(a.x), int(b.x), 3):
			var k := (x - a.x) / (b.x - a.x)
			var y := a.y + sin(k * PI) * 22.0
			draw_rect(Rect2(x, y, 3, 3), Color("#2a1f15"))
			draw_rect(Rect2(x, y - 3, 3, 3), Color("#8a6a44") if (x / 3) % 3 != 0 else Color("#6b4a30"))
		for p in [a, b]:
			draw_rect(Rect2(p + Vector2(-9, -12), Vector2(18, 24)), Estilo.UI_CONTORNO)
			draw_rect(Rect2(p + Vector2(-6, -9), Vector2(12, 18)), Estilo.UI_OURO_ESCURO)


## O pregador de madeira que segura a carta no varal.
class Pregador extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(24, 48)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 24, 48), Estilo.UI_CONTORNO)
		draw_rect(Rect2(3, 3, 9, 42), Color("#b08a5a"))
		draw_rect(Rect2(12, 3, 9, 42), Color("#8a6a44"))
		draw_rect(Rect2(0, 18, 24, 6), Color("#5a5560"))


## A etiqueta de preço pendurada: papel com a moeda e o número (vermelho se não dá para pagar).
class Etiqueta extends Control:
	var preco := 0
	var cara := false
	var metade := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(100, 50)

	func _draw() -> void:
		draw_rect(Rect2(48, -10, 3, 12), Color("#2a1f15"))
		draw_rect(Rect2(0, 0, 100, 48), Estilo.UI_CONTORNO)
		draw_rect(Rect2(3, 3, 94, 42), Estilo.PERGAMINHO)
		draw_rect(Rect2(3, 39, 94, 6), Color("#c4ad80"))
		var m := CartaVisual.icone("hud_moeda")
		if m:
			draw_texture_rect(m, Rect2(8, 8, 32, 32), false)
		var cor := Color("#a8301f") if cara else Estilo.TINTA
		draw_string(Estilo.negrito(), Vector2(46, 36), str(preco), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, cor)
		if metade:
			draw_string(Estilo.fonte(), Vector2(0, 70), "metade!", HORIZONTAL_ALIGNMENT_CENTER, 100, 20, Estilo.UI_OURO_CLARO)


## A bandeja de veludo dos amuletos, com borda de ouro.
class Bandeja extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(6, 10, size.x, size.y), Color(0, 0, 0, 0.4))
		draw_style_box(Estilo.moldura(Color("#2a1630"), true, 12), Rect2(Vector2.ZERO, size))
		for k in 6:
			draw_rect(Rect2(15, 15 + k * 3, size.x - 30, 3), Color(1, 1, 1, 0.02 * (6 - k)))
		draw_string(Estilo.negrito(), Vector2(0, -12), "AMULETOS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Estilo.UI_OURO)


## A medalha de um amuleto: o ícone grande num círculo da cor da raridade; acende com o mouse em cima.
class Medalha extends Control:
	var id := ""
	var cor := Color.WHITE
	var acesa := false
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(120, 120)

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if acesa:
			draw_circle(c, 62.0 + 3.0 * sin(_t * 6.0), Color(cor, 0.25))
		draw_circle(c, 56.0, Estilo.UI_CONTORNO)
		draw_circle(c, 52.0, cor.darkened(0.2))
		draw_circle(c, 46.0, Color("#1b1622"))
		var tex := CartaVisual.icone("amuleto_" + id)
		if tex == null:
			tex = CartaVisual.icone(id)
		if tex:
			var lado := float(tex.get_width()) * (2.0 if tex.get_width() >= 32 else 3.0)
			draw_texture_rect(tex, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false)


## O balão de fala do mercador, preso na cabeça dele (a posição vem do mundo 3D a cada quadro).
class Balao extends Control:
	var ancora := Vector2(960, 500)
	var _texto := ""
	var _vida := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 50

	func dizer(t: String) -> void:
		_texto = t
		_vida = 3.2
		var w := Estilo.negrito().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		size = Vector2(w + 44, 58)
		pivot_offset = Vector2(size.x * 0.5, size.y + 18)
		scale = Vector2(0.3, 0.3)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Som.efeito("ui_passa", -4.0, 0.8)

	func _process(d: float) -> void:
		_vida -= d
		visible = _vida > 0.0
		position = ancora - Vector2(size.x * 0.5, size.y + 24)
		modulate.a = clampf(_vida * 3.0, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		if _texto == "":
			return
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Estilo.UI_CONTORNO)
		draw_rect(r.grow(-3), Estilo.PERGAMINHO)
		draw_rect(Rect2(3, size.y - 9, size.x - 6, 6), Color("#c4ad80"))
		var bico := PackedVector2Array([Vector2(size.x * 0.5 - 12, size.y - 3), Vector2(size.x * 0.5 + 12, size.y - 3),
			Vector2(size.x * 0.5, size.y + 18)])
		draw_colored_polygon(PackedVector2Array([bico[0] + Vector2(-3, 0), bico[1] + Vector2(3, 0), bico[2] + Vector2(0, 4)]),
			Estilo.UI_CONTORNO)
		draw_colored_polygon(bico, Estilo.PERGAMINHO)
		draw_string(Estilo.negrito(), Vector2(22, 37), _texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Estilo.TINTA)
