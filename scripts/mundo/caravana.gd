class_name Caravana
extends Node3D
## A última caravana (GDD, "Caravana viva"): a carroça 3D leva Lume, a semente de luz, acesa lá dentro; o
## cavalo puxa e a escolta vai atrás. Cavalo e escolta são sprites de pixel art (SpritePixel, desenhados no
## Aseprite: tools/pixel/cavalo.lua e escolta.lua), em pé no mundo 3D e virados para a câmera. Eles
## comemoram Constelações, se assustam com Covis, e a escolta encara o monstro e apara os golpes.
##
## A caravana anda pelo caminho da estrada (Tabuleiro.ponto_estrada). O cavalo e a escolta espelham conforme
## o lado para onde vão na tela, e a escolta mostra as costas quando anda para longe da câmera.

const ESCALA_CARROCA := 3.0
const FRENTE_CAVALO := 1.95 ## distância do centro da carroça até o cavalo (metros)
const ATRAS_ESCOLTA := 1.45
const PASSO_FILA := 0.95 ## distância entre um da comitiva e o próximo, na fila atrás da escolta
## A comitiva: cada ponto de Escolta além da base vira gente de verdade andando atrás da carroça, em fila.
## O mercenário vem com cada Taverna na estrada; os recrutas, com o Recrutamento (na Etapa); o caçador e o
## cão, com cada Caçada (para sempre). Até este tanto de cada um aparece.
const MAX_COMITIVA := {"mercenario": 2, "recruta": 4, "cacador": 2}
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
var _lume: OmniLight3D
var _encarando := false
var _repouso := "parado" ## a pose da escolta entre um golpe e outro (guarda no combate)
var escala_sprites := 1.0 ## o menu põe a caravana mais perto da câmera e aumenta (pixel do sprite = 2 do render)
var _comitiva := {} ## tipo -> Array de SpritePixel (o caçador leva o cão junto, em "cao")
var _rastro: Array[Vector3] = [] ## por onde a caravana passou (o mais novo primeiro): a escolta e a fila seguem
var seguir_rastro := true ## a escolta e a comitiva andam atrás pela estrada (o menu desliga e arruma à mão)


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
	for s in _fila():
		s.tocar("anda")
	var t := create_tween()
	t.tween_property(self, "global_position", ponto, duracao)
	await t.finished


func parar() -> void:
	_parar()


func _parar() -> void:
	_andando = false
	cavalo.tocar("parado")
	escolta.tocar(_repouso)
	for s in _fila():
		s.tocar("parado")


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


func _process(_delta: float) -> void:
	var p := global_position
	var andou := (p - _ultima_pos).length()
	_ultima_pos = p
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
		for s in _fila():
			s.virar_para(direcao)


# ======================================================================
# reações (GDD: comemoram Constelações, se assustam com Covis; a escolta apara)
# ======================================================================

func _volta() -> String:
	return _repouso if _encarando or not _andando else "anda"


func comemorar() -> void:
	escolta.tocar("comemora", false, _volta())
	cavalo.tocar("relincha", false, "anda" if _andando else "parado")
	for s in _fila():
		s.tocar("comemora", false, "anda" if _andando else "parado")


func assustar() -> void:
	for s in _fila():
		s.tocar("susto", false, "anda" if _andando else "parado")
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


## O combate começa: a escolta sai de trás da carroça e vai para o lado da caravana que dá para a câmera,
## para o duelo não ficar escondido atrás da carroça e do cavalo. Devolve onde ela fica.
func ir_ao_duelo() -> Vector3:
	_encarando = true
	_repouso = "guarda"
	var cam := get_viewport().get_camera_3d()
	var para_camera := Vector3.BACK
	if cam:
		para_camera = cam.global_position - global_position
		para_camera.y = 0.0
		para_camera = para_camera.normalized()
	var alvo := global_position + para_camera * 1.9
	escolta.create_tween().tween_property(escolta, "global_position", alvo, 0.22).set_trans(Tween.TRANS_SINE)
	escolta.tocar("anda")
	return alvo


# ======================================================================
# a comitiva
# ======================================================================

## Acerta quem anda com a caravana conforme a jornada (chamada a cada vez que a tela atualiza).
func comitiva(run: Run) -> void:
	if run == null:
		return
	var tavernas := 0
	for c in run.estrada:
		if c.id_efetivo() == "taverna" and not c.devorada:
			tavernas += 1
	var querem := {"mercenario": tavernas, "recruta": run.escolta_temp, "cacador": run.escolta_perm}
	var mudou := false
	for tipo: String in querem:
		var lista: Array = _comitiva.get(tipo, [])
		var n := mini(int(querem[tipo]), int(MAX_COMITIVA[tipo]))
		while lista.size() < n:
			var novo := SpritePixel.criar(tipo, escala_sprites)
			add_child(novo)
			lista.append(novo)
			if tipo == "cacador":
				var cao := SpritePixel.criar("cao", escala_sprites)
				add_child(cao)
				var caes: Array = _comitiva.get("cao", [])
				caes.append(cao)
				_comitiva["cao"] = caes
			mudou = true
		while lista.size() > n:
			var sai: SpritePixel = lista.pop_back()
			Efeitos.baforada(self, sai.position, 0.6)
			sai.queue_free()
			if tipo == "cacador":
				var caes: Array = _comitiva.get("cao", [])
				if not caes.is_empty():
					var cao: SpritePixel = caes.pop_back()
					cao.queue_free()
			mudou = true
		_comitiva[tipo] = lista
	if mudou:
		_arrumar_fila(true)
		for s in _fila():
			if not s.has_meta("chegou"):
				s.set_meta("chegou", true)
				Efeitos.poeira(self, s.position)
				s.tocar("comemora", false, "anda" if _andando else "parado")


## Todos da comitiva, na ordem da fila (caçadores primeiro, depois mercenários e recrutas; o cão vai ao lado).
func _fila() -> Array[SpritePixel]:
	var t: Array[SpritePixel] = []
	for tipo in ["cacador", "cao", "mercenario", "recruta"]:
		for s in _comitiva.get(tipo, []):
			if is_instance_valid(s):
				t.append(s)
	return t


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


## A escolta e a comitiva seguem a caravana pela estrada, um atrás do outro, alternando um passo para cada
## lado; o cão anda ao lado do caçador.
func _seguir() -> void:
	if not seguir_rastro or not is_inside_tree():
		return
	if not _encarando:
		var r := _atras(ATRAS_ESCOLTA)
		# volta para a fila devagar (depois do duelo ela vem andando, não pula)
		escolta.position = escolta.position.lerp(Vector3(r[0]) - global_position, 0.2)
		escolta.virar_para(r[1])
	var k := 0
	var caes: Array = _comitiva.get("cao", [])
	for tipo in ["cacador", "mercenario", "recruta"]:
		var lista: Array = _comitiva.get(tipo, [])
		for i in lista.size():
			var s: SpritePixel = lista[i]
			k += 1
			var r := _atras(ATRAS_ESCOLTA + PASSO_FILA * k)
			var dir: Vector3 = r[1]
			var lado := Vector3(-dir.z, 0.0, dir.x)
			var desvio := 0.26 if k % 2 == 1 else -0.26
			s.position = Vector3(r[0]) + lado * desvio - global_position
			if not _encarando:
				s.virar_para(dir)
			if tipo == "cacador" and i < caes.size():
				var cao: SpritePixel = caes[i]
				cao.position = Vector3(r[0]) + lado * (-desvio * 1.8) + dir * 0.2 - global_position
				cao.virar_para(dir)


func _arrumar_fila(_imediato: bool) -> void:
	_seguir()
