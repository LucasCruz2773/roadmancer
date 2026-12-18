class_name CameraDiorama
extends Camera3D
## Câmera de maquete: perspectiva com lente fechada (o diorama parece fotografado de perto), olhando de
## cima, de frente para a ilha, com tilt-shift (desfoque de profundidade na frente e no fundo). Gira de 90 em 90 graus
## (Q e E) e chega mais perto ou mais longe (zoom). O render é pequeno (640x360, ampliado 3x na tela) e o
## pós-processo de contorno (shaders/contorno.gdshader) dá o traço de pixel art aos modelos 3D.

const ALVO_PADRAO := Vector3(0.0, -0.3, 0.0)
const DISTANCIAS := [23.0, 29.0, 36.0] ## zoom: perto, normal, longe

@export var inclinacao := 41.0 ## graus para baixo
@export var abertura := 30.0 ## campo de visão vertical
var distancia := 29.0
var alvo := ALVO_PADRAO ## para onde a câmera olha agora (anda macio até `foco`)
var foco := ALVO_PADRAO ## para onde ela quer olhar
## Desloca a vista na tela (metros, x para a direita, y para cima) sem mudar o centro do giro.
var deslocamento := Vector2.ZERO
## Graus em volta do eixo Y. 0 = olhando a ilha de frente: a estrada corre de lado e para cima/baixo na tela,
## como os sprites da equipe foram desenhados (perfil, frente e costas); Q/E giram de 90 em 90.
var giro := 0.0
var tilt_shift := true
var _giro_alvo := 0.0
var _distancia_alvo := 29.0
var _contorno: MeshInstance3D
var _attr: CameraAttributesPractical
var _desloc := Vector2.ZERO
var _tremor := 0.0
var _soco := 0.0
var _guardado := {}


func _ready() -> void:
	projection = PROJECTION_PERSPECTIVE
	keep_aspect = KEEP_HEIGHT
	fov = abertura
	near = 0.5
	far = 160.0
	current = true
	_attr = CameraAttributesPractical.new()
	attributes = _attr
	_criar_contorno()
	_posicionar()


func _criar_contorno() -> void:
	_contorno = MeshInstance3D.new()
	_contorno.name = "Contorno"
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.flip_faces = true
	_contorno.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/contorno.gdshader")
	m.render_priority = -100
	_contorno.material_override = m
	_contorno.extra_cull_margin = 16384.0
	_contorno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contorno.position = Vector3(0, 0, -1.0)
	add_child(_contorno)


func contorno_ligado(sim: bool) -> void:
	if _contorno:
		_contorno.visible = sim


## Gira a câmera 90° (sentido = +1 ou -1).
func girar(sentido: int) -> void:
	_giro_alvo += 90.0 * sentido


## Giro livre (o menu gira devagar).
func girar_livre(graus: float) -> void:
	giro += graus
	_giro_alvo = giro


func girando() -> bool:
	return absf(_giro_alvo - giro) > 0.05


## Uma distância qualquer, já no lugar (a tela de início põe a ilha bem ao longe).
func fixar_distancia(d: float) -> void:
	distancia = d
	_distancia_alvo = d


## Zoom: 0 = perto, 1 = normal, 2 = longe.
func aproximar(nivel: int) -> void:
	_distancia_alvo = DISTANCIAS[clampi(nivel, 0, DISTANCIAS.size() - 1)]


## Chega perto de um ponto (o combate) e guarda o enquadramento para `voltar()`.
func focar(ponto: Vector3, dist: float) -> void:
	if _guardado.is_empty():
		_guardado = {"foco": foco, "desloc": deslocamento, "dist": _distancia_alvo}
	foco = ponto
	deslocamento = Vector2.ZERO
	_distancia_alvo = dist


func voltar() -> void:
	if _guardado.is_empty():
		return
	foco = _guardado["foco"]
	deslocamento = _guardado["desloc"]
	_distancia_alvo = _guardado["dist"]
	_guardado = {}


## Treme a câmera (golpe que acertou): `forca` em metros, some sozinho.
func tremer(forca := 0.12) -> void:
	_tremor = maxf(_tremor, forca)


## Um soco de câmera: chega `metros` mais perto de repente e volta macio (um Covil que abre, a Aurora).
func soco(metros := 2.0) -> void:
	_soco = maxf(_soco, metros)


## Pula direto para o enquadramento atual (sem andar macio), para começar uma cena já no lugar.
func assentar() -> void:
	alvo = foco
	_desloc = deslocamento
	distancia = _distancia_alvo
	_posicionar()


func _process(delta: float) -> void:
	if absf(_giro_alvo - giro) > 0.001:
		giro = lerpf(giro, _giro_alvo, 1.0 - exp(-delta * 8.0))
		if absf(_giro_alvo - giro) < 0.05:
			giro = _giro_alvo
	distancia = lerpf(distancia, _distancia_alvo, 1.0 - exp(-delta * 6.0))
	var k := 1.0 - exp(-delta * 5.0)
	alvo = alvo.lerp(foco, k)
	_desloc = _desloc.lerp(deslocamento, k)
	_tremor = maxf(0.0, _tremor - delta * 0.6)
	_soco = lerpf(_soco, 0.0, 1.0 - exp(-delta * 3.5))
	_posicionar()


func _posicionar() -> void:
	var g := deg_to_rad(giro)
	var p := deg_to_rad(inclinacao)
	var dir := Vector3(sin(g) * cos(p), sin(p), cos(g) * cos(p))
	var dir_tela := Vector3(cos(g), 0.0, -sin(g))
	var cima_tela := Vector3(-sin(g) * sin(p), cos(p), -cos(g) * sin(p))
	var olhar := alvo + dir_tela * _desloc.x + cima_tela * _desloc.y
	if _tremor > 0.0:
		olhar += Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * _tremor
	global_position = olhar + dir * (distancia - _soco)
	look_at(olhar, Vector3.UP)
	if _attr:
		# tilt-shift: nítido numa faixa em volta do foco, desfocando na frente e atrás (miniatura)
		_attr.dof_blur_far_enabled = tilt_shift
		_attr.dof_blur_near_enabled = tilt_shift
		_attr.dof_blur_far_distance = distancia + 6.0
		_attr.dof_blur_far_transition = 7.0
		_attr.dof_blur_near_distance = distancia - 7.5
		_attr.dof_blur_near_transition = 4.0
		_attr.dof_blur_amount = 0.09


## Direção de "para a frente" da câmera no chão (para saber se algo está de costas).
func frente_no_chao() -> Vector3:
	var g := deg_to_rad(giro)
	return Vector3(-sin(g), 0.0, -cos(g))


func direita_no_chao() -> Vector3:
	var g := deg_to_rad(giro)
	return Vector3(cos(g), 0.0, -sin(g))
