class_name Fogueira
extends Node3D
## A Fogueira no centro do tabuleiro: é o medidor do Fervor (GDD, "Motor de dopamina": cresce a cada
## +Fervor e vira coluna de fogo a cada ×Fervor; o jogador vê o multiplicador sem ler números).
## Chama em pixel art (shaders/fogo.gdshader), brasas subindo e a luz quente que ilumina a ilha.

const ALTURA_BASE := 1.0
const ALTURA_MAX := 4.2

var fervor := 1.0
var _chama: MeshInstance3D
var _chama_tras: MeshInstance3D
var _coluna: MeshInstance3D
var _luz: OmniLight3D
var _brasas: GPUParticles3D
var _altura := ALTURA_BASE
var _altura_alvo := ALTURA_BASE
var _energia_base := 2.6
var _t := 0.0
var _coluna_t := 0.0


func _ready() -> void:
	var pedra := Kit.mat("rocha")
	# anel de pedras e a pilha de toras (5 toras, de 72 em 72 graus)
	for k in 10:
		var a := k * TAU / 10.0
		Kit.esfera(self, 0.17, Vector3(cos(a) * 0.82, 0.05, sin(a) * 0.82), pedra, 0.65, 5).rotation.y = a
	var tora := Kit.mat("casca")
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		var t := Kit.cilindro(self, 0.075, 0.065, 0.85, Vector3(cos(a) * 0.12, 0.02, sin(a) * 0.12), tora, 6)
		t.rotation = Vector3(0, -a, 0)
		t.rotate_object_local(Vector3.FORWARD, deg_to_rad(68))
	Kit.cilindro(self, 0.42, 0.5, 0.06, Vector3.ZERO, Kit.mat("cinzas"), 10)
	_chama_tras = Kit.chama(self, 0.9, 1.4, Vector3(0, 0.05, -0.05), 0.8, 7.3)
	_chama = Kit.chama(self, 0.75, 1.2, Vector3(0, 0.05, 0.05), 1.0, 1.1)
	_coluna = Kit.chama(self, 0.9, 6.0, Vector3(0, 0.1, 0), 3.0, 4.4)
	_coluna.visible = false
	_luz = Kit.luz(self, Vector3(0, 1.2, 0), Color("#ff9a45"), _energia_base, 11.0, true)
	_luz.omni_attenuation = 0.9
	_luz.shadow_bias = 0.08
	_luz.light_volumetric_fog_energy = 3.5
	add_child(Particulas.fumaca(Vector3(0, 1.1, 0), 16, Color(0.3, 0.31, 0.34), 1.2))
	_brasas = _criar_brasas()
	add_child(_brasas)
	_aplicar_altura()


func _criar_brasas() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 28
	p.lifetime = 1.8
	p.position = Vector3(0, 0.4, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3.UP
	pm.spread = 18.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0, 0.15, 0)
	pm.damping_min = 0.2
	pm.damping_max = 0.6
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	rampa.add_point(0.5, Color(1.0, 0.45, 0.15, 1.0))
	rampa.set_color(rampa.get_point_count() - 1, Color(0.6, 0.12, 0.08, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.albedo_color = Color(2.0, 2.0, 2.0)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## O tamanho da chama acompanha o Fervor (em escala de log: ×2 a cada dobra do Fervor).
func definir_fervor(f: float) -> void:
	fervor = maxf(f, 0.0)
	_altura_alvo = clampf(ALTURA_BASE + 0.5 * log(1.0 + fervor) / log(2.0), 0.55, ALTURA_MAX)


## ×Fervor: a coluna de fogo sobe por um instante.
func coluna_de_fogo(duracao := 0.45) -> void:
	_coluna_t = duracao
	_coluna.visible = true
	_coluna.scale = Vector3(0.6, 0.2, 0.6)
	var t := create_tween()
	t.tween_property(_coluna, "scale", Vector3(1.0, 1.0, 1.0), duracao * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_coluna, "scale", Vector3(0.3, 0.05, 0.3), duracao * 0.65).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: _coluna.visible = false)


## O fim da volta: a chama explode e volta ao tamanho de descanso.
func explodir() -> void:
	coluna_de_fogo(0.9)
	_altura = minf(_altura * 1.6, ALTURA_MAX)
	_luz.light_energy = _energia_base * 3.0


func _aplicar_altura() -> void:
	var k := _altura / ALTURA_BASE
	_chama.scale = Vector3(0.65 + 0.38 * k, k, 1.0)
	_chama_tras.scale = Vector3(0.7 + 0.36 * k, k * 0.92, 1.0)
	_chama.material_override.set_shader_parameter("intensidade", 0.9 + 0.25 * k)
	_brasas.amount_ratio = clampf(0.35 + 0.2 * k, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	_altura = lerpf(_altura, _altura_alvo, 1.0 - exp(-delta * 6.0))
	_aplicar_altura()
	var cintila := 0.88 + 0.08 * sin(_t * 9.1) + 0.05 * sin(_t * 23.7 + 1.3)
	var alvo := _energia_base * (0.75 + 0.35 * _altura) * cintila
	if _coluna_t > 0.0:
		_coluna_t -= delta
		alvo *= 2.2
	_luz.light_energy = lerpf(_luz.light_energy, alvo, 1.0 - exp(-delta * 10.0))
	_luz.position.y = 0.6 + 0.4 * _altura
