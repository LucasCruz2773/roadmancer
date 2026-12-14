class_name CartaVisual
extends Control
## Uma carta na tela (mão, Feira, baralho), em moldura de tarô: borda de ouro gasto, o medalhão do tipo no
## alto, a ilustração grande (o diorama da carta, ArteCartas), a placa do nome e, embaixo, os marcadores em
## ícone (Cartas.MARCAS): o que a carta faz se lê num relance, quase sem texto. Brilho e Fervor ficam em
## selos nos cantos da ilustração (nos Covis, a Força e os Golpes). A regra inteira aparece na dica, ao
## passar o mouse. Desenhada em pixels de 2 px: 120x180 pixels de carta, 240x360 na tela.
##
## Mexe sozinha: flutua de leve, inclina para o lado do mouse, vira (verso e frente) e pode ser arrastada
## (os sinais `arrastando` e `soltou` dão a posição na tela; quem decide onde ela cai é a partida).

signal clicada(c: CartaVisual)
signal botao_direito(c: CartaVisual)
signal passou(c: CartaVisual, dentro: bool)
signal arrastando(c: CartaVisual, pos: Vector2)
signal soltou(c: CartaVisual, pos: Vector2)

const TAM := Vector2(240, 360)
const ART := Rect2(16, 20, 208, 150)
const COR_EDICAO := {"dourada": Color("#f0c64a"), "encantada": Color("#b07cf0"), "estelar": Color("#9fe8ff"),
	"amaldicoada": Color("#7a3c9f")}
const FUNDO := Color("#16121c")
const FUNDO_2 := Color("#221b29")
const OURO_CLARO := Color("#ecc76a")
const OURO := Color("#c49a45")
const OURO_ESCURO := Color("#7d5c26")
const PERGAMINHO := Color("#e3d3ad")
const PERGAMINHO_ESCURO := Color("#c4ad80")
const ARRASTE_MINIMO := 14.0

var id := ""
var carta: CartaMao
var preco := -1 ## >= 0: etiqueta de preço (Feira)
var selecionada := false:
	set(v):
		selecionada = v
		queue_redraw()
var apagada := false:
	set(v):
		apagada = v
		modulate = Color(0.5, 0.5, 0.56) if v else Color.WHITE
var virada := false: ## mostra o verso
	set(v):
		virada = v
		queue_redraw()
var arrastavel := true
var inclinacao := Vector2.ZERO ## -1..1: para que lado o mouse puxa a carta
var flutuar := true
var _t := 0.0
var _fase := 0.0
var _giro := 1.0 ## largura aparente ao virar (1 = de frente, 0 = de lado)
var _icone_feitico: Texture2D
var _apertou := false
var _arrastando := false
var _inicio := Vector2.ZERO
var _sobre := false

static var _icones := {}


func _init() -> void:
	custom_minimum_size = TAM
	size = TAM
	pivot_offset = TAM * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func icone(nome: String) -> Texture2D:
	if not _icones.has(nome):
		var caminho := "res://assets/ui/icones/%s.png" % nome
		_icones[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _icones[nome]


## As texturas são carregadas aqui, fora do _draw (carregada no meio do desenho, a textura ainda não está
## na placa de vídeo e sai branca).
func configurar(p_id: String, p_carta: CartaMao = null) -> CartaVisual:
	id = p_id
	carta = p_carta
	_icone_feitico = icone("f_" + id)
	for m in Cartas.marcas(id):
		if String(m).begins_with("i:"):
			icone(String(m).substr(2))
	for n in ["moeda", "brilho", "chama", "forca", "golpe"] + Cartas.EMBLEMA_TIPO:
		icone(n)
	_fase = float(hash(p_id) % 628) / 100.0
	queue_redraw()
	return self


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_sobre = true
		passou.emit(self, true))
	mouse_exited.connect(func() -> void:
		_sobre = false
		inclinacao = Vector2.ZERO
		passou.emit(self, false))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_apertou = true
				_arrastando = false
				_inicio = mb.global_position
			else:
				if _arrastando:
					soltou.emit(self, mb.global_position)
				elif _apertou:
					clicada.emit(self)
				_apertou = false
				_arrastando = false
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			botao_direito.emit(self)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _apertou and arrastavel:
			if not _arrastando and mm.global_position.distance_to(_inicio) > ARRASTE_MINIMO:
				_arrastando = true
			if _arrastando:
				arrastando.emit(self, mm.global_position)
		elif _sobre:
			var local := mm.position - TAM * 0.5
			inclinacao = Vector2(clampf(local.x / (TAM.x * 0.5), -1, 1), clampf(local.y / (TAM.y * 0.5), -1, 1))


func sendo_arrastada() -> bool:
	return _arrastando


## Vira a carta (verso <-> frente) em `dur` segundos: estreita até sumir de lado e volta do outro lado.
func virar(para_frente: bool, dur := 0.24) -> void:
	var t := create_tween()
	t.tween_property(self, "_giro", 0.0, dur * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: virada = not para_frente)
	t.tween_property(self, "_giro", 1.0, dur * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t.finished


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


# ======================================================================
# desenho
# ======================================================================

func _draw() -> void:
	# sombra no chão (não inclina junto)
	var sobe := sin(_t * 1.6 + _fase) * 3.0 if flutuar and not _arrastando else 0.0
	draw_rect(Rect2(10, 14 - sobe * 0.3, TAM.x - 4, TAM.y - 4), Color(0, 0, 0, 0.35))
	# inclinação para o lado do mouse, flutuação e o giro de virar
	var c := TAM * 0.5
	var tr := Transform2D(inclinacao.x * 0.05, Vector2(_giro * (1.0 - absf(inclinacao.y) * 0.02), 1.0),
		inclinacao.y * inclinacao.x * 0.04, Vector2.ZERO)
	tr.origin = c - tr.basis_xform(c) + Vector2(0, -sobe)
	draw_set_transform_matrix(tr)
	if virada or id == "":
		_verso()
	else:
		_frente()
	if selecionada:
		var a := 0.6 + 0.4 * sin(_t * 8.0)
		_moldura(Rect2(-8, -8, TAM.x + 16, TAM.y + 16), 4, Color(1.0, 0.84, 0.42, a))
		_moldura(Rect2(-12, -12, TAM.x + 24, TAM.y + 24), 2, Color(1.0, 0.84, 0.42, a * 0.4))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _moldura(r: Rect2, esp: float, cor: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, esp)), cor)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - esp), Vector2(r.size.x, esp)), cor)
	draw_rect(Rect2(r.position + Vector2(0, esp), Vector2(esp, r.size.y - esp * 2)), cor)
	draw_rect(Rect2(r.position + Vector2(r.size.x - esp, esp), Vector2(esp, r.size.y - esp * 2)), cor)


## A borda de ouro gasto: luz em cima e à esquerda, sombra embaixo e à direita, e marcas de uso em lugares
## fixos (cada carta igual à outra do mesmo tipo).
func _borda_de_ouro(cor_tipo: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, TAM), Color("#0c0a10"))
	draw_rect(Rect2(2, 2, 236, 356), OURO)
	draw_rect(Rect2(2, 2, 236, 2), OURO_CLARO)
	draw_rect(Rect2(2, 2, 2, 356), OURO_CLARO)
	draw_rect(Rect2(2, 356, 236, 2), OURO_ESCURO)
	draw_rect(Rect2(236, 2, 2, 356), OURO_ESCURO)
	for p: Vector2 in [Vector2(38, 2), Vector2(160, 356), Vector2(2, 120), Vector2(236, 250), Vector2(96, 356)]:
		draw_rect(Rect2(p, Vector2(6, 2) if p.y == 2 or p.y == 356 else Vector2(2, 6)), OURO_ESCURO)
	draw_rect(Rect2(6, 6, 228, 348), Color("#0c0a10"))
	draw_rect(Rect2(8, 8, 224, 344), FUNDO)
	_moldura(Rect2(10, 10, 220, 340), 2, cor_tipo.darkened(0.35))
	# cantoneiras
	for p: Vector2 in [Vector2(6, 6), Vector2(222, 6), Vector2(6, 342), Vector2(222, 342)]:
		draw_rect(Rect2(p, Vector2(12, 12)), OURO_ESCURO)
		draw_rect(Rect2(p + Vector2(2, 2), Vector2(8, 8)), OURO)
		draw_rect(Rect2(p + Vector2(4, 4), Vector2(4, 4)), OURO_CLARO)


func _frente() -> void:
	var d := Cartas.dados(id)
	var tipo: int = d["tipo"]
	var cor: Color = Cartas.COR_TIPO[tipo]
	var fn := Estilo.negrito()
	var f := Estilo.fonte()
	_borda_de_ouro(cor)
	# ilustração
	draw_rect(ART.grow(2), Color("#0a080d"))
	if tipo == Cartas.Tipo.FEITICO:
		_arte_feitico(cor)
	else:
		var tex := ArteCartas.textura(id)
		if tex:
			draw_texture_rect(tex, ART, false)
		else:
			draw_rect(ART, cor.darkened(0.7))
	# vinheta da ilustração
	for k in 3:
		var a := 0.22 - k * 0.07
		_moldura(ART.grow(-k * 2), 2, Color(0.02, 0.02, 0.05, a))
	var edicao := carta.edicao if carta else ""
	if edicao != "":
		var ce: Color = COR_EDICAO[edicao]
		_moldura(ART.grow(-2), 2, ce)
		for k in 7:
			var p := ART.position + Vector2(fmod(k * 67.0 + 13.0, ART.size.x - 8), fmod(k * 41.0 + 9.0, ART.size.y - 8))
			var b := 0.5 + 0.5 * sin(_t * 3.0 + k)
			draw_rect(Rect2(p, Vector2(4, 4)), Color(ce, b))
			draw_rect(Rect2(p + Vector2(-2, 2) * 0, Vector2(2, 2)), Color(1, 1, 1, b))
	# placa do nome (uma ou duas linhas)
	var nome: String = d["nome"]
	if carta and carta.melhorada:
		nome += " +"
	var largura := fn.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var duas := largura > 196.0
	var placa := Rect2(14, 176, 212, 50 if duas else 32)
	draw_rect(placa, Color("#0c0a10"))
	draw_rect(placa.grow(-2), OURO_ESCURO)
	draw_rect(placa.grow(-4), FUNDO_2)
	if duas:
		draw_multiline_string(fn, placa.position + Vector2(8, 22), nome, HORIZONTAL_ALIGNMENT_CENTER, placa.size.x - 16,
			20, 2, PERGAMINHO)
	else:
		draw_string(fn, placa.position + Vector2(0, 24), nome, HORIZONTAL_ALIGNMENT_CENTER, placa.size.x, 20, PERGAMINHO)
	# marcadores (o que a carta faz)
	var area := Rect2(18, placa.end.y + 6, 204, 344 - placa.end.y - 8)
	draw_rect(area, Color("#0c0a10"))
	draw_rect(area.grow(-2), PERGAMINHO)
	draw_rect(Rect2(area.position + Vector2(2, area.size.y - 6), Vector2(area.size.x - 4, 4)), PERGAMINHO_ESCURO)
	draw_rect(Rect2(area.position + Vector2(area.size.x - 6, 2), Vector2(4, area.size.y - 4)), PERGAMINHO_ESCURO)
	_desenhar_marcas(area.grow(-8), Cartas.marcas(id))
	# selos dos números nos cantos de baixo da ilustração
	var y_selo := ART.end.y - 4
	if tipo == Cartas.Tipo.COVIL:
		_selo(Vector2(20, y_selo), "forca", str(int(d["forca"])), Color("#6f6a78"), true)
		_selo(Vector2(220, y_selo), "golpe", str(int(d["golpes"])), Color("#8e2a24"), false)
	elif tipo == Cartas.Tipo.TERRENO or tipo == Cartas.Tipo.POVOADO:
		var b := Cartas.brilho(id)
		var fv := Cartas.fervor(id)
		var m := Cartas.mult(id)
		if carta and carta.melhorada:
			b = int(ceil(b * 1.5)) if b > 0 else b
			fv = fv * 1.5 if fv > 0 else fv
			m = 1.0 + (m - 1.0) * 1.5 if m > 1.0 else m
		if b != 0:
			_selo(Vector2(20, y_selo), "brilho", ("+" if b > 0 else "−") + str(absi(b)), Estilo.BRILHO, true)
		var tf := ""
		if m > 1.0:
			tf = "×" + Cartas.numero(m)
		elif fv != 0.0:
			tf = ("+" if fv > 0 else "−") + Cartas.numero(absf(fv))
		if tf != "":
			_selo(Vector2(220, y_selo), "chama", tf, Estilo.FERVOR, false)
	# medalhão do tipo e joia de raridade
	_medalhao(Vector2(120, 16), cor, Cartas.EMBLEMA_TIPO[tipo])
	var rar: int = d["rar"]
	var jc := Vector2(214, 26)
	var joia := PackedVector2Array([jc + Vector2(0, -8), jc + Vector2(8, 0), jc + Vector2(0, 8), jc + Vector2(-8, 0)])
	draw_colored_polygon(joia, Color("#0c0a10"))
	var joia_in := PackedVector2Array([jc + Vector2(0, -6), jc + Vector2(6, 0), jc + Vector2(0, 6), jc + Vector2(-6, 0)])
	draw_colored_polygon(joia_in, Cartas.COR_RARIDADE[rar])
	draw_rect(Rect2(jc + Vector2(-2, -4), Vector2(2, 2)), Color(1, 1, 1, 0.85))
	# preço (Feira)
	if preco >= 0:
		var r := Rect2(70, -50, 100, 44)
		draw_rect(r, Color("#0c0a10"))
		draw_rect(r.grow(-2), OURO)
		draw_rect(r.grow(-4), FUNDO_2)
		draw_texture_rect(icone("moeda"), Rect2(r.position + Vector2(8, 6), Vector2(32, 32)), false)
		draw_string(fn, Vector2(r.position.x + 46, r.position.y + 32), str(preco), HORIZONTAL_ALIGNMENT_LEFT, -1, 30,
			OURO_CLARO)
	if apagada:
		return
	if f == null:
		return


func _medalhao(c: Vector2, cor: Color, emblema: String) -> void:
	draw_circle(c, 22.0, Color("#0c0a10"))
	draw_circle(c, 20.0, OURO)
	draw_circle(c, 18.0, cor.darkened(0.25))
	draw_circle(c, 15.0, FUNDO_2)
	var tex := icone(emblema)
	if tex:
		draw_texture_rect(tex, Rect2(c - Vector2(16, 16), Vector2(32, 32)), false)


## Um selo de número: a moedinha com o ícone e o número grande ao lado (esquerda: cresce para a direita).
func _selo(canto: Vector2, nome_icone: String, texto: String, cor: Color, esquerda: bool) -> void:
	var fn := Estilo.negrito()
	var tw := fn.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var w := 44.0 + tw + 10.0
	var r := Rect2(canto.x if esquerda else canto.x - w, canto.y - 20, w, 40)
	draw_rect(r, Color("#0c0a10"))
	draw_rect(r.grow(-2), cor.darkened(0.45))
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 4)), cor.darkened(0.15))
	draw_circle(r.position + Vector2(22, 20), 16.0, Color("#0c0a10"))
	draw_circle(r.position + Vector2(22, 20), 14.0, cor)
	var tex := icone(nome_icone)
	if tex:
		draw_texture_rect(tex, Rect2(r.position + Vector2(6, 4), Vector2(32, 32)), false)
	var base := r.position + Vector2(42, 31)
	draw_string(fn, base + Vector2(2, 2), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#0c0a10"))
	draw_string(fn, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#fff6dc"))


## Os marcadores: ícones de 32 px e números em linhas centradas ("|" quebra; se não couber, quebra sozinho).
func _desenhar_marcas(area: Rect2, marcas: Array) -> void:
	if marcas.is_empty():
		return
	var tam_num := 30
	var linhas := _quebrar(marcas, area.size.x, tam_num)
	if linhas.size() * 40 > area.size.y:
		tam_num = 20
		linhas = _quebrar(marcas, area.size.x, tam_num)
	var alt_linha := 38.0
	var y := area.position.y + (area.size.y - linhas.size() * alt_linha) * 0.5
	for linha: Array in linhas:
		var w := _largura_linha(linha, tam_num)
		var x := area.position.x + (area.size.x - w) * 0.5
		for k in linha.size():
			var tok: String = linha[k]
			if tok.begins_with("i:"):
				var tex := icone(tok.substr(2))
				if tex:
					draw_texture_rect(tex, Rect2(Vector2(x, y + 3), Vector2(32, 32)), false)
				x += 32.0 + 4.0
			else:
				var palavra := not (tok.begins_with("+") or tok.begins_with("−") or tok.begins_with("×") or tok.is_valid_int())
				var fonte := Estilo.fonte() if palavra else Estilo.negrito()
				var tam := 20 if palavra else tam_num
				var cor := Estilo.TINTA_SUAVE if palavra else _cor_numero(linha, k)
				var base_y := y + (27.0 if tam == 20 else 31.0)
				draw_string(fonte, Vector2(x, base_y), tok, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
				x += fonte.get_string_size(tok, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 4.0
		y += alt_linha


func _cor_numero(linha: Array, k: int) -> Color:
	var prox := String(linha[k + 1]) if k + 1 < linha.size() else ""
	match prox:
		"i:brilho":
			return Color("#a45d12")
		"i:chama":
			return Color("#a8301f")
		"i:moeda":
			return Color("#8a6410")
		"i:escudo":
			return Color("#3c4e74")
		"i:forca", "i:golpe":
			return Color("#7a2a22")
	return Estilo.TINTA


func _largura_tok(tok: String, tam_num: int) -> float:
	if tok.begins_with("i:"):
		return 36.0
	var palavra := not (tok.begins_with("+") or tok.begins_with("−") or tok.begins_with("×") or tok.is_valid_int())
	var fonte := Estilo.fonte() if palavra else Estilo.negrito()
	return fonte.get_string_size(tok, HORIZONTAL_ALIGNMENT_LEFT, -1, 20 if palavra else tam_num).x + 4.0


func _largura_linha(linha: Array, tam_num: int) -> float:
	var w := 0.0
	for tok in linha:
		w += _largura_tok(tok, tam_num)
	return maxf(0.0, w - 4.0)


func _quebrar(marcas: Array, largura: float, tam_num: int) -> Array:
	var linhas: Array = [[]]
	for tok in marcas:
		if tok == "|":
			linhas.append([])
			continue
		var atual: Array = linhas[-1]
		if not atual.is_empty() and _largura_linha(atual + [tok], tam_num) > largura:
			linhas.append([tok])
		else:
			atual.append(tok)
	return linhas


func _arte_feitico(cor: Color) -> void:
	var fundo := cor.darkened(0.6).lerp(Color("#0d1018"), 0.5)
	draw_rect(ART, fundo)
	for k in 4:
		draw_rect(Rect2(ART.position.x, ART.position.y + ART.size.y * (0.55 + k * 0.11), ART.size.x, ART.size.y * 0.11),
			fundo.lightened(0.04 + 0.04 * k))
	for k in 11:
		var p := ART.position + Vector2(fmod(k * 53.0 + 11.0, ART.size.x - 4), fmod(k * 29.0 + 7.0, ART.size.y * 0.5))
		var b := 0.4 + 0.6 * absf(sin(_t * 1.3 + k * 1.7))
		draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 1, 1, b))
	# círculo mágico girando atrás do ícone
	var c := ART.get_center()
	for k in 12:
		var a := _t * 0.6 + k * TAU / 12.0
		draw_rect(Rect2(c + Vector2(cos(a), sin(a)) * 58.0 - Vector2(2, 2), Vector2(4, 4)), Color(cor.lightened(0.4), 0.7))
	if _icone_feitico:
		var s := 96.0 + sin(_t * 2.0) * 0.0
		draw_texture_rect(_icone_feitico, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)


## O verso: azul-noite com a borda de ouro e o símbolo do jogo (a estrada que some na direção da lanterna).
func _verso() -> void:
	_borda_de_ouro(Color("#3a4a6a"))
	var r := Rect2(16, 16, 208, 328)
	draw_rect(r, Color("#101826"))
	for k in 6:
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y - (k + 1) * 30, r.size.x, 30),
			Color("#101826").lightened(0.02 * k))
	# estrelas fixas
	for k in 14:
		var p := r.position + Vector2(fmod(k * 71.0 + 17.0, r.size.x - 6), fmod(k * 37.0 + 11.0, r.size.y * 0.45))
		draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 0.95, 0.8, 0.5 + 0.5 * absf(sin(_t + k))))
	# a estrada em perspectiva, sumindo no horizonte
	var c := Vector2(120, 196)
	var estrada := PackedVector2Array([Vector2(52, 344), Vector2(188, 344), Vector2(128, c.y), Vector2(112, c.y)])
	draw_colored_polygon(estrada, Color("#5b4632"))
	for k in 5:
		var t0 := float(k) / 5.0
		var y0 := lerpf(340.0, c.y + 6, t0)
		var h := lerpf(16.0, 3.0, t0)
		draw_rect(Rect2(118 + (1.0 - t0) * 0.0, y0 - h, 4, h * 0.6), Color("#e0c88a"))
	# a lanterna no fim da estrada
	draw_circle(c + Vector2(0, -20), 30.0, Color(1.0, 0.75, 0.35, 0.12))
	draw_circle(c + Vector2(0, -20), 18.0, Color(1.0, 0.8, 0.4, 0.2))
	draw_rect(Rect2(c + Vector2(-8, -34), Vector2(16, 22)), Color("#0c0a10"))
	draw_rect(Rect2(c + Vector2(-6, -32), Vector2(12, 18)), Color("#ffcf6a"))
	draw_rect(Rect2(c + Vector2(-2, -28), Vector2(4, 10)), Color("#fff6d8"))
	draw_rect(Rect2(c + Vector2(-10, -36), Vector2(20, 4)), OURO)
	draw_rect(Rect2(c + Vector2(-10, -12), Vector2(20, 4)), OURO)
	# moldura interna e losango no alto
	_moldura(r, 2, OURO_ESCURO)
	var jc := Vector2(120, 60)
	for k in 3:
		var s := 26.0 - k * 8.0
		var losango := PackedVector2Array([jc + Vector2(0, -s), jc + Vector2(s, 0), jc + Vector2(0, s), jc + Vector2(-s, 0)])
		draw_colored_polygon(losango, [OURO_ESCURO, OURO, OURO_CLARO][k])
