class_name CeuInicio
extends Control
## O céu da tela de início, por cima da ilha ao longe (FundoDiorama): o alto da noite mais escuro (o logo
## aparece melhor), as estrelas em lugares marcados, a lua com o halo e um fiapo de névoa passando, e a
## vinheta. Pintado em pixel de 3 px num quadro de 640x360. `luz` (0 a 1) vem do ciclo da ilha: no escuro a
## lua some atrás da névoa e as estrelas ficam mais fortes.

const PX := 3.0
const LUA := Vector2(488, 46)

var luz := 0.0
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(floorf(x) * PX, floorf(y) * PX, maxf(1.0, floorf(w)) * PX, maxf(1.0, floorf(h)) * PX), c)


func _draw() -> void:
	# o alto da noite, mais escuro
	for y in range(0, 150, 3):
		var a := 0.62 * (1.0 - float(y) / 150.0)
		_px(0, y, 640, 3, Color(0.012, 0.016, 0.03, a))
	_estrelas()
	_lua()
	_vinheta()


func _estrelas() -> void:
	var forca := lerpf(1.0, 0.7, luz)
	for k in 64:
		var x := float((k * 211 + 37) % 640)
		var y := float((k * 97 + 13) % 130)
		# perto da lua e embaixo do logo, menos estrelas
		if x > LUA.x - 40 and x < LUA.x + 40 and y < LUA.y + 40:
			continue
		var brilho := (0.22 + 0.55 * absf(sin(_t * (0.6 + 0.07 * (k % 5)) + k))) * forca * (1.0 - y / 170.0)
		_px(x, y, 1, 1, Color(0.85, 0.88, 0.96, brilho))


func _lua() -> void:
	var a := lerpf(0.28, 1.0, luz)
	for r in [40.0, 32.0, 26.0]:
		draw_circle(LUA * PX, r * PX, Color(0.75, 0.82, 0.95, 0.035 * a))
	for y in range(-19, 20):
		var meia := floorf(sqrt(maxf(0.0, 19.5 * 19.5 - y * y)))
		_px(LUA.x - meia, LUA.y + y, meia * 2.0, 1, Color(Color("#dfe4ee") if y < 7 else Color("#c2c9d6"), a))
	for cr in [[Vector2(-6, -5), 3], [Vector2(6, 3), 2], [Vector2(-2, 9), 2], [Vector2(8, -9), 1]]:
		var p: Vector2 = LUA + cr[0]
		_px(p.x - cr[1], p.y - cr[1] * 0.6, cr[1] * 2, cr[1] * 1.2, Color(Color("#a9b1c0"), a))
	# a névoa passa na frente da lua (no escuro, ela cobre)
	var faixa := LUA.y - 8.0 + sin(_t * 0.15) * 8.0
	var nevoa := lerpf(0.75, 0.38, luz)
	_px(LUA.x - 46, faixa, 92, 4, Color(0.2, 0.25, 0.31, nevoa))
	_px(LUA.x - 34, faixa + 6, 68, 3, Color(0.2, 0.25, 0.31, nevoa * 0.7))
	_px(LUA.x - 52, faixa + 12, 70, 3, Color(0.2, 0.25, 0.31, nevoa * 0.5))


func _vinheta() -> void:
	for k in 8:
		_px(0, 0, 8 + k * 7, 360, Color(0, 0, 0, 0.05))
		_px(632 - k * 7, 0, 8 + k * 7, 360, Color(0, 0, 0, 0.05))
		_px(0, 352 - k * 4, 640, 8 + k * 4, Color(0, 0, 0, 0.04))
