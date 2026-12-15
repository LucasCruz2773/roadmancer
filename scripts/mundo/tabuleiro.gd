class_name Tabuleiro
extends Node3D
## O diorama (GDD, "Direção de arte"): a ilha quadrada de pedra flutuando na Bruma, o laço de 16 casas
## iguais e numeradas em volta da Fogueira, a estrada que a caravana percorre e a luz quente contra a
## Bruma fria. Tudo montado por código com o Kit (peças low-poly e texturas em pixel art).
##
## Grade 5x5: as 16 casas da borda formam o laço (1 no canto de cima à esquerda, sentido horário, como no
## diagrama do GDD) e o miolo 3x3 é a praça da Fogueira, um pouco mais baixa. A estrada corre pela beira de
## dentro das casas, colada na praça; cada carta monta o seu diorama no lote de fora (Pecas).
##
## A partida (scripts/partida.gd) pergunta onde está cada casa na tela, qual casa está sob o mouse, e manda
## o tabuleiro reagir: pôr carta (pop-up), disparar (pulo de 6 px, estrada acesa, número subindo), devorar.

const TAM := 2.0
const FOLGA := 0.05
const ESTRADA := 3.3125 ## meia-largura do quadrado da estrada (o caminho da caravana)
const ESTRADA_DE := 0.40 ## a faixa da estrada vai de 0,40 a 0,975 do centro da casa, para dentro
const ESTRADA_ATE := 0.975
const LOTE := -0.29 ## centro do lote da peça, para fora
const PRACA_Y := -0.22
## (linha, coluna) de cada casa no laço, da casa 1 à 16
const POS := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4), Vector2i(1, 4),
	Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0),
	Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0)]
const CORES_EDICAO := {"dourada": Color("#f0c64a"), "encantada": Color("#b07cf0"), "estelar": Color("#9fe8ff"),
	"amaldicoada": Color("#7a3c9f")}
const FONTE_NUMEROS := preload("res://assets/ui/fonte_negrito.fnt")
const FONTE := preload("res://assets/ui/fonte_pixel.fnt")
const SHADER_NEVOA := preload("res://shaders/bruma_volume.gdshader")

var camera: CameraDiorama
var fogueira: Fogueira
var caravana: Caravana
var ambiente: Environment
var lua: DirectionalLight3D

var _casas: Array[Node3D] = []
var _pecas: Array[Node3D] = []
var _ids: Array[String] = []
var _estradas: Array[MeshInstance3D] = []
var _mat_estrada: Array[StandardMaterial3D] = []
var _niveis: Array[int] = []
var _calor: Array[float] = [] ## brilho de descanso da estrada (sobe com as passagens)
var _lampioes: Array[Node3D] = []
var _numeros: Array[Label3D] = []
var _molduras: Array[Node3D] = []
var _validas: Array[Node3D] = []
var _domos: Array[Node3D] = []
var _auras: Array[Node3D] = []
var _nevoas: Array[ShaderMaterial] = [] ## os volumes da Bruma (mar embaixo, borda, chão)
var _densidades: Array[float] = []
var _ruido: NoiseTexture3D
var _realce := -1
var _mat_valida: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	_ambiente()
	_luzes()
	_ilha()
	_praca()
	for i in 16:
		_criar_casa(i)
	_bruma()
	_ruinas()
	fogueira = Fogueira.new()
	fogueira.name = "Fogueira"
	fogueira.position = Vector3(0, PRACA_Y, 0)
	add_child(fogueira)
	add_child(Particulas.vagalumes(Vector3(0, 0.7, 0), Vector3(10, 1.0, 10), 26))
	_criaturas_da_bruma()
	caravana = Caravana.new()
	caravana.name = "Caravana"
	add_child(caravana)
	caravana.tabuleiro = self
	caravana.estacionar()
	camera = CameraDiorama.new()
	camera.name = "Camera"
	add_child(camera)


func _process(delta: float) -> void:
	_t += delta
	_animar_olhos()
	if _mat_valida:
		var a := 0.45 + 0.25 * sin(_t * 5.0) # a moldura das casas que servem respira
		_mat_valida.albedo_color.a = a


# ======================================================================
# geometria do laço
# ======================================================================

func centro_casa(i: int) -> Vector3:
	var p: Vector2i = POS[i]
	return Vector3((p.y - 2) * TAM, 0.0, (p.x - 2) * TAM)


func eh_quina(i: int) -> bool:
	return i % 4 == 0


## Direção da viagem no lado da casa (na quina, a de saída).
func frente(i: int) -> Vector3:
	match i / 4:
		0: return Vector3.RIGHT if i != 0 else Vector3.RIGHT
		1: return Vector3.BACK
		2: return Vector3.LEFT
		_: return Vector3.FORWARD


## Para dentro (rumo à praça), visto do lado da casa.
func interno(i: int) -> Vector3:
	match i / 4:
		0: return Vector3.BACK
		1: return Vector3.LEFT
		2: return Vector3.FORWARD
		_: return Vector3.RIGHT


## Onde a caravana para em cima da casa (o meio da estrada; na quina, a curva).
func ponto_estrada(i: int) -> Vector3:
	var c := centro_casa(i)
	return Vector3(clampf(c.x, -ESTRADA, ESTRADA), 0.0, clampf(c.z, -ESTRADA, ESTRADA))


## Onde a caravana descansa entre as voltas: na estrada, entre a casa 16 e a casa 1.
func ponto_partida() -> Vector3:
	return (ponto_estrada(15) + ponto_estrada(0)) * 0.5


func _base_lote(i: int) -> Transform3D:
	var f := frente(i)
	var n := interno(i)
	var b := Basis(f, Vector3.UP, n)
	if eh_quina(i):
		return Transform3D(b.scaled(Vector3.ONE * 0.7), (f + n) * LOTE)
	return Transform3D(b, n * LOTE)


# ======================================================================
# montagem
# ======================================================================

func _ambiente() -> void:
	var we := WorldEnvironment.new()
	we.name = "Ambiente"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070c0f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5a7080")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.2
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.6
	# a Bruma: névoa volumétrica (a luz da lua e da Fogueira vira facho dentro dela)
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color("#7f8f97")
	env.volumetric_fog_emission = Color("#05090b")
	env.volumetric_fog_emission_energy = 1.0
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 72.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.18
	env.volumetric_fog_temporal_reprojection_enabled = true
	# gradação dark fantasy: sombras puxadas para o azul-petróleo, luzes para o âmbar, pouca saturação
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.86
	env.adjustment_contrast = 1.1
	env.adjustment_color_correction = Tabuleiro.gradacao()
	we.environment = env
	add_child(we)
	ambiente = env


static func gradacao() -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.05, 0.065))
	g.add_point(0.32, Color(0.22, 0.31, 0.34))
	g.add_point(0.68, Color(0.69, 0.67, 0.6))
	g.set_color(g.get_point_count() - 1, Color(1.0, 0.95, 0.84))
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t


func _luzes() -> void:
	lua = DirectionalLight3D.new()
	lua.name = "Lua"
	lua.light_color = Color("#a9c0d2")
	lua.light_energy = 0.8
	lua.light_volumetric_fog_energy = 3.0
	lua.shadow_enabled = true
	lua.shadow_bias = 0.04
	lua.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	lua.directional_shadow_max_distance = 70.0
	add_child(lua)
	# a luz fria entra pela esquerda, de cima e de trás: os fachos cruzam a ilha na diagonal
	lua.basis = Basis.looking_at(Vector3(0.78, -0.6, 0.18).normalized(), Vector3.UP)


func _ilha() -> void:
	var rocha := Kit.mat("rocha")
	var escura := Kit.mat("rocha", Color(0.78, 0.74, 0.86))
	Kit.caixa(self, Vector3(11.2, 0.64, 11.2), Vector3(0, -1.12, 0), rocha)
	# a ilha afina para baixo em degraus de pedra (desenhados um a um, sem sorteio)
	var camadas := [
		[Vector3(10.4, 0.8, 10.6), Vector3(0.15, -1.92, -0.1), 0.0],
		[Vector3(9.0, 0.9, 9.3), Vector3(-0.2, -2.82, 0.25), 0.1],
		[Vector3(7.0, 0.9, 7.4), Vector3(0.3, -3.72, 0.05), -0.08],
		[Vector3(4.8, 0.9, 5.0), Vector3(-0.1, -4.62, -0.2), 0.16],
		[Vector3(2.6, 0.8, 2.4), Vector3(0.2, -5.42, 0.1), -0.12],
	]
	for c in camadas:
		Kit.caixa(self, c[0], c[1], escura, Vector3(0, c[2], 0))
	# pedras penduradas embaixo
	for p in [Vector3(2.2, -5.0, 1.0), Vector3(-1.8, -5.4, -0.6), Vector3(0.4, -6.0, 0.2)]:
		Kit.cone(self, 0.7, 1.4, p, escura, 5, Vector3(PI, 0.4, 0))


func _praca() -> void:
	Kit.caixa(self, Vector3(5.96, 0.26, 5.96), Vector3(0, -0.48, 0), Kit.mat("praca"))
	# lanternas nas quatro quinas da praça (o âmbar em volta da Fogueira) e pedras caídas entre elas
	var quinas := [Vector3(-2.55, 0, -2.55), Vector3(2.55, 0, -2.55), Vector3(2.55, 0, 2.55), Vector3(-2.55, 0, 2.55)]
	var pedra := Kit.mat("pedra_parede")
	for k in 4:
		var base: Vector3 = quinas[k] + Vector3(0, PRACA_Y, 0)
		var poste := Pecas.poste_lanterna(self, base, 1.0, 0.8)
		poste.rotation.y = -PI * 0.25 - k * PI * 0.5
		Kit.caixa(self, Vector3(0.34, 0.16, 0.24), base + Vector3(0.25 if k % 2 == 0 else -0.25, 0, 0.12), pedra,
			Vector3(0, 0.4 * k, 0))


func _criar_casa(i: int) -> void:
	var casa := Node3D.new()
	casa.name = "Casa%02d" % (i + 1)
	casa.position = centro_casa(i)
	add_child(casa)
	_casas.append(casa)
	var lado := TAM - FOLGA
	Kit.caixa(casa, Vector3(lado - 0.02, 0.4, lado - 0.02), Vector3(0, -0.48, 0), Kit.mat("terra_lado"))
	Kit.caixa(casa, Vector3(lado, 0.08, lado), Vector3(0, -0.08, 0), Kit.mat("grama"))
	# a estrada (a faixa de dentro; na quina, o quadradinho da curva)
	var f := frente(i)
	var n := interno(i)
	var meio := (ESTRADA_DE + ESTRADA_ATE) * 0.5
	var larg := ESTRADA_ATE - ESTRADA_DE
	var tam: Vector3
	var centro: Vector3
	if eh_quina(i):
		centro = (f + n) * meio
		tam = Vector3(larg, 0.024, larg)
	else:
		centro = n * meio
		var ao_longo := (lado - 0.01) * f.abs() + larg * n.abs()
		tam = Vector3(ao_longo.x, 0.024, ao_longo.z)
	var m := Kit.mat("terra").duplicate() as StandardMaterial3D
	m.emission_enabled = true
	m.emission = Color("#ff9a45")
	m.emission_energy_multiplier = 0.0
	var est := Kit.bloco(casa, tam, centro, m)
	est.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_estradas.append(est)
	_mat_estrada.append(m)
	_niveis.append(0)
	_calor.append(0.0)
	_lampioes.append(null)
	# número da casa, na beira da estrada
	var num := Label3D.new()
	num.text = str(i + 1)
	num.font = FONTE
	num.font_size = 10
	num.pixel_size = Kit.PIXEL
	num.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	num.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	num.modulate = Color("#f2e6cc")
	num.outline_size = 0
	num.no_depth_test = true
	num.render_priority = 3
	num.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	num.position = (f * -0.8 + n * 0.22) if not eh_quina(i) else (f * 0.15 + n * 0.22)
	num.position.y = 0.12
	num.visible = false # o tabuleiro fica limpo: o número aparece com o mouse em cima
	casa.add_child(num)
	_numeros.append(num)
	var sombra := num.duplicate() as Label3D
	sombra.modulate = Color("#1c1520")
	sombra.offset = Vector2(1, -1)
	sombra.render_priority = 2
	num.add_child(sombra)
	sombra.position = Vector3.ZERO
	# moldura de realce (mouse em cima) e brilho de "pode pôr aqui"
	var moldura := Node3D.new()
	moldura.visible = false
	casa.add_child(moldura)
	var ouro := Kit.luz_mat(Color("#ffe08a"), 2.5)
	for k in 4:
		var horizontal := k < 2
		var s := -1.0 if k % 2 == 0 else 1.0
		var t := Vector3(lado + 0.06, 0.05, 0.05) if horizontal else Vector3(0.05, 0.05, lado + 0.06)
		var c := Vector3(0, 0.0, s * (lado * 0.5 + 0.02)) if horizontal else Vector3(s * (lado * 0.5 + 0.02), 0.0, 0)
		Kit.bloco(moldura, t, c, ouro).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_molduras.append(moldura)
	if _mat_valida == null:
		_mat_valida = StandardMaterial3D.new()
		_mat_valida.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_valida.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_valida.albedo_color = Color(1.0, 0.85, 0.45, 0.3)
	# "pode pôr aqui": só uma moldura fina na beira da casa (encher a casa de cor deixava o tabuleiro amarelo)
	var valida := Node3D.new()
	valida.position = Vector3(0, 0.035, 0)
	casa.add_child(valida)
	var m_lado := lado - 0.16
	for k in 4:
		var horizontal := k < 2
		var sinal := -1.0 if k % 2 == 0 else 1.0
		var tam_b := Vector3(m_lado, 0.012, 0.04) if horizontal else Vector3(0.04, 0.012, m_lado)
		var pos_b := Vector3(0, 0, sinal * m_lado * 0.5) if horizontal else Vector3(sinal * m_lado * 0.5, 0, 0)
		var barra := Kit.bloco(valida, tam_b, pos_b, _mat_valida)
		barra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	valida.visible = false
	_validas.append(valida)
	_domos.append(null)
	_auras.append(null)
	_pecas.append(null)
	_ids.append("?")


func _bruma() -> void:
	_ruido = NoiseTexture3D.new()
	_ruido.width = 64
	_ruido.height = 64
	_ruido.depth = 64
	_ruido.seamless = true
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.035
	n.fractal_octaves = 3
	_ruido.noise = n
	# o mar de névoa embaixo da ilha, os rolos que sobem pela borda e os fiapos rente ao chão
	_volume_de_nevoa(Vector3(0, -7.0, 0), Vector3(90, 9, 90), 1.5, 0.05, 0.16, 0.42, Color("#5d6e78"))
	_volume_de_nevoa(Vector3(0, -2.0, 0), Vector3(34, 4.6, 34), 1.0, 0.13, 0.5, 0.5, Color("#6d7e88"))
	_volume_de_nevoa(Vector3(0, 0.3, 0), Vector3(14, 1.0, 14), 0.3, 0.3, 2.4, 0.56, Color("#8a9ba3"))


func _volume_de_nevoa(centro: Vector3, tam: Vector3, densidade: float, escala: float, queda: float, corte: float,
		cor: Color) -> FogVolume:
	var v := FogVolume.new()
	v.size = tam
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	v.position = centro
	var m := ShaderMaterial.new()
	m.shader = SHADER_NEVOA
	m.set_shader_parameter("densidade", densidade)
	m.set_shader_parameter("escala", escala)
	m.set_shader_parameter("queda_altura", queda)
	m.set_shader_parameter("corte", corte)
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("borda", minf(2.5, tam.y * 0.45))
	m.set_shader_parameter("ruido", _ruido)
	v.material = m
	add_child(v)
	_nevoas.append(m)
	_densidades.append(densidade)
	return v


func _ruinas() -> void:
	# ilhotas de pedra com ruínas em volta, a 60° umas das outras, afundando na Bruma
	var pedra := Kit.mat("pedra_parede")
	var rocha := Kit.mat("rocha")
	for k in 6:
		var a := deg_to_rad(15.0 + k * 60.0)
		var r := 15.5 if k % 2 == 0 else 18.0
		var base := Vector3(cos(a) * r, -2.4 - 0.7 * (k % 3), sin(a) * r)
		var ilhota := Node3D.new()
		ilhota.position = base
		ilhota.rotation.y = -a
		add_child(ilhota)
		Kit.cilindro(ilhota, 1.3, 0.5, 1.6, Vector3(0, -1.6, 0), rocha, 6)
		Kit.cilindro(ilhota, 1.4, 1.4, 0.2, Vector3(0, -0.2, 0), rocha, 6)
		match k % 3:
			0:
				for x in [-0.6, 0.6]:
					Kit.caixa(ilhota, Vector3(0.36, 1.6, 0.36), Vector3(x, 0, 0), pedra)
				Kit.caixa(ilhota, Vector3(1.6, 0.3, 0.4), Vector3(0, 1.6, 0), pedra)
			1:
				for j in 3:
					Kit.caixa(ilhota, Vector3(0.32, 1.3 - j * 0.35, 0.32), Vector3(-0.6 + j * 0.6, 0, 0), pedra)
			2:
				Pecas.arvore_seca(ilhota, Vector3.ZERO, 1.6, 0.8)
		Kit.sem_sombra(ilhota)
	# a borda de pedra da própria ilha: árvores secas nas quinas, muros caídos nos lados (lugares escolhidos)
	var quinas := [Vector3(-5.25, 0, -5.25), Vector3(5.25, 0, -5.25), Vector3(5.25, 0, 5.25), Vector3(-5.25, 0, 5.25)]
	for k in 4:
		var q: Vector3 = quinas[k] + Vector3(0, -0.8, 0)
		Pecas.arvore_seca(self, q, 1.25 if k % 2 == 0 else 1.05, k * 1.3)
	for k in 4:
		var lado := Vector3([0.0, 5.3, 0.0, -5.3][k], -0.8, [-5.3, 0.0, 5.3, 0.0][k])
		var ao_longo := Vector3(1, 0, 0) if k % 2 == 0 else Vector3(0, 0, 1)
		var muro := Node3D.new()
		muro.position = lado + ao_longo * (1.6 if k < 2 else -1.6)
		muro.rotation.y = 0.0 if k % 2 == 0 else PI * 0.5
		add_child(muro)
		for j in 3:
			Kit.caixa(muro, Vector3(0.5, 0.55 - j * 0.15, 0.22), Vector3(-0.5 + j * 0.5, 0, 0), pedra)
		Kit.caixa(muro, Vector3(0.3, 0.2, 0.22), Vector3(0.9, 0, 0.1), pedra, Vector3(0, 0.4, 0.2))


# ======================================================================
# o que a partida manda
# ======================================================================

## Mostra a casa como ela está (carta, edição, devorada, nível da estrada). Sem animação.
func mostrar(i: int, casa: Casa) -> void:
	var id := casa.id_efetivo()
	if casa.cinzas:
		id = "#cinzas"
	if id != _ids[i]:
		if _pecas[i]:
			_pecas[i].queue_free()
		var peca: Node3D
		if id == "#cinzas":
			peca = _peca_cinzas()
		else:
			peca = Pecas.construir(id)
		peca.transform = _base_lote(i)
		_casas[i].add_child(peca)
		_pecas[i] = peca
		_ids[i] = id
	_mostrar_devorada(i, casa.devorada)
	_mostrar_edicao(i, casa.edicao() if not casa.vazia() else "")
	_mostrar_nivel(i, casa.nivel_estrada(), casa.passagens)


func mostrar_tudo(estrada: Array[Casa]) -> void:
	for i in estrada.size():
		mostrar(i, estrada[i])


func _peca_cinzas() -> Node3D:
	var r := Node3D.new()
	Kit.caixa(r, Vector3(1.6, 0.02, 1.1), Vector3(0, 0, 0), Kit.mat("cinzas"))
	for k in 3:
		var t := Kit.cilindro(r, 0.05, 0.04, 0.5, Vector3(-0.5 + k * 0.5, 0.02, -0.2 + 0.15 * k), Kit.mat("casca", Color(0.3, 0.28, 0.27)), 5)
		t.rotation = Vector3(0, 0.6 * k, PI * 0.5)
	return r


func _mostrar_nivel(i: int, nivel: int, passagens: int) -> void:
	if nivel != _niveis[i]:
		_niveis[i] = nivel
		var tex: String = ["terra", "calcada", "estrada_real"][nivel]
		_mat_estrada[i].albedo_texture = load(Kit.TEX + tex + ".png")
		if nivel >= 2 and _lampioes[i] == null and not eh_quina(i):
			var l := Node3D.new()
			l.position = frente(i) * 0.82 + interno(i) * 0.36
			_casas[i].add_child(l)
			Pecas._lampiao(l, Vector3.ZERO, 0, true)
			_lampioes[i] = l
	# quanto mais percorrida, mais quente a estrada fica (GDD, "Luz quente contra Bruma fria")
	_calor[i] = minf(0.06 * passagens, 0.35)
	_mat_estrada[i].emission_energy_multiplier = _calor[i]


func _mostrar_devorada(i: int, devorada: bool) -> void:
	if devorada and _domos[i] == null:
		var v := FogVolume.new()
		v.name = "Devorada"
		v.size = Vector3(2.1, 1.8, 2.1)
		v.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		v.position = Vector3(0, 0.4, 0)
		var m := ShaderMaterial.new()
		m.shader = SHADER_NEVOA
		m.set_shader_parameter("densidade", 2.4)
		m.set_shader_parameter("escala", 0.6)
		m.set_shader_parameter("queda_altura", 0.4)
		m.set_shader_parameter("corte", 0.22)
		m.set_shader_parameter("cor", Color("#7d8f99"))
		m.set_shader_parameter("borda", 0.5)
		m.set_shader_parameter("vento", Vector3(0.12, 0.05, 0.06))
		m.set_shader_parameter("ruido", _ruido)
		v.material = m
		_casas[i].add_child(v)
		_domos[i] = v
		# o chão morto (cinza escura rachada, tocos) embaixo do domo: o terreno que a Bruma destruiu
		var base := _base_lote(i)
		var morto := Node3D.new()
		morto.name = "ChaoMorto"
		morto.transform = Transform3D(base.basis, base.origin - v.position)
		v.add_child(morto)
		var cinza := Kit.mat("cinzas", Color(0.42, 0.4, 0.48))
		Kit.caixa(morto, Vector3(1.8, 0.03, 1.2), Vector3(0, 0.005, 0), cinza)
		var racha := Kit.mat("rocha", Color(0.16, 0.15, 0.2))
		for r in [[Vector3(-0.4, 0.02, -0.1), 0.5], [Vector3(0.3, 0.02, 0.2), -0.7], [Vector3(0.05, 0.02, -0.35), 1.2]]:
			Kit.caixa(morto, Vector3(0.55, 0.012, 0.04), r[0], racha, Vector3(0, r[1], 0))
		for k in 2:
			Kit.cilindro(morto, 0.06, 0.05, 0.16, Vector3(-0.55 + k * 1.1, 0.03, 0.25 - k * 0.5), Kit.mat("casca", Color(0.22, 0.2, 0.22)), 5)
		# a névoa do domo fecha devagar
		m.set_shader_parameter("densidade", 0.0)
		create_tween().tween_method(func(x: float) -> void: m.set_shader_parameter("densidade", x), 0.0, 3.4, 0.9)
		if _pecas[i]:
			_pecas[i].visible = false
	elif not devorada and _domos[i] != null:
		_domos[i].queue_free()
		_domos[i] = null
		if _pecas[i]:
			_pecas[i].visible = true


func _mostrar_edicao(i: int, edicao: String) -> void:
	if _auras[i]:
		if String(_auras[i].get_meta("edicao")) == edicao:
			return
		_auras[i].queue_free()
		_auras[i] = null
	if edicao == "":
		return
	var c: Color = CORES_EDICAO[edicao]
	var a := Gira.new()
	a.velocidade = 0.6
	a.set_meta("edicao", edicao)
	a.position = interno(i) * LOTE
	var anel := Kit.toro(a, 0.82, 0.88, Vector3(0, 0.03, 0), Kit.luz_mat(c, 2.0))
	anel.scale = Vector3(1, 0.3, 1)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 4:
		var ang := k * TAU / 4.0
		Kit.bloco(a, Vector3(0.05, 0.05, 0.05), Vector3(cos(ang) * 0.85, 0.35 + 0.1 * (k % 2), sin(ang) * 0.85),
			Kit.luz_mat(c, 3.0), Vector3(0.7, 0, 0.7))
	Kit.luz(a, Vector3(0, 0.5, 0), c, 0.7, 1.8)
	_casas[i].add_child(a)
	_auras[i] = a


## A carta bate na casa e se desdobra em diorama (GDD: "em 0,4 s"). `arte`: a ilustração da carta, que
## aparece deitada na casa e some enquanto as dobras se levantam.
func popup(i: int, arte: Texture2D = null, cor := Color.WHITE) -> void:
	var peca := _pecas[i]
	if peca == null:
		return
	var casa := _casas[i]
	# a carta deitada na casa
	var carta := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.5)
	q.orientation = PlaneMesh.FACE_Y
	carta.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_color = cor.lightened(0.3)
	if arte:
		m.albedo_texture = arte
		m.albedo_color = Color.WHITE
	carta.material_override = m
	carta.position = Vector3(0, 0.05, 0)
	carta.rotation.y = -atan2(camera.frente_no_chao().x, camera.frente_no_chao().z) if camera else 0.0
	carta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casa.add_child(carta)
	# impacto: a casa afunda e volta, um anel de poeira se abre
	var t0 := create_tween()
	t0.tween_property(casa, "position:y", -0.08, 0.05)
	t0.tween_property(casa, "position:y", 0.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anel(casa.global_position + Vector3(0, 0.06, 0), Color(0.95, 0.88, 0.7), 0.35, 1.25)
	Som.efeito("carta_bate")
	# as dobras deitadas
	var dobras := Kit.dobras_de(peca)
	for d in dobras:
		d.rotation.x = float(d.get_meta("lado")) * PI * 0.5
		d.scale = Vector3.ONE * 0.6
	await get_tree().create_timer(0.06).timeout
	Som.efeito("popup")
	var tc := create_tween()
	tc.tween_property(carta, "scale", Vector3(1.0, 1.0, 0.0), 0.16).set_ease(Tween.EASE_IN)
	tc.tween_callback(carta.queue_free)
	var ordens := {}
	for d in dobras:
		ordens[int(d.get_meta("ordem"))] = true
	var n_ordens := maxi(1, ordens.size())
	var passo := 0.18 / float(n_ordens)
	var ultima: Tween
	for d in dobras:
		var atraso := passo * float(ordens.keys().find(int(d.get_meta("ordem"))))
		var t := create_tween().set_parallel(true)
		t.tween_property(d, "rotation:x", 0.0, 0.2).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(d, "scale", Vector3.ONE, 0.2).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ultima = t
	if ultima:
		await ultima.finished


func _anel(pos: Vector3, c: Color, de: float, ate: float, duracao := 0.35) -> void:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.88
	t.outer_radius = 1.0
	t.rings = 24
	t.ring_segments = 4
	mi.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = Vector3(de, 0.05, de)
	add_child(mi)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(ate, 0.05, ate), duracao).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, duracao)
	tw.chain().tween_callback(mi.queue_free)


## A casa dispara: pula 6 px, a estrada acende na cor do tipo e volta.
func pulsar(i: int, cor := Color("#ff9a45"), duracao := 0.18) -> void:
	var casa := _casas[i]
	var t := create_tween()
	t.tween_property(casa, "position:y", 6.0 * Kit.PIXEL, duracao * 0.35).set_ease(Tween.EASE_OUT)
	t.tween_property(casa, "position:y", 0.0, duracao * 0.65).set_ease(Tween.EASE_IN)
	var m := _mat_estrada[i]
	var base := _calor[i]
	m.emission = cor
	var t2 := create_tween()
	t2.tween_property(m, "emission_energy_multiplier", 2.2, duracao * 0.3)
	t2.tween_property(m, "emission_energy_multiplier", base, duracao * 2.0)
	t2.tween_callback(func() -> void: m.emission = Color("#ff9a45"))


## Número que sobe da casa ("+9" em âmbar, "×2" em vermelho...).
func numero(i: int, texto: String, cor: Color, grande := false, altura := 1.0) -> void:
	var p := centro_casa(i) + Vector3(0, altura, 0) if i >= 0 else Vector3(0, 2.4, 0)
	numero_em(p, texto, cor, grande)


func numero_em(p: Vector3, texto: String, cor: Color, grande := false) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = FONTE_NUMEROS
	l.font_size = 20 if grande else 10
	l.pixel_size = Kit.PIXEL
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.no_depth_test = true
	l.render_priority = 10
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.modulate = cor
	l.position = p
	add_child(l)
	var s := l.duplicate() as Label3D
	s.modulate = Color("#1c1520")
	s.render_priority = 9
	s.offset = Vector2(1, -1)
	l.add_child(s)
	s.position = Vector3.ZERO
	var t := create_tween()
	t.tween_property(l, "position:y", p.y + 0.55, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_interval(0.25)
	t.tween_callback(l.queue_free)


func realcar(i: int) -> void:
	if i == _realce:
		return
	if _realce >= 0:
		_molduras[_realce].visible = false
		var c0 := _casas[_realce]
		create_tween().tween_property(c0, "position:y", 0.0, 0.08)
	if _realce >= 0:
		_numeros[_realce].visible = false
	_realce = i
	if i >= 0:
		_molduras[i].visible = true
		_numeros[i].visible = true
		create_tween().tween_property(_casas[i], "position:y", 0.06, 0.08)


func marcar_validas(lista: Array, cor := Color(1.0, 0.85, 0.45)) -> void:
	_mat_valida.albedo_color = Color(cor.r, cor.g, cor.b, 0.3)
	for i in 16:
		_validas[i].visible = lista.has(i)


## A casa sob um ponto da tela do SubViewport (-1 se nenhuma). Testa a coluna de cada casa (a peça alta
## em cima dela também conta), e fica com a mais próxima da câmera.
func casa_em(ponto: Vector2) -> int:
	if camera == null:
		return -1
	var origem := camera.project_ray_origin(ponto)
	var dir := camera.project_ray_normal(ponto)
	var melhor := -1
	var dist := INF
	for i in 16:
		var c := centro_casa(i)
		var caixa := AABB(c + Vector3(-1.0, -0.4, -1.0), Vector3(2.0, 1.6, 2.0))
		var hit = caixa.intersects_ray(origem, dir)
		if hit != null:
			var d := origem.distance_to(hit)
			if d < dist:
				dist = d
				melhor = i
	return melhor


func posicao_na_tela(i: int, altura := 0.3) -> Vector2:
	return camera.unproject_position(centro_casa(i) + Vector3(0, altura, 0))


func posicao_da_peca(i: int) -> Vector3:
	return _casas[i].global_position + _base_lote(i).origin


# ======================================================================
# o terreno muda com as cartas (efeitos de ambiente)
# ======================================================================

var _molhadas := {} ## casa -> Node3D (a mancha molhada e as poças da Chuva Boa)


## O que acontece no terreno quando a carta cai (folhas, respingos, rachadura...). O Covil que abre
## treme a câmera e chega um pouco mais perto.
func efeito_ao_por(i: int, id: String) -> void:
	Efeitos.ao_por(self, posicao_da_peca(i), id)
	if Cartas.existe(id) and Cartas.tipo(id) == Cartas.Tipo.COVIL:
		camera.tremer(0.16)
		camera.soco(2.4)
		Som.efeito("devora", -6.0)


## A Chuva Boa: chove nas casas e o chão fica molhado (escuro, com poças que pegam a luz) até a Etapa acabar.
func molhar(i: int) -> void:
	var pos := posicao_da_peca(i)
	Efeitos.chuva(self, pos, Vector3(0.95, 0.1, 0.65), 2.4)
	if _molhadas.has(i):
		return
	var raiz := Node3D.new()
	raiz.transform = _base_lote(i)
	_casas[i].add_child(raiz)
	var mancha := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.9, 1.3)
	q.orientation = PlaneMesh.FACE_Y
	mancha.mesh = q
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.03, 0.05, 0.07, 0.0)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.roughness = 0.12
	mm.metallic_specular = 0.9
	mancha.material_override = mm
	mancha.position = Vector3(0, 0.045, 0)
	mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mancha)
	create_tween().tween_property(mm, "albedo_color:a", 0.42, 1.8)
	# poças em lugares fixos do lote
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#16232c")
	pm.roughness = 0.02
	pm.metallic = 0.3
	pm.metallic_specular = 1.0
	for poca: Vector3 in [Vector3(-0.55, 0.05, -0.18), Vector3(0.38, 0.05, 0.22), Vector3(0.12, 0.05, -0.42)]:
		var c := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.2
		cil.bottom_radius = 0.2
		cil.height = 0.006
		cil.radial_segments = 10
		c.mesh = cil
		c.material_override = pm
		c.position = poca
		c.scale = Vector3(0.01, 1, 0.01)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(c)
		create_tween().tween_property(c, "scale", Vector3(1.2, 1, 0.75), 1.6).set_delay(0.6)
	_molhadas[i] = raiz


func secar_tudo() -> void:
	for i in _molhadas:
		var n: Node3D = _molhadas[i]
		if is_instance_valid(n):
			n.queue_free()
	_molhadas.clear()


## A Queimada: fogo, brasa e fumaça na casa.
func queimar(i: int) -> void:
	var pos := posicao_da_peca(i)
	Efeitos.brasas(self, pos, 1.6)
	Efeitos.faiscas(self, pos, Color("#ff8a3a"), 30)
	camera.tremer(0.08)


## O Desbravar: um vento varre a névoa da casa.
func varrer_nevoa(i: int) -> void:
	var pos := posicao_da_peca(i)
	Efeitos.vento(self, pos - camera.direita_no_chao() * 0.8, camera.direita_no_chao())
	Efeitos.baforada(self, pos, 1.4)


## Brilho e faíscas na cor da edição (Douração, Encanto, Pó de Estrela) e nos ecos.
func encantar(i: int, cor: Color) -> void:
	Efeitos.faiscas(self, posicao_da_peca(i), cor, 34)
	_anel(posicao_da_peca(i) + Vector3(0, 0.1, 0), cor, 0.3, 1.6, 0.5)


## Olhos que aparecem na Bruma em volta da ilha, piscam e somem (em lugares e horários fixos).
var _olhos: Array[Node3D] = []


func _criaturas_da_bruma() -> void:
	var cores := [Color("#ff5a2a"), Color("#ffd23f"), Color("#9fe8ff"), Color("#ff5a2a"), Color("#c8a0ff"),
		Color("#ffd23f")]
	for k in 6:
		var ang := deg_to_rad([28.0, 92.0, 148.0, 207.0, 262.0, 329.0][k])
		var raio := 9.2 + float(k % 3) * 0.9
		var par := Node3D.new()
		par.position = Vector3(cos(ang) * raio, -1.35 - float(k % 2) * 0.5, sin(ang) * raio)
		par.set_meta("fase", k * 2.7)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(cores[k] * 3.0, 0.0)
		m.no_depth_test = false
		for lado in [-1.0, 1.0]:
			var olho := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.09, 0.06)
			olho.mesh = q
			olho.material_override = m
			olho.position = Vector3(0, 0, 0)
			olho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			par.add_child(olho)
			olho.set_meta("lado", lado)
		par.set_meta("mat", m)
		add_child(par)
		_olhos.append(par)


func _animar_olhos() -> void:
	var dir := camera.direita_no_chao() if camera else Vector3.RIGHT
	for par in _olhos:
		var t := fmod(_t + float(par.get_meta("fase")), 16.0)
		var a := 0.0
		if t < 1.2:
			a = t / 1.2
		elif t < 4.5:
			a = 1.0
		elif t < 5.8:
			a = 1.0 - (t - 4.5) / 1.3
		if t > 2.6 and t < 2.75:
			a = 0.0 # piscou
		var m: StandardMaterial3D = par.get_meta("mat")
		m.albedo_color.a = a
		for olho in par.get_children():
			(olho as Node3D).position = dir * 0.11 * float(olho.get_meta("lado"))


## A Bruma recua: uma onda de luz varre o tabuleiro e empurra a névoa (GDD, "Especificação de impacto").
func bruma_recua() -> void:
	_anel(Vector3(0, 0.15, 0), Color(1.0, 0.86, 0.55, 0.9), 1.0, 16.0, 1.3)
	var t := create_tween()
	t.tween_method(_nevoa_forca, 1.0, 0.25, 0.9).set_ease(Tween.EASE_OUT)
	t.tween_method(_nevoa_forca, 0.25, 1.0, 2.6).set_ease(Tween.EASE_IN_OUT)
	var t2 := create_tween()
	t2.tween_method(_nevoa_calor, 0.0, 1.0, 0.4)
	t2.tween_method(_nevoa_calor, 1.0, 0.0, 1.8)


func bruma_avanca(casa := -1) -> void:
	# a névoa engrossa e a onda de névoa vem da borda da ilha, fechando sobre a casa que a Bruma vai engolir
	# (ou varrendo a ilha até o meio, se ela não engole nenhuma); o chão treme
	var t := create_tween()
	t.tween_method(_nevoa_forca, 1.0, 2.3, 0.7)
	t.tween_method(_nevoa_forca, 2.3, 1.0, 2.6)
	camera.tremer(0.08)
	var alvo := centro_casa(casa) if casa >= 0 else Vector3.ZERO
	Efeitos.onda_de_bruma(self, alvo, 6.6, 0.5 if casa >= 0 else 2.6, 1.2)
	if casa < 0:
		await get_tree().create_timer(1.0).timeout
		return
	_anel(alvo + Vector3(0, 0.1, 0), Color(0.6, 0.7, 0.78, 0.9), 2.0, 0.4, 0.6)
	await get_tree().create_timer(1.0).timeout
	await _desmoronar(casa)


## A casa engolida: o terreno treme, racha, afunda e se desfaz em pedaços escuros que a névoa leva. Depois,
## `mostrar` põe o domo de névoa e o chão morto no lugar.
func _desmoronar(i: int) -> void:
	var p: Node3D = _pecas[i]
	var centro := posicao_da_peca(i)
	camera.tremer(0.16)
	Efeitos.rachadura(self, centro)
	Efeitos.destrocos(self, centro)
	if p == null or not p.visible:
		await get_tree().create_timer(0.7).timeout
		return
	var orig := p.transform
	var treme := create_tween()
	for k in 8:
		var lado := Vector3(0.05 if k % 2 == 0 else -0.05, 0, 0.03 if k % 3 == 0 else -0.03)
		treme.tween_property(p, "position", orig.origin + lado, 0.04)
	var t := create_tween().set_parallel()
	t.tween_property(p, "position:y", orig.origin.y - 0.9, 0.85).set_delay(0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(p, "scale:y", 0.05, 0.85).set_delay(0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	treme.kill()
	p.visible = false
	p.transform = orig


## Multiplica a densidade de todos os volumes da Bruma (1 = normal).
func _nevoa_forca(f: float) -> void:
	for k in _nevoas.size():
		_nevoas[k].set_shader_parameter("densidade", _densidades[k] * f)
	if ambiente:
		ambiente.volumetric_fog_density = 0.006 * f


## A névoa esquenta (a onda de luz quando a Bruma recua).
func _nevoa_calor(f: float) -> void:
	for m in _nevoas:
		m.set_shader_parameter("brilho", Color(0.55, 0.34, 0.12) * f * 0.6)
