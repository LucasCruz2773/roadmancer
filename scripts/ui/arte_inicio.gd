class_name ArteInicio
extends Control
## A arte da tela de início (não é um print do jogo: lembra o jogo). Pintada em pixel de 3 px num quadro
## de 640x360, emoldurando o logo e o menu do meio: a noite com estrelas; à direita, a lua atrás da torre em
## ruína no penhasco, com a árvore seca e os corvos; à esquerda, a caravana (a Escolta, a carroça acesa e o
## cavalo preto) parada no alto do morro, olhando para Lume, a luz no horizonte embaixo do logo; e a estrada
## feita de cartas (o verso com o selo da lanterna) que serpenteia do pé da tela até Lume. A Bruma corre em
## faixas. Tudo em lugares marcados (nada de sorteio).

const PX := 3.0
const HORIZONTE := 104 ## linha do horizonte, em pixels do quadro (640x360)
const LUME := Vector2(320, 96) ## onde a estrada some
const CARTAS := 15
const MENU := Vector2(122, 258) ## a faixa do menu (de cima, de baixo), em pixels do quadro

var _t := 0.0
var _sprites := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for n in ["escolta", "cavalo", "carroca2d", "corvo"]:
		var f := FileAccess.open("res://assets/sprites/%s.json" % n, FileAccess.READ)
		var d: Dictionary = JSON.parse_string(f.get_as_text()) if f else {}
		_sprites[n] = {"folha": load("res://assets/sprites/%s_sheet.png" % n), "w": int(d.get("w", 48)),
			"h": int(d.get("h", 48)), "pes": int(d.get("pes", 48)), "anims": d.get("anims", {})}


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Um retângulo em pixels do quadro (3 px na tela).
func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(floorf(x) * PX, floorf(y) * PX, maxf(1.0, floorf(w)) * PX, maxf(1.0, floorf(h)) * PX), c)


## Um sprite do jogo (a mesma folha do mundo 3D), com os pés em `pes` (pixels do quadro), 1 pixel do sprite
## = 1 pixel do quadro; `quadro` fixo ou a animação tocando.
func _sprite(nome: String, anim: String, pes: Vector2, espelhar := false, quadro := -1) -> void:
	var sp: Dictionary = _sprites[nome]
	var anims: Dictionary = sp["anims"]
	if not anims.has(anim):
		return
	var info: Array = anims[anim]
	var ms: Variant = info[2]
	var passo := float(ms) if not ms is Array else float((ms as Array)[0])
	var q := int(info[0]) + (quadro if quadro >= 0 else int(_t * 1000.0 / passo) % int(info[1]))
	var w := float(sp["w"])
	var h := float(sp["h"])
	var pos := Vector2(pes.x - w * 0.5, pes.y - float(sp["pes"])).floor() * PX
	var tam := Vector2(w, h) * PX
	if espelhar:
		draw_set_transform(Vector2(pos.x + tam.x, pos.y), 0.0, Vector2(-1, 1))
		draw_texture_rect_region(sp["folha"], Rect2(Vector2.ZERO, tam), Rect2(q * w, 0, w, h))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(sp["folha"], Rect2(pos, tam), Rect2(q * w, 0, w, h))


func _draw() -> void:
	_ceu()
	_lua()
	_montanhas()
	_lume()
	_chao()
	_bruma_longe()
	_estrada()
	_penhasco_da_torre()
	_morro_da_caravana()
	_bruma_perto()
	_vagalumes()
	_vinheta()


func _ceu() -> void:
	var cima := Color("#04050a")
	var baixo := Color("#1a2533")
	for y in range(0, HORIZONTE, 4):
		_px(0, y, 640, 4, cima.lerp(baixo, float(y) / HORIZONTE))
	for k in 70:
		var x := float((k * 211 + 37) % 640)
		var y := float((k * 97 + 13) % 96)
		var brilho := 0.25 + 0.6 * absf(sin(_t * (0.6 + 0.07 * (k % 5)) + k))
		_px(x, y, 1, 1, Color(0.85, 0.88, 0.96, brilho))


func _lua() -> void:
	var c := Vector2(488, 44)
	for r in [40.0, 32.0, 26.0]:
		draw_circle(c * PX, r * PX, Color(0.75, 0.82, 0.95, 0.035))
	for y in range(-19, 20):
		var meia := floorf(sqrt(maxf(0.0, 19.5 * 19.5 - y * y)))
		_px(c.x - meia, c.y + y, meia * 2.0, 1, Color("#dfe4ee") if y < 7 else Color("#c2c9d6"))
	for cr in [[Vector2(-6, -5), 3], [Vector2(6, 3), 2], [Vector2(-2, 9), 2], [Vector2(8, -9), 1]]:
		var p: Vector2 = c + cr[0]
		_px(p.x - cr[1], p.y - cr[1] * 0.6, cr[1] * 2, cr[1] * 1.2, Color("#a9b1c0"))
	var faixa := 36.0 + sin(_t * 0.15) * 8.0
	_px(c.x - 46, faixa, 92, 4, Color(0.3, 0.36, 0.44, 0.4))
	_px(c.x - 34, faixa + 6, 68, 3, Color(0.3, 0.36, 0.44, 0.28))


func _onda(x: float, camada: int) -> float:
	var h := 0.0
	var periodos := [[2.0, 1.0], [5.0, 0.45], [11.0, 0.2]] if camada == 0 else [[3.0, 1.0], [7.0, 0.4], [13.0, 0.25]]
	for k in periodos.size():
		h += sin(TAU * x * float(periodos[k][0]) / 640.0 + k * 1.9 + camada * 2.3) * float(periodos[k][1])
	return h


func _montanhas() -> void:
	for x in 640:
		var topo := HORIZONTE - 20 - _onda(x, 0) * 11.0
		_px(x, topo, 1, HORIZONTE - topo, Color("#18222f"))
		# a borda de cima pega a luz da lua
		_px(x, topo, 1, 1, Color("#263345"))
	for x in 640:
		var topo := HORIZONTE - 8 - _onda(x, 1) * 5.0
		_px(x, topo, 1, HORIZONTE - topo, Color("#101722"))


func _lume() -> void:
	var c := LUME * PX
	var pulso := 0.85 + 0.15 * sin(_t * 1.6)
	for k in 7:
		draw_circle(c, (110.0 - k * 14.0) * PX * 0.5 * pulso, Color(1.0, 0.72, 0.36, 0.03 + k * 0.012))
	for k in 10:
		var a := _t * 0.07 + k * TAU / 10.0
		var d := Vector2(cos(a), sin(a) * 0.4)
		for s in range(6, 48, 3):
			var p := LUME + d * s
			_px(p.x, p.y, 1, 1, Color(1.0, 0.8, 0.45, 0.3 * (1.0 - s / 48.0)))
	_px(LUME.x - 2, LUME.y - 2, 4, 4, Color("#fff3c8"))
	_px(LUME.x - 1, LUME.y - 4, 2, 8, Color("#ffcf73"))


func _chao() -> void:
	for y in range(HORIZONTE, 360, 3):
		var t := float(y - HORIZONTE) / float(360 - HORIZONTE)
		_px(0, y, 640, 3, Color("#121a24").lerp(Color("#07090d"), t))


## A estrada de cartas, da mais longe para a mais perto: cada carta desenhada linha a linha em perspectiva,
## com o filete de ouro e o selo da lanterna aceso no meio.
func _estrada() -> void:
	for k in range(CARTAS - 1, -1, -1):
		var t := float(k) / float(CARTAS - 1) ## 0 perto, 1 longe
		var y_meio := lerpf(344.0, LUME.y + 6.0, pow(t, 0.6))
		var esc := lerpf(1.0, 0.05, pow(t, 0.5))
		var x_meio := LUME.x + 46.0 * sin(t * 5.2) * (1.0 - t)
		var meia_w := 36.0 * esc
		var alto := maxf(1.0, 22.0 * esc)
		# atrás da faixa do menu a estrada não aparece (as cartas ficariam piscando atrás das letras)
		if y_meio > MENU.x and y_meio < MENU.y:
			continue
		var nevoa := clampf(t * 1.1, 0.0, 0.8)
		var ouro := Color("#d4a64c").lerp(Color("#1a2533"), nevoa)
		var fundo := Color("#1c1828").lerp(Color("#131b26"), nevoa)
		var y0 := y_meio - alto * 0.5
		for r in int(alto):
			var f := float(r) / maxf(1.0, alto - 1.0)
			var w := meia_w * lerpf(0.84, 1.0, f)
			var borda := r == 0 or r == int(alto) - 1
			_px(x_meio - w, y0 + r, w * 2.0, 1, ouro if borda else fundo)
			if not borda:
				_px(x_meio - w, y0 + r, 1, 1, ouro)
				_px(x_meio + w - 1, y0 + r, 1, 1, ouro)
		var s := maxf(1.0, 5.0 * esc)
		_px(x_meio - s * 0.5, y_meio - s * 0.5, s, s, Color("#ffcf73").lerp(Color("#3a3328"), nevoa * 0.7))
		if esc > 0.35:
			draw_circle(Vector2(x_meio, y_meio) * PX, 16.0 * esc * PX, Color(1.0, 0.75, 0.38, 0.07 + 0.04 * sin(_t * 2.0 + k)))


func _arvore(x: float, base: float, alto: float, lado: float, cor: Color) -> void:
	var w := maxf(1.0, alto * 0.07)
	_px(x - w * 0.5, base - alto, w, alto, cor)
	var galhos := 4 if alto > 30 else 2
	for g in galhos:
		var gy := base - alto + alto * (0.12 + 0.2 * g)
		var dir := lado if g % 2 == 0 else -lado
		var comp := alto * (0.38 - 0.06 * g)
		for s in int(comp):
			_px(x + dir * (s + w * 0.5), gy - s * 0.6, 1, 1, cor)


## À direita: o penhasco com a torre em ruína (a lua atrás) e a árvore seca com os corvos.
func _penhasco_da_torre() -> void:
	var rocha := Color("#0d121a")
	var luz := Color("#243042")
	# o penhasco
	for x in range(470, 640):
		var topo := 150.0 + absf(x - 560.0) * 0.55 + sin(x * 0.21) * 3.0
		_px(x, topo, 1, 360 - topo, rocha)
		_px(x, topo, 1, 1, luz)
	# a torre
	var tx := 548.0
	_px(tx - 12, 58, 24, 96, rocha)
	for k in 4:
		_px(tx - 12 + k * 7, 52, 4, 6, rocha)
	_px(tx + 8, 70, 6, 3, rocha)
	_px(tx - 12, 58, 1, 96, luz)
	_px(tx - 4, 80, 3, 5, Color(1.0, 0.72, 0.36, 0.5 + 0.3 * sin(_t * 1.7)))
	_px(tx + 3, 104, 3, 5, Color(1.0, 0.72, 0.36, 0.35 + 0.2 * sin(_t * 1.3 + 1.0)))
	# a árvore seca e os corvos
	_arvore(492.0, 172.0, 70.0, 1.0, rocha)
	_sprite("corvo", "parado", Vector2(486, 124), true)
	_sprite("corvo", "parado", Vector2(512, 140), true, 2)


## À esquerda: o morro com a caravana parada no alto, virada para Lume.
func _morro_da_caravana() -> void:
	var terra := Color("#0b1017")
	var luz := Color("#1f2a38")
	for x in range(0, 236):
		var topo := 226.0 - 30.0 * sin(clampf(x / 236.0, 0.0, 1.0) * PI * 0.9) + absf(sin(x * 0.17)) * 2.0
		_px(x, topo, 1, 360 - topo, terra)
		_px(x, topo, 1, 1, luz)
	# a luz quente da carroça no chão do morro
	draw_circle(Vector2(96, 192) * PX, 30.0 * PX, Color(1.0, 0.72, 0.36, 0.03 + 0.01 * sin(_t * 3.0)))
	_sprite("escolta", "parado", Vector2(40, 203))
	_sprite("carroca2d", "anda", Vector2(104, 199), false, 0)
	_sprite("cavalo", "parado", Vector2(172, 202))
	_arvore(222.0, 214.0, 54.0, -1.0, terra)


func _bruma_longe() -> void:
	for k in 4:
		var y := HORIZONTE - 4 + k * 9
		var x := fmod(_t * (6.0 + k * 3.0) + k * 160.0, 640.0)
		for rep in 2:
			_px(x - 640.0 * rep, y, 380, 5, Color(0.42, 0.5, 0.58, 0.08))
			_px(x - 640.0 * rep + 420, y + 3, 200, 4, Color(0.42, 0.5, 0.58, 0.06))


func _bruma_perto() -> void:
	for k in 4:
		var y := 300 + k * 15
		var x := fmod(-_t * (10.0 + k * 5.0) + k * 210.0, 640.0)
		for rep in 3:
			_px(x + 640.0 * (rep - 1), y, 420, 10, Color(0.38, 0.45, 0.52, 0.07))


func _vagalumes() -> void:
	for k in 26:
		var x := fmod(k * 131.0 + _t * (4.0 + k % 4), 640.0)
		var y := 120.0 + fmod(k * 53.0, 220.0) + sin(_t * 1.2 + k) * 6.0
		var a := 0.3 + 0.6 * absf(sin(_t * 1.8 + k * 1.3))
		_px(x, y, 1, 1, Color(1.0, 0.84, 0.5, a))


func _vinheta() -> void:
	for k in 8:
		_px(0, 0, 8 + k * 7, 360, Color(0, 0, 0, 0.05))
		_px(632 - k * 7, 0, 8 + k * 7, 360, Color(0, 0, 0, 0.05))
		_px(0, 352 - k * 4, 640, 8 + k * 4, Color(0, 0, 0, 0.04))
