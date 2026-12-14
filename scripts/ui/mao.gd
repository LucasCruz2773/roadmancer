class_name Mao
extends Control
## A mão de cartas, embaixo da tela, em leque. Passar o mouse levanta a carta; clicar escolhe (a partida
## então espera o clique numa casa). Botão direito numa carta: redesenhar (se ainda houver).

signal escolheu(c: CartaVisual)
signal redesenhar(c: CartaVisual)
signal passou(c: CartaVisual, dentro: bool)

const ESPACO := 196.0 ## distância entre as cartas
const ESCALA := 0.82 ## em descanso a carta inteira fica à vista, um pouco menor
const BASE_Y := 1080.0 - 360.0 * 0.82 - 14.0 ## topo da carta em descanso
const SOBE := 70.0

var cartas: Array[CartaVisual] = []
var selecionada: CartaVisual
var _acima: CartaVisual
var _escondida := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Refaz a mão. As cartas novas entram voando do baralho (canto de baixo à direita).
func mostrar(lista: Array[CartaMao], animar := true) -> void:
	var antigas := {}
	for cv in cartas:
		antigas[cv.carta] = cv
	var novas: Array[CartaVisual] = []
	for c in lista:
		if antigas.has(c):
			novas.append(antigas[c])
			antigas.erase(c)
		else:
			var cv := CartaVisual.new().configurar(c.id, c)
			cv.clicada.connect(_clicou)
			cv.botao_direito.connect(func(x: CartaVisual) -> void: redesenhar.emit(x))
			cv.passou.connect(_passou)
			add_child(cv)
			cv.position = Vector2(1920 + 40, BASE_Y + 80) if animar else _alvo(novas.size(), lista.size())
			novas.append(cv)
	for cv in antigas.values():
		(cv as CartaVisual).queue_free()
	cartas = novas
	if selecionada and not cartas.has(selecionada):
		selecionada = null
	_arrumar(animar)


func _alvo(k: int, n: int) -> Vector2:
	var largura := ESPACO * (n - 1) + CartaVisual.TAM.x
	var x0 := (1920.0 - largura) * 0.5
	var meio := (n - 1) * 0.5
	var y := BASE_Y + absf(k - meio) * absf(k - meio) * 6.0
	return Vector2(x0 + k * ESPACO, y + (400.0 if _escondida else 0.0))


func _arrumar(animar := true) -> void:
	var n := cartas.size()
	for k in n:
		var cv := cartas[k]
		var alvo := _alvo(k, n)
		var meio := (n - 1) * 0.5
		var giro := (k - meio) * 0.035
		if cv == selecionada or cv == _acima:
			alvo.y -= SOBE
			giro = 0.0
		cv.z_index = 10 if cv == _acima or cv == selecionada else k
		var escala := 1.0 if cv == _acima or cv == selecionada else ESCALA
		cv.pivot_offset = Vector2(CartaVisual.TAM.x * 0.5, 0.0)
		if cv == _acima or cv == selecionada:
			alvo.y = 1080.0 - CartaVisual.TAM.y - 20.0
		if animar:
			var t := cv.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			t.tween_property(cv, "position", alvo, 0.22 + 0.03 * k)
			t.tween_property(cv, "rotation", giro, 0.2)
			t.tween_property(cv, "scale", Vector2.ONE * escala, 0.15)
		else:
			cv.position = alvo
			cv.rotation = giro
			cv.scale = Vector2.ONE * escala


func _clicou(cv: CartaVisual) -> void:
	if _escondida:
		return
	escolheu.emit(cv)


func _passou(cv: CartaVisual, dentro: bool) -> void:
	if _escondida:
		return
	if dentro:
		_acima = cv
		Som.efeito("ui_passa", 0.0, 1.0 + 0.05 * cartas.find(cv))
	elif _acima == cv:
		_acima = null
	_arrumar()
	passou.emit(cv, dentro)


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
	_arrumar()


func centro_da_carta(cv: CartaVisual) -> Vector2:
	return cv.position + CartaVisual.TAM * 0.5
