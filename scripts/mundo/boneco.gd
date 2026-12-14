class_name Boneco
extends Node3D
## Personagens e monstros em 3D low-poly (a escolta, o cavalo, o lobo, o goblin, o esqueleto, a harpia,
## o mímico e o dragão), com cara de pixel art: render pequeno, contorno de 1 pixel, luz em faixas (toon)
## e animação em degraus de 15 quadros por segundo (o mesmo truque do Dead Cells, que anima modelos 3D e
## mostra como pixel art).
##
## Cada boneco é um esqueleto de juntas (Node3D): quadril, joelho, ombro, cotovelo, pescoço, rabo...
## A animação é por poses, como o pixel art pose a pose: cada pose diz o ângulo de cada junta; o boneco
## corre até a pose com suavização (rápido nos golpes, macio no resto) e os ciclos (andar, respirar,
## balançar o rabo) somam por cima. Ações (aparar, golpear, saltar, comemorar) são sequências de poses
## com tempo marcado: antecipação, ação e assentamento (`_passos`).
##
## Frente = +X local (a carroça e a caravana também); a direita é +Z. Ângulo positivo em volta de Z:
## perna e braço (pendurados) vão para a frente; tronco, cabeça e pescoço (para cima) vão para trás;
## o corpo dos quadrúpedes empina. A origem fica nos pés.

signal acao_terminou(nome: String)

const QUADROS := 15.0 ## a pose avança em degraus (quadros por segundo), como animação de pixel art
const COR_APARO := Color(1.0, 0.86, 0.5)
const COR_DOR := Color(1.0, 0.42, 0.32)

var tipo := ""
var ossos := {} ## nome -> Node3D
var andando := false
var ritmo := 1.0 ## multiplica a velocidade do ciclo de andar
var em_degraus := true
var repouso := "" ## pose segurada para onde o boneco volta depois de cada ação ("" = descanso normal)
var _alvo := {} ## nome -> Vector3 (rotação da pose)
var _alvo_y := 0.0 ## agacha/pula o corpo todo (metros)
var _y := 0.0
var _rigidez := 12.0
var _t := 0.0
var _acum := 0.0
var _acao := ""
var _vez := 0
var _segurando := false
var _mats: Array[StandardMaterial3D] = []
var _clarao := 0.0
var _clarao_aplicado := 0.0
var _cor_clarao := COR_APARO
var _peso_ciclo := 1.0 ## 0 durante uma ação que segura o corpo


static func criar(p_tipo: String, escala := 1.0) -> Boneco:
	var b := Boneco.new()
	b.tipo = p_tipo
	b.name = p_tipo.capitalize()
	match p_tipo:
		"escolta": b._humano({"pele": "d49c76", "roupa": "8e2a24", "metal": "8a929a", "metal2": "4f565d",
			"couro": "5a4232", "calca": "3a3a44", "ouro": "c9a24a"}, 1.0, "escolta")
		"goblin": b._humano({"pele": "6a8a3e", "roupa": "5a4232", "metal": "8a929a", "metal2": "4f565d",
			"couro": "3f2f24", "calca": "3a3328", "ouro": "e0c040"}, 0.72, "goblin")
		"esqueleto": b._humano({"pele": "b3ab93", "roupa": "2e2a33", "metal": "7a6a58", "metal2": "4a4038",
			"couro": "4a3c30", "calca": "b3ab93", "ouro": "9fe8ff"}, 0.95, "esqueleto")
		"mira": b._humano({"pele": "e0b08a", "roupa": "2f5a52", "metal": "8a929a", "metal2": "3d3a44",
			"couro": "6b4a30", "calca": "3a3344", "ouro": "d8b050"}, 0.95, "mira")
		"mercador": b._humano({"pele": "c8957a", "roupa": "4e2c52", "metal": "8a929a", "metal2": "3a3040",
			"couro": "5a4232", "calca": "2e2433", "ouro": "d8b050"}, 1.05, "mercador")
		"cavalo": b._quadrupede("cavalo")
		"lobo": b._quadrupede("lobo")
		"dragao": b._quadrupede("dragao")
		"harpia": b._harpia()
		"mimico": b._mimico()
	b._pose_base()
	b.scale = Vector3.ONE * escala
	return b


# ======================================================================
# peças
# ======================================================================

func _mat(hex: String, rug := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rug
	m.metallic_specular = 0.25
	# luz em faixas (toon) e um fio de luz na borda: lê como pixel art sombreado à mão
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.6
	m.emission_enabled = true
	m.emission = COR_APARO
	m.emission_energy_multiplier = 0.0
	_mats.append(m)
	return m


func _brilho(hex: String, energia := 3.0) -> StandardMaterial3D:
	return Kit.luz_mat(Color(hex), energia)


func _osso(nome: String, pai: Node3D, pos: Vector3) -> Node3D:
	var o := Node3D.new()
	o.name = nome
	o.position = pos
	pai.add_child(o)
	ossos[nome] = o
	_alvo[nome] = Vector3.ZERO
	return o


func _bloco(pai: Node3D, tam: Vector3, centro: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = m
	mi.position = centro
	mi.rotation = rot
	pai.add_child(mi)
	return mi


func _bola(pai: Node3D, raio: float, centro: Vector3, m: Material, escala := Vector3.ONE, seg := 8) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = seg
	s.rings = maxi(3, seg / 2)
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = m
	mi.position = centro
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _tubo(pai: Node3D, r0: float, r1: float, alt: float, base: Vector3, m: Material, lados := 6,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = alt
	c.radial_segments = lados
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.rotation = rot
	mi.position = base + mi.basis * Vector3(0, alt * 0.5, 0)
	pai.add_child(mi)
	return mi


## Membro de dois gomos pendurado para baixo a partir da junta (perna, braço).
func _membro(prefixo: String, pai: Node3D, raiz: Vector3, l1: float, l2: float, r: float, m1: Material,
		m2: Material, ponta: Material = null, ponta_tam := Vector3.ZERO) -> void:
	var j1 := _osso(prefixo, pai, raiz)
	_bloco(j1, Vector3(r * 2.0, l1, r * 2.0), Vector3(0, -l1 * 0.5, 0), m1)
	var j2 := _osso(prefixo + "_2", j1, Vector3(0, -l1, 0))
	_bloco(j2, Vector3(r * 1.8, l2, r * 1.8), Vector3(0, -l2 * 0.5, 0), m2)
	if ponta:
		_bloco(j2, ponta_tam, Vector3(ponta_tam.x * 0.25, -l2 - ponta_tam.y * 0.4, 0), ponta)


# ======================================================================
# humanoides (escolta, goblin, esqueleto)
# ======================================================================

func _humano(c: Dictionary, k: float, estilo: String) -> void:
	var pele := _mat(c["pele"])
	var roupa := _mat(c["roupa"])
	var metal := _mat(c["metal"], 0.45)
	var metal2 := _mat(c["metal2"], 0.55)
	var couro := _mat(c["couro"])
	var calca := _mat(c["calca"])
	var ouro := _mat(c["ouro"], 0.4)
	var osso := estilo == "esqueleto"
	var quadril_y := 0.36 * k
	var corpo := _osso("corpo", self, Vector3(0, quadril_y, 0))
	# pernas (o esqueleto tem ossos finos)
	var coxa := 0.18 * k
	var canela := 0.17 * k
	var r_perna := (0.022 if osso else 0.045) * k
	for lado: float in [-1.0, 1.0]:
		var n := "perna_e" if lado < 0 else "perna_d"
		_membro(n, self, Vector3(0, quadril_y, 0.07 * k * lado), coxa, canela, r_perna,
			pele if osso else calca, couro if estilo == "escolta" else calca,
			pele if osso else couro, (Vector3(0.09, 0.03, 0.05) if osso else Vector3(0.13, 0.05, 0.09)) * k)
	# tronco
	var peito := _osso("peito", corpo, Vector3(0, 0.0, 0))
	if osso:
		var sombra := _mat("6f6858")
		_bloco(peito, Vector3(0.03, 0.27, 0.03) * k, Vector3(-0.035 * k, 0.13 * k, 0), sombra) # coluna
		for j in 3:
			var y := (0.1 + j * 0.05) * k
			var w := (0.17 + (0.02 if j == 1 else 0.0)) * k
			for lado: float in [-1.0, 1.0]:
				_bloco(peito, Vector3(0.12, 0.022, 0.022) * k, Vector3(0.0, y, w * 0.5 * lado), pele)
			_bloco(peito, Vector3(0.022 * k, 0.022 * k, w), Vector3(0.055 * k, y, 0), pele)
		_bloco(peito, Vector3(0.025, 0.12, 0.025) * k, Vector3(0.06 * k, 0.15 * k, 0), pele) # esterno
		_bloco(peito, Vector3(0.09, 0.05, 0.17) * k, Vector3(0, -0.005 * k, 0), pele) # bacia
		_bloco(peito, Vector3(0.12, 0.13, 0.2) * k, Vector3(0.0, -0.05 * k, 0), roupa) # farrapo
		_bola(peito, 0.065 * k, Vector3(0, 0.23 * k, -0.12 * k), metal2, Vector3(1.1, 0.7, 1.0), 6) # ombreira
	else:
		_bloco(peito, Vector3(0.17, 0.25, 0.23) * k, Vector3(0, 0.125 * k, 0), metal2 if estilo == "escolta" else roupa)
		_bloco(peito, Vector3(0.19, 0.2, 0.15) * k, Vector3(0.012 * k, 0.1 * k, 0), roupa)
		_bloco(peito, Vector3(0.2, 0.04, 0.25) * k, Vector3(0, 0.02 * k, 0), couro)
		_bloco(peito, Vector3(0.03, 0.04, 0.05) * k, Vector3(0.1 * k, 0.02 * k, 0), ouro)
	if estilo == "escolta":
		for lado: float in [-1.0, 1.0]:
			_bola(peito, 0.07 * k, Vector3(0, 0.23 * k, 0.13 * k * lado), metal, Vector3(1.1, 0.7, 1.0), 6)
		var capa := _osso("capa", peito, Vector3(-0.09 * k, 0.24 * k, 0))
		_bloco(capa, Vector3(0.025, 0.36, 0.26) * k, Vector3(-0.01, -0.17 * k, 0), roupa)
	elif estilo == "mira":
		# a capa de viagem e o cinto com o estojo de mapas
		var capa := _osso("capa", peito, Vector3(-0.08 * k, 0.24 * k, 0))
		_bloco(capa, Vector3(0.03, 0.46, 0.28) * k, Vector3(-0.01, -0.22 * k, 0), roupa)
		_bloco(peito, Vector3(0.2, 0.05, 0.26) * k, Vector3(0, 0.24 * k, 0), roupa)
		_tubo(peito, 0.035 * k, 0.035 * k, 0.2 * k, Vector3(-0.1 * k, 0.0, 0.1 * k), couro, 6, Vector3(0.6, 0, 0))
	elif estilo == "mercador":
		# o manto comprido até o chão, a gola e a bolsa de moedas
		var capa := _osso("capa", peito, Vector3(-0.08 * k, 0.24 * k, 0))
		_bloco(capa, Vector3(0.03, 0.56, 0.3) * k, Vector3(-0.01, -0.27 * k, 0), roupa)
		_bloco(peito, Vector3(0.2, 0.06, 0.27) * k, Vector3(0, 0.24 * k, 0), metal2)
		_bola(peito, 0.06 * k, Vector3(0.09 * k, 0.02 * k, 0.09 * k), couro, Vector3(1.0, 1.1, 1.0), 6)
		_bloco(peito, Vector3(0.02, 0.02, 0.02) * k, Vector3(0.15 * k, 0.07 * k, 0.09 * k), ouro)
	# cabeça
	var pescoco := _osso("cabeca", peito, Vector3(0, 0.26 * k, 0))
	var cab := (0.15 if estilo == "goblin" else (0.11 if osso else 0.12)) * k
	_bola(pescoco, cab, Vector3(0.01, cab * 0.95, 0), pele, Vector3.ONE, 8)
	if osso:
		var olho := _brilho("#9fe8ff", 3.5)
		for lado: float in [-1.0, 1.0]:
			_bloco(pescoco, Vector3(0.02, 0.04, 0.04) * k, Vector3(cab * 0.9, cab * 1.0, cab * 0.4 * lado), _mat("120f14"))
			_bloco(pescoco, Vector3(0.022, 0.018, 0.018) * k, Vector3(cab * 0.94, cab * 1.0, cab * 0.4 * lado), olho)
		_bloco(pescoco, Vector3(0.07, 0.035, 0.12) * k, Vector3(cab * 0.55, cab * 0.25, 0), pele) # mandíbula
		_tubo(pescoco, cab * 0.95, cab * 0.6, cab * 0.5, Vector3(0, cab * 1.5, 0), metal2, 6) # elmo velho
	else:
		var mat_olho := _brilho("#ffd23f", 3.5) if estilo == "goblin" else _mat("1c1520")
		for lado: float in [-1.0, 1.0]:
			_bloco(pescoco, Vector3(0.02, 0.03, 0.025) * k, Vector3(cab * 0.92, cab * 1.0, cab * 0.38 * lado), mat_olho)
	match estilo:
		"escolta":
			# chapéu de ferro de aba larga, com a proteção do nariz e um penacho vermelho
			_tubo(pescoco, cab * 1.06, cab * 0.55, cab * 0.75, Vector3(0, cab * 1.35, 0), metal, 8)
			_tubo(pescoco, cab * 1.45, cab * 1.45, cab * 0.12, Vector3(0, cab * 1.3, 0), metal2, 10)
			_bloco(pescoco, Vector3(0.02, 0.07, 0.02) * k, Vector3(cab * 1.02, cab * 1.05, 0), metal2)
			_bloco(pescoco, Vector3(0.1, 0.05, 0.03) * k, Vector3(-cab * 0.3, cab * 2.15, 0), roupa, Vector3(0, 0, 0.5))
		"goblin":
			for lado: float in [-1.0, 1.0]:
				_tubo(pescoco, 0.035, 0.0, 0.2, Vector3(-0.02, cab * 1.15, cab * 0.85 * lado), pele, 4,
					Vector3(1.75 * lado, 0, 0.3))
			_bloco(pescoco, Vector3(0.06, 0.04, 0.05), Vector3(cab * 1.0, cab * 0.7, 0), pele)
		"mira":
			# o capuz caído nas costas e a franja ruiva
			_bola(pescoco, cab * 1.12, Vector3(-cab * 0.25, cab * 0.95, 0), roupa, Vector3(1.0, 1.0, 1.05), 8)
			_tubo(pescoco, cab * 0.5, 0.0, cab * 0.8, Vector3(-cab * 0.9, cab * 1.1, 0), roupa, 5, Vector3(0, 0, 1.2))
			_bloco(pescoco, Vector3(0.05, 0.05, 0.2) * k, Vector3(cab * 0.6, cab * 1.6, 0), _mat("a8482a"))
		"mercador":
			# chapéu de aba larga caída, com a pena; nariz comprido e a barba grisalha
			_tubo(pescoco, cab * 1.75, cab * 1.6, cab * 0.14, Vector3(0, cab * 1.55, 0), roupa.duplicate(), 12)
			_tubo(pescoco, cab * 0.95, cab * 0.35, cab * 1.0, Vector3(-cab * 0.1, cab * 1.65, 0), roupa, 8,
				Vector3(0, 0, 0.22))
			_bloco(pescoco, Vector3(0.12, 0.02, 0.03) * k, Vector3(-cab * 0.4, cab * 2.2, cab * 0.5), ouro, Vector3(0.4, 0, 0.6))
			_bloco(pescoco, Vector3(0.06, 0.04, 0.035) * k, Vector3(cab * 1.08, cab * 0.85, 0), pele)
			_bloco(pescoco, Vector3(0.07, 0.08, 0.14) * k, Vector3(cab * 0.7, cab * 0.35, 0), _mat("b8b2a8"))
	# braços: o escudo no esquerdo, a arma no direito
	var r_braco := (0.018 if osso else 0.035) * k
	for lado: float in [-1.0, 1.0]:
		var n := "braco_e" if lado < 0 else "braco_d"
		var manga := metal if estilo == "escolta" else pele
		_membro(n, peito, Vector3(0, 0.22 * k, 0.15 * k * lado), 0.13 * k, 0.12 * k, r_braco,
			manga, couro if estilo == "escolta" else pele)
		var mao := _osso(n + "_mao", ossos[n + "_2"], Vector3(0, -0.13 * k, 0))
		_bola(mao, (0.025 if osso else 0.035) * k, Vector3.ZERO, pele, Vector3.ONE, 5)
	if estilo == "mira":
		# o mapa enrolado na mão direita
		var mapa := _osso("arma", ossos["braco_d_mao"], Vector3.ZERO)
		_tubo(mapa, 0.03 * k, 0.03 * k, 0.22 * k, Vector3(0, -0.11 * k, 0), _mat("e3d3ad"), 6, Vector3(PI * 0.5, 0, 0))
		_bloco(mapa, Vector3(0.015, 0.065, 0.015) * k, Vector3(0, 0, 0.0), _mat("8e2a24"))
	if estilo == "mercador":
		# a lanterna na mão esquerda
		var lant := _osso("escudo", ossos["braco_e_mao"], Vector3(0, -0.04 * k, 0))
		_bloco(lant, Vector3(0.012, 0.05, 0.012) * k, Vector3(0, -0.03 * k, 0), metal2)
		_bloco(lant, Vector3(0.07, 0.09, 0.07) * k, Vector3(0, -0.1 * k, 0), _brilho("#ffc46b", 3.0))
		_bloco(lant, Vector3(0.08, 0.02, 0.08) * k, Vector3(0, -0.05 * k, 0), metal2)
		_bloco(lant, Vector3(0.08, 0.02, 0.08) * k, Vector3(0, -0.15 * k, 0), metal2)
		var luz := OmniLight3D.new()
		luz.light_color = Color("#ffb260")
		luz.light_energy = 0.8
		luz.omni_range = 1.6
		luz.position = Vector3(0, -0.1 * k, 0)
		lant.add_child(luz)
	if estilo == "escolta" or osso:
		# o escudo gira em volta do tronco: do lado esquerdo (descanso) para a frente (guarda)
		var esc := _osso("escudo", peito, Vector3(0, 0.13 * k, 0))
		var m_esc := _mat("6d7f9c" if estilo == "escolta" else "5a4a3a", 0.6)
		var face := Vector3(0.02, 0.0, -0.19 * k)
		_tubo(esc, 0.15 * k, 0.15 * k, 0.03 * k, face, m_esc, 10, Vector3(PI * 0.5, 0, 0))
		_tubo(esc, 0.165 * k, 0.165 * k, 0.018 * k, face + Vector3(0, 0, 0.012 * k), metal2, 10, Vector3(PI * 0.5, 0, 0))
		if estilo == "escolta":
			_bloco(esc, Vector3(0.06, 0.06, 0.03) * k, face + Vector3(0, 0, -0.035 * k), ouro, Vector3(0, 0, PI * 0.25))
		# a espada continua a linha do antebraço (lâmina para -Y do osso da mão)
		var arma := _osso("arma", ossos["braco_d_mao"], Vector3(0, 0, 0))
		_bloco(arma, Vector3(0.025, 0.07, 0.025) * k, Vector3(0, 0.0, 0), couro)
		_bloco(arma, Vector3(0.025, 0.025, 0.11) * k, Vector3(0, -0.04 * k, 0), ouro)
		_bloco(arma, Vector3(0.02, 0.3, 0.045) * k, Vector3(0, -0.2 * k, 0), metal)
	elif estilo == "goblin":
		# a lança também continua o antebraço; a pose de descanso levanta a ponta
		var lanca := _osso("arma", ossos["braco_d_mao"], Vector3.ZERO)
		_bloco(lanca, Vector3(0.025, 0.8, 0.025), Vector3(0, -0.25, 0), couro)
		_tubo(lanca, 0.04, 0.0, 0.12, Vector3(0, -0.65, 0), metal, 4, Vector3(PI, 0, 0))


# ======================================================================
# quadrúpedes (cavalo, lobo, dragão)
# ======================================================================

func _quadrupede(estilo: String) -> void:
	var cor_corpo: String = {"cavalo": "6a4630", "lobo": "626873", "dragao": "7e2c22"}[estilo]
	var cor_escura: String = {"cavalo": "2e221c", "lobo": "353a42", "dragao": "3c1512"}[estilo]
	var cor_clara: String = {"cavalo": "8a6644", "lobo": "959aa3", "dragao": "b0532e"}[estilo]
	var corpo_m := _mat(cor_corpo)
	var escuro := _mat(cor_escura)
	var claro := _mat(cor_clara)
	var alt: float = {"cavalo": 0.46, "lobo": 0.3, "dragao": 0.38}[estilo]
	var comp: float = {"cavalo": 0.62, "lobo": 0.48, "dragao": 0.6}[estilo]
	var larg: float = {"cavalo": 0.22, "lobo": 0.17, "dragao": 0.26}[estilo]
	var corpo := _osso("corpo", self, Vector3(0, alt, 0))
	_bloco(corpo, Vector3(comp, larg * 1.05, larg), Vector3(0, 0, 0), corpo_m)
	_bloco(corpo, Vector3(comp * 0.45, larg * 1.2, larg * 1.05), Vector3(comp * 0.22, 0.01, 0), claro if estilo == "lobo" else corpo_m)
	_bloco(corpo, Vector3(comp * 0.9, 0.03, larg * 0.7), Vector3(0, -larg * 0.5, 0), claro)
	# pescoço e cabeça
	var pescoco := _osso("cabeca", corpo, Vector3(comp * 0.42, larg * 0.35, 0))
	match estilo:
		"cavalo":
			_bloco(pescoco, Vector3(0.12, 0.3, 0.1), Vector3(0.05, 0.12, 0), corpo_m, Vector3(0, 0, -0.5))
			_bloco(pescoco, Vector3(0.05, 0.3, 0.04), Vector3(-0.01, 0.15, 0), escuro, Vector3(0, 0, -0.5))
			var cab := _osso("focinho", pescoco, Vector3(0.14, 0.26, 0))
			_bloco(cab, Vector3(0.24, 0.1, 0.1), Vector3(0.08, -0.02, 0), corpo_m, Vector3(0, 0, -0.35))
			_bloco(cab, Vector3(0.07, 0.07, 0.09), Vector3(0.2, -0.07, 0), escuro, Vector3(0, 0, -0.35))
			for lado: float in [-1.0, 1.0]:
				_tubo(cab, 0.025, 0.0, 0.08, Vector3(-0.02, 0.04, 0.035 * lado), corpo_m, 4)
				_bloco(cab, Vector3(0.02, 0.02, 0.01), Vector3(0.06, 0.0, 0.052 * lado), _mat("120e0c"))
			# arreio e manta (a caravana)
			_bloco(corpo, Vector3(0.18, 0.25, 0.235), Vector3(0.0, 0.03, 0), _mat("6a2420"))
			_bloco(corpo, Vector3(0.03, 0.27, 0.24), Vector3(0.2, 0.02, 0), _mat("2a201b"))
		"lobo", "dragao":
			_bloco(pescoco, Vector3(0.14, 0.16, larg * 0.9), Vector3(0.05, 0.03, 0), claro if estilo == "lobo" else corpo_m,
				Vector3(0, 0, -0.4))
			var cab := _osso("focinho", pescoco, Vector3(0.13, 0.09, 0))
			_bloco(cab, Vector3(0.14, 0.12, larg * 0.8), Vector3(0.02, 0, 0), corpo_m)
			_bloco(cab, Vector3(0.13, 0.06, larg * 0.5), Vector3(0.13, -0.025, 0), escuro)
			_bloco(cab, Vector3(0.1, 0.02, larg * 0.42), Vector3(0.13, -0.065, 0), _mat("e8e0cc"))
			var olho := _brilho("#ff3a20" if estilo == "lobo" else "#ffd23f", 4.0)
			for lado: float in [-1.0, 1.0]:
				_bloco(cab, Vector3(0.02, 0.022, 0.02), Vector3(0.08, 0.03, larg * 0.36 * lado), olho)
				if estilo == "lobo":
					_tubo(cab, 0.035, 0.0, 0.08, Vector3(-0.03, 0.05, larg * 0.26 * lado), escuro, 4)
				else:
					_tubo(cab, 0.03, 0.0, 0.16, Vector3(-0.05, 0.05, larg * 0.3 * lado), _mat("e8e0cc"), 4,
						Vector3(0, 0, 1.0))
	# rabo (dois gomos, sobe e balança)
	var rabo := _osso("rabo", corpo, Vector3(-comp * 0.5, larg * 0.3, 0))
	var r_comp: float = {"cavalo": 0.28, "lobo": 0.26, "dragao": 0.4}[estilo]
	_bloco(rabo, Vector3(r_comp * 0.5, 0.06, 0.06), Vector3(-r_comp * 0.25, 0, 0), escuro if estilo == "cavalo" else corpo_m)
	var rabo2 := _osso("rabo_2", rabo, Vector3(-r_comp * 0.5, 0, 0))
	_bloco(rabo2, Vector3(r_comp * 0.55, 0.05, 0.05), Vector3(-r_comp * 0.27, 0, 0), escuro)
	# asas do dragão
	if estilo == "dragao":
		for lado: float in [-1.0, 1.0]:
			var asa := _osso("asa_e" if lado < 0 else "asa_d", corpo, Vector3(0.05, larg * 0.5, larg * 0.45 * lado))
			_bloco(asa, Vector3(0.3, 0.02, 0.4), Vector3(-0.05, 0, 0.2 * lado), escuro, Vector3(0.3 * lado, 0, 0))
	# pernas: dianteiras e traseiras, dois gomos, casco/pata
	var pernas_alt := alt - 0.02
	for frente: bool in [true, false]:
		for lado: float in [-1.0, 1.0]:
			var n := "pata_" + ("f" if frente else "t") + ("e" if lado < 0 else "d")
			var x := comp * 0.36 * (1.0 if frente else -1.0)
			_membro(n, corpo, Vector3(x, -0.02, larg * 0.36 * lado), pernas_alt * 0.52, pernas_alt * 0.5,
				0.035 if estilo != "cavalo" else 0.032, corpo_m, escuro if estilo == "cavalo" else corpo_m, escuro,
				Vector3(0.07, 0.04, 0.07))


# ======================================================================
# harpia e mímico
# ======================================================================

func _harpia() -> void:
	var penas := _mat("625468")
	var claro := _mat("9a8a86")
	var pele := _mat("b89a8a")
	var corpo := _osso("corpo", self, Vector3(0, 0.55, 0))
	_bola(corpo, 0.13, Vector3.ZERO, penas, Vector3(1.2, 1.0, 0.9), 7)
	var cab := _osso("cabeca", corpo, Vector3(0.1, 0.12, 0))
	_bola(cab, 0.08, Vector3(0.03, 0.03, 0), pele, Vector3.ONE, 6)
	_tubo(cab, 0.025, 0.0, 0.08, Vector3(0.1, 0.02, 0), _mat("c9a24a"), 4, Vector3(0, 0, -PI * 0.5))
	for lado: float in [-1.0, 1.0]:
		_bloco(cab, Vector3(0.02, 0.02, 0.02), Vector3(0.09, 0.05, 0.03 * lado), _brilho("#ffd23f", 4.0))
		var asa := _osso("asa_e" if lado < 0 else "asa_d", corpo, Vector3(0, 0.06, 0.1 * lado))
		_bloco(asa, Vector3(0.22, 0.02, 0.34), Vector3(-0.04, 0, 0.17 * lado), penas)
		_bloco(asa, Vector3(0.14, 0.025, 0.2), Vector3(-0.08, -0.01, 0.32 * lado), claro)
		var perna := _osso("perna_e" if lado < 0 else "perna_d", corpo, Vector3(0, -0.1, 0.05 * lado))
		_bloco(perna, Vector3(0.025, 0.26, 0.025), Vector3(0, -0.13, 0), pele)
		_bloco(perna, Vector3(0.08, 0.02, 0.05), Vector3(0.03, -0.27, 0), _mat("2a2026"))
	var rabo := _osso("rabo", corpo, Vector3(-0.13, 0.0, 0))
	_bloco(rabo, Vector3(0.18, 0.02, 0.12), Vector3(-0.09, -0.02, 0), penas)


func _mimico() -> void:
	var madeira := _mat("8a6440")
	var ferro := _mat("4c5157", 0.5)
	var ouro := _mat("d8b050", 0.4)
	var corpo := _osso("corpo", self, Vector3(0, 0.0, 0))
	_bloco(corpo, Vector3(0.46, 0.24, 0.32), Vector3(0, 0.12, 0), madeira)
	for x: float in [-0.18, 0.18]:
		_bloco(corpo, Vector3(0.04, 0.25, 0.33), Vector3(x, 0.125, 0), ferro)
	# a tampa gira na dobradiça de trás: ângulo positivo abre a boca
	var tampa := _osso("cabeca", corpo, Vector3(-0.23, 0.24, 0))
	_bloco(tampa, Vector3(0.46, 0.08, 0.32), Vector3(0.23, 0.04, 0), madeira)
	_bloco(tampa, Vector3(0.48, 0.04, 0.34), Vector3(0.23, 0.08, 0), ferro)
	_bloco(tampa, Vector3(0.05, 0.08, 0.09), Vector3(0.47, 0.0, 0), ouro) # o fecho
	var dente := _mat("efe6d0")
	for j in 5:
		_tubo(corpo, 0.025, 0.0, 0.05, Vector3(0.2, 0.24, -0.12 + j * 0.06), dente, 3)
		_tubo(tampa, 0.025, 0.0, 0.05, Vector3(0.43, 0.0, -0.12 + j * 0.06), dente, 3, Vector3(PI, 0, 0))
	_bola(corpo, 0.1, Vector3(0.05, 0.22, 0), _brilho("#c8402e", 1.8), Vector3(1.4, 0.4, 1.0), 6)
	for lado: float in [-1.0, 1.0]:
		_bloco(corpo, Vector3(0.03, 0.03, 0.03), Vector3(0.24, 0.2, 0.08 * lado), _brilho("#ffd23f", 4.0))


# ======================================================================
# poses e animação
# ======================================================================

## Pose de descanso de cada tipo.
func _pose_base() -> void:
	for n in _alvo:
		_alvo[n] = Vector3.ZERO
	match tipo:
		"escolta", "esqueleto":
			_alvo["braco_e"] = Vector3(0.0, 0.0, 0.35)
			_alvo["braco_e_2"] = Vector3(0.0, 0.0, 0.7)
			_alvo["braco_d"] = Vector3(0.0, 0.0, 0.15)
			_alvo["braco_d_2"] = Vector3(0.0, 0.0, 0.45)
			_alvo["escudo"] = Vector3(0.0, 0.3, 0.0)
			_alvo["arma"] = Vector3(0.0, 0.0, PI * 0.25)
		"mira":
			_alvo["braco_d"] = Vector3(0.0, 0.0, 0.35)
			_alvo["braco_d_2"] = Vector3(0.0, 0.0, 0.9)
			_alvo["braco_e"] = Vector3(0.0, 0.0, 0.1)
		"mercador":
			_alvo["braco_e"] = Vector3(0.0, 0.0, 0.55)
			_alvo["braco_e_2"] = Vector3(0.0, 0.0, 0.5)
			_alvo["braco_d"] = Vector3(0.0, 0.0, 0.5)
			_alvo["braco_d_2"] = Vector3(0.0, 0.0, 0.9)
		"goblin":
			_alvo["braco_d"] = Vector3(0.0, 0.0, 0.4)
			_alvo["braco_d_2"] = Vector3(0.0, 0.0, 0.6)
			_alvo["arma"] = Vector3(0.0, 0.0, 0.92) # a ponta da lança para a frente e para cima
			_alvo["corpo"] = Vector3(0.0, 0.0, -0.2) # curvado para a frente
		"cavalo", "lobo", "dragao":
			# ângulo positivo em Z abaixa o rabo (ele aponta para -X)
			_alvo["rabo"] = Vector3(0.0, 0.0, {"cavalo": 1.15, "lobo": 0.55, "dragao": 0.15}[tipo])
			_alvo["rabo_2"] = Vector3(0.0, 0.0, {"cavalo": 0.25, "lobo": 0.2, "dragao": -0.25}[tipo])
		"harpia":
			_alvo["asa_e"] = Vector3(0.3, 0.0, 0.0)
			_alvo["asa_d"] = Vector3(-0.3, 0.0, 0.0)
	_alvo_y = 0.0


## Muda a pose: cada junta recebe um Vector3 (rotação) ou um número (só o giro para a frente, em Z).
func pose(mudancas: Dictionary, rigidez := 14.0, y := 0.0) -> void:
	_rigidez = rigidez
	for n in mudancas:
		if _alvo.has(n):
			var v: Variant = mudancas[n]
			_alvo[n] = v if v is Vector3 else Vector3(0, 0, float(v))
	_alvo_y = y
	_acum = 1.0 # a pose nova aparece já no próximo quadro (o aparo não pode atrasar)


func andar(sim: bool) -> void:
	andando = sim


## Vira a frente (+X) do boneco para a direção (no chão).
func olhar_para(dir: Vector3, imediato := false) -> void:
	if Vector2(dir.x, dir.z).length() < 0.001:
		return
	var alvo_giro := atan2(-dir.z, dir.x)
	if imediato:
		rotation.y = alvo_giro
	else:
		var diff := wrapf(alvo_giro - rotation.y, -PI, PI)
		create_tween().tween_property(self, "rotation:y", rotation.y + diff, 0.16)


## Pisca o boneco todo (aparo: dourado; dor: vermelho).
func clarao(duracao := 0.2, cor := COR_APARO) -> void:
	_cor_clarao = cor
	_clarao = 1.0
	var t := create_tween()
	t.tween_property(self, "_clarao", 0.0, duracao)


func _process(delta: float) -> void:
	_t += delta
	_acum += delta
	_aplicar_clarao()
	if em_degraus and _acum < 1.0 / QUADROS:
		return
	var dt := minf(_acum, 0.25)
	_acum = 0.0
	var k := 1.0 - exp(-dt * _rigidez)
	_y = lerpf(_y, _alvo_y, k)
	var ciclo := _ciclo()
	for n in _alvo:
		var o: Node3D = ossos[n]
		var alvo: Vector3 = _alvo[n] + ciclo.get(n, Vector3.ZERO) * _peso_ciclo
		o.rotation = o.rotation.lerp(alvo, k)
	if ossos.has("corpo"):
		var corpo: Node3D = ossos["corpo"]
		corpo.position.y = _altura_corpo() + _y + float(ciclo.get("_y", 0.0)) * _peso_ciclo


func _aplicar_clarao() -> void:
	var e := _clarao * 0.85
	if absf(e - _clarao_aplicado) < 0.002:
		return
	_clarao_aplicado = e
	for m in _mats:
		m.emission = _cor_clarao
		m.emission_energy_multiplier = e


func _altura_corpo() -> float:
	match tipo:
		"escolta":
			return 0.36
		"mercador":
			return 0.36 * 1.05
		"mira":
			return 0.36 * 0.95
		"goblin":
			return 0.36 * 0.72
		"esqueleto":
			return 0.36 * 0.95
		"cavalo":
			return 0.46
		"lobo":
			return 0.3
		"dragao":
			return 0.38
		"harpia":
			return 0.55
	return 0.0


## Os ciclos que somam por cima da pose: andar, respirar, rabo, asas.
func _ciclo() -> Dictionary:
	var c := {}
	var resp := sin(_t * 2.2)
	if andando:
		var f := _t * TAU * 1.6 * ritmo
		match tipo:
			"escolta", "goblin", "esqueleto", "mercador", "mira":
				var s := sin(f)
				c["perna_e"] = Vector3(0, 0, s * 0.62)
				c["perna_d"] = Vector3(0, 0, -s * 0.62)
				c["perna_e_2"] = Vector3(0, 0, -maxf(0.0, -cos(f)) * 0.9)
				c["perna_d_2"] = Vector3(0, 0, -maxf(0.0, cos(f)) * 0.9)
				c["braco_d"] = Vector3(0, 0, -s * 0.4)
				c["braco_e"] = Vector3(0, 0, s * 0.16)
				c["peito"] = Vector3(s * 0.05, s * 0.08, -0.06)
				c["cabeca"] = Vector3(0, -s * 0.06, 0.03)
				c["capa"] = Vector3(0, 0, -0.25 - absf(s) * 0.15)
				c["_y"] = absf(cos(f)) * 0.03 - 0.015
			"cavalo", "lobo", "dragao":
				var s := sin(f)
				var s2 := sin(f + PI)
				c["pata_fe"] = Vector3(0, 0, s * 0.5)
				c["pata_td"] = Vector3(0, 0, s * 0.5)
				c["pata_fd"] = Vector3(0, 0, s2 * 0.5)
				c["pata_te"] = Vector3(0, 0, s2 * 0.5)
				c["pata_fe_2"] = Vector3(0, 0, -maxf(0.0, cos(f)) * 0.8)
				c["pata_td_2"] = Vector3(0, 0, maxf(0.0, cos(f)) * 0.6)
				c["pata_fd_2"] = Vector3(0, 0, -maxf(0.0, -cos(f)) * 0.8)
				c["pata_te_2"] = Vector3(0, 0, maxf(0.0, -cos(f)) * 0.6)
				c["cabeca"] = Vector3(0, 0, sin(f * 2.0) * 0.08)
				c["_y"] = absf(sin(f)) * 0.025
				c["rabo"] = Vector3(sin(f) * 0.25, 0, 0)
			"harpia":
				c["asa_e"] = Vector3(sin(_t * 12.0) * 0.6, 0, 0)
				c["asa_d"] = Vector3(-sin(_t * 12.0) * 0.6, 0, 0)
				c["_y"] = sin(_t * 6.0) * 0.05
			"mimico":
				var pulo := absf(sin(f * 0.8))
				c["cabeca"] = Vector3(0, 0, pulo * 0.35)
				c["_y"] = pulo * 0.06
	else:
		match tipo:
			"escolta", "goblin", "esqueleto", "mercador", "mira":
				c["peito"] = Vector3(0, 0, resp * 0.025)
				c["cabeca"] = Vector3(0, sin(_t * 0.7) * 0.15, 0)
				c["capa"] = Vector3(0, 0, -0.08 + resp * 0.04)
				c["_y"] = resp * 0.006
			"cavalo", "lobo", "dragao":
				c["rabo"] = Vector3(sin(_t * 1.6) * 0.3, 0, 0)
				c["rabo_2"] = Vector3(sin(_t * 1.6 - 0.8) * 0.4, 0, 0)
				c["cabeca"] = Vector3(0, sin(_t * 0.5) * 0.18, resp * 0.03)
				c["_y"] = resp * 0.005
			"harpia":
				c["asa_e"] = Vector3(sin(_t * 9.0) * 0.5, 0, 0)
				c["asa_d"] = Vector3(-sin(_t * 9.0) * 0.5, 0, 0)
				c["_y"] = sin(_t * 4.0) * 0.04
			"mimico":
				c["cabeca"] = Vector3(0, 0, maxf(0.0, sin(_t * 1.3)) * 0.22)
	return c


# ======================================================================
# ações (sequências de poses: antecipação, ação, assentamento)
# ======================================================================

func ocupado() -> bool:
	return _acao != "" or _segurando


## No meio de uma ação com tempo (aparo, golpe...), que não deve ser cortada por uma pose segurada.
func em_acao() -> bool:
	return _acao != ""


## Uma ação é uma lista de passos: [pose, rigidez, altura do corpo, duração, cor do clarão (ou null)].
## "bote" é o ataque de cada monstro (o salto dos bichos, a estocada do goblin, o golpe do esqueleto, a
## mordida do mímico).
func _passos(nome: String) -> Array:
	var humano := tipo in ["escolta", "goblin", "esqueleto", "mercador", "mira"]
	if nome == "bote":
		if tipo == "mimico":
			nome = "abre"
		elif humano:
			nome = "estocada" if tipo == "goblin" else "golpe"
		else:
			nome = "salto"
	match nome:
		"aparo":
			if humano:
				return [
					[{"braco_e": 1.55, "braco_e_2": 0.1, "escudo": Vector3(0, -1.57, 0), "peito": -0.2,
						"cabeca": 0.1, "perna_e": 0.4, "perna_d": -0.35, "braco_d": -0.5}, 30.0, -0.07, 0.12, COR_APARO],
					[{"braco_e": 1.3, "escudo": Vector3(0, -1.35, 0), "peito": 0.08}, 10.0, -0.03, 0.2, null]]
			return [[{"corpo": 0.15}, 20.0, 0.0, 0.12, COR_APARO], [{"corpo": 0.0}, 10.0, 0.0, 0.15, null]]
		"golpe":
			return [
				[{"braco_d": 2.7, "braco_d_2": 0.5, "peito": Vector3(0, 0.3, 0.12), "braco_e": 0.3}, 18.0, 0.0, 0.14, null],
				[{"braco_d": 0.8, "braco_d_2": 0.0, "peito": Vector3(0, -0.35, -0.3), "perna_e": 0.5, "perna_d": -0.4,
					"arma": 1.2}, 36.0, -0.06, 0.2, null],
				[{"peito": -0.08, "arma": PI * 0.25}, 10.0, 0.0, 0.18, null]]
		"estocada":
			return [
				[{"braco_d": -0.5, "braco_d_2": 0.3, "corpo": 0.12, "arma": 1.3}, 16.0, 0.0, 0.14, null],
				[{"braco_d": 1.5, "braco_d_2": 0.0, "corpo": -0.45, "perna_e": 0.4, "perna_d": -0.3, "arma": 0.1},
					32.0, -0.03, 0.2, null]]
		"comemora":
			var passos := []
			for vez in 2:
				passos.append([{"braco_d": 3.0, "braco_d_2": 0.1, "arma": 0.0, "perna_e": 0.3, "perna_d": -0.2,
					"peito": 0.1, "pata_fe": 1.0, "pata_fd": 0.8, "corpo": 0.0 if humano else 0.25},
					16.0, 0.08, 0.16, null])
				passos.append([{"braco_d": 2.7, "pata_fe": 0.2, "pata_fd": 0.2, "corpo": 0.0}, 16.0, 0.0, 0.16, null])
			return passos
		"susto":
			return [
				[{"braco_e": 1.0, "braco_d": 0.9, "peito": 0.25, "cabeca": 0.15, "corpo": 0.0 if humano else 0.3,
					"pata_fe": 0.9, "pata_fd": 0.7, "pata_te": -0.3, "pata_td": -0.3}, 24.0, 0.06 if humano else 0.09,
					0.14, null],
				[{"peito": 0.05, "corpo": 0.0, "pata_fe": 0.0, "pata_fd": 0.0, "pata_te": 0.0, "pata_td": 0.0},
					12.0, 0.0, 0.25, null]]
		"acena":
			return [
				[{"braco_d": 2.7, "braco_d_2": 0.7, "peito": 0.08}, 14.0, 0.02, 0.16, null],
				[{"braco_d_2": -0.3}, 16.0, 0.02, 0.15, null],
				[{"braco_d_2": 0.7}, 16.0, 0.02, 0.15, null],
				[{"braco_d_2": -0.3}, 16.0, 0.02, 0.15, null],
				[{"braco_d_2": 0.6}, 12.0, 0.0, 0.12, null]]
		"esquiva":
			return [
				[{"peito": 0.35, "cabeca": 0.2, "perna_e": -0.3, "perna_d": 0.25, "braco_e": 0.9, "escudo": Vector3(0, -0.9, 0),
					"corpo": 0.0 if humano else 0.25}, 26.0, -0.05, 0.14, null],
				[{"peito": 0.0, "cabeca": 0.0, "perna_e": 0.0, "perna_d": 0.0, "corpo": 0.0}, 10.0, 0.0, 0.16, null]]
		"ferido":
			return [
				[{"corpo": 0.3, "cabeca": 0.3, "peito": 0.2}, 26.0, 0.02, 0.16, COR_DOR],
				[{"corpo": 0.0, "peito": 0.0, "cabeca": 0.0}, 8.0, 0.0, 0.25, null]]
		"salto":
			# o bote: agacha (antecipação), estica no ar, recolhe
			return [
				[{"corpo": -0.15, "cabeca": -0.3, "pata_fe": -0.4, "pata_fd": -0.4, "pata_te": 0.5, "pata_td": 0.5,
					"asa_e": Vector3(0.6, 0, 0), "asa_d": Vector3(-0.6, 0, 0)}, 18.0, -0.08, 0.18, null],
				[{"corpo": 0.2, "cabeca": 0.25, "pata_fe": 1.1, "pata_fd": 1.0, "pata_te": -0.9, "pata_td": -1.0,
					"asa_e": Vector3(-0.8, 0, 0), "asa_d": Vector3(0.8, 0, 0)}, 26.0, 0.12, 0.22, null],
				[{"corpo": 0.0, "cabeca": 0.0, "pata_fe": 0.0, "pata_fd": 0.0, "pata_te": 0.0, "pata_td": 0.0},
					12.0, 0.0, 0.2, null]]
		"abre":
			return [
				[{"cabeca": 0.0}, 20.0, -0.03, 0.1, null],
				[{"cabeca": 1.1}, 22.0, 0.1, 0.2, null],
				[{"cabeca": 0.05}, 30.0, 0.0, 0.12, null]]
	return []


## Toca uma ação (pode esperar com await). Uma ação nova interrompe a anterior.
## Nomes: "aparo", "esquiva", "golpe", "estocada", "comemora", "susto", "ferido", "salto", "abre" e "bote".
func acao(nome: String) -> void:
	var passos := _passos(nome)
	if passos.is_empty():
		return
	_vez += 1
	var vez := _vez
	_acao = nome
	_segurando = false
	_peso_ciclo = 0.0
	for p: Array in passos:
		pose(p[0], p[1], p[2])
		if p[4] != null:
			clarao(0.25, p[4])
		await get_tree().create_timer(p[3]).timeout
		if vez != _vez:
			return
	_acao = ""
	if repouso != "":
		segurar(repouso)
	else:
		_segurando = false
		_soltar_pose()
	acao_terminou.emit(nome)


## Poses que ficam até soltar(): "guarda" (escudo na frente, esperando o golpe) e "alerta" (encarando).
func segurar(nome: String) -> void:
	_vez += 1
	_acao = ""
	_segurando = true
	_peso_ciclo = 0.0
	match nome:
		"guarda":
			pose({"braco_e": 1.35, "braco_e_2": 0.35, "escudo": Vector3(0, -1.3, 0), "braco_d": -0.5,
				"perna_e": 0.3, "perna_d": -0.3, "peito": -0.12}, 22.0, -0.04)
		"alerta":
			pose({"braco_e": 0.8, "braco_e_2": 0.5, "escudo": Vector3(0, -0.8, 0), "perna_e": 0.2, "perna_d": -0.2,
				"peito": -0.06, "corpo": -0.1 if tipo in ["lobo", "dragao"] else 0.0,
				"cabeca": -0.2 if tipo in ["lobo", "dragao"] else 0.0}, 14.0, -0.02)


func soltar() -> void:
	if _acao != "":
		return
	_vez += 1
	_segurando = false
	_soltar_pose()


func _soltar_pose() -> void:
	_pose_base()
	_rigidez = 10.0
	_peso_ciclo = 1.0
	_acum = 1.0
