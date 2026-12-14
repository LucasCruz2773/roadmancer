class_name Caravana
extends Node3D
## A última caravana (GDD, "Caravana viva"): a carroça leva Lume, a semente de luz, acesa lá dentro; o
## cavalo puxa e a escolta vai atrás. Tudo em 3D: a carroça é um veículo e o cavalo e a escolta são
## `Boneco`s (juntas animadas por poses, com luz em faixas e contorno de pixel). Eles comemoram
## Constelações, se assustam com Covis, e a escolta encara o monstro e apara os golpes.
##
## A caravana anda pelo caminho da estrada (Tabuleiro.ponto_estrada). O cavalo e a escolta viram para a
## direção da viagem; como são modelos 3D, a câmera pode girar à vontade.

const ESCALA_CARROCA := 1.2
const FRENTE_CAVALO := 0.95 ## distância do centro da carroça até o cavalo (metros)
const ATRAS_ESCOLTA := 0.62

var tabuleiro: Tabuleiro
var carroca: Node3D
var cavalo: Boneco
var escolta: Boneco
var direcao := Vector3.FORWARD
var _rodas: Array[Node3D] = []
var _andando := false
var _ultima_pos := Vector3.ZERO
var _lume: OmniLight3D
var _encarando := false


func _ready() -> void:
	carroca = Node3D.new()
	carroca.name = "Carroca"
	carroca.scale = Vector3.ONE * ESCALA_CARROCA
	add_child(carroca)
	_montar_carroca()
	cavalo = Boneco.criar("cavalo")
	add_child(cavalo)
	escolta = Boneco.criar("escolta")
	add_child(escolta)
	_ultima_pos = global_position
	_orientar(direcao, true)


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


## Anda até `ponto` em `duracao` segundos (await). A carroça vira na curva; o passo do cavalo e da escolta
## acompanha a velocidade.
func viajar(ponto: Vector3, duracao: float) -> void:
	var d := ponto - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	_orientar(d.normalized(), duracao < 0.12)
	_andando = true
	var ritmo := clampf(d.length() / maxf(duracao, 0.01) / 1.6, 0.7, 2.4)
	for b: Boneco in [cavalo, escolta]:
		b.ritmo = ritmo
		b.andar(true)
	var t := create_tween()
	t.tween_property(self, "global_position", ponto, duracao)
	await t.finished


func parar() -> void:
	_parar()


func _parar() -> void:
	_andando = false
	cavalo.andar(false)
	escolta.andar(false)


func _orientar(d: Vector3, imediato: bool) -> void:
	direcao = d
	var alvo := atan2(-d.z, d.x)
	var pos_cavalo := d * FRENTE_CAVALO
	var pos_escolta := -d * ATRAS_ESCOLTA
	if imediato:
		carroca.rotation.y = alvo
		cavalo.position = pos_cavalo
		escolta.position = pos_escolta
	else:
		var atual := carroca.rotation.y
		var diff := wrapf(alvo - atual, -PI, PI)
		var t := create_tween().set_parallel()
		t.tween_property(carroca, "rotation:y", atual + diff, 0.14)
		t.tween_property(cavalo, "position", pos_cavalo, 0.14)
		t.tween_property(escolta, "position", pos_escolta, 0.14)
	cavalo.olhar_para(d, imediato)
	if not _encarando:
		escolta.olhar_para(d, imediato)


func _process(_delta: float) -> void:
	var p := global_position
	var andou := (p - _ultima_pos).length()
	_ultima_pos = p
	if andou > 0.0001:
		for r in _rodas:
			r.rotate_object_local(Vector3.BACK, -andou / (0.13 * ESCALA_CARROCA))
	if _lume:
		_lume.light_energy = 0.55 + 0.1 * sin(Time.get_ticks_msec() * 0.004)


# ======================================================================
# reações (GDD: comemoram Constelações, se assustam com Covis; a escolta apara)
# ======================================================================

func comemorar() -> void:
	escolta.acao("comemora")
	cavalo.acao("comemora")


func assustar() -> void:
	escolta.acao("susto")
	cavalo.acao("susto")


## A escolta vira para o monstro e fica em guarda baixa até o combate acabar.
func encarar(ponto: Vector3) -> void:
	_encarando = true
	escolta.repouso = "alerta"
	escolta.olhar_para(ponto - escolta.global_position)
	if not escolta.em_acao():
		escolta.segurar("alerta")


## O jogador apertou: o escudo sobe (o resultado vem depois, em aparou/esquivou/ferida).
func guarda_alta() -> void:
	escolta.segurar("guarda")


func aparou() -> void:
	escolta.acao("aparo")


func esquivou() -> void:
	escolta.acao("esquiva")


func ferida() -> void:
	escolta.acao("ferido")
	cavalo.acao("susto")


func golpear() -> void:
	escolta.acao("golpe")


## Volta à guarda baixa entre um golpe e outro (se ainda está encarando) ou ao normal.
func soltar_pose() -> void:
	if escolta.em_acao():
		return
	if _encarando:
		escolta.segurar("alerta")
	else:
		escolta.soltar()


## Fim do combate: a escolta volta a olhar para a estrada.
func fim_do_combate() -> void:
	_encarando = false
	escolta.repouso = ""
	if not escolta.em_acao():
		escolta.soltar()
	escolta.olhar_para(direcao)


## Onde a escolta está (para o monstro mirar e o anel de aviso).
func posicao_escolta() -> Vector3:
	return escolta.global_position
