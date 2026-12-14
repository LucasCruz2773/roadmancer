class_name CartaVisual
extends Control
## Uma carta na tela (mão, Feira, baralho). GDD, "Anatomia da carta": moldura vertical de tarô, borda na cor
## do tipo, ilustração em pixel art (o diorama da carta, ArteCartas), nome e joia de raridade em cima, efeito
## no meio (em até quatro linhas, sem tooltip) e os números nos cantos de baixo: Brilho sempre à esquerda
## (âmbar), Fervor sempre à direita (vermelho). Nos Covis, os cantos mostram a Força e os Golpes.
## Desenhada em pixels de 2 px: 120x180 pixels de carta, 240x360 na tela.

signal clicada(c: CartaVisual)
signal botao_direito(c: CartaVisual)
signal passou(c: CartaVisual, dentro: bool)

const TAM := Vector2(240, 360)
const ART := Rect2(20, 76, 200, 120)
const COR_EDICAO := {"dourada": Color("#f0c64a"), "encantada": Color("#b07cf0"), "estelar": Color("#9fe8ff"),
	"amaldicoada": Color("#7a3c9f")}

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
		modulate = Color(0.55, 0.55, 0.6) if v else Color.WHITE
var _t := 0.0
var _icone: Texture2D

static var _moeda: Texture2D


func _init() -> void:
	custom_minimum_size = TAM
	size = TAM
	pivot_offset = TAM * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## As texturas são carregadas aqui, fora do _draw (carregada no meio do desenho, a textura ainda não está
## na placa de vídeo e sai branca).
func configurar(p_id: String, p_carta: CartaMao = null) -> CartaVisual:
	id = p_id
	carta = p_carta
	var caminho := "res://assets/ui/icones/f_%s.png" % id
	_icone = load(caminho) if ResourceLoader.exists(caminho) else null
	if _moeda == null:
		_moeda = load("res://assets/ui/icones/moeda.png")
	queue_redraw()
	return self


func _ready() -> void:
	mouse_entered.connect(func() -> void: passou.emit(self, true))
	mouse_exited.connect(func() -> void: passou.emit(self, false))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			clicada.emit(self)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			botao_direito.emit(self)
			accept_event()


func _process(delta: float) -> void:
	if selecionada:
		_t += delta
		queue_redraw()
	if id != "" and Cartas.ocupa_casa(id) and not ArteCartas.pronta(id) and Engine.get_process_frames() % 10 == 0:
		queue_redraw()


func _draw() -> void:
	if id == "":
		return
	var d := Cartas.dados(id)
	var tipo: int = d["tipo"]
	var cor: Color = Cartas.COR_TIPO[tipo]
	var f := Estilo.fonte()
	var fn := Estilo.negrito()
	# sombra, contorno, borda na cor do tipo (com luz em cima à esquerda), papel
	draw_rect(Rect2(8, 8, TAM.x, TAM.y), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(Vector2.ZERO, TAM), Estilo.TINTA)
	draw_rect(Rect2(4, 4, 232, 352), cor)
	draw_rect(Rect2(4, 4, 232, 4), cor.lightened(0.35))
	draw_rect(Rect2(4, 4, 4, 352), cor.lightened(0.25))
	draw_rect(Rect2(4, 352, 232, 4), cor.darkened(0.3))
	draw_rect(Rect2(232, 4, 4, 352), cor.darkened(0.3))
	var edicao := carta.edicao if carta else ""
	if edicao != "":
		var ce: Color = COR_EDICAO[edicao]
		draw_rect(Rect2(8, 8, 224, 344), ce, false, 4.0)
	draw_rect(Rect2(14, 14, 212, 332), Estilo.TINTA)
	draw_rect(Rect2(16, 16, 208, 328), Estilo.PAPEL)
	draw_rect(Rect2(16, 300, 208, 44), Estilo.PAPEL.darkened(0.06))
	# nome e joia de raridade
	var nome: String = d["nome"]
	if carta and carta.melhorada:
		nome += " +"
	draw_multiline_string(fn, Vector2(24, 42), nome, HORIZONTAL_ALIGNMENT_LEFT, 168, 20, 2, Estilo.TINTA)
	var rar: int = d["rar"]
	var jc := Vector2(208, 34)
	var joia := PackedVector2Array([jc + Vector2(0, -10), jc + Vector2(10, 0), jc + Vector2(0, 10), jc + Vector2(-10, 0)])
	draw_colored_polygon(joia, Estilo.TINTA)
	var joia_in := PackedVector2Array([jc + Vector2(0, -6), jc + Vector2(6, 0), jc + Vector2(0, 6), jc + Vector2(-6, 0)])
	draw_colored_polygon(joia_in, Cartas.COR_RARIDADE[rar])
	draw_rect(Rect2(jc + Vector2(-2, -4), Vector2(2, 2)), Color(1, 1, 1, 0.8))
	# ilustração
	draw_rect(Rect2(ART.position - Vector2(2, 2), ART.size + Vector2(4, 4)), Estilo.TINTA)
	if tipo == Cartas.Tipo.FEITICO:
		_arte_feitico(cor)
	else:
		var tex := ArteCartas.textura(id)
		if tex:
			draw_texture_rect(tex, ART, false)
		else:
			draw_rect(ART, cor.darkened(0.6))
	if edicao != "":
		var ce2: Color = COR_EDICAO[edicao]
		for k in 6:
			var p := ART.position + Vector2(fmod(k * 67.0 + 13.0, ART.size.x), fmod(k * 41.0 + 9.0, ART.size.y))
			draw_rect(Rect2(p, Vector2(4, 4)), ce2)
	# tipo (e a edição)
	var linha_tipo: String = Cartas.NOME_TIPO[tipo].to_upper()
	if tipo == Cartas.Tipo.COVIL:
		linha_tipo += " · %d GOLPES" % int(d["golpes"])
	draw_string(f, Vector2(22, 222), linha_tipo, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, cor.darkened(0.3))
	if edicao != "":
		draw_string(fn, Vector2(22, 222), Cartas.EDICOES[edicao]["nome"].to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, 196, 20,
			COR_EDICAO[edicao].darkened(0.35))
	# efeito
	var tem_numeros := tipo == Cartas.Tipo.TERRENO or tipo == Cartas.Tipo.POVOADO or tipo == Cartas.Tipo.COVIL
	draw_multiline_string(f, Vector2(22, 248), String(d["texto"]), HORIZONTAL_ALIGNMENT_LEFT, 196, 20,
		3 if tem_numeros else 4, Estilo.TINTA)
	# números nos cantos de baixo
	if tipo == Cartas.Tipo.COVIL:
		_canto(Vector2(42, 322), "F%d" % int(d["forca"]), Color("#8a8a9a"))
		_canto(Vector2(198, 322), str(int(d["golpes"])), Color("#922c22"))
	elif tem_numeros:
		var b := Cartas.brilho(id)
		var fv := Cartas.fervor(id)
		var m := Cartas.mult(id)
		if carta and carta.melhorada:
			b = int(ceil(b * 1.5)) if b > 0 else b
			fv = fv * 1.5 if fv > 0 else fv
			m = 1.0 + (m - 1.0) * 1.5 if m > 1.0 else m
		if b != 0:
			_canto(Vector2(42, 322), ("+" if b > 0 else "−") + str(absi(b)), Estilo.BRILHO)
		var tf := ""
		if m > 1.0:
			tf = "×" + Cartas.numero(m)
		elif fv != 0.0:
			tf = ("+" if fv > 0 else "−") + Cartas.numero(absf(fv))
		if tf != "":
			_canto(Vector2(198, 322), tf, Estilo.FERVOR)
	# preço (Feira)
	if preco >= 0:
		var r := Rect2(70, -46, 100, 42)
		draw_rect(r, Estilo.TINTA)
		draw_rect(r.grow(-4), Estilo.PAPEL)
		draw_texture_rect(_moeda, Rect2(r.position + Vector2(8, 5), Vector2(32, 32)), false)
		draw_string(fn, Vector2(r.position.x + 46, r.position.y + 32), str(preco), HORIZONTAL_ALIGNMENT_LEFT, -1, 30,
			Estilo.TINTA)
	if selecionada:
		var a := 0.65 + 0.35 * sin(_t * 8.0)
		draw_rect(Rect2(-8, -8, TAM.x + 16, TAM.y + 16), Color(1.0, 0.86, 0.45, a), false, 6.0)


func _canto(c: Vector2, texto: String, cor: Color) -> void:
	draw_circle(c, 24.0, Estilo.TINTA)
	draw_circle(c, 20.0, cor)
	draw_circle(c + Vector2(-6, -6), 6.0, cor.lightened(0.3))
	var fn := Estilo.negrito()
	var tam := 20 if texto.length() <= 3 else 10
	var largura := fn.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := c + Vector2(-largura * 0.5, 9 if tam == 20 else 5)
	draw_string(fn, base + Vector2(2, 2), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Estilo.TINTA)
	draw_string(fn, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("#fff8e6"))


func _arte_feitico(cor: Color) -> void:
	var fundo := cor.darkened(0.55).lerp(Color("#1a1430"), 0.4)
	draw_rect(ART, fundo)
	for k in 4:
		draw_rect(Rect2(ART.position.x, ART.position.y + ART.size.y * (0.55 + k * 0.11), ART.size.x, ART.size.y * 0.11),
			fundo.lightened(0.05 + 0.05 * k))
	for k in 9:
		var p := ART.position + Vector2(fmod(k * 53.0 + 11.0, ART.size.x - 4), fmod(k * 29.0 + 7.0, ART.size.y * 0.5))
		draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 1, 1, 0.7))
	if _icone:
		draw_texture_rect(_icone, Rect2(ART.position + ART.size * 0.5 - Vector2(48, 48), Vector2(96, 96)), false)
