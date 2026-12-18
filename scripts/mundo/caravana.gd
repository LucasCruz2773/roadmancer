class_name Caravana
extends Node3D
## A última caravana (GDD, "Caravana viva"): a carroça 3D leva Lume, a semente de luz, acesa lá dentro; o
## cavalo puxa e a escolta (o guerreiro) vai atrás, seguindo a estrada. Cavalo e escolta são sprites de pixel art (SpritePixel, desenhados no
## Aseprite: tools/pixel/cavalo.lua e escolta.lua), em pé no mundo 3D e virados para a câmera. Eles
## comemoram Constelações, se assustam com Covis, e a escolta encara o monstro e apara os golpes.
##
## A caravana anda pelo caminho da estrada (Tabuleiro.ponto_estrada). O cavalo e a escolta mostram o lado, as
## costas ou a frente conforme a direção na tela (SpritePixel.virar_para), e o passo das patas acompanha a
## velocidade da caravana (`ritmo`), para não patinarem na Procissão, que corre.

const ESCALA_CARROCA := 2.5
const FRENTE_CAVALO := 1.75 ## distância do centro da carroça até o cavalo (metros)
const ATRAS_ESCOLTA := 1.25
## Onde a escolta pode pisar: dentro da ilha (a pedra vai até 5,6 m do centro; sobra uma margem).
const LIMITE_ILHA := 4.9
## A velocidade em que o desenho anda sem patinar (metros por segundo, no ritmo normal da folha).
const PASSO_ESCOLTA := 1.0
const PASSO_CAVALO := 1.4
const RITMO_MAXIMO := 3.0
const COR_APARO := Color(1.0, 0.86, 0.5)
const COR_DOR := Color(1.0, 0.42, 0.32)

var tabuleiro: Tabuleiro
var carroca: Node3D
var cavalo: SpritePixel
var escolta: SpritePixel
var direcao := Vector3.FORWARD
var _rodas: Array[Node3D] = []
var _andando := false
var _ultima_pos := Vector3.ZERO
var _velocidade := 0.0 ## metros por segundo, suavizada (a Procissão anda aos saltos de casa em casa)
var _ultima_escolta := Vector3.ZERO
var _vel_escolta := 0.0
var _lume: OmniLight3D
var _encarando := false
var _repouso := "parado" ## a pose da escolta entre um golpe e outro (guarda no combate)
var escala_sprites := 1.0 ## o menu põe a caravana mais perto da câmera e aumenta (pixel do sprite = 2 do render)
var _rastro: Array[Vector3] = [] ## por onde a caravana passou (o mais novo primeiro): a escolta e a fila seguem
var lugar_monstro := Vector3.ZERO ## onde o monstro fica no duelo (escolhido junto com o lugar da escolta)
var seguir_rastro := true ## a escolta anda atrás da carroça pela estrada (o menu desliga e arruma à mão)


func _ready() -> void:
	carroca = Node3D.new()
	carroca.name = "Carroca"
	carroca.scale = Vector3.ONE * ESCALA_CARROCA
	add_child(carroca)
	_montar_carroca()
	cavalo = SpritePixel.criar("cavalo", escala_sprites)
	add_child(cavalo)
	escolta = SpritePixel.criar("escolta", escala_sprites)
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
	_semear_rastro()
	_orientar((tabuleiro.ponto_estrada(0) - global_position).normalized(), true)
	_parar()


## Anda até `ponto` em `duracao` segundos (await). A carroça vira na curva; o cavalo e a escolta andam.
func viajar(ponto: Vector3, duracao: float) -> void:
	var d := ponto - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	_orientar(d.normalized(), duracao < 0.12)
	_andando = true
	cavalo.tocar("anda")
	if not _encarando:
		escolta.tocar("anda")
	var t := create_tween()
	t.tween_property(self, "global_position", ponto, duracao)
	await t.finished


func parar() -> void:
	_parar()


func _parar() -> void:
	_andando = false
	cavalo.tocar("parado")
	escolta.tocar(_repouso)


func _orientar(d: Vector3, imediato: bool) -> void:
	direcao = d
	var alvo := atan2(-d.z, d.x)
	var pos_cavalo := d * FRENTE_CAVALO
	if imediato:
		carroca.rotation.y = alvo
		cavalo.position = pos_cavalo
	else:
		var atual := carroca.rotation.y
		var diff := wrapf(alvo - atual, -PI, PI)
		var t := create_tween().set_parallel()
		t.tween_property(carroca, "rotation:y", atual + diff, 0.14)
		t.tween_property(cavalo, "position", pos_cavalo, 0.14)
	cavalo.virar_para(d)
	if not seguir_rastro:
		escolta.position = -d * ATRAS_ESCOLTA
		if not _encarando:
			escolta.virar_para(d)
	_seguir()


func _process(delta: float) -> void:
	var p := global_position
	var andou := (p - _ultima_pos).length()
	_ultima_pos = p
	_ritmo_dos_passos(andou, delta)
	if andou > 0.0001:
		for r in _rodas:
			r.rotate_object_local(Vector3.BACK, -andou / (0.13 * ESCALA_CARROCA))
	if _lume:
		_lume.light_energy = 0.55 + 0.1 * sin(Time.get_ticks_msec() * 0.004)
	if andou > 0.0001:
		_marcar_rastro()
	_seguir()
	# a câmera gira: a escolta e o cavalo continuam virados para onde vão (espelho e costas)
	if tabuleiro and tabuleiro.camera and tabuleiro.camera.girando():
		cavalo.virar_para(direcao)
		if not _encarando:
			escolta.virar_para(direcao)


## O passo acompanha a velocidade: a Procissão corre de casa em casa, então as patas e as pernas aceleram
## (até RITMO_MAXIMO); devagar, o ritmo normal da folha. A velocidade é suavizada para o passo não piscar
## entre um salto e a parada na casa.
func _ritmo_dos_passos(andou: float, delta: float) -> void:
	if delta <= 0.0:
		return
	var k := 1.0 - exp(-delta * 4.0)
	_velocidade = lerpf(_velocidade, andou / delta, k)
	cavalo.ritmo = clampf(_velocidade / PASSO_CAVALO, 1.0, RITMO_MAXIMO)
	var pe := escolta.global_position
	var andou_escolta := pe.distance_to(_ultima_escolta)
	_ultima_escolta = pe
	_vel_escolta = lerpf(_vel_escolta, andou_escolta / delta, k)
	escolta.ritmo = clampf(_vel_escolta / PASSO_ESCOLTA, 1.0, RITMO_MAXIMO)


# ======================================================================
# reações (GDD: comemoram Constelações, se assustam com Covis; a escolta apara)
# ======================================================================

func _volta() -> String:
	return _repouso if _encarando or not _andando else "anda"


func comemorar() -> void:
	escolta.tocar("comemora", false, _volta())
	cavalo.tocar("relincha", false, "anda" if _andando else "parado")


func assustar() -> void:
	escolta.tocar("susto", false, _volta())
	cavalo.tocar("empina", false, "parado")


## A escolta vira para o monstro e fica em guarda até o combate acabar.
func encarar(ponto: Vector3) -> void:
	_encarando = true
	_repouso = "guarda"
	escolta.virar_para(ponto - escolta.global_position)
	escolta.tocar("guarda")


## O jogador apertou: o escudo na frente (o resultado vem depois, em aparou/esquivou/ferida).
func guarda_alta() -> void:
	escolta.tocar("guarda")


func aparou() -> void:
	escolta.tocar("aparo", false, _repouso)
	escolta.clarao(0.25, COR_APARO)


func esquivou() -> void:
	escolta.tocar("susto", false, _repouso)


func ferida() -> void:
	escolta.tocar("ferido", false, _repouso)
	escolta.clarao(0.3, COR_DOR)
	cavalo.tocar("empina", false, "parado")


func golpear() -> void:
	escolta.tocar("golpe", false, _repouso)


## Entre um golpe e outro: volta para a guarda (no combate) ou para o normal.
func soltar_pose() -> void:
	escolta.tocar(_volta())


## Fim do combate: a escolta abaixa o escudo e volta a olhar para a estrada.
func fim_do_combate() -> void:
	_encarando = false
	_repouso = "parado"
	escolta.virar_para(direcao)
	escolta.tocar(_volta())


## Onde a escolta está (para o monstro mirar e o anel de aviso).
func posicao_escolta() -> Vector3:
	return escolta.global_position


## O combate começa: a escolta vai para um lugar à vista, perto da caravana (do lado que dá para a câmera, do
## lado de dentro da ilha, atrás da carroça ou na frente do cavalo), e o monstro fica ao lado dela na tela, a
## `longe` metros. Os dois lugares são escolhidos juntos: em cima da ilha e o mais longe possível (na tela) da
## carroça, do cavalo e da Fogueira, para o duelo não ficar escondido. Devolve o lugar da escolta; o do
## monstro fica em `lugar_monstro`.
func ir_ao_duelo(longe := 2.0) -> Vector3:
	_encarando = true
	_repouso = "guarda"
	var cam := get_viewport().get_camera_3d()
	var d := direcao
	var lado := Vector3(-d.z, 0.0, d.x)
	var c := global_position
	var direita := Vector3.RIGHT
	if cam:
		direita = cam.global_basis.x
		direita.y = 0.0
		direita = direita.normalized()
	var evitar: Array[Vector3] = [c, cavalo.global_position]
	if tabuleiro and tabuleiro.fogueira:
		evitar.append(tabuleiro.fogueira.global_position)
	var lugares := [c + lado * 1.9, c - lado * 1.9, c - d * 2.7, c + d * 3.9, c - d * 2.2 + lado * 1.6,
		c - d * 2.2 - lado * 1.6]
	var melhor := c - d * ATRAS_ESCOLTA
	var melhor_monstro := melhor + direita * longe
	var nota := -INF
	for p: Vector3 in lugares:
		if not _na_ilha(p):
			continue
		for sinal in [1.0, -1.0]:
			var m: Vector3 = p + direita * sinal * longe
			if not _na_ilha(m):
				continue
			var n := minf(_folga_na_tela(cam, p, evitar), _folga_na_tela(cam, m, evitar))
			# na frente da carroça (mais perto da câmera) ganha um pouco
			if cam and cam.global_position.distance_to(p) < cam.global_position.distance_to(c):
				n += 12.0
			if n > nota:
				nota = n
				melhor = p
				melhor_monstro = m
	lugar_monstro = melhor_monstro
	escolta.create_tween().tween_property(escolta, "global_position", melhor, 0.22).set_trans(Tween.TRANS_SINE)
	escolta.tocar("anda")
	return melhor


func _na_ilha(p: Vector3) -> bool:
	return absf(p.x) <= LIMITE_ILHA and absf(p.z) <= LIMITE_ILHA


## A menor distância na tela (pixels do render) de `p` até os pontos de `evitar`.
func _folga_na_tela(cam: Camera3D, p: Vector3, evitar: Array[Vector3]) -> float:
	if cam == null:
		return 0.0
	var tela := cam.unproject_position(p)
	var menor := INF
	for e in evitar:
		menor = minf(menor, tela.distance_to(cam.unproject_position(e)))
	return menor


# ======================================================================
# o rastro (a escolta segue a carroça pela estrada)
# ======================================================================

## O rastro começa com a estrada de trás (a caravana estaciona entre a casa 16 e a 1: atrás dela vêm a 16,
## a 15...), para a fila já nascer em cima da estrada.
func _semear_rastro() -> void:
	_rastro.clear()
	_rastro.append(global_position)
	if tabuleiro:
		for k in range(15, 6, -1):
			_rastro.append(tabuleiro.ponto_estrada(k))


func _marcar_rastro() -> void:
	var p := global_position
	if _rastro.is_empty() or _rastro[0].distance_to(p) > 0.06:
		_rastro.push_front(p)
		if _rastro.size() > 500:
			_rastro.resize(500)


## O ponto `dist` metros atrás da caravana, por onde ela passou, e a direção em que a estrada vai ali.
func _atras(dist: float) -> Array:
	var resto := dist
	var a := global_position
	for b in _rastro:
		var seg := a.distance_to(b)
		if seg > 0.0001 and seg >= resto:
			return [a.lerp(b, resto / seg), (a - b).normalized()]
		resto -= seg
		a = b
	return [a - direcao * resto, direcao]


## A escolta segue a caravana pela estrada, pelo rastro (vira a curva depois da carroça, como de verdade).
func _seguir() -> void:
	if not seguir_rastro or not is_inside_tree():
		return
	if not _encarando:
		var r := _atras(ATRAS_ESCOLTA)
		# volta para trás da carroça devagar (depois do duelo ela vem andando, não pula)
		escolta.position = escolta.position.lerp(Vector3(r[0]) - global_position, 0.2)
		escolta.virar_para(r[1])


