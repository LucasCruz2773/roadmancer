class_name LogoDeLuz
extends TextureRect
## O logo do Roadmancer que se enche de luz a partir da lanterna (o O de ROAD), letra por letra: é a tela de
## carregamento (Carregando: a luz anda com o progresso) e o login (menu_principal: cheio, com uma onda de
## brilho de tempos em tempos). Fora do raio da luz o logo fica quase apagado; na frente da luz, uma faixa mais
## clara. Tudo no passo do pixel do logo (6 px), sem borda lisa. Os quadros do logo (a chama) tocam sozinhos.

const LOGO := preload("res://assets/ui/logo_sheet.png")
const QUADROS := 8
const MS := 100.0
const ESCALA := 6.0
const LANTERNA := Vector2(25, 16) ## o meio da chama da lanterna, em pixels do logo
const VAZIO := 14.0 ## só a chama acesa
const CHEIO := 760.0 ## o raio que cobre o logo inteiro
const Y := 402.0 ## a altura do logo no meio da tela (carregamento e login)
const SHADER := """
shader_type canvas_item;
uniform float raio = 0.0;
uniform float onda = -100.0;
uniform vec2 centro = vec2(150.0, 96.0);
uniform float pixel = 6.0;
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(local / pixel) * pixel + pixel * 0.5;
	float d = distance(p, centro);
	float aceso = step(d, raio);
	vec3 apagado = c.rgb * 0.08 + vec3(0.015, 0.012, 0.025);
	vec3 cor = mix(apagado, c.rgb, aceso);
	float frente = step(raio - pixel * 3.0, d) * aceso * step(raio, 740.0);
	cor = mix(cor, vec3(1.0, 0.93, 0.72), frente * 0.55);
	float brilho = step(abs(d - onda), pixel * 1.5) * aceso;
	cor += vec3(0.35, 0.28, 0.15) * brilho;
	COLOR = vec4(cor, c.a);
}
"""

var raio := VAZIO
var brilhar := false ## cheio, uma onda de brilho sai da lanterna de 5 em 5 segundos
var _atlas: AtlasTexture
var _mat: ShaderMaterial
var _t := 0.0
var _onda_t := 0.0


func _init() -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = LOGO
	_atlas.region = Rect2(0, 0, largura(), LOGO.get_height())
	texture = _atlas
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(largura(), LOGO.get_height()) * ESCALA
	position = Vector2(floorf((1920.0 - size.x) * 0.5 / 3.0) * 3.0, Y)
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("centro", LANTERNA * ESCALA)
	_mat.set_shader_parameter("pixel", ESCALA)
	material = _mat


static func largura() -> float:
	return float(LOGO.get_width()) / QUADROS


## Quanto o logo está aceso (0 a 1).
func luz() -> float:
	return clampf((raio - VAZIO) / (CHEIO - VAZIO), 0.0, 1.0)


## Onde fica a chama da lanterna na tela (para o halo de quem desenha o fundo).
func lanterna_na_tela() -> Vector2:
	return position + LANTERNA * ESCALA


func _process(delta: float) -> void:
	_t += delta
	var q := int(_t * 1000.0 / MS) % QUADROS
	_atlas.region = Rect2(q * largura(), 0, largura(), LOGO.get_height())
	_mat.set_shader_parameter("raio", raio)
	if brilhar and raio >= CHEIO - 10.0:
		_onda_t += delta
		_mat.set_shader_parameter("onda", fmod(_onda_t, 5.0) * 420.0 - 40.0)
	else:
		_mat.set_shader_parameter("onda", -100.0)
