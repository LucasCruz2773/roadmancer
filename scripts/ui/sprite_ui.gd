class_name SpriteUI
extends TextureRect
## Um sprite de pixel art (a mesma folha dos personagens do mundo 3D, tools/pixel/*.lua) tocando uma
## animação na interface: no diário do menu, na escolha do guia, na tela de carregamento.

var anims := {}
var anim := ""
var _w := 48
var _h := 48
var _atlas: AtlasTexture
var _q := 0
var _t := 0.0
var _laco := true


static func criar(nome: String, anim_inicial := "parado", escala := 3) -> SpriteUI:
	var s := SpriteUI.new()
	var folha: Texture2D = load("res://assets/sprites/%s_sheet.png" % nome)
	var f := FileAccess.open("res://assets/sprites/%s.json" % nome, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text()) if f else {}
	s._w = int(d.get("w", 48))
	s._h = int(d.get("h", 48))
	s.anims = d.get("anims", {})
	s._atlas = AtlasTexture.new()
	s._atlas.atlas = folha
	s.texture = s._atlas
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_SCALE
	s.custom_minimum_size = Vector2(s._w, s._h) * escala
	s.size = s.custom_minimum_size
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.tocar(anim_inicial)
	return s


func tocar(a: String, laco := true) -> void:
	if not anims.has(a):
		return
	anim = a
	_laco = laco
	_q = 0
	_t = 0.0
	_mostrar()


func _ms() -> float:
	var info: Array = anims[anim]
	var ms: Variant = info[2]
	if ms is Array:
		return float((ms as Array)[mini(_q, (ms as Array).size() - 1)])
	return float(ms)


func _mostrar() -> void:
	var info: Array = anims[anim]
	_atlas.region = Rect2((int(info[0]) + _q) * _w, 0, _w, _h)


func _process(delta: float) -> void:
	if anim == "":
		return
	_t += delta * 1000.0
	var info: Array = anims[anim]
	while _t >= _ms():
		_t -= _ms()
		_q += 1
		if _q >= int(info[1]):
			_q = 0 if _laco else int(info[1]) - 1
		_mostrar()
