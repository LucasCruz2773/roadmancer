class_name SpriteMundo
extends MeshInstance3D
## Figura 2D em pixel art no diorama (escolta, boi, monstros): um quadro da sprite sheet, sempre de frente
## para a câmera, iluminado pela cena (shaders/sprite_mundo.gdshader). 1 pixel = 1/24 m, a escala da câmera.
##
## `animacoes`: nome -> [linha, quadros, ms] (ms: um número para todos os quadros ou uma lista).
## A origem do nó fica nos pés (`pes_px` = a linha do quadro onde o pé encosta no chão).

signal animacao_terminou(nome: String)

const SHADER := preload("res://shaders/sprite_mundo.gdshader")
const PIXEL := 1.0 / 24.0

var animacoes := {}
var anim := ""
var espelhar := false:
	set(v):
		espelhar = v
		if _mat:
			_mat.set_shader_parameter("espelhar", v)
var _mat: ShaderMaterial
var _quadro := 0
var _t := 0.0
var _laco := true
var _depois := ""
var _sombra: MeshInstance3D


func configurar(folha: Texture2D, quadro_px: Vector2i, pes_px: int, p_animacoes: Dictionary,
		sombra := 0.5) -> void:
	animacoes = p_animacoes
	var q := QuadMesh.new()
	q.size = Vector2(quadro_px) * PIXEL
	q.center_offset = Vector3(0.0, quadro_px.y * PIXEL * 0.5 - (quadro_px.y - pes_px) * PIXEL, 0.0)
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("folha", folha)
	_mat.set_shader_parameter("tamanho_quadro", Vector2(quadro_px))
	_mat.set_shader_parameter("tamanho_folha", Vector2(folha.get_width(), folha.get_height()))
	_mat.set_shader_parameter("espelhar", espelhar)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	if sombra > 0.0 and _sombra == null:
		_sombra = _sombra_contato(quadro_px.x * PIXEL * 0.7 * sombra * 2.0)
		add_child(_sombra)
	if not animacoes.is_empty():
		tocar(animacoes.keys()[0])


func _sombra_contato(largura: float) -> MeshInstance3D:
	var blob := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(largura, largura * 0.55)
	blob.mesh = plano
	blob.position.y = 0.015
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.45))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 16
	tex.height = 16
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	blob.material_override = m
	return blob


func tocar(nome: String, laco := true, depois := "") -> void:
	if not animacoes.has(nome):
		return
	if nome == anim and laco and _laco:
		return
	anim = nome
	_laco = laco
	_depois = depois
	_quadro = 0
	_t = 0.0
	_mostrar()


func parametro(nome: String, valor: Variant) -> void:
	if _mat:
		_mat.set_shader_parameter(nome, valor)


## Pisca branco (aparo perfeito, golpe) e volta ao normal em `duracao` segundos.
func clarao(duracao := 0.18) -> void:
	if _mat == null:
		return
	var t := create_tween()
	t.tween_method(func(v: float) -> void: parametro("clarao", v), 1.0, 0.0, duracao)


func _ms_do_quadro() -> float:
	var a: Array = animacoes[anim]
	var ms = a[2]
	if ms is Array:
		return float(ms[mini(_quadro, ms.size() - 1)])
	return float(ms)


func _process(delta: float) -> void:
	if anim == "" or _mat == null:
		return
	var a: Array = animacoes[anim]
	var n: int = a[1]
	if n <= 1 and _laco:
		return
	_t += delta * 1000.0
	var ms := _ms_do_quadro()
	while _t >= ms:
		_t -= ms
		if _quadro < n - 1:
			_quadro += 1
		elif _laco:
			_quadro = 0
		else:
			var era := anim
			animacao_terminou.emit(era)
			if _depois != "":
				tocar(_depois)
			return
		ms = _ms_do_quadro()
	_mostrar()


func _mostrar() -> void:
	if _mat == null or anim == "":
		return
	var a: Array = animacoes[anim]
	_mat.set_shader_parameter("quadro", Vector2(_quadro, int(a[0])))
