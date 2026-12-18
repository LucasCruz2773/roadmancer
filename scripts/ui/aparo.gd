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
var _tecla: TeclaAparo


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
		if _tecla:
			_tecla.apertar()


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
		await _contra_ataque(car)
	_esconder_tecla()
	_esconder_monstro()
	car.fim_do_combate()
	tabuleiro.camera.voltar()
	ultimo_resultado = resultados
	return resultados


## O contra-ataque depois de aparar todos os golpes: a escolta avança até o monstro, corta duas vezes (os
## arcos brancos, faíscas), o monstro é jogado para trás e ela volta para o lugar.
func _contra_ataque(car: Caravana) -> void:
	var esc := car.escolta
	var de := esc.global_position
	if _monstro == null:
		car.golpear()
		await get_tree().create_timer(0.5).timeout
		return
	var m0 := _monstro.global_position
	var dir := _de(de, m0)
	var perto := _contato(m0, de)
	perto = Vector3(perto.x, de.y, perto.z)
	var ida := esc.create_tween()
	ida.tween_property(esc, "global_position", perto, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ida.finished
	var para_esquerda := dir.dot(tabuleiro.camera.global_basis.x) < 0.0
	for k in 2:
		car.golpear()
		var alto := m0 + Vector3(0, 0.75 + 0.2 * k, 0) - dir * 0.2
		Efeitos.corte(tabuleiro, alto, Color("#fff6d8"), -30.0 if k == 0 else 25.0, para_esquerda, 1.7)
		Efeitos.faiscas_de_aco(tabuleiro, alto, Color("#ffd27a"), 18)
		_monstro.tocar("ferido", false, "parado")
		_monstro.clarao(0.22, Color(1.0, 0.42, 0.32))
		tabuleiro.camera.tremer(0.08)
		await get_tree().create_timer(0.2).timeout
	var empurra := _monstro.create_tween()
	empurra.tween_property(_monstro, "global_position", m0 + dir * 0.6, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var volta := esc.create_tween()
	volta.tween_property(esc, "global_position", de, 0.3).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.4).timeout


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
	var contato := _contato(alvo, monstro_de)
	var afastar := _de(alvo, monstro_de)
	_mostrar_tecla(dourado)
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
		if _tecla:
			_tecla.carga = prog
			_tecla.na_hora = absf(t - impacto) <= JANELA_APARO * fator_janela * (2.5 if dourado else 1.0)
			_tecla.position = (_na_tela(car.posicao_escolta() + Vector3(0, 1.9, 0)) - _tecla.size * 0.5).floor()
		if not avisou and t >= impacto - 0.35:
			avisou = true
			Som.efeito("aviso", 0.0, 1.25 if dourado else 1.0)
			if _monstro:
				# antecipação: o monstro recua um pouco, pisca e arma o bote
				_monstro.clarao(0.12, Color(1.0, 0.95, 0.85))
				_monstro.tocar("bote", false, "parado")
				_monstro.create_tween().tween_property(_monstro, "global_position", monstro_de + afastar * 0.22, 0.18) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if _monstro and not saltou and t >= impacto - 0.1:
			saltou = true
			# o bote vai até encostar na escolta, nunca através dela
			_monstro.create_tween().tween_property(_monstro, "global_position", contato, 0.1).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_IN)
		if automatico and _apertou == "" and t >= impacto - 0.01:
			var quer: String = roteiro[k] if k < roteiro.size() else ("salto" if dourado else "perfeito")
			if quer != "acerto":
				_apertou = "saltar" if quer == "salto" else "aparar"
				_apertou_em = impacto + (0.09 if quer == "esquiva" else 0.0)
				car.guarda_alta()
				if _tecla:
					_tecla.apertar()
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
	if _tecla:
		_tecla.resultado(r)
	_feedback(r, alvo, dourado, contato, afastar)
	_anel.visible = false
	if _monstro:
		var volta := _monstro.create_tween()
		if r == "perfeito" or r == "salto":
			# o aparo empurra o monstro para trás, e ele volta para o lugar
			volta.tween_property(_monstro, "global_position", monstro_de + afastar * 0.45, 0.12).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_OUT)
			volta.tween_property(_monstro, "global_position", monstro_de, 0.28).set_trans(Tween.TRANS_SINE)
		else:
			volta.tween_property(_monstro, "global_position", monstro_de, 0.25).set_delay(0.08)
	await get_tree().create_timer(0.12).timeout
	car.soltar_pose()
	return r


## A direção (no chão) da escolta para o monstro.
func _de(alvo: Vector3, monstro: Vector3) -> Vector3:
	var d := monstro - alvo
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.RIGHT


## Onde o bote do monstro para: encostado na escolta (meia largura dele e meia dela), na altura do monstro.
func _contato(alvo: Vector3, monstro: Vector3) -> Vector3:
	if _monstro == null:
		return alvo
	var folga := (float(_monstro._w) * 0.31 + 9.0) * SpritePixel.PIXEL
	var p := alvo + _de(alvo, monstro) * folga
	p.y = monstro.y
	return p


func _feedback(r: String, alvo: Vector3, dourado: bool, contato := Vector3.INF, afastar := Vector3.RIGHT) -> void:
	var tela := _na_tela(alvo + Vector3(0, 1.0, 0))
	var meio := alvo.lerp(contato, 0.5) + Vector3(0, 0.75, 0) if contato != Vector3.INF else alvo + Vector3(0, 0.75, 0)
	var esc := tabuleiro.caravana.escolta
	var para_esquerda := afastar.dot(tabuleiro.camera.global_basis.x) < 0.0
	match r:
		"perfeito", "salto":
			Som.efeito("salto" if r == "salto" else "aparo")
			hud.pipoca("PERFEITO!" if r == "perfeito" else "SALTO!", tela, Color("#ffffff"), Estilo.F_GRANDE)
			tabuleiro.caravana.aparou()
			tabuleiro._anel(alvo + Vector3(0, 0.3, 0), Color(1, 1, 1, 1), 0.2, 1.4, 0.25)
			# o aço bate: faíscas, o arco da espada e um instante parado
			Efeitos.faiscas_de_aco(tabuleiro, meio, Color("#ffd27a"), 26)
			Efeitos.corte(tabuleiro, meio + afastar * 0.15, Color("#fff6d8"), -25.0, para_esquerda, 1.5)
			if r == "salto":
				esc.create_tween().tween_property(esc, "global_position:y", alvo.y + 0.55, 0.14).set_trans(Tween.TRANS_QUAD) \
					.set_ease(Tween.EASE_OUT).chain().tween_property(esc, "global_position:y", alvo.y, 0.2).set_trans(Tween.TRANS_QUAD) \
					.set_ease(Tween.EASE_IN)
			if _monstro:
				_monstro.tocar("ferido", false, "parado")
				_monstro.clarao(0.25, Color(1.0, 0.95, 0.85))
			_parada_e_camera_lenta()
		"esquiva":
			tabuleiro.caravana.esquivou()
			Som.efeito("esquiva")
			hud.pipoca("ESQUIVA", tela, Color("#bfe6ff"), Estilo.F_MEDIA)
			# a escolta pula para trás e volta
			var t := esc.create_tween()
			t.tween_property(esc, "global_position", alvo - afastar * 0.4, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(esc, "global_position", alvo, 0.24).set_trans(Tween.TRANS_SINE)
		_:
			tabuleiro.caravana.ferida()
			Som.efeito("acerto")
			hud.pipoca("ACERTOU" if not dourado else "ERROU O SALTO", tela, Estilo.FERVOR_CLARO, Estilo.F_MEDIA)
			# a garra risca a escolta, que é empurrada para trás
			Efeitos.corte(tabuleiro, alvo + Vector3(0, 0.8, 0), Color("#ff5a4a"), 35.0, not para_esquerda, 1.3)
			Efeitos.faiscas_de_aco(tabuleiro, alvo + Vector3(0, 0.7, 0), Color("#e0402a"), 12)
			var t := esc.create_tween()
			t.tween_property(esc, "global_position", alvo - afastar * 0.32, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(esc, "global_position", alvo, 0.3).set_trans(Tween.TRANS_SINE).set_delay(0.1)
			_tremer()


## O aparo perfeito: tudo para por um instante (o peso do golpe) e depois corre devagar.
func _parada_e_camera_lenta() -> void:
	Engine.time_scale = 0.02
	await get_tree().create_timer(0.07, true, false, true).timeout
	Engine.time_scale = 0.25
	await get_tree().create_timer(0.15, true, false, true).timeout
	Engine.time_scale = 1.0


func _na_tela(p: Vector3) -> Vector2:
	var vp := tabuleiro.get_viewport()
	var cont := vp.get_parent() as SubViewportContainer
	var esc := float(cont.stretch_shrink) if cont else 3.0
	return tabuleiro.camera.unproject_position(p) * esc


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
	var longe: float = DISTANCIA_DUELO.get(tipo, 1.8)
	var voa := tipo in ["harpia", "corvo"]
	# o duelo de lado, como num livro ilustrado: o monstro fica à esquerda ou à direita da escolta na tela,
	# longe o bastante para os dois desenhos não se cobrirem, em cima da ilha e longe da carroça, do cavalo e
	# da Fogueira (a caravana escolhe os dois lugares juntos)
	var esc := tabuleiro.caravana.ir_ao_duelo(longe)
	_duelo = esc
	var pos := tabuleiro.caravana.lugar_monstro
	_monstro.global_position = pos + Vector3(0, 0.7 if voa else 0.0, 0)
	_monstro.virar_para(esc - _monstro.global_position)
	if tipo == "corvo":
		# a revoada: mais dois corvos rodeando o primeiro, atrás e mais alto, em lugares marcados
		var cam := tabuleiro.camera
		var tras := -cam.global_basis.z
		tras.y = 0.0
		tras = tras.normalized()
		var direita := cam.global_basis.x
		direita.y = 0.0
		direita = direita.normalized()
		for k in 2:
			var b := SpritePixel.criar("corvo")
			tabuleiro.add_child(b)
			b.global_position = _monstro.global_position + tras * (0.5 + k * 0.4) + direita * (0.45 if k == 0 else -0.35) \
				+ Vector3(0, 0.35 * (k + 1), 0)
			b.virar_para(esc - b.global_position)
			_bando.append(b)
	Efeitos.baforada(tabuleiro, _monstro.global_position, 1.4 if tipo == "dragao" else 1.0)
	_luz_combate(esc.lerp(_monstro.global_position, 0.5))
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


# ======================================================================
# a tecla do aparo, à mostra em cima da escolta
# ======================================================================

func _mostrar_tecla(dourado: bool) -> void:
	if hud == null:
		return
	if _tecla == null:
		_tecla = TeclaAparo.new()
		hud.add_child(_tecla)
	_tecla.preparar("W" if dourado else "ESPAÇO", "SALTAR" if dourado else "APARAR", dourado)


func _esconder_tecla() -> void:
	if _tecla:
		var t := _tecla
		_tecla = null
		var tw := t.create_tween()
		tw.tween_property(t, "modulate:a", 0.0, 0.2)
		tw.tween_callback(t.queue_free)


## A tecla de aparar (ou de saltar) desenhada como uma tecla de verdade, em pixel de 3 px: acende conforme o
## golpe chega, fica dourada na hora certa, afunda quando aperta e responde ao resultado.
class TeclaAparo extends Control:
	var rotulo := "ESPAÇO"
	var acao := "APARAR"
	var dourado := false
	var carga := 0.0 ## 0 a 1: o golpe chegando
	var na_hora := false
	var _apertada := 0.0
	var _resultado := ""
	var _resp := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(180, 96)

	func preparar(p_rotulo: String, p_acao: String, p_dourado: bool) -> void:
		rotulo = p_rotulo
		acao = p_acao
		dourado = p_dourado
		carga = 0.0
		na_hora = false
		_apertada = 0.0
		_resultado = ""
		_resp = 0.0
		modulate.a = 1.0

	func apertar() -> void:
		_apertada = 1.0

	func resultado(r: String) -> void:
		_resultado = r
		_resp = 1.0

	func _process(d: float) -> void:
		_t += d
		_apertada = maxf(0.0, _apertada - d * 2.5)
		_resp = maxf(0.0, _resp - d * 2.0)
		queue_redraw()

	func _px(r: Rect2, c: Color) -> void:
		draw_rect(Rect2((r.position / 3.0).floor() * 3.0, (r.size / 3.0).floor() * 3.0), c)

	func _draw() -> void:
		var fn := Estilo.negrito()
		var largura := maxf(66.0, fn.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0)
		largura = ceilf(largura / 3.0) * 3.0
		var x0 := floorf((size.x - largura) * 0.5 / 3.0) * 3.0
		var afunda := 6.0 if _apertada > 0.0 else 0.0
		var base := Color("#7a5a32")
		var topo := Color("#e9dcc5")
		if na_hora:
			topo = Color("#ffe49a")
			base = Color("#a8742a")
		if _resultado != "" and _resp > 0.0:
			if _resultado == "perfeito" or _resultado == "salto":
				topo = Color("#fff6d8")
			elif _resultado == "acerto":
				topo = Color("#e9a19a")
				base = Color("#8e2a24")
		# o brilho em volta cresce com o golpe chegando
		var brilho := carga * 0.35 + (0.35 if na_hora else 0.0)
		if brilho > 0.02:
			var cor := Color("#ffd27a") if not dourado else Color("#f0c64a")
			for k in 3:
				_px(Rect2(x0 - 9 + k * 3, 3 + k * 3, largura + 18 - k * 6, 54 - k * 6), Color(cor, brilho * 0.25))
		# a tecla: o contorno, o lado (a altura da tecla) e o topo
		_px(Rect2(x0, 9, largura, 45), Color("#0e0a08"))
		_px(Rect2(x0 + 3, 12 + afunda, largura - 6, 39 - afunda), base)
		_px(Rect2(x0 + 3, 12 + afunda, largura - 6, 27), topo)
		_px(Rect2(x0 + 3, 12 + afunda, largura - 6, 3), Color(1, 1, 1, 0.5))
		draw_string(fn, Vector2(x0, 34 + afunda), rotulo, HORIZONTAL_ALIGNMENT_CENTER, largura, 20, Estilo.TINTA)
		# o que a tecla faz, embaixo
		var cor_acao := Color("#ffe49a") if na_hora else Color("#d8cbab")
		draw_string(fn, Vector2(0 + 3, 81 + 3), acao, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Estilo.UI_CONTORNO)
		draw_string(fn, Vector2(0, 81), acao, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, cor_acao)
