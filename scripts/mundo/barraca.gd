class_name Barraca
extends Node3D
## A barraca do Mercador Errante (a Feira da Estrada no mundo): toldo listrado com franja e bandeirinhas,
## balcão de madeira com frascos que brilham, velas e moedas, a parede do fundo com prateleiras cheias, coisas
## penduradas (ervas, uma panela, uma gaiola com vaga-lume), lanternas, caixotes, sacos, um barril, o tapete na
## frente e a placa da moeda; o mercador atrás (o pato mercador, sprite de pixel art).
## Sobe da Bruma como um pop-up quando a Feira abre e afunda de volta quando a caravana segue viagem.
## A frente da barraca é +Z local (vira para a câmera).

var mercador: SpritePixel
var _raiz: Node3D


func _ready() -> void:
	_raiz = Node3D.new()
	add_child(_raiz)
	var madeira := Kit.mat("madeira")
	var escura := Kit.mat("madeira_escura")
	var pano_a := Kit.cor(Color("#6a2028"))
	var pano_b := Kit.cor(Color("#1f4a4e"))
	var ouro := Kit.cor(Color("#c9a24a"), 0.4)
	# tablado e balcão
	Kit.caixa(_raiz, Vector3(2.2, 0.08, 1.4), Vector3(0, 0, 0), escura)
	Kit.caixa(_raiz, Vector3(1.6, 0.46, 0.42), Vector3(0, 0.08, 0.32), madeira)
	Kit.caixa(_raiz, Vector3(1.7, 0.05, 0.5), Vector3(0, 0.54, 0.32), escura)
	Kit.bloco(_raiz, Vector3(1.62, 0.3, 0.02), Vector3(0, 0.33, 0.54), pano_a)
	for x in [-0.6, -0.2, 0.2, 0.6]:
		Kit.bloco(_raiz, Vector3(0.05, 0.05, 0.025), Vector3(x, 0.44, 0.555), ouro, Vector3(0, 0, PI * 0.25))
	# postes e toldo listrado, alto e inclinado para trás (a câmera vê o mercador por baixo dele)
	for x in [-0.82, 0.82]:
		Kit.cilindro(_raiz, 0.035, 0.03, 1.64, Vector3(x, 0.08, 0.3), escura, 6)
		Kit.cilindro(_raiz, 0.035, 0.03, 1.98, Vector3(x, 0.08, -0.55), escura, 6)
	var toldo := Node3D.new()
	toldo.position = Vector3(0, 1.9, -0.13)
	toldo.rotation.x = 0.3
	_raiz.add_child(toldo)
	for k in 8:
		var x := -0.84 + k * 0.24
		Kit.bloco(toldo, Vector3(0.24, 0.03, 1.0), Vector3(x + 0.12, 0, 0), pano_a if k % 2 == 0 else pano_b)
	# franja do toldo
	for k in 8:
		Kit.bloco(toldo, Vector3(0.16, 0.08, 0.02), Vector3(-0.72 + k * 0.24, -0.05, 0.51), pano_b if k % 2 == 0 else pano_a)
	# lanternas penduradas na frente do toldo
	for x in [-0.6, 0.6]:
		var l := Node3D.new()
		l.position = Vector3(x, 1.58, 0.3)
		_raiz.add_child(l)
		Kit.bloco(l, Vector3(0.01, 0.14, 0.01), Vector3(0, 0.07, 0), escura)
		Kit.bloco(l, Vector3(0.09, 0.12, 0.09), Vector3(0, -0.04, 0), Kit.luz_mat(Color("#ffc46b"), 3.0))
		Kit.bloco(l, Vector3(0.11, 0.025, 0.11), Vector3(0, 0.03, 0), escura)
		var luz := Kit.luz(l, Vector3(0, -0.05, 0.1), Color("#ffb260"), 0.9, 2.4)
		luz.light_volumetric_fog_energy = 0.6
	# no balcão: frascos que brilham, um crânio, um pergaminho e moedas
	var cores_frasco := [Color("#7fe8c8"), Color("#e2489c"), Color("#9fc8ff")]
	for k in 3:
		var x := -0.55 + k * 0.16
		Kit.cilindro(_raiz, 0.045, 0.045, 0.12, Vector3(x, 0.565, 0.3), Kit.luz_mat(cores_frasco[k], 1.6), 6)
		Kit.cilindro(_raiz, 0.018, 0.018, 0.05, Vector3(x, 0.685, 0.3), escura, 4)
	Kit.esfera(_raiz, 0.07, Vector3(0.05, 0.63, 0.32), Kit.cor(Color("#cfc8b4")), 0.9, 6)
	Kit.cilindro(_raiz, 0.035, 0.035, 0.24, Vector3(0.32, 0.585, 0.3), Kit.cor(Color("#d9c7a0")), 6,
		Vector3(0, 0, PI * 0.5))
	for k in 4:
		Kit.cilindro(_raiz, 0.05, 0.05, 0.015, Vector3(0.58, 0.565 + k * 0.016, 0.34), ouro, 8)
	# a parede do fundo com duas prateleiras cheias (frascos, livros, um crânio)
	Kit.caixa(_raiz, Vector3(1.62, 1.3, 0.06), Vector3(0, 0.73, -0.6), escura)
	for y in [0.82, 1.22]:
		Kit.caixa(_raiz, Vector3(1.5, 0.04, 0.2), Vector3(0, y, -0.5), madeira)
	var cores_prateleira := [Color("#c8402e"), Color("#3f7fd0"), Color("#e8b84a"), Color("#7fb45a"), Color("#9156c7")]
	for k in 5:
		var x := -0.6 + k * 0.3
		Kit.cilindro(_raiz, 0.04, 0.04, 0.12, Vector3(x, 0.9, -0.48), Kit.luz_mat(cores_prateleira[k], 0.9), 6)
		Kit.caixa(_raiz, Vector3(0.06, 0.16, 0.13), Vector3(x + 0.12, 1.32, -0.48), Kit.cor(cores_prateleira[(k + 2) % 5].darkened(0.35)))
		Kit.caixa(_raiz, Vector3(0.05, 0.14, 0.13), Vector3(x + 0.19, 1.31, -0.48), Kit.cor(cores_prateleira[(k + 3) % 5].darkened(0.45)))
	Kit.esfera(_raiz, 0.06, Vector3(0.62, 1.3, -0.48), Kit.cor(Color("#cfc8b4")), 0.9, 6)
	# bandeirinhas entre os postes da frente
	for k in 9:
		var x := -0.72 + k * 0.18
		var cai := 0.08 * sin(PI * float(k) / 8.0)
		var b := Kit.bloco(_raiz, Vector3(0.1, 0.12, 0.01), Vector3(x, 1.46 - cai, 0.31), pano_a if k % 2 == 0 else ouro,
			Vector3(0, 0, PI * 0.25))
		b.scale = Vector3(1, 1, 1)
	Kit.bloco(_raiz, Vector3(1.64, 0.012, 0.012), Vector3(0, 1.52, 0.31), escura)
	# coisas penduradas embaixo do toldo: um maço de ervas, uma panela e a gaiola com um vaga-lume
	Kit.bloco(_raiz, Vector3(0.01, 0.2, 0.01), Vector3(-0.35, 1.62, 0.0), escura)
	Kit.cone(_raiz, 0.07, 0.18, Vector3(-0.35, 1.44, 0.0), Kit.cor(Color("#5f7f3a")), 5, Vector3(PI, 0, 0))
	Kit.bloco(_raiz, Vector3(0.01, 0.16, 0.01), Vector3(-0.05, 1.66, 0.0), escura)
	Kit.cilindro(_raiz, 0.09, 0.08, 0.06, Vector3(-0.05, 1.52, 0.0), Kit.cor(Color("#3a373e")), 8)
	Kit.bloco(_raiz, Vector3(0.01, 0.14, 0.01), Vector3(0.32, 1.67, 0.0), escura)
	Kit.cilindro(_raiz, 0.06, 0.06, 0.14, Vector3(0.32, 1.5, 0.0), Kit.cor(Color("#8a6a2c")), 6)
	Kit.esfera(_raiz, 0.025, Vector3(0.32, 1.57, 0.0), Kit.luz_mat(Color("#d8ff7a"), 3.0), 1.0, 5)
	# velas no balcão
	for x in [-0.72, 0.72]:
		Kit.cilindro(_raiz, 0.025, 0.025, 0.1, Vector3(x, 0.565, 0.42), Kit.cor(Color("#e9dcc5")), 5)
		Kit.esfera(_raiz, 0.018, Vector3(x, 0.69, 0.42), Kit.luz_mat(Color("#ffc46b"), 3.5), 1.4, 4)
	# o tapete na frente
	Kit.caixa(_raiz, Vector3(1.4, 0.015, 0.6), Vector3(0, 0.0, 0.95), pano_a)
	Kit.caixa(_raiz, Vector3(1.2, 0.017, 0.44), Vector3(0, 0.0, 0.95), Kit.cor(Color("#3a1418")))
	for x in [-0.66, 0.66]:
		Kit.caixa(_raiz, Vector3(0.06, 0.018, 0.6), Vector3(x, 0.0, 0.95), ouro)
	# um barril do lado direito
	Kit.cilindro(_raiz, 0.2, 0.2, 0.46, Vector3(1.02, 0.04, -0.3), madeira, 8)
	for y in [0.12, 0.42]:
		Kit.cilindro(_raiz, 0.21, 0.21, 0.03, Vector3(1.02, y, -0.3), Kit.cor(Color("#3a373e")), 8)
	# caixotes e sacos dos lados
	Kit.caixa(_raiz, Vector3(0.36, 0.32, 0.36), Vector3(-0.92, 0.08, 0.15), madeira, Vector3(0, 0.3, 0))
	Kit.caixa(_raiz, Vector3(0.26, 0.24, 0.26), Vector3(-0.9, 0.4, 0.12), escura, Vector3(0, -0.2, 0))
	Kit.esfera(_raiz, 0.17, Vector3(0.95, 0.24, 0.2), Kit.mat("lona", Color(0.8, 0.72, 0.6)), 1.2, 6)
	Kit.esfera(_raiz, 0.13, Vector3(0.88, 0.2, 0.48), Kit.mat("lona", Color(0.7, 0.62, 0.5)), 1.1, 6)
	# a placa
	var placa := Node3D.new()
	placa.position = Vector3(-1.05, 0.08, 0.62)
	_raiz.add_child(placa)
	Kit.cilindro(placa, 0.025, 0.025, 0.7, Vector3.ZERO, escura, 5)
	Kit.bloco(placa, Vector3(0.42, 0.2, 0.03), Vector3(0, 0.62, 0), madeira, Vector3(0, 0.3, -0.06))
	Kit.bloco(placa, Vector3(0.08, 0.08, 0.035), Vector3(0, 0.62, 0), ouro, Vector3(0, 0.3, PI * 0.25))
	Kit.sem_sombra(placa)
	# o mercador atrás do balcão (o pato mercador da arte da equipe), de frente para quem chega, em cima de um
	# caixote para aparecer por cima do balcão
	mercador = SpritePixel.criar("mercador")
	mercador.position = Vector3(0.05, 0.5, -0.12)
	_raiz.add_child(mercador)
	mercador.de_frente = true
	mercador.tocar("parado")


## Sobe da Bruma como pop-up (baforada de névoa, poeira) e o mercador acena.
func surgir() -> void:
	_raiz.position.y = -1.6
	_raiz.scale = Vector3(1, 0.2, 1)
	Efeitos.baforada(self, Vector3.ZERO, 2.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(_raiz, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_raiz, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	Efeitos.poeira(self, Vector3(0, 0.05, 0.3))
	mercador.tocar("acena", false, "parado")


func sumir() -> void:
	Efeitos.baforada(self, Vector3.ZERO, 2.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(_raiz, "position:y", -1.8, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(_raiz, "scale", Vector3(1, 0.3, 1), 0.45)
	await t.finished
	queue_free()


## Onde fica a cabeça do mercador (para o balão de fala).
func cabeca() -> Vector3:
	return mercador.global_position + Vector3(0, 1.05, 0)
