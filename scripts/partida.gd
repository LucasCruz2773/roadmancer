extends Control
## A partida (uma jornada pelo Vale das Lanternas): o tabuleiro em 3D (SubViewport de 640x360 ampliado 3x,
## o mesmo pipeline do Last Night Hotel), a mão de cartas, o placar e o ciclo de cada Etapa (GDD, "Loop
## principal"): comprar 5 cartas, traçar a estrada (até 3 cartas, 2 redesenhos), a Procissão (a caravana dá
## a volta, as casas disparam, os Covis pedem aparo), Luz contra o Limiar, o resultado e a Feira.
##
## As regras ficam todas em scripts/regras (Run, Procissao); aqui só se mostra e se pergunta ao jogador.
##
## Teste visual automático (joga uma Etapa e meia, tira prints e fecha):
##   Godot --path . --audio-driver Dummy res://scenes/partida.tscn -- --captura=<pasta>

const PIXEL := 3 ## o mundo renderiza em 640x360 e cada pixel vira 3x3 na tela
const PASSO_INICIAL := 0.18 ## GDD: a casa dispara em 0,18 s, acelerando 8% por disparo até 0,06 s
const PASSO_MINIMO := 0.06

var run: Run
var tabuleiro: Tabuleiro
var hud: HUD
var mao: Mao
var aparo: Aparo
var arte: ArteCartas
var tutorial: Tutorial
var _container: SubViewportContainer
var _vp: SubViewport
var _zoom := 1 ## índice em CameraDiorama.DISTANCIAS (0 = perto)
var _velocidade := 1.0
var _pulando := false
var _estado := ""
var _na_feira := false ## a Feira aberta: a câmera não gira
var _carta: CartaVisual
var _alvos: Array = []
var _habilidade := false
var _partir := false
var _casa_mouse := -1
var _passo := PASSO_INICIAL
var _contribuicao: Array[float] = []
var _mercador := false
var _painel: Control
var _continuar := false
var _pasta := ""
var _desfazer_pilha: Array = [] ## fotos da run antes de cada carta posta (Desfazer)
var _modo_redesenho := false
var _previa := {}



## O HUD acompanha a jornada.
func _atualizar_tela() -> void:
	hud.atualizar(run)


func _ready() -> void:
	# a raiz não pode segurar o mouse: o clique no tabuleiro tem que chegar ao _unhandled_input
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_montar_visao()
	arte = ArteCartas.new()
	arte.name = "ArteCartas"
	add_child(arte)
	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	mao = Mao.new()
	mao.name = "Mao"
	add_child(mao)
	aparo = Aparo.new()
	aparo.name = "Aparo"
	aparo.tabuleiro = tabuleiro
	aparo.hud = hud
	add_child(aparo)
	tutorial = Tutorial.new()
	tutorial.name = "Tutorial"
	add_child(tutorial)
	hud.partir.connect(_pedir_partida)
	hud.pular.connect(func() -> void: _pulando = true)
	hud.velocidade_mudou.connect(func(v: float) -> void: _velocidade = v)
	hud.habilidade.connect(_usar_habilidade)
	hud.desfazer.connect(_desfazer)
	hud.redesenhar.connect(_pedir_redesenho)
	mao.arrastou.connect(_arrastou_carta)
	mao.soltou.connect(_soltou_carta)
	mao.escolheu.connect(_escolher_carta)
	mao.redesenhar.connect(_redesenhar)
	mao.passou.connect(_passou_carta)
	_pasta = Entrada.argumento("--captura=")
	if Jogo.run == null or _pasta != "":
		Jogo.nova_run(Entrada.argumento("--guia=") if Entrada.argumento("--guia=") != "" else "mira",
			1234 if _pasta != "" else 0)
	run = Jogo.run
	aparo.automatico = _pasta != ""
	aparo.fator_janela = 1.3 if run.tem_amuleto("broquel") else 1.0
	tabuleiro.mostrar_tudo(run.estrada)
	tabuleiro.camera.deslocamento = Vector2(0.0, -0.5)
	tabuleiro.camera.assentar()
	_atualizar_tela()
	hud.limpar_placar()
	hud.modo_tracar(false)
	await arte.preparar(Cartas.CARTAS.keys())
	Carregando.pronto()
	if _pasta != "":
		var fim := Entrada.argumento("--fim=")
		if fim != "":
			# bancada do fim da jornada: uma estrada montada e a cena de vitória ou de derrota
			for i in [1, 2, 3, 5, 6, 8, 10, 12, 14]:
				run.estrada[i].por(run.nova_carta(["floresta", "trigo", "vila", "rio", "vila", "mercado", "floresta", "trigo", "lobos"][[1, 2, 3, 5, 6, 8, 10, 12, 14].find(i)]))
			tabuleiro.mostrar_tudo(run.estrada)
			if fim == "derrota":
				run.lanternas = 0
			_atualizar_tela()
			await get_tree().create_timer(0.8).timeout
			_fim(fim == "vitoria")
			for k in 4:
				await get_tree().create_timer(0.9).timeout
				await _print("f%d_%s" % [k + 1, fim])
			return
		if Entrada.argumento("--teste-mouse") != "" or "--teste-mouse" in OS.get_cmdline_user_args():
			_teste_mouse()
		else:
			_teste_automatico()
	_jornada()


func _montar_visao() -> void:
	_container = SubViewportContainer.new()
	_container.name = "VisaoJogo"
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.stretch = true
	_container.stretch_shrink = PIXEL
	_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)
	_vp = SubViewport.new()
	_vp.name = "SubViewport"
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.audio_listener_enable_3d = false
	_container.add_child(_vp)
	tabuleiro = Tabuleiro.new()
	tabuleiro.name = "Tabuleiro"
	_vp.add_child(tabuleiro)
	var vinheta := ColorRect.new()
	vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 1.2);
	float v = smoothstep(0.38, 0.85, length(d));
	COLOR = vec4(0.04, 0.03, 0.08, v * 0.75);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	vinheta.material = m
	add_child(vinheta)


# ======================================================================
# a jornada
# ======================================================================

func _jornada() -> void:
	while true:
		var resumo: Dictionary = await _etapa()
		var novos := Jogo.registrar_etapa(run, resumo)
		await _resumo(resumo, novos)
		if resumo["fim_de_jogo"]:
			await _fim(false)
			return
		if resumo["vitoria_final"]:
			await _fim(true)
			return
		var ev := run.sortear_evento()
		if ev != "":
			await _evento(ev)
		await _feira()
		run.avancar_etapa()


func _etapa() -> Dictionary:
	Jogo.salvar_jornada()
	var nova := run.etapa == 1 and run.estrada.all(func(c: Casa) -> bool: return c.vazia())
	if nova:
		await _abertura_do_baralho()
	run.comecar_etapa()
	if _pasta != "":
		_mao_de_teste()
	_estado = "tracar"
	_partir = false
	_desfazer_pilha.clear()
	hud.pode_desfazer(false)
	tabuleiro.secar_tudo()
	hud.limpar_placar()
	_atualizar_tela()
	hud.modo_tracar(true)
	mao.esconder(false)
	mao.baralho(run.baralho.size())
	mao.mostrar(run.mao)
	_atualizar_previa()
	if run.etapa == 1 and tutorial.ligado():
		await get_tree().create_timer(0.6).timeout
		await tutorial.esperar("boas_vindas")
		tutorial.mostrar("arrastar")
	tabuleiro.fogueira.definir_fervor(1.0)
	var titulo := "O GUARDIÃO" if run.eh_guardiao() else "ETAPA %d" % run.etapa
	var sub := ("O Espantalho Faminto: salte o Golpe Dourado" if run.eh_guardiao() else
		("Só Terrenos na mão. Ponha até 3 cartas na estrada e parta." if run.etapa == 1 else
		"Limiar da Bruma: %s de Luz" % Cartas.numero(run.limiar())))
	hud.faixa(titulo, Estilo.PAPEL, 1.3, Estilo.F_ENORME, sub)
	_dica_padrao()
	while not _partir:
		await get_tree().process_frame
	_estado = "procissao"
	_limpar_escolha()
	var luz: int = await _procissao()
	_estado = "resultado"
	var resumo := run.encerrar_etapa(luz, _contribuicao)
	await _mostrar_resultado(resumo)
	return resumo


func _dica_padrao() -> void:
	if _modo_redesenho:
		hud.dica("Escolha a carta da mão que vai trocar.")
	elif run.jogadas <= 0:
		hud.dica("Estrada pronta! Aperte PARTIR.")
	else:
		hud.dica("Arraste uma carta até a estrada.")


func _pedir_partida() -> void:
	if _estado == "tracar":
		_partir = true
		tutorial.fechar()


# ======================================================================
# traçar a estrada (mouse e teclado)
# ======================================================================

func _unhandled_input(event: InputEvent) -> void:
	# na Feira a câmera não gira: a barraca e o mercador ficam sempre de frente para quem compra
	if (event.is_action_pressed("girar_esquerda") or event.is_action_pressed("girar_direita")) and _na_feira:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("girar_esquerda"):
		tabuleiro.camera.girar(-1)
	elif event.is_action_pressed("girar_direita"):
		tabuleiro.camera.girar(1)
	elif event.is_action_pressed("zoom_mais"):
		_mudar_zoom(1)
	elif event.is_action_pressed("zoom_menos"):
		_mudar_zoom(-1)
	elif event.is_action_pressed("velocidade"):
		hud.proxima_velocidade()
	elif event.is_action_pressed("desfazer") and _estado == "tracar":
		_desfazer()
	elif event.is_action_pressed("pular") and _estado == "procissao":
		_pulando = true
	if _estado != "tracar":
		return
	if event.is_action_pressed("partir"):
		_pedir_partida()
	elif event.is_action_pressed("cancelar"):
		_limpar_escolha()
	elif event is InputEventMouseMotion:
		_mouse_no_tabuleiro((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var i := tabuleiro.casa_em(mb.position / float(_container.stretch_shrink))
			if i >= 0:
				_clique_casa(i)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_limpar_escolha()


## Zoom: a câmera chega mais perto ou se afasta (o pixel do render fica do mesmo tamanho).
func _mudar_zoom(d: int) -> void:
	_zoom = clampi(_zoom - d, 0, CameraDiorama.DISTANCIAS.size() - 1)
	tabuleiro.camera.aproximar(_zoom)


func _mouse_no_tabuleiro(pos: Vector2) -> void:
	var i := tabuleiro.casa_em(pos / float(_container.stretch_shrink))
	if i == _casa_mouse:
		return
	_casa_mouse = i
	tabuleiro.realcar(i)
	if i < 0:
		if _carta == null:
			_dica_padrao()
		else:
			_dica_da_carta(_carta)
		return
	hud.dica(_descricao_casa(i))


func _descricao_casa(i: int) -> String:
	var c := run.estrada[i]
	var t := "Casa %d · " % (i + 1)
	if c.devorada:
		return t + "engolida pela Bruma (não dispara)"
	if c.cinzas:
		return t + "Cinzas (queimada pelo Dragão)"
	var rende := ""
	var contrib: Array = _previa.get("contribuicao", [])
	if i < contrib.size() and float(contrib[i]) > 0.0:
		rende = " · rende ≈ %s de Luz" % Cartas.numero(float(contrib[i]))
	if c.vazia():
		return t + "trilha vazia: +%d Brilho%s" % [2 if run.guia == "mira" else 1, rende]
	var extra := ""
	if c.id() == "trigo":
		extra = " (colhido %d vezes)" % c.colheitas
	elif c.id() == "cogumelos":
		extra = " (esporos: +%d)" % c.esporos
	elif c.id() == "lobos":
		extra = " (Força %d)" % (2 + c.voltas)
	if c.edicao() != "":
		extra += " · " + Cartas.EDICOES[c.edicao()]["nome"]
	return t + "%s%s%s" % [Cartas.nome(c.id()), extra, rende]


func _passou_carta(_cv: CartaVisual, _dentro: bool) -> void:
	if _estado != "tracar":
		return
	if _carta:
		_dica_da_carta(_carta)
	else:
		_dica_padrao()


func _dica_da_carta(cv: CartaVisual) -> void:
	var d := Cartas.dados(cv.id)
	if Cartas.ocupa_casa(cv.id):
		hud.dica("%s: solte (ou clique) numa casa da estrada." % d["nome"])
	else:
		var n: int = d.get("alvo", 0)
		hud.dica("%s: %s" % [d["nome"], "clique de novo na carta para lançar." if n == 0 else
			"escolha %d casa%s." % [n - _alvos.size(), "s" if n - _alvos.size() > 1 else ""]])


func _escolher_carta(cv: CartaVisual) -> void:
	if _estado != "tracar":
		return
	if _modo_redesenho:
		_modo_redesenho = false
		_redesenhar(cv)
		return
	_habilidade = false
	if _carta == cv:
		if not Cartas.ocupa_casa(cv.id) and int(Cartas.dados(cv.id).get("alvo", 0)) == 0:
			_lancar(cv, [])
			return
		_limpar_escolha()
		return
	_alvos.clear()
	_carta = cv
	mao.selecionar(cv)
	Som.efeito("ui_clique")
	if Cartas.ocupa_casa(cv.id):
		var validas: Array = []
		for i in 16:
			if run.pode_por(cv.carta, i) == "":
				validas.append(i)
		tabuleiro.marcar_validas(validas)
	else:
		tabuleiro.marcar_validas(run.alvos_validos(cv.carta), Color(0.55, 0.75, 1.0))
	_dica_da_carta(cv)


## Arrastando uma carta da mão: as casas que servem acendem e a casa embaixo do mouse sobe.
func _arrastou_carta(cv: CartaVisual, pos: Vector2) -> void:
	if _estado != "tracar":
		return
	if _carta != cv:
		_modo_redesenho = false
		_escolher_carta(cv)
	var i := tabuleiro.casa_em(pos / float(_container.stretch_shrink))
	if i != _casa_mouse:
		_casa_mouse = i
		tabuleiro.realcar(i)
		if i >= 0:
			var erro := run.pode_por(cv.carta, i) if Cartas.ocupa_casa(cv.id) else ""
			hud.dica(erro if erro != "" else _descricao_casa(i))


## Soltou a carta: se caiu numa casa que serve, ela é jogada; se não, volta para a mão.
func _soltou_carta(cv: CartaVisual, pos: Vector2) -> void:
	var i := tabuleiro.casa_em(pos / float(_container.stretch_shrink)) if _estado == "tracar" else -1
	tabuleiro.realcar(-1)
	_casa_mouse = -1
	if i < 0:
		mao.devolver(cv)
		_limpar_escolha()
		return
	if Cartas.ocupa_casa(cv.id):
		var erro := run.pode_por(cv.carta, i)
		if erro != "":
			hud.dica(erro)
			mao.devolver(cv)
			return
		_jogar(cv, i)
		return
	var precisa: int = int(Cartas.dados(cv.id).get("alvo", 0))
	if precisa == 0:
		_lancar(cv, [])
	elif run.alvos_validos(cv.carta).has(i):
		_alvos = [i]
		if precisa <= 1:
			_lancar(cv, _alvos.duplicate())
		else:
			mao.devolver(cv)
			tabuleiro.pulsar(i, Color(0.55, 0.75, 1.0))
			_dica_da_carta(cv)
	else:
		hud.dica("Essa casa não serve para %s." % cv.carta.nome())
		mao.devolver(cv)


func _limpar_escolha() -> void:
	_carta = null
	_alvos.clear()
	_habilidade = false
	mao.selecionar(null)
	tabuleiro.marcar_validas([])
	if _estado == "tracar":
		_dica_padrao()


func _clique_casa(i: int) -> void:
	if _habilidade:
		if run.pode_usar_habilidade(i):
			_fotografar()
			var c := run.habilidade_devolver(i)
			tabuleiro.mostrar(i, run.estrada[i])
			Som.efeito("carta_voa")
			hud.dica("%s voltou para a mão." % c.nome())
			mao.mostrar(run.mao)
			_atualizar_tela()
			_atualizar_previa()
		_limpar_escolha()
		return
	if _carta == null:
		return
	var cv := _carta
	if Cartas.ocupa_casa(cv.id):
		var erro := run.pode_por(cv.carta, i)
		if erro != "":
			hud.dica(erro)
			return
		_jogar(cv, i)
	else:
		if not run.alvos_validos(cv.carta).has(i):
			hud.dica("Essa casa não serve para %s." % cv.carta.nome())
			return
		_alvos.append(i)
		tabuleiro.pulsar(i, Color(0.55, 0.75, 1.0))
		var precisa: int = Cartas.dados(cv.id).get("alvo", 0)
		if _alvos.size() >= precisa:
			_lancar(cv, _alvos.duplicate())
		else:
			_dica_da_carta(cv)


func _tela_da_casa(i: int) -> Vector2:
	return tabuleiro.posicao_na_tela(i) * float(_container.stretch_shrink)


## A carta voa da mão, bate na casa e se desdobra (GDD: "Carta pop-up").
## A carta voa da mão num arco, deita na casa e se desdobra em diorama (GDD: "Carta pop-up"); o terreno
## reage do jeito da carta (folhas, respingos, rachadura...).
func _jogar(cv: CartaVisual, i: int) -> void:
	_estado = "animando"
	var c := cv.carta
	_fotografar()
	mao.largar(cv)
	run.por_na_casa(c, i)
	_limpar_escolha()
	mao.mostrar(run.mao)
	mao.baralho(run.baralho.size())
	_atualizar_tela()
	Som.efeito("carta_voa")
	await _voar_ate_a_casa(cv, i)
	tabuleiro.mostrar(i, run.estrada[i])
	tabuleiro.efeito_ao_por(i, c.id)
	await tabuleiro.popup(i, ArteCartas.textura(c.id), Cartas.cor(c.id))
	_estado = "tracar"
	_atualizar_previa()
	_dica_padrao()
	if run.etapa == 1:
		var postas := Run.JOGADAS - run.jogadas
		tutorial.mostrar("partir" if run.jogadas <= 0 else ("selos" if postas <= 1 else "previa"))


## O voo da carta: sobe num arco, vira de lado como se deitasse e encolhe até a casa.
func _voar_ate_a_casa(cv: CartaVisual, i: int, sumir := false) -> void:
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.flutuar = false
	cv.z_index = 70
	cv.inclinacao = Vector2.ZERO
	var s0 := cv.scale.x
	var p_antigo := cv.pivot_offset
	cv.pivot_offset = CartaVisual.TAM * 0.5
	cv.position += p_antigo * (1.0 - s0) - cv.pivot_offset * (1.0 - s0)
	var de := cv.position
	var ate := _tela_da_casa(i) - CartaVisual.TAM * 0.5
	var topo := de.lerp(ate, 0.5) + Vector2(0, -220)
	var r0 := cv.rotation
	var t := cv.create_tween()
	t.tween_method(func(k: float) -> void:
		var a := de.lerp(topo, k)
		var b := topo.lerp(ate, k)
		cv.position = a.lerp(b, k)
		cv.rotation = lerpf(r0, 0.5, k)
		var esc := lerpf(s0, 0.24, k * k)
		cv.scale = Vector2(esc, esc * lerpf(1.0, 0.55, k * k))
		if sumir:
			cv.modulate.a = 1.0 - maxf(0.0, k - 0.6) / 0.4, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	await t.finished
	cv.queue_free()


func _lancar(cv: CartaVisual, alvos: Array) -> void:
	var erro := run.pode_lancar(cv.carta, alvos)
	if erro != "":
		hud.dica(erro)
		_alvos.clear()
		mao.devolver(cv)
		return
	_estado = "animando"
	var c := cv.carta
	_fotografar()
	mao.largar(cv)
	var r := run.lancar(c, alvos)
	_limpar_escolha()
	mao.mostrar(run.mao)
	mao.baralho(run.baralho.size())
	Som.efeito("carta_voa")
	if alvos.is_empty():
		var t := cv.create_tween().set_parallel(true)
		cv.pivot_offset = CartaVisual.TAM * 0.5
		t.tween_property(cv, "position", Vector2(960, 420) - CartaVisual.TAM * 0.5, 0.3).set_trans(Tween.TRANS_QUAD)
		t.tween_property(cv, "scale", Vector2.ONE * 1.1, 0.3)
		t.chain().tween_property(cv, "modulate:a", 0.0, 0.2)
		await t.finished
		cv.queue_free()
	else:
		await _voar_ate_a_casa(cv, alvos[0], true)
	Som.efeito("popup")
	Som.nota(Cartas.Tipo.FEITICO, 6)
	tabuleiro.mostrar_tudo(run.estrada)
	_efeito_do_feitico(c.id, alvos)
	hud.faixa(c.nome().to_upper(), Cartas.cor(c.id).lightened(0.5), 0.6, Estilo.F_GRANDE, r["texto"])
	_atualizar_tela()
	_estado = "tracar"
	_atualizar_previa()
	_dica_padrao()


## O feitiço mexe no lugar: a chuva molha os campos, a queimada deixa brasa, o vento varre a névoa...
func _efeito_do_feitico(id: String, alvos: Array) -> void:
	for a in alvos:
		tabuleiro.pulsar(a, Color(0.55, 0.75, 1.0), 0.4)
	match id:
		"chuva":
			for i in 16:
				if run.estrada[i].id() == "trigo":
					tabuleiro.molhar(i)
		"queimada":
			for a in alvos:
				tabuleiro.queimar(a)
			tabuleiro.fogueira.coluna_de_fogo()
		"desbravar":
			for a in alvos:
				tabuleiro.varrer_nevoa(a)
		"douracao", "encanto", "po_estrela":
			var cor: Color = CartaVisual.COR_EDICAO[String(Cartas.dados(id).get("edicao", "dourada"))]
			for a in alvos:
				tabuleiro.encantar(a, cor)
		"eco":
			for a in alvos:
				tabuleiro.encantar(a, Color("#9fc8ff"))
		"atalho":
			for a in alvos:
				Efeitos.poeira(tabuleiro, tabuleiro.posicao_da_peca(a))
				Efeitos.vento(tabuleiro, tabuleiro.posicao_da_peca(a))
		"recrutamento":
			tabuleiro.caravana.comemorar()
			Efeitos.faiscas(tabuleiro, tabuleiro.caravana.posicao_escolta(), Color("#cfe0ff"), 26)
		"pacto":
			tabuleiro.bruma_avanca(-1)
			tabuleiro.camera.tremer(0.12)


func _redesenhar(cv: CartaVisual) -> void:
	if _estado != "tracar" or not run.pode_redesenhar():
		hud.dica("Sem redesenhos nesta Etapa." if _estado == "tracar" else "")
		return
	if _carta == cv:
		_limpar_escolha()
	_fotografar()
	var nova := run.redesenhar(cv.carta)
	Som.efeito("carta_voa")
	mao.mostrar(run.mao)
	mao.baralho(run.baralho.size())
	_atualizar_tela()
	_atualizar_previa()
	hud.dica("Trocou %s por %s." % [cv.carta.nome(), nova.nome() if nova else "nada"])


## O botão de redesenhar: troca a carta escolhida, ou espera o clique na carta que vai trocar.
func _pedir_redesenho() -> void:
	if _estado != "tracar" or not run.pode_redesenhar():
		return
	if _carta:
		_redesenhar(_carta)
	else:
		_modo_redesenho = true
		_dica_padrao()


## Guarda a run como está (antes de pôr uma carta, lançar um feitiço ou redesenhar), para o Desfazer.
func _fotografar() -> void:
	var edicoes := {}
	for c in run.todas_as_cartas():
		edicoes[c] = [c.edicao, c.melhorada]
	_desfazer_pilha.append({"run": run.clonar(), "edicoes": edicoes})
	hud.pode_desfazer(true)


## Desfaz a última coisa feita na hora de traçar (a carta volta para a mão, a jogada volta).
func _desfazer() -> void:
	if _estado != "tracar" or _desfazer_pilha.is_empty():
		return
	var foto: Dictionary = _desfazer_pilha.pop_back()
	run.restaurar(foto["run"])
	var edicoes: Dictionary = foto["edicoes"]
	for c in edicoes:
		(c as CartaMao).edicao = edicoes[c][0]
		(c as CartaMao).melhorada = edicoes[c][1]
	_limpar_escolha()
	tabuleiro.mostrar_tudo(run.estrada)
	mao.mostrar(run.mao)
	mao.baralho(run.baralho.size())
	_atualizar_tela()
	hud.pode_desfazer(not _desfazer_pilha.is_empty())
	Som.efeito("carta_voa")
	_atualizar_previa()
	_dica_padrao()


## A Luz prevista da estrada como está (a barra do Limiar mostra) e quanto cada casa rende (a dica da casa).
func _atualizar_previa() -> void:
	_previa = run.prever()
	hud.previa(float(_previa["luz"]) if bool(Jogo.pref("previa")) else -1.0)
	hud.estrada_pronta(run.jogadas <= 0)


func _usar_habilidade() -> void:
	if _estado != "tracar" or not run.pode_usar_habilidade():
		return
	_limpar_escolha()
	_habilidade = true
	var com_carta: Array = []
	for i in 16:
		if not run.estrada[i].vazia():
			com_carta.append(i)
	tabuleiro.marcar_validas(com_carta, Estilo.VERDE)
	hud.dica("Mira: clique numa carta da estrada para devolvê-la à mão.")


## O começo da jornada: as cartas do baralho aparecem uma a uma, se juntam num monte, são embaralhadas e
## vão para o canto (o baralho). Depois a mão é comprada desse monte.
func _abertura_do_baralho() -> void:
	mao.esconder(true)
	hud.modo_tracar(false)
	hud.dica("")
	var cartas := run.todas_as_cartas()
	var vistas: Array[CartaVisual] = []
	var n := cartas.size()
	var por_linha := mini(n, 8)
	var escala := 0.56
	var passo := 196.0 * 0.82
	for k in n:
		var cv := CartaVisual.new().configurar(cartas[k].id, cartas[k])
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.pivot_offset = CartaVisual.TAM * 0.5
		var linha := k / por_linha
		var col := k % por_linha
		var na_linha := mini(por_linha, n - linha * por_linha)
		var x := 960.0 + (col - (na_linha - 1) * 0.5) * passo - CartaVisual.TAM.x * 0.5
		var y := 250.0 + linha * 250.0 - CartaVisual.TAM.y * 0.5 + 90.0
		cv.position = Vector2(x, y + 40)
		cv.scale = Vector2.ONE * 0.1
		cv.modulate.a = 0.0
		add_child(cv)
		vistas.append(cv)
		var t := cv.create_tween().set_parallel(true)
		t.tween_property(cv, "scale", Vector2.ONE * escala, 0.22).set_delay(k * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(cv, "position:y", y, 0.22).set_delay(k * 0.07)
		t.tween_property(cv, "modulate:a", 1.0, 0.12).set_delay(k * 0.07)
		t.tween_callback(func() -> void: Som.efeito("ui_passa", 0.0, 1.0 + 0.04 * k)).set_delay(k * 0.07)
	hud.faixa("O BARALHO DA JORNADA", Estilo.OURO, 1.1 + n * 0.07, Estilo.F_GRANDE, "%d cartas" % n)
	await get_tree().create_timer(0.9 + n * 0.07).timeout
	# viram, se juntam no meio e embaralham
	for cv in vistas:
		cv.virar(false, 0.2)
	await get_tree().create_timer(0.22).timeout
	var meio := Vector2(960, 470) - CartaVisual.TAM * 0.5
	for k in vistas.size():
		var cv := vistas[k]
		var t := cv.create_tween().set_parallel(true)
		t.tween_property(cv, "position", meio + Vector2(k * 1.5, -k * 1.5), 0.28).set_delay(k * 0.02).set_trans(Tween.TRANS_QUAD)
		t.tween_property(cv, "rotation", 0.0, 0.28)
	Som.efeito("carta_voa")
	await get_tree().create_timer(0.45).timeout
	for vez in 3:
		for k in vistas.size():
			var cv := vistas[k]
			var lado := -1.0 if k % 2 == 0 else 1.0
			var t := cv.create_tween()
			t.tween_property(cv, "position:x", meio.x + lado * 70.0, 0.08).set_delay(k * 0.008)
			t.tween_property(cv, "position:x", meio.x + k * 1.5, 0.08)
		Som.efeito("carta_bate", -6.0)
		await get_tree().create_timer(0.24).timeout
	# o monte vai para o canto do baralho
	var pilha := mao.posicao_da_pilha()
	for k in vistas.size():
		var cv := vistas[k]
		cv.pivot_offset = Vector2.ZERO
		var t := cv.create_tween().set_parallel(true)
		t.tween_property(cv, "position", pilha, 0.32).set_delay(k * 0.025).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(cv, "scale", Vector2.ONE * Mao.ESCALA_PILHA, 0.32).set_delay(k * 0.025)
		t.chain().tween_callback(cv.queue_free)
	await get_tree().create_timer(0.4 + vistas.size() * 0.025).timeout
	mao.esconder(false)


# ======================================================================
# a Procissão
# ======================================================================

func _procissao() -> int:
	hud.modo_tracar(false)
	mao.esconder(true)
	tabuleiro.marcar_validas([])
	tabuleiro.realcar(-1)
	hud.dica("")
	_pulando = false
	_passo = PASSO_INICIAL
	var total := 0
	for volta in run.voltas_da_etapa():
		if volta > 0:
			hud.faixa("VOLTA EXTRA!", Estilo.BRILHO_CLARO, 0.6, Estilo.F_GRANDE, "Bota de Sete Léguas")
			await _espera(0.8)
		var p := run.nova_procissao()
		await _animar(p.iniciar())
		while not p.acabou_o_laco():
			await _animar(p.passo())
			while p.aguardando_combate:
				_passo = PASSO_INICIAL
				if String(p.combate.get("tipo", "")) == "covil":
					await tutorial.esperar("covil")
				var res: Array = await aparo.combate(p.combate)
				await _animar(p.resolver_combate(res))
		await _animar(p.fechar())
		total += p.luz
		_contribuicao = p.contribuicao
	hud.luz(total, true)
	await tabuleiro.caravana.viajar(tabuleiro.ponto_partida(), 0.35)
	tabuleiro.caravana.parar()
	return total


func _espera(s: float) -> void:
	if _pulando or s <= 0.0:
		return
	await get_tree().create_timer(s).timeout


func _passo_atual() -> float:
	return _passo / _velocidade


func _animar(eventos: Array) -> void:
	for ev in eventos:
		var tipo: String = ev["tipo"]
		match tipo:
			"inicio":
				hud.placar(0, ev["F"])
				hud.luz(0)
				hud.impeto(0, true)
				tabuleiro.fogueira.definir_fervor(ev["F"])
			"moeda":
				hud.faixa("CARA! ×2 FERVOR" if ev["cara"] else "COROA... ×0,5 FERVOR", Estilo.OURO, 0.5, Estilo.F_GRANDE)
				hud.placar(ev["B"], ev["F"], "fervor")
				await _espera(0.6)
			"casa":
				await tabuleiro.caravana.viajar(tabuleiro.ponto_estrada(ev["casa"]), maxf(0.05, _passo_atual() * 0.9))
			"dispara":
				_mostrar_disparo(ev)
				await _espera(_passo_atual())
				_passo = maxf(PASSO_MINIMO, _passo * 0.92)
			"silencio":
				var c: int = ev["casa"]
				if c >= 0:
					tabuleiro.numero(c, "—", Color("#8b80a8"))
				await _espera(_passo_atual() * 0.6)
			"bonus":
				_mostrar_bonus(ev)
				await _espera(0.3 / _velocidade)
			"combo":
				hud.combo(int(ev["n"]), bool(ev["marco"]))
				if bool(ev["marco"]):
					Som.efeito("coro", -8.0, 1.0 + 0.08 * (int(ev["n"]) / 4))
					tabuleiro.pulsar(int(ev["casa"]), Color("#ffe49a"), 0.25)
			"constelacao":
				await _mostrar_constelacao(ev)
				_passo = PASSO_INICIAL
			"combate":
				if ev["vitoria"]:
					hud.faixa("VITÓRIA!", Estilo.VERDE.lightened(0.3), 0.4, Estilo.F_GRANDE,
						"vence %d vez%s" % [int(ev["disparos"]), "es" if int(ev["disparos"]) > 1 else ""])
					tabuleiro.caravana.comemorar()
				else:
					hud.faixa("DERROTA", Color("#b8a8c8"), 0.5, Estilo.F_GRANDE,
						"Escolta %d contra Força %d" % [int(ev["escolta"]), int(ev["forca"])])
					Som.efeito("acerto", -3.0)
				await _espera(0.5)
			"impeto":
				hud.impeto(ev["valor"])
			"desfile":
				hud.faixa("DESFILE PERFEITO!", Estilo.BRILHO_CLARO, 0.8, Estilo.F_GRANDE, "×2 Fervor")
				Som.efeito("fanfarra")
				await _espera(0.9)
			"fonte":
				var r: String = ev["resultado"]
				hud.faixa({"ouro": "+5 OURO", "dobro": "×2 FERVOR", "jackpot": "JACKPOT! ×5"}[r], Estilo.OURO, 0.6,
					Estilo.F_GRANDE, "Fonte da Fortuna")
				if r == "jackpot":
					Som.efeito("fanfarra")
				await _espera(0.6)
			"revoada":
				hud.faixa("%d DE %d APARADOS" % [int(ev["perfeitos"]), int(ev["golpes"])], Estilo.PAPEL, 0.5,
					Estilo.F_GRANDE, "Revoada de Corvos")
				await _espera(0.5)
			"espantalho":
				var i: int = ev["casa"]
				if not ev["salvou"]:
					await tabuleiro.bruma_avanca(i)
				tabuleiro.mostrar(i, run.estrada[i])
				hud.faixa("O TRIGO RESISTE!" if ev["salvou"] else "A BRUMA ENGOLIU O TRIGO",
					Estilo.OURO if ev["salvou"] else Estilo.BRUMA, 0.7, Estilo.F_GRANDE)
				if not ev["salvou"]:
					Som.efeito("devora")
				await _espera(0.7)
			"cinzas":
				for a in ev["alvos"]:
					tabuleiro.mostrar(a, run.estrada[a])
				tabuleiro.fogueira.coluna_de_fogo()
				hud.faixa("O DRAGÃO QUEIMOU AS VIZINHAS", Estilo.FERVOR_CLARO, 0.8, Estilo.F_GRANDE)
				await _espera(0.8)
			"roubo":
				hud.faixa("O MÍMICO ROUBOU UMA CARTA", Color("#b8a8c8"), 0.7, Estilo.F_GRANDE,
					Cartas.nome(ev["carta"]) if ev["carta"] != "" else "")
				await _espera(0.7)
			"maldicao":
				tabuleiro.mostrar(ev["casa"], run.estrada[ev["casa"]])
				hud.faixa("A MALDIÇÃO LEVOU %s" % Cartas.nome(ev["carta"]).to_upper(), Estilo.BRUMA, 0.7, Estilo.F_MEDIA)
				await _espera(0.7)
			"fim":
				await _explosao_final(ev)


func _cor_do_tipo(id: String) -> Color:
	return Cartas.cor(id) if id != "" and Cartas.existe(id) else Color("#c9a24a")


func _mostrar_disparo(ev: Dictionary) -> void:
	var i: int = ev["casa"]
	var id: String = ev["id"]
	var tipo := Cartas.tipo(id) if id != "" and Cartas.existe(id) else Cartas.Tipo.TERRENO
	var dur := _passo_atual()
	tabuleiro.pulsar(i, _cor_do_tipo(id).lightened(0.2), maxf(0.12, dur))
	Som.nota(tipo, int(ev["nota"]))
	var altura := 0.9
	var b: int = ev["brilho"]
	var f: float = ev["fervor"]
	var m: float = ev["mult"]
	var o: int = ev["ouro"]
	var qual := ""
	if b != 0:
		tabuleiro.numero(i, ("+" if b > 0 else "−") + Cartas.numero(absi(b)), Estilo.BRILHO_CLARO, false, altura)
		altura += 0.4
		qual = "brilho"
	if f != 0.0:
		tabuleiro.numero(i, ("+" if f > 0 else "−") + Cartas.numero(absf(f)), Estilo.FERVOR_CLARO, false, altura)
		altura += 0.4
		qual = "ambos" if qual == "brilho" else "fervor"
		Som.efeito("sopro_fogo", -4.0)
	if not is_equal_approx(m, 1.0):
		tabuleiro.numero(i, "×" + Cartas.numero(m), Estilo.FERVOR_CLARO, true, altura)
		qual = "ambos" if qual == "brilho" else "fervor"
		if m > 1.0:
			tabuleiro.fogueira.coluna_de_fogo()
			Som.efeito("gongo", -2.0)
			Som.nota(tipo, int(ev["nota"]) + 5, -4.0)
			aparo._tremer()
	if o != 0:
		hud.pipoca(("+%d" if o > 0 else "%d") % o + " OURO", _tela_da_casa(i) - Vector2(0, 80), Estilo.OURO, Estilo.F_NORMAL)
		Som.efeito("moeda")
	hud.placar(ev["B"], ev["F"], qual)
	hud.luz(floorf(float(ev["B"]) * float(ev["F"])))
	_atualizar_tela()
	tabuleiro.fogueira.definir_fervor(ev["F"])


const NOMES_BONUS := {"triade": "TRÍADE", "cacada": "CAÇADA", "completa": "ESTRADA COMPLETA", "arco": "ARCO-ÍRIS",
	"rota": "ROTA COMERCIAL", "impeto": "ÍMPETO", "coroa": "COROA", "pacto": "PACTO DA BRUMA", "desfile": "DESFILE",
	"tambor": "TAMBOR", "salto": "SALTO", "espantalho": "SALTO", "derrota": "DERROTA", "combo": "COMBO"}


func _mostrar_bonus(ev: Dictionary) -> void:
	var m: float = ev["mult"]
	var f: float = ev["fervor"]
	var b: int = ev["brilho"]
	var o: int = ev["ouro"]
	var nome: String = NOMES_BONUS.get(ev["origem"], String(ev["origem"]).to_upper())
	var partes: Array[String] = []
	if b != 0:
		partes.append(("+" if b > 0 else "−") + Cartas.numero(absi(b)) + " Brilho")
	if f != 0.0:
		partes.append("+" + Cartas.numero(f) + " Fervor")
	if not is_equal_approx(m, 1.0):
		partes.append("×" + Cartas.numero(m))
		if m > 1.0:
			tabuleiro.fogueira.coluna_de_fogo()
			Som.efeito("gongo", -3.0)
	if o != 0:
		partes.append(("+" if o > 0 else "") + str(o) + " Ouro")
		Som.efeito("moeda")
	var texto := nome + " " + " ".join(partes)
	var c: int = ev["casa"]
	var pos := _tela_da_casa(c) - Vector2(0, 120) if c >= 0 else Vector2(960, 520)
	hud.pipoca(texto, pos, Estilo.FERVOR_CLARO if m > 1.0 else Estilo.BRILHO_CLARO, Estilo.F_MEDIA)
	hud.placar(ev["B"], ev["F"], "fervor")
	hud.luz(floorf(float(ev["B"]) * float(ev["F"])))
	_atualizar_tela()
	tabuleiro.fogueira.definir_fervor(ev["F"])


## GDD: "Padrões completos congelam a tela por um instante e gritam o nome".
func _mostrar_constelacao(ev: Dictionary) -> void:
	Som.efeito("coro")
	hud.faixa(String(ev["grito"]), Estilo.OURO, 0.7, Estilo.F_ENORME,
		Cartas.CONSTELACOES[ev["chave"]]["bonus"] + (" · 2 vezes (Sino)" if int(ev["vezes"]) > 1 else ""))
	for j in ev["casas"]:
		tabuleiro.pulsar(j, Estilo.OURO, 0.5)
	tabuleiro.caravana.comemorar()
	await _espera(0.8)


## GDD: "Brilho e Fervor voam para o centro e colidem; a Luz explode".
func _explosao_final(ev: Dictionary) -> void:
	var centro := _tela_da_casa(0).lerp(_tela_da_casa(8), 0.5)
	if not _pulando:
		hud.voar(Cartas.numero(ev["B"]), hud.posicao_de("brilho"), centro, Estilo.BRILHO_CLARO, 0.35)
		hud.voar(Cartas.numero(ev["F"]), hud.posicao_de("fervor"), centro, Estilo.FERVOR_CLARO, 0.35)
		await get_tree().create_timer(0.36).timeout
	tabuleiro.fogueira.explodir()
	Som.efeito("acorde")
	aparo._tremer()
	hud.placar(ev["B"], ev["F"], "ambos")
	hud.luz(float(ev["luz"]), true)
	hud.pipoca(Cartas.numero(ev["luz"]), centro, Estilo.LUZ, Estilo.F_ENORME, 90.0, 1.1)
	await get_tree().create_timer(1.0).timeout


func _mostrar_resultado(r: Dictionary) -> void:
	_pulando = false
	if r["venceu"]:
		tabuleiro.bruma_recua()
		Som.efeito("bruma_recua")
		var sub := "Luz %s ≥ Limiar %s" % [Cartas.numero(r["luz"]), Cartas.numero(r["limiar"])]
		hud.faixa("A BRUMA RECUA!", Estilo.OURO, 1.2, Estilo.F_ENORME, sub)
		await get_tree().create_timer(0.6).timeout
		hud.chuva_de_moedas(int(r["ouro_base"]) + int(r["ouro_excedente"]))
	else:
		Som.efeito("lanterna_apaga")
		var dev: int = r["devorada"]
		var sub := "Luz %s < Limiar %s · %s" % [Cartas.numero(r["luz"]), Cartas.numero(r["limiar"]),
			"duas Lanternas se apagaram" if int(r["lanternas_perdidas"]) > 1 else "uma Lanterna se apagou"]
		hud.faixa("A BRUMA AVANÇA", Estilo.BRUMA, 1.2, Estilo.F_ENORME, sub)
		if dev >= 0:
			Som.efeito("devora")
		# a onda de névoa vem da borda e, se engolir uma casa, o terreno dela se desfaz antes do domo
		await tabuleiro.bruma_avanca(dev)
		if dev >= 0:
			tabuleiro.mostrar(dev, run.estrada[dev])
	_atualizar_tela()
	await get_tree().create_timer(1.4).timeout


# ======================================================================
# painéis (resumo, evento, Feira, fim)
# ======================================================================

func _painel_base(titulo: String, cor := Estilo.PAPEL) -> VBoxContainer:
	if _painel:
		_painel.queue_free()
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.1, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_painel = fundo
	var p := Estilo.painel(cor, Estilo.TINTA, 36)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	fundo.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	var t := Estilo.rotulo(titulo, Estilo.F_GRANDE, Estilo.TINTA, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	p.resized.connect(func() -> void: p.position = (Vector2(1920, 1080) - p.size) * 0.5)
	return v


func _linha(v: VBoxContainer, icone: String, texto: String, cor := Estilo.TINTA) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	if icone != "":
		h.add_child(Estilo.icone(icone, 40))
	h.add_child(Estilo.rotulo(texto, Estilo.F_NORMAL, cor))
	v.add_child(h)


func _botao_continuar(v: VBoxContainer, texto: String) -> Button:
	var b := Estilo.botao(texto, Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: _continuar = true)
	v.add_child(b)
	return b


func _esperar_continuar() -> void:
	_continuar = false
	if _pasta != "":
		get_tree().create_timer(0.4).timeout.connect(func() -> void: _continuar = true)
	while not _continuar:
		await get_tree().process_frame
	if _painel:
		_painel.queue_free()
		_painel = null


func _resumo(r: Dictionary, novos: Array[String]) -> void:
	var v := _painel_base("A Bruma recua!" if r["venceu"] else "A Bruma avança", Estilo.PAPEL)
	_linha(v, "luz", "Luz %s contra o Limiar de %s" % [Cartas.numero(r["luz"]), Cartas.numero(r["limiar"])])
	if r["venceu"]:
		_linha(v, "brilho", "Excedente: +%d%%" % int(round(float(r["excedente"]) * 100.0)))
	_linha(v, "moeda", "Ouro: +%d da Etapa%s%s" % [int(r["ouro_base"]),
		" · +%d do Excedente" % int(r["ouro_excedente"]) if int(r["ouro_excedente"]) > 0 else "",
		" · +%d de juros" % int(r["juros"]) if int(r["juros"]) > 0 else ""])
	if int(r["lanternas_perdidas"]) > 0:
		_linha(v, "lanterna_apagada", "%d Lanterna%s apagada%s · restam %d" % [int(r["lanternas_perdidas"]),
			"s" if int(r["lanternas_perdidas"]) > 1 else "", "s" if int(r["lanternas_perdidas"]) > 1 else "", run.lanternas],
			Estilo.FERVOR)
	if int(r["devorada"]) >= 0:
		_linha(v, "", "A Bruma engoliu a casa %d" % (int(r["devorada"]) + 1), Estilo.TINTA_SUAVE)
	for n in novos:
		_linha(v, "luz", "Desbloqueado: " + n, Color("#3d7a2a"))
	var proximo := "ENCERRAR JORNADA" if r["fim_de_jogo"] else ("VITÓRIA ▶" if r["vitoria_final"] else "FEIRA DA ESTRADA ▶")
	_botao_continuar(v, proximo)
	if _pasta != "":
		await get_tree().create_timer(0.3).timeout
		await _print("p08_resumo")
	await _esperar_continuar()


func _evento(id: String) -> void:
	var d: Dictionary = Run.EVENTOS[id]
	var v := _painel_base(d["nome"], Estilo.PAPEL)
	v.add_child(Estilo.rotulo(d["texto"], Estilo.F_NORMAL, Estilo.TINTA))
	var escolha := [""]
	if id == "caravana_perdida":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 20)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		for op in [["carta", "UMA CARTA RARA"], ["ouro", "8 OURO"]]:
			var b := Estilo.botao(op[1], Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
			b.pressed.connect(func() -> void:
				escolha[0] = op[0]
				_continuar = true)
			h.add_child(b)
	else:
		_botao_continuar(v, "SEGUIR ▶")
	if _pasta != "":
		escolha[0] = "ouro"
	await _esperar_continuar()
	if id == "mercador":
		_mercador = true
	else:
		hud.faixa(d["nome"].to_upper(), Estilo.PAPEL, 0.8, Estilo.F_GRANDE, run.aplicar_evento(id, escolha[0]))
	_atualizar_tela()


func _feira() -> void:
	run.abrir_feira()
	if _mercador:
		run.aplicar_evento("mercador")
		_mercador = false
	var f := Feira.new()
	add_child(f)
	_na_feira = true
	f.tree_exited.connect(func() -> void: _na_feira = false)
	mao.esconder(true)
	f.abrir(run, tabuleiro, hud)
	Som.efeito("moeda", -6.0)
	get_tree().create_timer(2.2).timeout.connect(func() -> void: tutorial.mostrar("feira"))
	if _pasta != "":
		await get_tree().create_timer(1.4).timeout
		await _print("p09_feira")
		if not run.feira_cartas.is_empty():
			f._comprar_carta(0)
		get_tree().create_timer(0.3).timeout.connect(func() -> void: f.terminou.emit())
	await f.terminou
	await f.fechar()
	f.queue_free()
	_atualizar_tela()
	mao.baralho(run.baralho.size())


func _fim(vitoria: bool) -> void:
	Jogo.apagar_jornada()
	if vitoria:
		await _cena_vitoria()
	else:
		await _cena_derrota()
	var v := _painel_base("Vitória! O Espantalho Faminto caiu" if vitoria else "Fim da jornada",
		Estilo.OURO.lightened(0.4) if vitoria else Estilo.PAPEL)
	if vitoria:
		v.add_child(Estilo.rotulo("Lume segue viagem. A Estrada Sem Fim abre na próxima versão.", Estilo.F_NORMAL))
	else:
		v.add_child(Estilo.rotulo("A última Lanterna se apagou na Etapa %d." % run.etapa, Estilo.F_NORMAL))
	_linha(v, "luz", "Maior Luz da jornada: %s" % Cartas.numero(run.recorde_luz))
	_linha(v, "escudo", "Covis vencidos: %d" % run.covis_vencidos)
	var fim := Jogo.registrar_fim(run, vitoria)
	v.add_child(Estilo.rotulo("+%d Centelhas  (você tem %d; gaste no Acampamento)" % [int(fim["centelhas"]), int(fim["total"])],
		Estilo.F_NORMAL, Color("#2f5a8a")))
	if int(fim["estagio_novo"]) > 0:
		var e: Dictionary = Run.ESTAGIOS[int(fim["estagio_novo"]) - 1]
		v.add_child(Estilo.rotulo("Liberado: Estágio %s · %s" % [Grimorio._romano(int(fim["estagio_novo"])), String(e["nome"])],
			Estilo.F_NORMAL, Estilo.FERVOR))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var nova := Estilo.botao("NOVA JORNADA", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	nova.pressed.connect(func() -> void:
		Jogo.nova_run(run.guia)
		Carregando.ir_para(Jogo.CENA_PARTIDA))
	h.add_child(nova)
	var menu := Estilo.botao("MENU", Estilo.F_NORMAL)
	menu.pressed.connect(func() -> void: Carregando.ir_para(Jogo.CENA_MENU))
	h.add_child(menu)
	if _pasta != "":
		await _print("p20_fim")
		get_tree().quit()


# ======================================================================
# vitória e derrota (o fim da jornada, antes do painel)
# ======================================================================

## Vitória: a caravana comemora, a Fogueira vira uma coluna de luz, um anel dourado varre a ilha e empurra a
## Bruma, fogos de faísca estouram por cima e os raios de sol giram atrás da faixa.
func _cena_vitoria() -> void:
	var car := tabuleiro.caravana
	var cam := tabuleiro.camera
	cam.focar(car.global_position.lerp(Vector3.ZERO, 0.5) + Vector3(0, 0.4, 0), 19.0)
	Som.efeito("fanfarra")
	tabuleiro.fogueira.explodir()
	tabuleiro.bruma_recua()
	tabuleiro._anel(Vector3(0, 0.2, 0), Color(1.0, 0.86, 0.5, 1.0), 1.0, 22.0, 1.6)
	car.comemorar()
	var raios := RaiosDeVitoria.new()
	add_child(raios)
	hud.faixa("VITÓRIA!", Estilo.OURO, 2.6, Estilo.F_ENORME, "A Bruma recua de vez. Lume segue viagem.")
	var cores := [Color("#ffd27a"), Color("#fff6d8"), Color("#9fe8ff"), Color("#ff9a3a"), Color("#c89af0")]
	var lugares := [Vector3(-2.5, 3.2, -1.0), Vector3(2.2, 3.6, -0.5), Vector3(0.0, 4.2, -2.0), Vector3(-1.2, 3.0, 1.2),
		Vector3(2.8, 2.8, 1.5), Vector3(-3.0, 3.8, -2.5), Vector3(1.0, 4.4, 0.5)]
	for k in lugares.size():
		Efeitos.faiscas(tabuleiro, lugares[k], cores[k % cores.size()], 40)
		if k % 2 == 0:
			car.comemorar()
			Efeitos.brasas(tabuleiro, Vector3(0, 0, 0))
		Som.efeito("moeda", -8.0, 1.0 + 0.1 * k)
		await get_tree().create_timer(0.35).timeout
	await get_tree().create_timer(0.9).timeout
	raios.sumir()
	cam.voltar()


## Derrota: a Bruma engole a ilha. A onda de névoa fecha no meio, a luz cai até a brasa, a Fogueira quase
## apaga, a escolta cai de joelhos e o cavalo empina; a tela escurece pelas bordas.
func _cena_derrota() -> void:
	var car := tabuleiro.caravana
	var cam := tabuleiro.camera
	Som.efeito("lanterna_apaga")
	hud.faixa("A BRUMA VENCEU", Estilo.BRUMA, 2.8, Estilo.F_ENORME, "A última Lanterna se apagou.")
	Efeitos.onda_de_bruma(tabuleiro, Vector3.ZERO, 7.5, 1.2, 2.2)
	cam.tremer(0.1)
	car.ferida()
	var t := create_tween().set_parallel()
	t.tween_method(tabuleiro._nevoa_forca, 1.0, 3.2, 2.6)
	t.tween_property(tabuleiro.lua, "light_energy", 0.05, 2.6)
	t.tween_property(tabuleiro.ambiente, "ambient_light_energy", 0.05, 2.6)
	t.tween_property(tabuleiro.fogueira, "_energia_base", 0.3, 2.2)
	tabuleiro.fogueira.definir_fervor(0.0)
	var sombra := ColorRect.new()
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sombra.color = Color(0.02, 0.02, 0.04, 0.0)
	add_child(sombra)
	move_child(sombra, _container.get_index() + 1)
	t.tween_property(sombra, "color:a", 0.45, 2.6)
	cam.focar(car.posicao_escolta() + Vector3(0, 0.5, 0), 17.0)
	await get_tree().create_timer(0.6).timeout
	car.escolta.tocar("ferido", false, "ferido")
	car.escolta.ritmo = 0.4
	await get_tree().create_timer(2.6).timeout
	cam.voltar()


## Os raios de sol da vitória: fatias douradas que giram devagar atrás da faixa e somem.
class RaiosDeVitoria extends Control:
	var _t := 0.0
	var _a := 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		create_tween().tween_property(self, "_a", 1.0, 0.6)

	func sumir() -> void:
		var t := create_tween()
		t.tween_property(self, "_a", 0.0, 0.6)
		t.tween_callback(queue_free)

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(960, 470)
		for k in 16:
			var a0 := _t * 0.25 + TAU * float(k) / 16.0
			var a1 := a0 + TAU / 40.0
			var pts := PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * 1400.0, c + Vector2(cos(a1), sin(a1)) * 1400.0])
			draw_colored_polygon(pts, Color(1.0, 0.82, 0.4, 0.07 * _a))
		for k in 6:
			draw_circle(c, 260.0 - k * 36.0, Color(1.0, 0.86, 0.5, 0.03 * _a))


# ======================================================================
# teste visual automático
# ======================================================================

## No teste, a mão é sempre a mesma (o sorteio não muda o roteiro dos prints).
func _mao_de_teste() -> void:
	var ids: Array = ["floresta", "floresta", "floresta", "rio", "trigo"] if run.etapa == 1 else \
		["lobos", "vila", "trigo", "templo", "chuva"]
	for c in run.mao:
		run.baralho.insert(0, c)
	run.mao.clear()
	for id in ids:
		run.mao.append(run.nova_carta(id))


func _print(nome: String) -> void:
	var desenhou := [false]
	var ao_desenhar := func() -> void: desenhou[0] = true
	RenderingServer.frame_post_draw.connect(ao_desenhar, CONNECT_ONE_SHOT)
	var t := 0.0
	while not desenhou[0] and t < 0.25:
		await get_tree().process_frame
		t += get_process_delta_time()
	if not desenhou[0]:
		if RenderingServer.frame_post_draw.is_connected(ao_desenhar):
			RenderingServer.frame_post_draw.disconnect(ao_desenhar)
		RenderingServer.force_draw(false)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_viewport().get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
	print("captura: ", nome)


func _ate(estado: String, limite := 30.0) -> void:
	var t := 0.0
	while _estado != estado and t < limite:
		await get_tree().process_frame
		t += get_process_delta_time()


## Joga a Etapa 1 (três Florestas: Tríade) e a Etapa 2 (com um Covil de Lobos e o aparo), tirando prints.
## Teste do mouse de verdade (o bug da rodada 1: a carta não ia para o mapa): manda eventos de mouse para a
## tela como se alguém arrastasse a primeira carta até a casa 2 e depois clicasse na carta e na casa 3.
##   Godot --path . --audio-driver Dummy res://scenes/partida.tscn -- --captura=<pasta> --teste-mouse
func _teste_mouse() -> void:
	await _ate("tracar", 30.0)
	await get_tree().create_timer(1.0).timeout
	var vp := get_viewport()
	var mover := func(de: Vector2, ate: Vector2, apertado: bool) -> void:
		for k in 12:
			var ev := InputEventMouseMotion.new()
			ev.position = de.lerp(ate, (k + 1) / 12.0)
			ev.global_position = ev.position
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
			vp.push_input(ev, true)
			await get_tree().process_frame
	var botao := func(pos: Vector2, apertado: bool) -> void:
		var ev := InputEventMouseButton.new()
		ev.position = pos
		ev.global_position = pos
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = apertado
		vp.push_input(ev, true)
		await get_tree().process_frame
	# 1) arrastar a primeira carta até a casa 2
	var cv: CartaVisual = mao.cartas[0]
	var de := mao.centro_da_carta(cv)
	var alvo := _tela_da_casa(1)
	await mover.call(Vector2(960, 300), de, false)
	await botao.call(de, true)
	await mover.call(de, alvo, true)
	await _print("t01_arrastando")
	await botao.call(alvo, false)
	await get_tree().create_timer(1.4).timeout
	var ok1 := not run.estrada[1].vazia()
	print("teste mouse: arrastar até a casa 2 -> ", "ok" if ok1 else "FALHOU")
	# 2) clicar numa carta e depois na casa 3
	cv = mao.cartas[0]
	de = mao.centro_da_carta(cv)
	await mover.call(alvo, de, false)
	await botao.call(de, true)
	await botao.call(de, false)
	var casa := _tela_da_casa(2)
	await mover.call(de, casa, false)
	await botao.call(casa, true)
	await botao.call(casa, false)
	await get_tree().create_timer(1.4).timeout
	var ok2 := not run.estrada[2].vazia()
	print("teste mouse: clique na carta e na casa 3 -> ", "ok" if ok2 else "FALHOU")
	# 3) desfazer devolve a carta
	_desfazer()
	await get_tree().create_timer(0.3).timeout
	var ok3 := run.estrada[2].vazia() and run.jogadas == Run.JOGADAS - 1
	print("teste mouse: desfazer -> ", "ok" if ok3 else "FALHOU")
	await _print("t02_depois")
	print("teste mouse: ", "TUDO OK" if ok1 and ok2 and ok3 else "COM FALHAS")
	get_tree().quit()


func _teste_automatico() -> void:
	await _ate("tracar")
	await get_tree().create_timer(1.6).timeout
	await _print("p01_tracar")
	_escolher_carta(mao.cartas[0])
	await get_tree().create_timer(0.3).timeout
	await _print("p02_carta_escolhida")
	_clique_casa(1)
	await get_tree().create_timer(0.36).timeout
	await _print("p03_popup")
	await _ate("tracar")
	for k in 2:
		_escolher_carta(mao.cartas[0])
		_clique_casa(2 + k)
		await _ate("tracar")
	await get_tree().create_timer(0.5).timeout
	await _print("p04_estrada_pronta")
	_pedir_partida()
	await get_tree().create_timer(1.2).timeout
	await _print("p05_procissao")
	await get_tree().create_timer(0.55).timeout
	await _print("p06_procissao_triade")
	await _ate("resultado", 60.0)
	await _print("p07_fim_da_volta")
	# a Etapa 2: o Covil de Lobos na casa 7
	await _ate("tracar", 60.0)
	await get_tree().create_timer(1.4).timeout
	_escolher_carta(mao.cartas[0])
	_clique_casa(6)
	await _ate("tracar")
	_escolher_carta(mao.cartas[0])
	_clique_casa(5)
	await _ate("tracar")
	_escolher_carta(mao.cartas[0])
	_clique_casa(4)
	await _ate("tracar")
	await get_tree().create_timer(0.4).timeout
	await _print("p10_etapa2_estrada")
	_pedir_partida()
	while not aparo._escutando:
		await get_tree().process_frame
	await get_tree().create_timer(0.55).timeout
	await _print("p11_aparo_anel")
	while aparo._escutando:
		await get_tree().process_frame
	await get_tree().create_timer(0.05).timeout
	await _print("p12_aparo_perfeito")
	await _ate("tracar", 90.0)
	await get_tree().create_timer(0.8).timeout
	await _print("p13_etapa3")
	print("teste da partida terminado")
	get_tree().quit()
