class_name Aparo
extends Node
## O combate curto com aparo (GDD, "Aparo e contra-ataque", inspirado em Clair Obscur: Expedition 33).
## O monstro anuncia cada golpe com um anel no chão que encolhe até o momento do impacto (e um brilho e um
## som antes). Apertar no impacto: APARO (janela curta, ~100 ms) evita e carrega o contra-ataque; ESQUIVA
## (janela larga, ~250 ms) só evita. O Golpe Dourado pede SALTO (outra tecla). Fintas atrasam o golpe.
## O aparo é bônus, nunca requisito: quem decide a vitória é a Procissão (Escolta contra Força).
##
## Teclas: Espaço / J / clique esquerdo = aparar; W / ↑ / K / clique direito = saltar.
## Durante os golpes a velocidade é sempre 1x (a partida não acelera o combate).

const JANELA_APARO := 0.05 ## ± segundos (janela de 100 ms)
const JANELA_ESQUIVA := 0.125 ## ± segundos (janela de 250 ms)
const PREPARO := 0.95 ## do anel aparecer até o impacto
const PREPARO_RAPIDO := 0.6
const FINTA := 0.32 ## quanto a finta segura o golpe

var tabuleiro: Tabuleiro
var hud: HUD
var fator_janela := 1.0 ## Broquel de Cobre: 1,3
var automatico := false ## teste: aperta sozinho (segue `roteiro`, ou apara tudo)
var roteiro: Array = []
var ultimo_resultado: Array = []

var _monstro: SpritePixel
var _duelo := Vector3.INF ## onde a escolta fica no duelo (ela ainda está indo para lá)
var _bando: Array[SpritePixel] = [] ## os outros corvos da revoada
var _anel: MeshInstance3D
var _mat_anel: StandardMaterial3D
var _escutando := false
var _apertou_em := -1.0
var _apertou := ""
var _relogio0 := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _agora() -> float:
	return float(Time.get_ticks_usec() - _relogio0) / 1000000.0


func _input(event: InputEvent) -> void:
	if not _escutando or _apertou != "":
		return
	var acao := ""
	if event.is_action_pressed("aparar"):
		acao = "aparar"
	elif event.is_action_pressed("saltar"):
		acao = "saltar"
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			acao = "aparar"
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			acao = "saltar"
	if acao != "":
		_apertou = acao
		_apertou_em = _agora()
		get_viewport().set_input_as_handled()
		if tabuleiro and tabuleiro.caravana:
			tabuleiro.caravana.guarda_alta()


## Roda o combate e devolve um resultado por golpe ("perfeito", "esquiva", "salto" ou "acerto").
func combate(c: Dictionary) -> Array:
	var resultados: Array = []
	var golpes: int = c["golpes"]
	var casa: int = c["casa"]
	var dourados: Array = c.get("dourados", [])
	var fintas: bool = c.get("fintas", false)
	var rapido: bool = c.get("rapido", false)
	var car := tabuleiro.caravana
	car.parar()
	car.assustar()
	_mostrar_monstro(c)
	_enquadrar(car)
	var nome := "REVOADA DE CORVOS!" if c["tipo"] == "revoada" else (
		"O ESPANTALHO ATACA!" if c["tipo"] == "espantalho" else Cartas.nome(String(c.get("id", ""))).to_upper() + "!")
	hud.faixa(nome, Color("#e9a19a"), 0.6, Estilo.F_GRANDE,
		"Escolta %d contra Força %d" % [int(c["escolta"]), int(c["forca"])] if c["tipo"] == "covil" else
		("SALTE no impacto (W ou clique direito)" if c["tipo"] == "espantalho" else "Apare no impacto (Espaço)"))
	await get_tree().create_timer(0.85).timeout
	car.soltar_pose()
	for k in golpes:
		var dourado: bool = dourados.has(k)
		var finta := fintas and k % 2 == 1
		var r: String = await _golpe(car, dourado, finta, rapido, k)
		resultados.append(r)
		await get_tree().create_timer(0.18 if rapido else 0.3).timeout
	var todos := golpes > 0
	for r in resultados:
		if r != "perfeito" and r != "salto":
			todos = false
	if todos and c["tipo"] == "covil":
		hud.faixa("CONTRA-ATAQUE!", Estilo.BRILHO_CLARO, 0.5, Estilo.F_GRANDE)
		Som.efeito("contra_ataque")
		car.golpear()
		await get_tree().create_timer(0.3).timeout
		if _monstro:
			_monstro.tocar("ferido", false, "parado")
			_monstro.clarao(0.3, Color(1.0, 0.42, 0.32))
		await get_tree().create_timer(0.5).timeout
	_esconder_monstro()
	car.fim_do_combate()
	tabuleiro.camera.voltar()
	ultimo_resultado = resultados
	return resultados


func _golpe(car: Caravana, dourado: bool, finta: bool, rapido: bool, k: int) -> String:
	var preparo := PREPARO_RAPIDO if rapido else PREPARO
	var alvo := car.posicao_escolta()
	_mostrar_anel(alvo, dourado)
	_relogio0 = Time.get_ticks_usec()
	var impacto := preparo + (FINTA if finta else 0.0)
	_apertou = ""
	_apertou_em = -1.0
	_escutando = true
	var avisou := false
	var saltou := false
	var monstro_de := _monstro.global_position if _monstro else Vector3.ZERO
	while true:
		var t := _agora()
		# o anel encolhe até o impacto (a finta segura no meio do caminho)
		var prog := 0.0
		if finta:
			var meio := preparo * 0.6
			if t < meio:
				prog = 0.6 * t / meio
			elif t < meio + FINTA:
				prog = 0.6
			else:
				prog = 0.6 + 0.4 * (t - meio - FINTA) / (preparo - meio)
		else:
			prog = t / preparo
		prog = clampf(prog, 0.0, 1.0)
		var raio := lerpf(1.25, 0.26, prog)
		_anel.scale = Vector3(raio, 0.06, raio)
		_mat_anel.albedo_color.a = lerpf(0.5, 1.0, prog)
		if not avisou and t >= impacto - 0.35:
			avisou = true
			Som.efeito("aviso", 0.0, 1.25 if dourado else 1.0)
			if _monstro:
				_monstro.clarao(0.12, Color(1.0, 0.95, 0.85))
				_monstro.tocar("bote", false, "parado")
		if _monstro and not saltou and t >= impacto - 0.16:
			saltou = true
			var tw := _monstro.create_tween()
			tw.tween_property(_monstro, "global_position", alvo.lerp(monstro_de, 0.3) + Vector3(0, 0.15, 0), 0.16)
		if automatico and _apertou == "" and t >= impacto - 0.01:
			var quer: String = roteiro[k] if k < roteiro.size() else ("salto" if dourado else "perfeito")
			if quer != "acerto":
				_apertou = "saltar" if quer == "salto" else "aparar"
				_apertou_em = impacto + (0.09 if quer == "esquiva" else 0.0)
				car.guarda_alta()
		if t >= impacto + JANELA_ESQUIVA * fator_janela + 0.02:
			break
		await get_tree().process_frame
	_escutando = false
	var r := "acerto"
	if _apertou != "":
		var dt := absf(_apertou_em - impacto)
		if dourado:
			if _apertou == "saltar" and dt <= JANELA_ESQUIVA * fator_janela:
				r = "salto"
		elif _apertou == "aparar":
			if dt <= JANELA_APARO * fator_janela:
				r = "perfeito"
			elif dt <= JANELA_ESQUIVA * fator_janela:
				r = "esquiva"
	_feedback(r, alvo, dourado)
	_anel.visible = false
	if _monstro:
		var volta := _monstro.create_tween()
		volta.tween_property(_monstro, "global_position", monstro_de, 0.25).set_delay(0.08)
	await get_tree().create_timer(0.12).timeout
	car.soltar_pose()
	return r


func _feedback(r: String, alvo: Vector3, dourado: bool) -> void:
	var tela := _na_tela(alvo + Vector3(0, 1.0, 0))
	match r:
		"perfeito", "salto":
			Som.efeito("salto" if r == "salto" else "aparo")
			hud.pipoca("PERFEITO!" if r == "perfeito" else "SALTO!", tela, Color("#ffffff"), Estilo.F_GRANDE)
			tabuleiro.caravana.aparou()
			tabuleiro._anel(alvo + Vector3(0, 0.3, 0), Color(1, 1, 1, 1), 0.2, 1.4, 0.25)
			if _monstro:
				_monstro.tocar("ferido", false, "parado")
				_monstro.clarao(0.25, Color(1.0, 0.95, 0.85))
			_camera_lenta(0.15)
		"esquiva":
			tabuleiro.caravana.esquivou()
			Som.efeito("esquiva")
			hud.pipoca("ESQUIVA", tela, Color("#bfe6ff"), Estilo.F_MEDIA)
		_:
			tabuleiro.caravana.ferida()
			Som.efeito("acerto")
			hud.pipoca("ACERTOU" if not dourado else "ERROU O SALTO", tela, Estilo.FERVOR_CLARO, Estilo.F_MEDIA)
			_tremer()


func _na_tela(p: Vector3) -> Vector2:
	var vp := tabuleiro.get_viewport()
	var cont := vp.get_parent() as SubViewportContainer
	var esc := float(cont.stretch_shrink) if cont else 3.0
	return tabuleiro.camera.unproject_position(p) * esc


func _camera_lenta(duracao: float) -> void:
	Engine.time_scale = 0.25
	await get_tree().create_timer(duracao, true, false, true).timeout
	Engine.time_scale = 1.0


func _tremer() -> void:
	tabuleiro.camera.tremer(0.1)


## A câmera chega perto da briga: o meio entre a escolta e o monstro (ou a caravana, nos eventos).
func _enquadrar(car: Caravana) -> void:
	var centro := _duelo if _duelo != Vector3.INF else car.posicao_escolta()
	if _monstro:
		centro = centro.lerp(_monstro.global_position, 0.5)
	tabuleiro.camera.focar(centro + Vector3(0, 0.5, 0), 12.5 if _monstro == null or _monstro.nome != "dragao" else 15.0)


func _mostrar_anel(pos: Vector3, dourado: bool) -> void:
	if _anel == null:
		_anel = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.86
		t.outer_radius = 1.0
		t.rings = 32
		t.ring_segments = 4
		_anel.mesh = t
		_mat_anel = StandardMaterial3D.new()
		_mat_anel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_anel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_anel.no_depth_test = true
		_mat_anel.render_priority = 5
		_anel.material_override = _mat_anel
		_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tabuleiro.add_child(_anel)
	_mat_anel.albedo_color = Color("#f0c64a") if dourado else Color("#ff6a4a")
	_anel.global_position = pos + Vector3(0, 0.05, 0)
	_anel.visible = true


## O monstro sai da Bruma: o do Covil (goblin, lobo, esqueleto, harpia, mímico ou dragão), o Espantalho
## Faminto ou a revoada de corvos. Ele aparece atrás da escolta, pela estrada (os dois ficam de perfil
## para a câmera), numa baforada de névoa, e a escolta vira para ele.
## Quanto o monstro fica longe da escolta no duelo (metros; os desenhos têm larguras diferentes).
const DISTANCIA_DUELO := {"lobo": 2.1, "goblin": 1.7, "esqueleto": 1.7, "harpia": 2.0, "mimico": 1.8, "dragao": 3.4,
	"espantalho": 1.8, "corvo": 1.6}


func _mostrar_monstro(c: Dictionary) -> void:
	var tipo := ""
	match String(c["tipo"]):
		"covil":
			tipo = String(c.get("monstro", "lobo"))
		"espantalho":
			tipo = "espantalho"
		"revoada":
			tipo = "corvo"
	if tipo == "":
		return
	_monstro = SpritePixel.criar(tipo)
	tabuleiro.add_child(_monstro)
	var i: int = c["casa"]
	var esc := tabuleiro.caravana.ir_ao_duelo()
	_duelo = esc
	var fora := tabuleiro.posicao_da_peca(i) - tabuleiro.ponto_estrada(i)
	fora.y = 0.0
	var ao_longo := tabuleiro.caravana.direcao
	var lado := fora - ao_longo * fora.dot(ao_longo)
	lado = lado.normalized() if lado.length() > 0.05 else fora.normalized()
	# o duelo de lado, como num livro ilustrado: o monstro fica à esquerda ou à direita da escolta na tela,
	# do lado do Covil, longe o bastante para os dois desenhos não se cobrirem
	var direita := tabuleiro.camera.global_basis.x
	direita.y = 0.0
	direita = direita.normalized()
	var sinal := 1.0 if (tabuleiro.posicao_da_peca(i) - esc).dot(direita) >= 0.0 else -1.0
	var longe: float = DISTANCIA_DUELO.get(tipo, 1.8)
	var voa := tipo in ["harpia", "corvo"]
	# o monstro também fica em cima da ilha: se o lado do Covil cai no vazio, ele vem pelo outro lado
	var pos := esc + direita * sinal * longe
	if absf(pos.x) > Caravana.LIMITE_ILHA or absf(pos.z) > Caravana.LIMITE_ILHA:
		pos = esc - direita * sinal * longe
	pos.x = clampf(pos.x, -Caravana.LIMITE_ILHA, Caravana.LIMITE_ILHA)
	pos.z = clampf(pos.z, -Caravana.LIMITE_ILHA, Caravana.LIMITE_ILHA)
	_monstro.global_position = pos + Vector3(0, 0.7 if voa else 0.0, 0)
	_monstro.virar_para(esc - _monstro.global_position)
	if tipo == "corvo":
		# a revoada: mais dois corvos rodeando, em lugares marcados
		for k in 2:
			var b := SpritePixel.criar("corvo")
			tabuleiro.add_child(b)
			b.global_position = _monstro.global_position + lado * (0.6 + k * 0.5) + Vector3(0, 0.35 * (k + 1), 0) \
				- ao_longo * 0.4 * k
			b.virar_para(esc - b.global_position)
			_bando.append(b)
	Efeitos.baforada(tabuleiro, _monstro.global_position, 1.4 if tipo == "dragao" else 1.0)
	_luz_combate(esc.lerp(_monstro.global_position, 0.5))
	tabuleiro.caravana.encarar(_monstro.global_position)
	# sai da Bruma subindo, como pop-up de livro, e assenta
	var pos_final := _monstro.position
	_monstro.position += Vector3(0, -0.7, 0)
	_monstro.create_tween().tween_property(_monstro, "position", pos_final, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tabuleiro.camera.tremer(0.06)


## Uma luz fria em cima da briga, para a escolta e o monstro aparecerem na noite.
var _luz: OmniLight3D


func _luz_combate(p: Vector3) -> void:
	if _luz == null:
		_luz = OmniLight3D.new()
		_luz.light_color = Color("#b9d0ff")
		_luz.omni_range = 3.0
		_luz.shadow_enabled = false
		_luz.light_volumetric_fog_energy = 0.25
		tabuleiro.add_child(_luz)
	_luz.global_position = p + Vector3(0, 1.4, 0)
	_luz.light_energy = 0.0
	_luz.visible = true
	create_tween().tween_property(_luz, "light_energy", 0.85, 0.4)


func _esconder_monstro() -> void:
	if _luz:
		var l := _luz
		create_tween().tween_property(l, "light_energy", 0.0, 0.4).finished.connect(func() -> void: l.visible = false)
	var todos: Array[SpritePixel] = _bando.duplicate()
	_bando.clear()
	if _monstro:
		todos.append(_monstro)
		_monstro = null
	for m in todos:
		Efeitos.baforada(tabuleiro, m.global_position, 0.8)
		var t := m.create_tween().set_parallel()
		t.tween_property(m, "position", m.position + Vector3(0, -0.8, 0), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(m.queue_free)
