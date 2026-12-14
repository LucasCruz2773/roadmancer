class_name Mao
extends Control
## A mão de cartas, embaixo da tela, em leque, e o baralho (a pilha de versos no canto de baixo à esquerda).
## As cartas novas saem do baralho viradas e se desviram no caminho. Passar o mouse levanta a carta e mostra
## a dica (a regra inteira); clicar escolhe; arrastar leva a carta até a casa (a partida decide se cabe e,
## se não couber, a carta volta para a mão). Botão direito numa carta: redesenhar (se ainda houver).

signal escolheu(c: CartaVisual)
signal redesenhar(c: CartaVisual)
signal passou(c: CartaVisual, dentro: bool)
signal arrastou(c: CartaVisual, pos: Vector2)
signal soltou(c: CartaVisual, pos: Vector2)

const ESPACO := 196.0 ## distância entre as cartas
const ESCALA := 0.82 ## em descanso a carta inteira fica à vista, um pouco menor
const BASE_Y := 1080.0 - 360.0 * 0.82 - 14.0 ## topo da carta em descanso
const SOBE := 70.0
const PILHA := Vector2(36, 1080.0 - 360.0 * 0.5 - 40.0) ## canto de cima do baralho (cartas a 50%)
const ESCALA_PILHA := 0.5

var cartas: Array[CartaVisual] = []
var selecionada: CartaVisual
var _acima: CartaVisual
var _escondida := false
var _arrastada: CartaVisual
var _pega := Vector2.ZERO
var _pilha: Array[CartaVisual] = []
var _contagem: Label
var _dica: DicaCarta


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for k in 3:
		var v := CartaVisual.new()
		v.virada = true
		v.flutuar = false
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.scale = Vector2.ONE * ESCALA_PILHA
		v.pivot_offset = Vector2.ZERO
		v.position = PILHA + Vector2(k * 3, -k * 4)
		add_child(v)
		_pilha.append(v)
	_contagem = Estilo.rotulo_sombra("0", Estilo.F_NORMAL, Estilo.LUZ)
	_contagem.position = PILHA + Vector2(CartaVisual.TAM.x * ESCALA_PILHA - 18, CartaVisual.TAM.y * ESCALA_PILHA - 34)
	add_child(_contagem)
	_dica = DicaCarta.new()
	add_child(_dica)


## Quantas cartas o baralho tem (a pilha engrossa e afina; vazia, some).
func baralho(n: int) -> void:
	_contagem.text = str(n)
	for k in _pilha.size():
		_pilha[k].visible = n > k * 4


func posicao_da_pilha() -> Vector2:
	return PILHA + Vector2(6, -8)


## Refaz a mão. As cartas novas saem do baralho, uma atrás da outra, e se desviram no caminho.
func mostrar(lista: Array[CartaMao], animar := true) -> void:
	var antigas := {}
	for cv in cartas:
		antigas[cv.carta] = cv
	var novas: Array[CartaVisual] = []
	var vindas := 0
	for c in lista:
		if antigas.has(c):
			novas.append(antigas[c])
			antigas.erase(c)
			continue
		var cv := CartaVisual.new().configurar(c.id, c)
		cv.clicada.connect(_clicou)
		cv.botao_direito.connect(func(x: CartaVisual) -> void: redesenhar.emit(x))
		cv.passou.connect(_passou)
		cv.arrastando.connect(_arrastando)
		cv.soltou.connect(_soltou)
		add_child(cv)
		novas.append(cv)
		if animar:
			cv.position = posicao_da_pilha()
			cv.scale = Vector2.ONE * ESCALA_PILHA
			cv.virada = true
			cv.set_meta("atraso", 0.09 * vindas)
			vindas += 1
	for cv in antigas.values():
		if cv != _arrastada:
			(cv as CartaVisual).queue_free()
	cartas = novas
	if selecionada and not cartas.has(selecionada):
		selecionada = null
	_arrumar(animar)
	if vindas > 0:
		Som.efeito("carta_voa")


func _alvo(k: int, n: int) -> Vector2:
	var largura := ESPACO * (n - 1) + CartaVisual.TAM.x
	var x0 := (1920.0 - largura) * 0.5
	var meio := (n - 1) * 0.5
	var y := BASE_Y + absf(k - meio) * absf(k - meio) * 6.0
	return Vector2(x0 + k * ESPACO, y + (420.0 if _escondida else 0.0))


func _arrumar(animar := true) -> void:
	var n := cartas.size()
	for k in n:
		var cv := cartas[k]
		if cv == _arrastada:
			continue
		var alvo := _alvo(k, n)
		var meio := (n - 1) * 0.5
		var giro := (k - meio) * 0.035
		var em_cima := cv == selecionada or cv == _acima
		if em_cima and not _escondida:
			alvo.y = 1080.0 - CartaVisual.TAM.y - 20.0
			giro = 0.0
		cv.z_index = 10 if em_cima else k
		var escala := 1.0 if em_cima and not _escondida else ESCALA
		cv.pivot_offset = Vector2(CartaVisual.TAM.x * 0.5, 0.0)
		if animar:
			var atraso: float = cv.get_meta("atraso", 0.0)
			cv.remove_meta("atraso")
			var t := cv.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			t.tween_property(cv, "position", alvo, 0.26 + 0.03 * k).set_delay(atraso)
			t.tween_property(cv, "rotation", giro, 0.22).set_delay(atraso)
			t.tween_property(cv, "scale", Vector2.ONE * escala, 0.2).set_delay(atraso)
			if cv.virada:
				t.tween_callback(cv.virar.bind(true, 0.22)).set_delay(atraso + 0.08)
		else:
			cv.position = alvo
			cv.rotation = giro
			cv.scale = Vector2.ONE * escala
			cv.virada = false


func _clicou(cv: CartaVisual) -> void:
	if _escondida:
		return
	escolheu.emit(cv)


func _passou(cv: CartaVisual, dentro: bool) -> void:
	if _escondida or _arrastada:
		return
	if dentro:
		_acima = cv
		Som.efeito("ui_passa", 0.0, 1.0 + 0.05 * cartas.find(cv))
		_dica.mostrar(cv)
	elif _acima == cv:
		_acima = null
		_dica.esconder()
	_arrumar()
	passou.emit(cv, dentro)


func _arrastando(cv: CartaVisual, pos: Vector2) -> void:
	if _escondida:
		return
	if _arrastada != cv:
		_arrastada = cv
		_acima = null
		_dica.esconder()
		_pega = CartaVisual.TAM * 0.35
		cv.z_index = 60
		cv.create_tween().tween_property(cv, "scale", Vector2.ONE * 0.62, 0.12)
		cv.create_tween().tween_property(cv, "rotation", 0.0, 0.12)
		_arrumar()
	var antes := cv.position
	cv.position = pos - _pega
	cv.rotation = clampf((cv.position.x - antes.x) * 0.004, -0.25, 0.25)
	arrastou.emit(cv, pos)


func _soltou(cv: CartaVisual, pos: Vector2) -> void:
	soltou.emit(cv, pos)


## A carta arrastada não coube: volta para o lugar dela na mão.
func devolver(cv: CartaVisual) -> void:
	if _arrastada == cv:
		_arrastada = null
	_arrumar()


## A carta arrastada foi jogada: sai da mão (a partida anima o resto).
func largar(cv: CartaVisual) -> void:
	if _arrastada == cv:
		_arrastada = null
	cartas.erase(cv)
	if selecionada == cv:
		selecionada = null


func arrastando_alguma() -> bool:
	return _arrastada != null


func selecionar(cv: CartaVisual) -> void:
	if selecionada:
		selecionada.selecionada = false
	selecionada = cv
	if cv:
		cv.selecionada = true
	_arrumar()


func esconder(sim: bool) -> void:
	_escondida = sim
	if sim:
		_acima = null
		_dica.esconder()
	for v in _pilha:
		v.create_tween().tween_property(v, "modulate:a", 0.0 if sim else 1.0, 0.25)
	_contagem.visible = not sim
	_arrumar()


func centro_da_carta(cv: CartaVisual) -> Vector2:
	return cv.position + CartaVisual.TAM * 0.5


## A dica da carta: a regra inteira, num painel de pergaminho acima da carta que o mouse levantou.
class DicaCarta extends Control:
	var _cv: CartaVisual
	var _linhas: PackedStringArray = []
	var _titulo := ""
	var _sub := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 80
		visible = false

	func mostrar(cv: CartaVisual) -> void:
		_cv = cv
		var d := Cartas.dados(cv.id)
		_titulo = String(d["nome"])
		_sub = String(Cartas.NOME_TIPO[int(d["tipo"])]).to_upper()
		if int(d["tipo"]) == Cartas.Tipo.COVIL:
			_sub += "  ·  FORÇA %d  ·  %d GOLPES" % [int(d["forca"]), int(d["golpes"])]
		var regra := String(d["regra"])
		if cv.carta and cv.carta.edicao != "":
			regra += "\n" + Cartas.EDICOES[cv.carta.edicao]["nome"] + ": " + Cartas.EDICOES[cv.carta.edicao]["texto"] + "."
		_linhas = _quebrar(regra, 404)
		size = Vector2(440, 74 + _linhas.size() * 28)
		visible = true
		queue_redraw()

	func esconder() -> void:
		visible = false
		_cv = null

	func _process(_d: float) -> void:
		if not visible or _cv == null or not is_instance_valid(_cv):
			return
		var x := clampf(_cv.position.x + CartaVisual.TAM.x * 0.5 - size.x * 0.5, 16.0, 1920.0 - size.x - 16.0)
		position = Vector2(x, _cv.position.y - size.y - 14.0)

	func _quebrar(texto: String, largura: float) -> PackedStringArray:
		var f := Estilo.fonte()
		var saida := PackedStringArray()
		for paragrafo in texto.split("\n"):
			var linha := ""
			for p in paragrafo.split(" "):
				var tenta := p if linha == "" else linha + " " + p
				if f.get_string_size(tenta, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > largura and linha != "":
					saida.append(linha)
					linha = p
				else:
					linha = tenta
			saida.append(linha)
		return saida

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(6, 8, size.x, size.y), Color(0, 0, 0, 0.4))
		draw_rect(r, Color("#0c0a10"))
		draw_rect(r.grow(-2), CartaVisual.OURO)
		draw_rect(r.grow(-4), Color("#1b1622"))
		draw_rect(Rect2(6, 50, size.x - 12, size.y - 56), CartaVisual.PERGAMINHO)
		draw_string(Estilo.negrito(), Vector2(16, 30), _titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CartaVisual.PERGAMINHO)
		draw_string(Estilo.fonte(), Vector2(16, 30), _sub, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 32, 20, CartaVisual.OURO)
		for k in _linhas.size():
			draw_string(Estilo.fonte(), Vector2(18, 76 + k * 28), _linhas[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
				Estilo.TINTA)
