class_name Particulas
extends RefCounted
## Partículas do clima dark fantasy: vagalumes e poeira de luz flutuando sobre a estrada, a fumaça da
## Fogueira, as brasas. No render pequeno (640x360) cada partícula vira um pixel ou um borrão de pixels.

static var _redonda: GradientTexture2D


## Mancha redonda e macia (fumaça, névoa).
static func textura_redonda() -> GradientTexture2D:
	if _redonda == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.55, Color(1, 1, 1, 0.45))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		_redonda = GradientTexture2D.new()
		_redonda.gradient = g
		_redonda.fill = GradientTexture2D.FILL_RADIAL
		_redonda.fill_from = Vector2(0.5, 0.5)
		_redonda.fill_to = Vector2(0.5, 0.0)
		_redonda.width = 32
		_redonda.height = 32
	return _redonda


static func _rampa(cores: Array, posicoes: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, cores[0])
	g.set_offset(0, posicoes[0])
	g.set_color(1, cores[cores.size() - 1])
	g.set_offset(1, posicoes[posicoes.size() - 1])
	for k in range(1, cores.size() - 1):
		g.add_point(posicoes[k], cores[k])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## Pontinhos de luz quente vagando devagar (vagalumes, poeira acesa pela Fogueira).
static func vagalumes(centro: Vector3, tam: Vector3, quantidade := 36) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Vagalumes"
	p.amount = quantidade
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = centro
	p.visibility_aabb = AABB(-tam, tam * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = tam * 0.5
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.12
	pm.gravity = Vector3(0, 0.01, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 3.0
	pm.color_ramp = _rampa([Color(1.0, 0.75, 0.35, 0.0), Color(1.0, 0.82, 0.45, 1.0), Color(1.0, 0.7, 0.3, 0.2),
		Color(1.0, 0.85, 0.5, 1.0), Color(1.0, 0.7, 0.3, 0.0)], [0.0, 0.2, 0.45, 0.7, 1.0])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(3.0, 2.6, 1.8)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Fumaça subindo e abrindo (a Fogueira, chaminés, a Queimada).
static func fumaca(pos: Vector3, quantidade := 14, cor := Color(0.32, 0.34, 0.37), altura := 1.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Fumaca"
	p.amount = quantidade
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.position = pos
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.18
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.35 * altura
	pm.initial_velocity_max = 0.6 * altura
	pm.gravity = Vector3(0.05, 0.05, 0.02)
	pm.damping_min = 0.05
	pm.damping_max = 0.15
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 4.0
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.35))
	curva.add_point(Vector2(1.0, 1.6))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	pm.color_ramp = _rampa([Color(cor, 0.0), Color(cor, 0.42), Color(cor.lightened(0.1), 0.22), Color(cor, 0.0)],
		[0.0, 0.12, 0.6, 1.0])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = textura_redonda()
	m.roughness = 1.0
	m.disable_receive_shadows = true
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
