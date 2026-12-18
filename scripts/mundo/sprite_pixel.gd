class_name SpritePixel
extends Node3D
## Um personagem ou monstro em pixel art (folha feita no Aseprite, tools/pixel/*.lua) dentro do mundo 3D,
## do mesmo jeito do Hotel da Última Noite: o quadro fica de frente para a câmera (que gira), em pé sobre os
## pés (shaders/sprite_pixel.gdshader), recebe a luz da cena e tem uma sombra de contato no chão.
##
## A folha é uma fila de quadros; o .json ao lado diz o tamanho do quadro, a linha dos pés e onde começa cada
## animação ("nome": [primeiro quadro, quantos, ms]). O desenho olha para a direita da tela; para a esquerda,
## espelha. Animações com o prefixo "costas_" são a vista de costas e com "frente_", a vista de frente: a vista
## sai da direção **na tela** (de lado quando o passo vai mais para os lados; de costas ou de frente quando vai
## mais para cima ou para baixo), como a arte da equipe foi desenhada (arte/, importada por
## tools/pixel/importar.lua). `ritmo` acelera ou freia só as animações de andar (o passo acompanha a
## velocidade de quem anda, sem patinar).
## Escala: 1 pixel da folha = 1 pixel do render no zoom normal do tabuleiro (PIXEL metros).

signal animacao_terminou(nome: String)

const SHADER := preload("res://shaders/sprite_pixel.gdshader")
const PIXEL := 1.0 / 23.2 ## metros por pixel (o render tem 23,2 pixels por metro no zoom normal)

var nome := ""
var anims := {}
var anim := ""
var costas := false
var de_frente := false
var espelhado := false
var ritmo := 1.0 ## multiplica a velocidade das animações de andar ("anda", "costas_anda", "frente_anda")
var _w := 48
var _h := 48
var _quadro := 0
var _t := 0.0
var _laco := true
var _depois := ""
var _pivo: Node3D
var _mat: ShaderMaterial
var _clarao := 0.0
var _cor_clarao := Color(1.0, 0.9, 0.7)


static func criar(p_nome: String, escala := 1.0) -> SpritePixel:
	var s := SpritePixel.new()
	s.nome = p_nome
	s.name = p_nome.capitalize()
	s._carregar(escala)
	return s


func _carregar(escala: float) -> void:
	var caminho := "res://assets/sprites/%s_sheet.png" % nome
	var folha: Texture2D = load(caminho)
	var f := FileAccess.open("res://assets/sprites/%s.json" % nome, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text()) if f else {}
	_w = int(d.get("w", 48))
	_h = int(d.get("h", 48))
	var pes := int(d.get("pes", _h - 2))
	anims = d.get("anims", {})
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("folha", folha)
	_mat.set_shader_parameter("tamanho_quadro", Vector2(_w, _h))
	_mat.set_shader_parameter("tamanho_folha", Vector2(folha.get_width(), folha.get_height()))
	_pivo = Node3D.new()
	_pivo.name = "Pivo"
	add_child(_pivo)
	var quad := QuadMesh.new()
	quad.size = Vector2(_w, _h) * PIXEL * escala
	# a origem do nó fica nos pés
	quad.center_offset = Vector3(0.0, (_h * 0.5 - (_h - pes)) * PIXEL * escala, 0.0)
	var mi := MeshInstance3D.new()
	mi.name = "Quadro"
	mi.mesh = quad
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivo.add_child(mi)
	add_child(_sombra(_w * PIXEL * escala * 0.55))
	if anims.has("parado"):
		tocar("parado")


func _sombra(largura: float) -> MeshInstance3D:
	var blob := MeshInstance3D.new()
	blob.name = "Sombra"
	var plano := PlaneMesh.new()
	plano.size = Vector2(largura, largura * 0.55)
	blob.mesh = plano
	blob.position.y = 0.015
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	blob.material_override = m
	return blob


## Toca uma animação (a de costas, se estiver de costas e ela existir). `depois`: a que vem quando acabar.
func tocar(p_anim: String, laco := true, depois := "") -> void:
	var real := p_anim
	if costas and anims.has("costas_" + p_anim):
		real = "costas_" + p_anim
	elif de_frente and anims.has("frente_" + p_anim):
		real = "frente_" + p_anim
	if not anims.has(real):
		return
	if real == anim and laco and _laco:
		return
	anim = real
	_quadro = 0
	_t = 0.0
	_laco = laco
	_depois = depois
	_mostrar()


func tocar_e_esperar(p_anim: String, depois := "parado") -> void:
	tocar(p_anim, false, depois)
	while true:
		var n: String = await animacao_terminou
		if n.ends_with(p_anim):
			return


func tem(p_anim: String) -> bool:
	return anims.has(p_anim)


## Vira para uma direção no chão. A vista sai da direção como ela aparece na tela: indo mais para os lados, de
## perfil (espelha para a esquerda); indo mais para cima da tela (para longe), de costas; mais para baixo (para
## a câmera), de frente. Assim o desenho de 4 lados da equipe casa com a estrada.
func virar_para(dir: Vector3) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or Vector2(dir.x, dir.z).length() < 0.001:
		return
	var direita := cam.global_basis.x
	var frente := -cam.global_basis.z
	direita.y = 0.0
	frente.y = 0.0
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	var dx := d.dot(direita.normalized())
	# a profundidade encolhe na tela pelo seno da inclinação da câmera
	var dy := d.dot(frente.normalized()) * absf(sin(cam.global_rotation.x))
	var vertical := absf(dy) > absf(dx) * 1.15
	# de frente ou de costas o espelho só muda quando o passo tem um lado claro (sem piscar na reta)
	if not vertical or absf(dx) > 0.2:
		espelhado = dx < 0.0
	_mat.set_shader_parameter("espelhar", espelhado)
	var nova_costas := vertical and dy > 0.0 and _tem_costas()
	var nova_frente := vertical and dy < 0.0 and _tem_frente()
	if nova_costas != costas or nova_frente != de_frente:
		costas = nova_costas
		de_frente = nova_frente
		var base := anim.trim_prefix("costas_").trim_prefix("frente_")
		anim = ""
		tocar(base if base != "" else "parado", _laco, _depois)


func _tem_frente() -> bool:
	for a in anims:
		if String(a).begins_with("frente_"):
			return true
	return false


func _tem_costas() -> bool:
	for k in anims:
		if String(k).begins_with("costas_"):
			return true
	return false


## Pisca o sprite (aparo: dourado; dor: vermelho).
func clarao(duracao := 0.2, cor := Color(1.0, 0.9, 0.7)) -> void:
	_cor_clarao = cor
	_clarao = 1.0
	create_tween().tween_property(self, "_clarao", 0.0, duracao)


func tom(c: Color) -> void:
	_mat.set_shader_parameter("tom", Vector3(c.r, c.g, c.b))


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		# o quadro fica de frente para a câmera: mesma inclinação e mesmo giro dela
		_pivo.global_rotation = Vector3(cam.global_rotation.x, cam.global_rotation.y, 0.0)
	if anim != "" and anims.has(anim):
		_avancar(delta)
	_mat.set_shader_parameter("clarao", Vector4(_cor_clarao.r, _cor_clarao.g, _cor_clarao.b, _clarao))


func _ms(i: int) -> float:
	var ms = anims[anim][2]
	if ms is Array:
		return float(ms[mini(i, ms.size() - 1)])
	return float(ms)


func _avancar(delta: float) -> void:
	var n: int = int(anims[anim][1])
	_t += delta * 1000.0 * (ritmo if anim.ends_with("anda") else 1.0)
	while _t >= _ms(_quadro):
		_t -= _ms(_quadro)
		if _quadro + 1 < n:
			_quadro += 1
		elif _laco:
			_quadro = 0
		else:
			var terminada := anim
			if _depois != "":
				var d := _depois
				_depois = ""
				anim = ""
				tocar(d)
			else:
				_t = 0.0
			animacao_terminou.emit(terminada)
			break
	_mostrar()


func _mostrar() -> void:
	if _mat == null or anim == "" or not anims.has(anim):
		return
	_mat.set_shader_parameter("quadro", float(int(anims[anim][0]) + _quadro))
