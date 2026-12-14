class_name Caravana
extends Node3D
## A última caravana (GDD, "Caravana viva"): a carroça é 3D (veículo, como no Last Night Hotel: cenário e
## objetos em 3D) e leva Lume, a semente de luz, acesa lá dentro; o boi que puxa e a escolta são sprites
## 2D em pixel art (tools/boi_sprite.lua e tools/escolta_sprite.lua). Eles comemoram Constelações, se
## assustam com Covis, e a escolta apara os golpes.
##
## A caravana anda pelo caminho da estrada (Tabuleiro.ponto_estrada). Os sprites escolhem o quadro de
## frente ou de costas e espelham conforme a direção da viagem vista pela câmera que gira.

const PIXEL := 1.0 / 24.0

var tabuleiro: Tabuleiro
var carroca: Node3D
var boi: SpriteMundo
var escolta: SpriteMundo
var direcao := Vector3.FORWARD
var _rodas: Array[Node3D] = []
var _andando := false
var _ultima_pos := Vector3.ZERO
var _lume: OmniLight3D
var _pose_escolta := ""


func _ready() -> void:
	carroca = Node3D.new()
	carroca.name = "Carroca"
	add_child(carroca)
	_montar_carroca()
	boi = _sprite("boi", Vector2i(32, 24), 22, {
		"andar_frente": [0, 4, 150], "andar_costas": [1, 4, 150], "parado_frente": [2, 2, 600],
		"parado_costas": [3, 2, 600]})
	if boi:
		boi.position = Vector3(0, 0, 0)
	escolta = _sprite("escolta", Vector2i(24, 32), 30, {
		"andar_frente": [0, 4, 140], "andar_costas": [1, 4, 140], "parado_frente": [2, 2, 520],
		"parado_costas": [3, 2, 520], "aparo": [4, 3, [70, 90, 260]], "ataque": [5, 3, [80, 80, 300]],
		"comemora": [6, 2, 220], "susto": [7, 2, 160]})
	_ultima_pos = global_position
	_orientar(direcao, true)


func _sprite(nome: String, quadro: Vector2i, pes: int, anims: Dictionary) -> SpriteMundo:
	var caminho := "res://assets/sprites/%s_sheet.png" % nome
	if not ResourceLoader.exists(caminho):
		return null
	var s := SpriteMundo.new()
	s.name = nome.capitalize()
	add_child(s)
	s.configurar(load(caminho), quadro, pes, anims, 0.45)
	return s


func _montar_carroca() -> void:
	var madeira := Kit.mat("madeira")
	var escura := Kit.mat("madeira_escura")
	# a caixa da carroça (comprimento ao longo de x local)
	Kit.caixa(carroca, Vector3(0.66, 0.16, 0.36), Vector3(0, 0.15, 0), madeira)
	Kit.caixa(carroca, Vector3(0.7, 0.03, 0.4), Vector3(0, 0.13, 0), escura)
	# a lona: meio cilindro deitado, com três arcos de madeira
	var lona := Kit.cilindro(carroca, 0.21, 0.21, 0.62, Vector3(0, 0.31, 0), Kit.mat("lona", Color(0.78, 0.72, 0.62)), 8,
		Vector3(0, 0, PI * 0.5))
	lona.position = Vector3(0, 0.31, 0)
	for x in [-0.27, 0.0, 0.27]:
		var arco := Kit.toro(carroca, 0.2, 0.225, Vector3(x, 0.31, 0), escura, Vector3(0, 0, PI * 0.5))
		arco.scale = Vector3(1, 1, 1)
	# Lume: a luz lá dentro, aparecendo pela abertura de trás
	Kit.cilindro(carroca, 0.17, 0.17, 0.02, Vector3(-0.32, 0.31, 0), Kit.luz_mat(Color("#ffd27a"), 2.5), 8,
		Vector3(0, 0, PI * 0.5))
	_lume = Kit.luz(carroca, Vector3(-0.5, 0.3, 0), Color("#ffc46b"), 0.6, 1.8)
	# lanterna na frente
	Kit.cilindro(carroca, 0.012, 0.012, 0.22, Vector3(0.34, 0.23, 0.14), escura, 4)
	Kit.caixa(carroca, Vector3(0.05, 0.06, 0.05), Vector3(0.34, 0.45, 0.14), Kit.luz_mat(Color("#ffd27a"), 3.0))
	# varais até o boi
	for z in [-0.1, 0.1]:
		Kit.caixa(carroca, Vector3(0.36, 0.02, 0.02), Vector3(0.5, 0.17, z), escura)
	# rodas
	for x in [-0.2, 0.2]:
		for z in [-0.2, 0.2]:
			var eixo := Node3D.new()
			eixo.position = Vector3(x, 0.13, z)
			carroca.add_child(eixo)
			Kit.cilindro(eixo, 0.13, 0.13, 0.04, Vector3(0, -0.02, 0), escura, 8, Vector3.ZERO).rotation = Vector3(PI * 0.5, 0, 0)
			var raio := Kit.bloco(eixo, Vector3(0.24, 0.025, 0.045), Vector3.ZERO, madeira)
			raio.rotation = Vector3.ZERO
			var raio2 := Kit.bloco(eixo, Vector3(0.025, 0.24, 0.045), Vector3.ZERO, madeira)
			raio2.rotation = Vector3.ZERO
			_rodas.append(eixo)


## Para a caravana entre a casa 16 e a casa 1, olhando para a casa 1.
func estacionar() -> void:
	if tabuleiro == null:
		return
	global_position = tabuleiro.ponto_partida()
	_ultima_pos = global_position
	_orientar((tabuleiro.ponto_estrada(0) - global_position).normalized(), true)
	_parar()


## Anda até `ponto` em `duracao` segundos (await). A carroça vira na curva.
func viajar(ponto: Vector3, duracao: float) -> void:
	var d := ponto - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	_orientar(d.normalized(), duracao < 0.12)
	_andando = true
	_animar_andar()
	var t := create_tween()
	t.tween_property(self, "global_position", ponto, duracao)
	await t.finished


func parar() -> void:
	_parar()


func _parar() -> void:
	_andando = false
	var costas := _de_costas()
	if boi:
		boi.tocar("parado_costas" if costas else "parado_frente")
	if escolta and _pose_escolta == "":
		escolta.tocar("parado_costas" if costas else "parado_frente")


func _animar_andar() -> void:
	var costas := _de_costas()
	if boi:
		boi.tocar("andar_costas" if costas else "andar_frente")
	if escolta and _pose_escolta == "":
		escolta.tocar("andar_costas" if costas else "andar_frente")


func _orientar(d: Vector3, imediato: bool) -> void:
	direcao = d
	var alvo := atan2(-d.z, d.x)
	if imediato:
		carroca.rotation.y = alvo
	else:
		var atual := carroca.rotation.y
		var diff := wrapf(alvo - atual, -PI, PI)
		create_tween().tween_property(carroca, "rotation:y", atual + diff, 0.12)
	if boi:
		boi.position = d * 0.62
	if escolta:
		escolta.position = -d * 0.56
	_atualizar_lados()


func _de_costas() -> bool:
	if tabuleiro == null or tabuleiro.camera == null:
		return false
	return direcao.dot(tabuleiro.camera.frente_no_chao()) > 0.05


func _atualizar_lados() -> void:
	if tabuleiro == null or tabuleiro.camera == null:
		return
	var esquerda := direcao.dot(tabuleiro.camera.direita_no_chao()) < 0.0
	var costas := _de_costas()
	# o quadro de frente olha para a direita-baixo; o de costas, para a direita-cima
	if boi:
		boi.espelhar = esquerda
	if escolta:
		escolta.espelhar = esquerda
	if _andando:
		_animar_andar()
	elif boi and boi.anim.begins_with("parado"):
		boi.tocar("parado_costas" if costas else "parado_frente")


func _process(_delta: float) -> void:
	var p := global_position
	var andou := (p - _ultima_pos).length()
	_ultima_pos = p
	if andou > 0.0001:
		for r in _rodas:
			r.rotate_object_local(Vector3.BACK, -andou / 0.13)
	if tabuleiro and tabuleiro.camera and tabuleiro.camera.girando():
		_atualizar_lados()
	if _lume:
		_lume.light_energy = 0.55 + 0.1 * sin(Time.get_ticks_msec() * 0.004)


# ======================================================================
# reações (GDD: comemoram Constelações, se assustam com Covis)
# ======================================================================

func comemorar() -> void:
	if escolta:
		_pose_escolta = "comemora"
		escolta.tocar("comemora")
		await get_tree().create_timer(0.9).timeout
		_pose_escolta = ""
		_retomar()


func assustar() -> void:
	if escolta:
		_pose_escolta = "susto"
		escolta.tocar("susto")


func guarda_alta() -> void:
	if escolta:
		_pose_escolta = "aparo"
		escolta.espelhar = false
		escolta.tocar("aparo", false)


func golpear() -> void:
	if escolta:
		_pose_escolta = "ataque"
		escolta.tocar("ataque", false)
		escolta.clarao(0.12)


func soltar_pose() -> void:
	_pose_escolta = ""
	_atualizar_lados()
	_retomar()


func _retomar() -> void:
	if _andando:
		_animar_andar()
	else:
		_parar()


## Onde a escolta está (para o monstro mirar e o anel de aviso).
func posicao_escolta() -> Vector3:
	return escolta.global_position if escolta else global_position
