class_name CameraDiorama
extends Camera3D
## Câmera isométrica do diorama (GDD, "Pilares visuais"): ortográfica, olhando de cima na diagonal,
## gira de 90 em 90 graus (Q e E) e tem desfoque de profundidade nas bordas.
##
## Pixel art de verdade: a câmera mostra sempre 24 pixels por metro do render (o SubViewport de 640x360,
## ampliado 3x). O zoom troca o tamanho do SubViewport (a partida faz isso), não a escala: assim cada
## pixel de sprite continua caindo num pixel da tela.

const PX_POR_METRO := 24.0

@export var inclinacao := 35.0 ## graus para baixo
@export var distancia := 40.0
const ALVO_PADRAO := Vector3(0.0, -0.5, 0.0)
var alvo := ALVO_PADRAO
## Desloca a vista na tela (metros, x para a direita, y para cima), sem mudar o centro do giro: a ilha
## gira em volta de si mesma e aparece mais para cima ou para baixo (sobra lugar para a mão e o placar).
var deslocamento := Vector2.ZERO
var giro := 45.0 ## graus em volta do eixo Y (45 = olhando a ilha pela quina)
var _giro_alvo := 45.0
var _vel_giro := 0.0


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	keep_aspect = KEEP_HEIGHT
	near = 1.0
	far = 120.0
	current = true
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = distancia + 7.0
	attr.dof_blur_far_transition = 6.0
	attr.dof_blur_near_enabled = true
	attr.dof_blur_near_distance = distancia - 9.0
	attr.dof_blur_near_transition = 4.0
	attr.dof_blur_amount = 0.06
	attributes = attr
	_posicionar()


## Gira a câmera 90° (sentido = +1 ou -1).
func girar(sentido: int) -> void:
	_giro_alvo += 90.0 * sentido


## Giro livre (o menu gira a ilha devagar).
func girar_livre(graus: float) -> void:
	giro += graus
	_giro_alvo = giro


func girando() -> bool:
	return absf(_giro_alvo - giro) > 0.05


func _process(delta: float) -> void:
	var vp := get_viewport()
	if vp:
		size = vp.get_visible_rect().size.y / PX_POR_METRO
	if absf(_giro_alvo - giro) > 0.001:
		giro = lerpf(giro, _giro_alvo, 1.0 - exp(-delta * 9.0))
		if absf(_giro_alvo - giro) < 0.05:
			giro = _giro_alvo
	_posicionar()


func _posicionar() -> void:
	var g := deg_to_rad(giro)
	var p := deg_to_rad(inclinacao)
	var dir := Vector3(sin(g) * cos(p), sin(p), cos(g) * cos(p))
	var dir_tela := Vector3(cos(g), 0.0, -sin(g))
	var cima_tela := Vector3(-sin(g) * sin(p), cos(p), -cos(g) * sin(p))
	var pos := alvo + dir * distancia + dir_tela * deslocamento.x + cima_tela * deslocamento.y
	# trava na grade de pixels quando parada, para o pixel art não tremer
	if not girando():
		var u := 1.0 / PX_POR_METRO
		var direita := Vector3(cos(g), 0.0, -sin(g))
		var acima := Vector3(-sin(g) * sin(p), cos(p), -cos(g) * sin(p))
		var a := pos.dot(direita)
		var b := pos.dot(acima)
		pos += direita * (snappedf(a, u) - a) + acima * (snappedf(b, u) - b)
	global_position = pos
	look_at(pos - dir, Vector3.UP)


## Direção de "para a frente" da câmera no chão (para os sprites saberem se estão de costas).
func frente_no_chao() -> Vector3:
	var g := deg_to_rad(giro)
	return Vector3(-sin(g), 0.0, -cos(g))


func direita_no_chao() -> Vector3:
	var g := deg_to_rad(giro)
	return Vector3(cos(g), 0.0, -sin(g))
