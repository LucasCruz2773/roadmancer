class_name Vale
extends Node3D
## O Vale das Lanternas, o cenário da tela de início (a referência da equipe, arrumada): uma estrada de
## terra que serpenteia até o horizonte entre árvores secas e postes de lanterna, a caravana parada na
## estrada (cavalo, carroça e escolta), as barracas da feira com a fogueira à direita, ruínas e um penhasco
## com a boca de uma caverna (e olhos lá dentro) à esquerda, montanhas na névoa e um facho de luz da lua
## rasgando a Bruma. Tudo em 3D low-poly com textura em pixel, no mesmo render pequeno do jogo.
## Construído com intenção: as peças seguem a estrada em espaços iguais, sem sorteio.

var camera: CameraDiorama
var caravana: Caravana
var _t := 0.0
var _olhos: StandardMaterial3D


## Onde a estrada passa em z (a estrada vai de z = 9 até z = -44, curvando em x).
static func estrada_x(z: float) -> float:
	return sin(z * 0.16) * 1.7 + (z + 10.0) * 0.04


func _ready() -> void:
	_ambiente()
	_chao_e_estrada()
	_beira_da_estrada()
	_caravana()
	_feira()
	_ruinas()
	_penhasco()
	_horizonte()
	_luzes()
	_nevoa()
	add_child(Particulas.vagalumes(Vector3(0, 1.2, -4), Vector3(16, 2.4, 18), 44))
	camera = CameraDiorama.new()
	camera.inclinacao = 17.0
	camera.abertura = 36.0
	add_child(camera)
	camera.giro = 0.0
	camera.girar_livre(0.0)
	camera.foco = Vector3(0.4, 0.4, -5.5)
	camera._distancia_alvo = 15.5
	camera.assentar()


func _process(delta: float) -> void:
	_t += delta
	# a câmera respira devagar (um diorama visto por alguém que se mexe um pouco)
	camera.deslocamento = Vector2(sin(_t * 0.13) * 0.35, cos(_t * 0.11) * 0.18)
	if _olhos:
		var a := 0.0
		var c := fmod(_t, 9.0)
		if c > 1.0 and c < 6.5:
			a = 1.0 if not (c > 3.0 and c < 3.15) else 0.0
		_olhos.albedo_color.a = a


func _ambiente() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0a1116")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5a7080")
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color("#8697a0")
	env.volumetric_fog_emission = Color("#060a0d")
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 80.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.2
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.08
	env.adjustment_color_correction = Tabuleiro.gradacao()
	we.environment = env
	add_child(we)


func _chao_e_estrada() -> void:
	var grama := Kit.mat("grama_escura")
	Kit.caixa(self, Vector3(70, 0.5, 70), Vector3(0, -0.5, -18), grama)
	# a estrada em gomos que seguem a curva, com pedras na beira em espaço igual
	var terra := Kit.mat("terra")
	var z := 9.0
	while z > -44.0:
		var z2 := z - 1.0
		var a := Vector3(estrada_x(z), 0.0, z)
		var b := Vector3(estrada_x(z2), 0.0, z2)
		var meio := (a + b) * 0.5
		var giro := atan2(b.x - a.x, b.z - a.z)
		var largura := 1.7 if z > -14.0 else 1.3
		Kit.bloco(self, Vector3(largura, 0.03, 1.08), meio + Vector3(0, 0.015, 0), terra, Vector3(0, giro, 0))
		z = z2
	var pedra := Kit.mat("rocha")
	z = 8.0
	var k := 0
	while z > -20.0:
		var c := Vector3(estrada_x(z), 0, z)
		var lado := 1.0 if k % 2 == 0 else -1.0
		Kit.esfera(self, 0.09 + 0.03 * (k % 3), c + Vector3(lado * 1.0, 0.04, 0), pedra, 0.6, 5)
		z -= 1.25
		k += 1


func _beira_da_estrada() -> void:
	# postes de lanterna alternando de lado a cada 5 metros
	var z := 6.0
	var k := 0
	while z > -26.0:
		var lado := 1.0 if k % 2 == 0 else -1.0
		var p := Vector3(estrada_x(z) + lado * 1.3, 0, z)
		Pecas.poste_lanterna(self, p, 1.6, 1.1)
		z -= 5.0
		k += 1
	# árvores secas dos dois lados, em lugares marcados
	for a: Vector3 in [Vector3(-4.2, 0, 3.0), Vector3(4.6, 0, 1.0), Vector3(-3.6, 0, -2.5), Vector3(5.2, 0, -9.5),
			Vector3(-6.4, 0, -12.0), Vector3(3.4, 0, -17.0), Vector3(-2.8, 0, -22.0), Vector3(6.8, 0, 4.5)]:
		Pecas.arvore_seca(self, a, 2.2 + fmod(absf(a.x) * 0.37, 0.9), a.z * 0.7)
	# a placa na bifurcação
	var placa := Node3D.new()
	placa.position = Vector3(estrada_x(4.0) + 1.5, 0, 4.0)
	add_child(placa)
	var madeira := Kit.mat("madeira_escura")
	Kit.cilindro(placa, 0.06, 0.05, 1.5, Vector3.ZERO, madeira, 5)
	Kit.bloco(placa, Vector3(0.7, 0.2, 0.05), Vector3(0.22, 1.25, 0), Kit.mat("madeira"), Vector3(0, 0.3, 0.06))
	Kit.bloco(placa, Vector3(0.6, 0.18, 0.05), Vector3(-0.18, 0.95, 0), Kit.mat("madeira"), Vector3(0, -0.5, -0.05))
	Kit.cilindro(placa, 0.04, 0.0, 0.18, Vector3(0, 1.5, 0), madeira, 4)


func _caravana() -> void:
	# acampada à direita, perto da fogueira da feira (o livro do menu fica à esquerda); os sprites com o
	# pixel dobrado nesta distância da câmera
	caravana = Caravana.new()
	caravana.seguir_rastro = false
	caravana.escala_sprites = 1.15
	caravana.position = Vector3(4.4, 0, -3.4)
	add_child(caravana)
	var frente := Vector3(-0.8, 0, 1.0).normalized()
	caravana.carroca.scale = Vector3.ONE * Caravana.ESCALA_CARROCA * 1.15
	caravana._orientar(frente, true)
	caravana.cavalo.position = frente * Caravana.FRENTE_CAVALO * 1.15
	caravana.escolta.position = Vector3(1.6, 0, 0.9)
	caravana.escolta.virar_para(Vector3(-1, 0, 0.2))


func _feira() -> void:
	# as barracas e a fogueira à direita da estrada
	var base := Vector3(5.6, 0, -6.0)
	var lona := Kit.mat("lona", Color(0.72, 0.62, 0.5))
	var lona2 := Kit.mat("lona", Color(0.55, 0.28, 0.24))
	var madeira := Kit.mat("madeira_escura")
	for k in 2:
		var p := base + Vector3(k * 1.9, 0, -k * 1.3)
		var tenda := Node3D.new()
		tenda.position = p
		tenda.rotation.y = 0.5 - k * 0.6
		add_child(tenda)
		Kit.telhado(tenda, Vector3(1.6, 1.2, 1.5), Vector3(0, 0, 0), lona if k == 0 else lona2)
		Kit.cilindro(tenda, 0.03, 0.03, 1.4, Vector3(-0.8, 0, 0), madeira, 4)
		Kit.cilindro(tenda, 0.03, 0.03, 1.4, Vector3(0.8, 0, 0), madeira, 4)
		Kit.bloco(tenda, Vector3(0.02, 0.5, 0.5), Vector3(0.81, 0.3, 0), Kit.luz_mat(Color("#ffb260"), 0.8))
	var f := Fogueira.new()
	f.position = base + Vector3(0.9, 0, 1.4)
	add_child(f)
	f.scale = Vector3.ONE * 0.9
	f.definir_fervor(2.0)
	for k in 3:
		var tora := Kit.cilindro(self, 0.12, 0.12, 0.7, base + Vector3(-0.2 + k * 0.9, 0.12, 2.4 - k * 0.4), madeira, 6)
		tora.rotation = Vector3(0, 0.7 * k, PI * 0.5)


func _ruinas() -> void:
	var pedra := Kit.mat("pedra_parede")
	var base := Vector3(-5.2, 0, -6.5)
	for k in 4:
		var h: float = [2.2, 1.4, 2.8, 0.9][k]
		Kit.caixa(self, Vector3(0.6, h, 0.6), base + Vector3(k * 1.3, 0, -k * 0.45), pedra)
	Kit.caixa(self, Vector3(2.1, 0.4, 0.6), base + Vector3(1.2, 2.2, -0.45), pedra, Vector3(0, -0.33, 0.05))
	for k in 3:
		Kit.caixa(self, Vector3(0.5, 0.35, 0.5), base + Vector3(0.5 + k * 1.1, 0, 1.2), pedra, Vector3(0, k * 0.8, 0.2))


func _penhasco() -> void:
	var rocha := Kit.mat("rocha")
	var base := Vector3(-11.0, 0, -12.0)
	var blocos := [[Vector3(0, 0, 0), Vector3(4.0, 5.5, 4.0)], [Vector3(2.6, 0, 2.2), Vector3(2.6, 3.6, 3.0)],
		[Vector3(-1.4, 0, 3.6), Vector3(3.2, 4.4, 2.8)], [Vector3(1.0, 5.5, 0.5), Vector3(2.6, 1.8, 2.6)],
		[Vector3(3.6, 0, -2.2), Vector3(3.0, 6.5, 3.0)]]
	for b in blocos:
		Kit.caixa(self, b[1], base + b[0], rocha, Vector3(0, 0.25, 0))
	# a boca da caverna, escura, com dois olhos
	var boca := base + Vector3(2.8, 0, 3.75)
	Kit.bloco(self, Vector3(1.3, 1.5, 0.1), boca + Vector3(0, 0.75, 0), Kit.cor(Color("#040506")), Vector3(0, 0.25, 0))
	_olhos = StandardMaterial3D.new()
	_olhos.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_olhos.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_olhos.albedo_color = Color(4.0, 1.2, 0.4, 0.0)
	for lado in [-1.0, 1.0]:
		var o := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.1, 0.06)
		o.mesh = q
		o.material_override = _olhos
		o.position = boca + Vector3(lado * 0.16, 0.9, 0.12)
		o.rotation.y = 0.25
		add_child(o)


func _horizonte() -> void:
	var escuro := Kit.cor(Color("#1a242b"))
	var mais := Kit.cor(Color("#121a20"))
	for m in [[Vector3(-14, 0, -46), 9.0, 12.0], [Vector3(-2, 0, -52), 11.0, 15.0], [Vector3(12, 0, -48), 8.0, 11.0],
			[Vector3(24, 0, -42), 7.0, 9.0], [Vector3(-26, 0, -40), 6.0, 8.0]]:
		Kit.cilindro(self, m[1], 0.6, m[2], m[0], escuro if int(m[0].x) % 2 == 0 else mais, 6)
	# a fileira de pinheiros escuros na meia distância
	for k in 14:
		var x := -16.0 + k * 2.4
		if absf(x - estrada_x(-28.0)) < 2.0:
			continue
		Pecas._pinheiro(self, Vector3(x, 0, -28.0 - (k % 3) * 1.4), 2.4 + (k % 4) * 0.35)


func _luzes() -> void:
	var lua := DirectionalLight3D.new()
	lua.light_color = Color("#a9c0d2")
	lua.light_energy = 0.7
	lua.light_volumetric_fog_energy = 2.2
	lua.shadow_enabled = true
	add_child(lua)
	lua.basis = Basis.looking_at(Vector3(0.6, -0.55, 0.45).normalized(), Vector3.UP)
	# o facho de luz que rasga a Bruma (de cima, à esquerda)
	var facho := SpotLight3D.new()
	facho.light_color = Color("#d6e4f0")
	facho.light_energy = 6.0
	facho.light_volumetric_fog_energy = 9.0
	facho.spot_range = 40.0
	facho.spot_angle = 9.0
	facho.spot_attenuation = 0.6
	facho.shadow_enabled = true
	add_child(facho)
	facho.position = Vector3(-10.0, 22.0, -4.0)
	facho.look_at(Vector3(-3.0, 0.0, -7.0), Vector3.UP)


func _nevoa() -> void:
	var ruido := NoiseTexture3D.new()
	ruido.width = 64
	ruido.height = 64
	ruido.depth = 64
	ruido.seamless = true
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.035
	n.fractal_octaves = 3
	ruido.noise = n
	for v in [[Vector3(0, 0.4, -14), Vector3(50, 1.4, 34), 0.9, Color("#7d8f99")],
			[Vector3(0, 0.15, 2), Vector3(30, 0.6, 14), 0.5, Color("#8a9ba3")]]:
		var fv := FogVolume.new()
		fv.size = v[1]
		fv.position = v[0]
		var m := ShaderMaterial.new()
		m.shader = Tabuleiro.SHADER_NEVOA
		m.set_shader_parameter("densidade", v[2])
		m.set_shader_parameter("escala", 0.16)
		m.set_shader_parameter("queda_altura", 1.2)
		m.set_shader_parameter("corte", 0.45)
		m.set_shader_parameter("cor", v[3])
		m.set_shader_parameter("borda", 2.0)
		m.set_shader_parameter("vento", Vector3(0.25, 0.0, 0.08))
		m.set_shader_parameter("ruido", ruido)
		fv.material = m
		add_child(fv)
