class_name Efeitos
extends RefCounted
## Os efeitos de ambiente (o prazer de mexer no tabuleiro): o que acontece no terreno quando uma carta cai
## (folhas, poeira, respingos, esporos, pétalas, rachaduras...), os feitiços que mudam o lugar (a Chuva Boa
## chove e molha os campos, a Queimada deixa brasa e fumaça, o Desbravar varre a névoa) e as criaturas
## que aparecem na Bruma. Tudo em partículas de uma rajada só, que somem sozinhas.

## Uma rajada única de partículas. `cfg`: quantidade, vida, cores (rampa), tamanho, vel (Vector2 mín/máx),
## direcao, espalhar (graus), gravidade, raio (da esfera de saída), caixa (Vector3, no lugar da esfera),
## brilho (true: sem luz, acende no escuro), redonda (true: mancha macia, fumaça), giro, turbulencia,
## esticar (chuva: estica na direção do movimento), duracao (emite por esse tempo em vez de uma vez só).
static func rajada(pai: Node3D, pos: Vector3, cfg: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var vida: float = cfg.get("vida", 1.0)
	var duracao: float = cfg.get("duracao", 0.0)
	p.amount = cfg.get("quantidade", 20)
	p.lifetime = vida
	p.one_shot = duracao <= 0.0
	p.explosiveness = cfg.get("explosao", 0.85) if duracao <= 0.0 else 0.0
	p.position = pos
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	if cfg.has("caixa"):
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = cfg["caixa"]
	else:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = cfg.get("raio", 0.3)
	pm.direction = cfg.get("direcao", Vector3.UP)
	pm.spread = cfg.get("espalhar", 45.0)
	var vel: Vector2 = cfg.get("vel", Vector2(0.5, 1.2))
	pm.initial_velocity_min = vel.x
	pm.initial_velocity_max = vel.y
	pm.gravity = cfg.get("gravidade", Vector3(0, -1.5, 0))
	pm.damping_min = cfg.get("freio", 0.0)
	pm.damping_max = cfg.get("freio", 0.0) * 1.5
	if cfg.get("turbulencia", 0.0) > 0.0:
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = cfg["turbulencia"]
		pm.turbulence_noise_scale = 3.0
	if cfg.get("giro", 0.0) > 0.0:
		pm.angular_velocity_min = -cfg["giro"]
		pm.angular_velocity_max = cfg["giro"]
		pm.angle_min = 0.0
		pm.angle_max = 360.0
	var cores: Array = cfg.get("cores", [Color.WHITE, Color(1, 1, 1, 0)])
	var posicoes: Array = []
	for k in cores.size():
		posicoes.append(float(k) / float(cores.size() - 1))
	pm.color_ramp = Particulas._rampa(cores, posicoes)
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, cfg.get("escala_ini", 1.0)))
	curva.add_point(Vector2(1.0, cfg.get("escala_fim", 0.6)))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	var tam: float = cfg.get("tamanho", 0.06)
	q.size = Vector2(tam, tam * cfg.get("esticar", 1.0))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if cfg.get("esticar", 1.0) > 1.0:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	else:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if cfg.get("brilho", false):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(2.4, 2.4, 2.4)
	else:
		m.roughness = 1.0
		m.disable_receive_shadows = true
	if cfg.get("redonda", false):
		m.albedo_texture = Particulas.textura_redonda()
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	q.material = m
	p.draw_pass_1 = q
	pai.add_child(p)
	p.emitting = true
	# os relógios moram dentro das partículas: se elas somem antes (a barraca afundou), eles somem junto
	if duracao > 0.0:
		var para := Timer.new()
		para.one_shot = true
		para.wait_time = duracao
		para.autostart = true
		p.add_child(para)
		para.timeout.connect(p.set_emitting.bind(false))
	var fim := Timer.new()
	fim.one_shot = true
	fim.wait_time = vida + duracao + 0.5
	fim.autostart = true
	p.add_child(fim)
	fim.timeout.connect(p.queue_free)
	return p


# ======================================================================
# a carta cai na casa
# ======================================================================

static func poeira(pai: Node3D, pos: Vector3, cor := Color(0.55, 0.5, 0.44)) -> void:
	rajada(pai, pos + Vector3(0, 0.08, 0), {"quantidade": 16, "vida": 0.9, "tamanho": 0.32, "redonda": true,
		"vel": Vector2(0.6, 1.3), "direcao": Vector3(0, 0.25, 0), "espalhar": 90.0, "gravidade": Vector3(0, 0.15, 0),
		"freio": 2.5, "cores": [Color(cor, 0.0), Color(cor, 0.55), Color(cor, 0.0)], "escala_ini": 0.5, "escala_fim": 1.4,
		"raio": 0.5})


static func folhas(pai: Node3D, pos: Vector3, cor := Color("#4f7a3a")) -> void:
	rajada(pai, pos + Vector3(0, 1.0, 0), {"quantidade": 22, "vida": 2.2, "tamanho": 0.06, "vel": Vector2(0.2, 0.7),
		"espalhar": 180.0, "gravidade": Vector3(0.05, -0.35, 0), "turbulencia": 0.6, "giro": 220.0, "raio": 0.6,
		"cores": [Color(cor, 0.0), cor, cor.darkened(0.2), Color(cor.darkened(0.3), 0.0)]})


static func respingos(pai: Node3D, pos: Vector3) -> void:
	rajada(pai, pos + Vector3(0, 0.1, 0), {"quantidade": 30, "vida": 0.8, "tamanho": 0.035, "vel": Vector2(1.2, 2.2),
		"espalhar": 35.0, "gravidade": Vector3(0, -6.0, 0), "raio": 0.4,
		"cores": [Color("#cfe8ff"), Color("#7fb0d8"), Color(0.5, 0.7, 0.85, 0.0)]})
	rajada(pai, pos + Vector3(0, 0.15, 0), {"quantidade": 8, "vida": 1.6, "tamanho": 0.5, "redonda": true,
		"vel": Vector2(0.1, 0.3), "gravidade": Vector3(0, 0.1, 0), "raio": 0.5,
		"cores": [Color(0.7, 0.8, 0.9, 0.0), Color(0.7, 0.8, 0.9, 0.3), Color(0.7, 0.8, 0.9, 0.0)]})


static func esporos(pai: Node3D, pos: Vector3, cor := Color("#7fe8c8")) -> void:
	rajada(pai, pos + Vector3(0, 0.3, 0), {"quantidade": 26, "vida": 2.8, "tamanho": 0.035, "brilho": true,
		"vel": Vector2(0.1, 0.35), "espalhar": 60.0, "gravidade": Vector3(0, 0.12, 0), "turbulencia": 0.4, "raio": 0.6,
		"explosao": 0.4, "cores": [Color(cor, 0.0), cor, Color(cor.lightened(0.3), 0.8), Color(cor, 0.0)]})


static func bolhas(pai: Node3D, pos: Vector3) -> void:
	rajada(pai, pos + Vector3(0, 0.05, 0), {"quantidade": 18, "vida": 1.6, "tamanho": 0.05, "vel": Vector2(0.1, 0.4),
		"espalhar": 20.0, "gravidade": Vector3(0, 0.3, 0), "raio": 0.55, "explosao": 0.3,
		"cores": [Color("#9fc28a"), Color("#6f8f5a"), Color(0.4, 0.5, 0.35, 0.0)]})
	rajada(pai, pos + Vector3(0, 0.2, 0), {"quantidade": 6, "vida": 2.5, "tamanho": 0.7, "redonda": true,
		"vel": Vector2(0.05, 0.15), "gravidade": Vector3(0.05, 0.03, 0), "raio": 0.6,
		"cores": [Color(0.45, 0.55, 0.35, 0.0), Color(0.45, 0.55, 0.35, 0.3), Color(0.45, 0.55, 0.35, 0.0)]})


static func petalas(pai: Node3D, pos: Vector3, cor := Color("#b8322a")) -> void:
	rajada(pai, pos + Vector3(0, 0.5, 0), {"quantidade": 26, "vida": 2.4, "tamanho": 0.045, "vel": Vector2(0.3, 0.9),
		"espalhar": 120.0, "gravidade": Vector3(0.1, -0.25, 0.05), "turbulencia": 0.7, "giro": 300.0, "raio": 0.5,
		"cores": [Color(cor, 0.0), cor, cor.lightened(0.15), Color(cor, 0.0)]})


static func faiscas(pai: Node3D, pos: Vector3, cor := Color("#ffd27a"), quantidade := 24) -> void:
	rajada(pai, pos + Vector3(0, 0.4, 0), {"quantidade": quantidade, "vida": 1.1, "tamanho": 0.04, "brilho": true,
		"vel": Vector2(0.8, 2.0), "espalhar": 180.0, "gravidade": Vector3(0, -0.6, 0), "freio": 1.5, "raio": 0.2,
		"cores": [Color(1, 1, 1, 1), cor, Color(cor, 0.0)]})


static func brasas(pai: Node3D, pos: Vector3, duracao := 0.0) -> void:
	rajada(pai, pos + Vector3(0, 0.2, 0), {"quantidade": 24, "vida": 1.8, "tamanho": 0.035, "brilho": true,
		"vel": Vector2(0.4, 1.1), "espalhar": 25.0, "gravidade": Vector3(0.1, 0.4, 0), "turbulencia": 0.5, "raio": 0.5,
		"duracao": duracao, "cores": [Color("#fff1b0"), Color("#ff9a3a"), Color("#c8402e"), Color(0.5, 0.1, 0.05, 0.0)]})
	rajada(pai, pos + Vector3(0, 0.4, 0), {"quantidade": 10, "vida": 3.0, "tamanho": 0.8, "redonda": true,
		"vel": Vector2(0.3, 0.6), "espalhar": 15.0, "gravidade": Vector3(0.05, 0.1, 0), "raio": 0.4, "duracao": duracao,
		"escala_ini": 0.5, "escala_fim": 1.8,
		"cores": [Color(0.15, 0.13, 0.13, 0.0), Color(0.15, 0.13, 0.13, 0.5), Color(0.25, 0.24, 0.25, 0.0)]})


static func vento(pai: Node3D, pos: Vector3, dir := Vector3(1, 0, 0)) -> void:
	rajada(pai, pos + Vector3(0, 0.5, 0), {"quantidade": 16, "vida": 0.8, "tamanho": 0.025, "esticar": 1.0,
		"vel": Vector2(3.0, 4.5), "direcao": dir.normalized(), "espalhar": 8.0, "gravidade": Vector3.ZERO,
		"caixa": Vector3(0.6, 0.4, 0.6), "explosao": 0.5, "escala_ini": 1.0, "escala_fim": 1.0,
		"cores": [Color(1, 1, 1, 0.0), Color(0.85, 0.9, 0.95, 0.6), Color(1, 1, 1, 0.0)]})


## A rachadura de um Covil: o chão abre com brilho vermelho, sobe fumaça escura e poeira.
static func rachadura(pai: Node3D, pos: Vector3) -> void:
	poeira(pai, pos, Color(0.35, 0.3, 0.28))
	rajada(pai, pos + Vector3(0, 0.1, 0), {"quantidade": 20, "vida": 1.2, "tamanho": 0.04, "brilho": true,
		"vel": Vector2(0.6, 1.6), "espalhar": 30.0, "gravidade": Vector3(0, -1.0, 0), "raio": 0.4,
		"cores": [Color("#ffb070"), Color("#e0402a"), Color(0.4, 0.05, 0.05, 0.0)]})
	rajada(pai, pos + Vector3(0, 0.3, 0), {"quantidade": 12, "vida": 2.6, "tamanho": 1.0, "redonda": true,
		"vel": Vector2(0.4, 0.8), "espalhar": 20.0, "gravidade": Vector3(0, 0.1, 0), "raio": 0.5, "escala_ini": 0.4,
		"escala_fim": 2.0, "cores": [Color(0.08, 0.06, 0.08, 0.0), Color(0.08, 0.06, 0.08, 0.6), Color(0.12, 0.1, 0.12, 0.0)]})


## Chuva caindo numa caixa por `duracao` segundos (a Chuva Boa), com respingos no chão.
static func chuva(pai: Node3D, pos: Vector3, caixa := Vector3(1.0, 0.1, 0.7), duracao := 2.6) -> void:
	rajada(pai, pos + Vector3(0, 2.6, 0), {"quantidade": 70, "vida": 0.55, "tamanho": 0.018, "esticar": 9.0,
		"vel": Vector2(4.0, 4.6), "direcao": Vector3(0.08, -1, 0.04), "espalhar": 2.0, "gravidade": Vector3(0, -3, 0),
		"caixa": caixa, "duracao": duracao, "escala_ini": 1.0, "escala_fim": 1.0,
		"cores": [Color(0.75, 0.85, 1.0, 0.0), Color(0.75, 0.85, 1.0, 0.7), Color(0.75, 0.85, 1.0, 0.6)]})
	rajada(pai, pos + Vector3(0, 0.05, 0), {"quantidade": 30, "vida": 0.35, "tamanho": 0.03, "vel": Vector2(0.4, 0.8),
		"espalhar": 60.0, "gravidade": Vector3(0, -3, 0), "caixa": caixa, "duracao": duracao,
		"cores": [Color("#d8ecff"), Color(0.7, 0.8, 0.9, 0.0)]})


## Faíscas de metal: o aparo (dourado-branco) ou o golpe que entra (vermelho). Pixels rápidos que voam e caem.
static func faiscas_de_aco(pai: Node3D, pos: Vector3, cor := Color("#fff3c4"), quantidade := 22) -> void:
	rajada(pai, pos, {"quantidade": quantidade, "vida": 0.42, "tamanho": 0.05, "brilho": true, "explosao": 1.0,
		"vel": Vector2(2.2, 4.2), "espalhar": 180.0, "gravidade": Vector3(0, -7.0, 0), "raio": 0.08, "freio": 2.0,
		"escala_ini": 1.0, "escala_fim": 0.3, "cores": [Color.WHITE, cor, Color(cor.darkened(0.5), 0.0)]})


static var _tex_corte: ImageTexture

## Um corte em arco (a espada da escolta ou a garra do monstro): um crescente de pixel que risca e some.
## `angulo` gira o arco na tela (graus); `espelhar` vira para o outro lado.
static func corte(pai: Node3D, pos: Vector3, cor := Color("#fff6d8"), angulo := 0.0, espelhar := false,
		tamanho := 1.4) -> void:
	if _tex_corte == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in 32:
			for x in 32:
				var d := Vector2(x - 8.0, y - 16.0)
				var r := d.length()
				var dentro := r >= 11.0 and r <= 15.0 and d.x > -2.0
				var corpo := r >= 12.0 and r <= 14.0 and d.x > 1.0
				if corpo:
					img.set_pixel(x, y, Color.WHITE)
				elif dentro:
					img.set_pixel(x, y, Color(1, 1, 1, 0.55))
		_tex_corte = ImageTexture.create_from_image(img)
	var s := Sprite3D.new()
	s.texture = _tex_corte
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = 6
	s.modulate = Color(cor * 1.6, 1.0)
	s.pixel_size = tamanho / 32.0
	s.flip_h = espelhar
	s.rotation.z = deg_to_rad(angulo)
	s.position = pos
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(s)
	var t := s.create_tween().set_parallel()
	t.tween_property(s, "scale", Vector3.ONE * 1.25, 0.16).from(Vector3.ONE * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 0.0, 0.18).set_delay(0.04)
	t.chain().tween_callback(s.queue_free)


## Uma baforada de névoa (o monstro sai da Bruma).
static func baforada(pai: Node3D, pos: Vector3, tamanho := 1.0) -> void:
	rajada(pai, pos + Vector3(0, 0.25, 0), {"quantidade": 14, "vida": 1.8, "tamanho": 1.1 * tamanho, "redonda": true,
		"vel": Vector2(0.5, 1.1), "direcao": Vector3(0, 0.4, 0), "espalhar": 85.0, "gravidade": Vector3(0, 0.15, 0),
		"freio": 1.5, "raio": 0.3 * tamanho, "escala_ini": 0.5, "escala_fim": 1.8,
		"cores": [Color(0.55, 0.62, 0.66, 0.0), Color(0.55, 0.62, 0.66, 0.65), Color(0.45, 0.5, 0.55, 0.0)]})


## O que acontece no terreno quando a carta `id` cai na casa (um efeito por carta, do jeito dela).
static func ao_por(pai: Node3D, pos: Vector3, id: String) -> void:
	poeira(pai, pos)
	match id:
		"floresta", "arvore":
			folhas(pai, pos)
		"trigo", "moinho", "vila":
			folhas(pai, pos, Color("#c9a24a"))
		"rio", "lago", "fonte":
			respingos(pai, pos)
		"montanha":
			rajada(pai, pos + Vector3(0, 0.2, 0), {"quantidade": 14, "vida": 1.0, "tamanho": 0.09, "vel": Vector2(1.0, 2.2),
				"espalhar": 40.0, "gravidade": Vector3(0, -6, 0), "raio": 0.4, "giro": 200.0,
				"cores": [Color("#8a8f96"), Color("#5a5e66"), Color(0.3, 0.3, 0.32, 0.0)]})
		"colina":
			vento(pai, pos)
		"cogumelos", "fadas":
			esporos(pai, pos)
		"pantano":
			bolhas(pai, pos)
		"girassois":
			petalas(pai, pos)
		"taverna", "mercado", "templo", "guilda", "farol", "arena":
			faiscas(pai, pos, Color("#ffcf6a"), 14)
		"goblins", "lobos", "cripta", "harpias", "mimico", "dragao":
			rachadura(pai, pos)
		"estatua", "ponte", "relogio", "obelisco":
			faiscas(pai, pos, Color("#c89af0"), 30)


static var _tex_nevoa: ImageTexture


## O rolo de névoa (uma mancha em pixel, com a borda em degraus de transparência), feito uma vez.
static func _textura_nevoa() -> ImageTexture:
	if _tex_nevoa:
		return _tex_nevoa
	var w := 32
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx := (x + 0.5 - w * 0.5) / (w * 0.5)
			var dy := (y + 0.5 - h * 0.55) / (h * 0.5)
			var d := sqrt(dx * dx + dy * dy)
			# degraus (pixel art): bem cheio no meio, ralo na borda, xadrez no último anel
			var a := 0.0
			if d < 0.45:
				a = 1.0
			elif d < 0.7:
				a = 0.7
			elif d < 0.88:
				a = 0.4
			elif d < 1.0 and (x + y) % 2 == 0:
				a = 0.25
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_tex_nevoa = ImageTexture.create_from_image(img)
	return _tex_nevoa


## A Bruma avançando de verdade: um anel de rolos de névoa nasce na borda da ilha e se fecha sobre `alvo` (a
## casa que ela vai engolir, ou o meio da ilha), crescendo e escurecendo, e depois se desfaz. Os rolos saem
## de ângulos iguais (nada de sorteio); os de trás andam um pouco depois, como uma onda.
static func onda_de_bruma(pai: Node3D, alvo: Vector3, raio_ini: float, raio_fim: float, duracao := 1.3, n := 36) -> void:
	var tex := _textura_nevoa()
	for k in n:
		var ang := TAU * float(k) / float(n)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		var tam := 1.7 + 0.5 * float(k % 3)
		quad.size = Vector2(tam, tam * 0.75)
		q.mesh = quad
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = tex
		var escuro := 0.06 * float(k % 3)
		m.albedo_color = Color(0.36 - escuro, 0.43 - escuro, 0.49 - escuro, 0.0)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(q)
		var altura := 0.3 + 0.3 * float(k % 4) / 3.0
		q.global_position = alvo + dir * (raio_ini + 0.7 * float(k % 2)) + Vector3(0, altura, 0)
		var fim := alvo + dir * raio_fim * (0.6 + 0.2 * float(k % 3)) + Vector3(0, altura + 0.25, 0)
		var atraso := 0.05 * float(k % 5)
		var t := q.create_tween().set_parallel()
		t.tween_property(q, "global_position", fim, duracao).set_delay(atraso).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_property(m, "albedo_color:a", 0.8, duracao * 0.45).set_delay(atraso)
		t.tween_property(q, "scale", Vector3.ONE * 1.6, duracao).set_delay(atraso)
		t.chain().tween_property(m, "albedo_color:a", 0.0, 0.8)
		t.chain().tween_callback(q.queue_free)


## O terreno se desfazendo em pedaços escuros que a névoa leva para cima.
static func destrocos(pai: Node3D, pos: Vector3) -> void:
	rajada(pai, pos + Vector3(0, 0.15, 0), {"quantidade": 40, "vida": 1.6, "tamanho": 0.09, "vel": Vector2(0.5, 1.5),
		"espalhar": 55.0, "direcao": Vector3(0, 1, 0), "gravidade": Vector3(0, 1.0, 0), "raio": 0.8, "giro": 180.0,
		"freio": 0.6, "cores": [Color("#4a3a2c"), Color("#22202a"), Color(0.3, 0.34, 0.4, 0.0)]})
	rajada(pai, pos + Vector3(0, 0.2, 0), {"quantidade": 16, "vida": 2.2, "tamanho": 1.2, "redonda": true,
		"vel": Vector2(0.3, 0.7), "espalhar": 60.0, "gravidade": Vector3(0, 0.2, 0), "raio": 0.7, "escala_ini": 0.5,
		"escala_fim": 2.2, "cores": [Color(0.3, 0.36, 0.42, 0.0), Color(0.3, 0.36, 0.42, 0.6), Color(0.2, 0.24, 0.3, 0.0)]})
