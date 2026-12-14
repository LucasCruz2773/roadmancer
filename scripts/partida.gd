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

const SHRINKS := [2, 3, 4] ## zoom: o tamanho do pixel do mundo (o SubViewport muda; a escala não)
const PASSO_INICIAL := 0.18 ## GDD: a casa dispara em 0,18 s, acelerando 8% por disparo até 0,06 s
const PASSO_MINIMO := 0.06

var run: Run
var tabuleiro: Tabuleiro
var hud: HUD
var mao: Mao
var aparo: Aparo
var arte: ArteCartas
var _container: SubViewportContainer
var _vp: SubViewport
var _zoom := 1
var _velocidade := 1.0
var _pulando := false
var _estado := ""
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


func _ready() -> void:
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
	hud.partir.connect(_pedir_partida)
	hud.pular.connect(func() -> void: _pulando = true)
	hud.velocidade_mudou.connect(func(v: float) -> void: _velocidade = v)
	hud.habilidade.connect(_usar_habilidade)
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
	hud.atualizar(run)
	hud.limpar_placar()
	hud.modo_tracar(false)
	Som.ambiente("bruma")
	await arte.preparar(Cartas.CARTAS.keys())
	if _pasta != "":
		_teste_automatico()
	_jornada()


func _montar_visao() -> void:
	_container = SubViewportContainer.new()
	_container.name = "VisaoJogo"
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.stretch = true
	_container.stretch_shrink = SHRINKS[_zoom]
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
	run.comecar_etapa()
	if _pasta != "":
		_mao_de_teste()
	_estado = "tracar"
	_partir = false
	hud.limpar_placar()
	hud.atualizar(run)
	hud.modo_tracar(true)
	mao.esconder(false)
	mao.mostrar(run.mao)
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
	if run.jogadas <= 0:
		hud.dica("A estrada está pronta. PARTIR (Enter) começa a Procissão.")
	else:
		hud.dica("Escolha uma carta e clique numa casa da estrada. Botão direito na carta: redesenhar.")


func _pedir_partida() -> void:
	if _estado == "tracar":
		_partir = true


# ======================================================================
# traçar a estrada (mouse e teclado)
# ======================================================================

func _unhandled_input(event: InputEvent) -> void:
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


func _mudar_zoom(d: int) -> void:
	_zoom = clampi(_zoom + d, 0, SHRINKS.size() - 1)
	_container.stretch_shrink = SHRINKS[_zoom]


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
	var t := "Casa %d — " % (i + 1)
	if c.devorada:
		return t + "engolida pela Bruma (não dispara; Desbravar limpa)"
	if c.cinzas:
		return t + "Cinzas (queimada pelo Dragão)"
	if c.vazia():
		return t + "Trilha vazia: +%d Brilho" % (2 if run.guia == "mira" else 1)
	var d := Cartas.dados(c.id())
	var extra := ""
	if c.id() == "trigo":
		extra = " (colhido %d vezes)" % c.colheitas
	elif c.id() == "cogumelos":
		extra = " (esporos: +%d)" % c.esporos
	elif c.id() == "lobos":
		extra = " (Força %d)" % (2 + c.voltas)
	if c.edicao() != "":
		extra += " · " + Cartas.EDICOES[c.edicao()]["nome"]
	return t + "%s%s: %s" % [d["nome"], extra, d["regra"]]


func _passou_carta(cv: CartaVisual, dentro: bool) -> void:
	if _estado != "tracar":
		return
	if dentro:
		hud.dica("%s — %s" % [Cartas.nome(cv.id), Cartas.dados(cv.id)["regra"]])
	elif _carta:
		_dica_da_carta(_carta)
	else:
		_dica_padrao()


func _dica_da_carta(cv: CartaVisual) -> void:
	var d := Cartas.dados(cv.id)
	if Cartas.ocupa_casa(cv.id):
		hud.dica("%s: clique numa casa da estrada para pôr (a carta que estiver lá volta para o baralho)." % d["nome"])
	else:
		var n: int = d.get("alvo", 0)
		hud.dica("%s: %s" % [d["nome"], "clique de novo na carta para lançar." if n == 0 else
			"escolha %d casa%s." % [n - _alvos.size(), "s" if n - _alvos.size() > 1 else ""]])


func _escolher_carta(cv: CartaVisual) -> void:
	if _estado != "tracar":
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
			var c := run.habilidade_devolver(i)
			tabuleiro.mostrar(i, run.estrada[i])
			Som.efeito("carta_voa")
			hud.dica("%s voltou para a mão." % c.nome())
			mao.mostrar(run.mao)
			hud.atualizar(run)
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
func _jogar(cv: CartaVisual, i: int) -> void:
	_estado = "animando"
	var c := cv.carta
	var voadora := CartaVisual.new().configurar(c.id, c)
	voadora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voadora)
	voadora.global_position = cv.global_position
	voadora.rotation = cv.rotation
	run.por_na_casa(c, i)
	_limpar_escolha()
	mao.mostrar(run.mao)
	hud.atualizar(run)
	Som.efeito("carta_voa")
	var destino := _tela_da_casa(i) - CartaVisual.TAM * 0.5
	var t := voadora.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(voadora, "global_position", destino, 0.24)
	t.tween_property(voadora, "scale", Vector2.ONE * 0.28, 0.24)
	t.tween_property(voadora, "rotation", 0.35, 0.24)
	await t.finished
	voadora.queue_free()
	tabuleiro.mostrar(i, run.estrada[i])
	await tabuleiro.popup(i, ArteCartas.textura(c.id), Cartas.cor(c.id))
	_estado = "tracar"
	_dica_padrao()


func _lancar(cv: CartaVisual, alvos: Array) -> void:
	var erro := run.pode_lancar(cv.carta, alvos)
	if erro != "":
		hud.dica(erro)
		_alvos.clear()
		return
	_estado = "animando"
	var c := cv.carta
	var voadora := CartaVisual.new().configurar(c.id, c)
	voadora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voadora)
	voadora.global_position = cv.global_position
	var r := run.lancar(c, alvos)
	_limpar_escolha()
	mao.mostrar(run.mao)
	Som.efeito("carta_voa")
	var destino := (_tela_da_casa(alvos[0]) if not alvos.is_empty() else Vector2(960, 420)) - CartaVisual.TAM * 0.5
	var t := voadora.create_tween().set_parallel(true)
	t.tween_property(voadora, "global_position", destino, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(voadora, "scale", Vector2.ONE * 0.2, 0.25)
	t.tween_property(voadora, "modulate:a", 0.0, 0.25).set_delay(0.1)
	await t.finished
	voadora.queue_free()
	Som.efeito("popup")
	Som.nota(Cartas.Tipo.FEITICO, 6)
	tabuleiro.mostrar_tudo(run.estrada)
	for a in alvos:
		tabuleiro.pulsar(a, Color(0.55, 0.75, 1.0), 0.4)
	if c.id == "queimada" and not alvos.is_empty():
		tabuleiro.fogueira.coluna_de_fogo()
	hud.faixa(c.nome().to_upper(), Cartas.cor(c.id).lightened(0.5), 0.6, Estilo.F_GRANDE, r["texto"])
	hud.atualizar(run)
	_estado = "tracar"
	_dica_padrao()


func _redesenhar(cv: CartaVisual) -> void:
	if _estado != "tracar" or not run.pode_redesenhar():
		hud.dica("Sem redesenhos nesta Etapa." if _estado == "tracar" else "")
		return
	if _carta == cv:
		_limpar_escolha()
	var nova := run.redesenhar(cv.carta)
	Som.efeito("carta_voa")
	mao.mostrar(run.mao)
	hud.atualizar(run)
	hud.dica("Trocou %s por %s." % [cv.carta.nome(), nova.nome() if nova else "nada"])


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
	hud.dica("Mira: clique numa carta da estrada para devolvê-la à mão (uma vez por Etapa).")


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
	hud.luz(float(ev["B"]) * float(ev["F"]))
	hud.atualizar(run)
	tabuleiro.fogueira.definir_fervor(ev["F"])


const NOMES_BONUS := {"triade": "TRÍADE", "cacada": "CAÇADA", "completa": "ESTRADA COMPLETA", "arco": "ARCO-ÍRIS",
	"rota": "ROTA COMERCIAL", "impeto": "ÍMPETO", "coroa": "COROA", "pacto": "PACTO DA BRUMA", "desfile": "DESFILE",
	"tambor": "TAMBOR", "salto": "SALTO", "espantalho": "SALTO", "derrota": "DERROTA"}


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
	hud.luz(float(ev["B"]) * float(ev["F"]))
	hud.atualizar(run)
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
		tabuleiro.bruma_avanca(dev)
		var sub := "Luz %s < Limiar %s · %s" % [Cartas.numero(r["luz"]), Cartas.numero(r["limiar"]),
			"duas Lanternas se apagaram" if int(r["lanternas_perdidas"]) > 1 else "uma Lanterna se apagou"]
		hud.faixa("A BRUMA AVANÇA", Estilo.BRUMA, 1.2, Estilo.F_ENORME, sub)
		await get_tree().create_timer(0.5).timeout
		if dev >= 0:
			Som.efeito("devora")
			tabuleiro.mostrar(dev, run.estrada[dev])
	hud.atualizar(run)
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
	hud.atualizar(run)


func _feira() -> void:
	run.abrir_feira()
	if _mercador:
		run.aplicar_evento("mercador")
		_mercador = false
	var f := Feira.new()
	add_child(f)
	f.abrir(run)
	Som.efeito("moeda", -6.0)
	if _pasta != "":
		await get_tree().create_timer(0.6).timeout
		await _print("p09_feira")
		if not run.feira_cartas.is_empty():
			f._comprar_carta(0)
		get_tree().create_timer(0.3).timeout.connect(func() -> void: f.terminou.emit())
	await f.terminou
	f.queue_free()
	hud.atualizar(run)


func _fim(vitoria: bool) -> void:
	var v := _painel_base("Vitória! O Espantalho Faminto caiu" if vitoria else "Fim da jornada",
		Estilo.OURO.lightened(0.4) if vitoria else Estilo.PAPEL)
	if vitoria:
		Som.efeito("fanfarra")
		v.add_child(Estilo.rotulo("Lume segue viagem. A Estrada Sem Fim abre na próxima versão.", Estilo.F_NORMAL))
	else:
		v.add_child(Estilo.rotulo("A última Lanterna se apagou na Etapa %d." % run.etapa, Estilo.F_NORMAL))
	_linha(v, "luz", "Maior Luz da jornada: %s" % Cartas.numero(run.recorde_luz))
	_linha(v, "escudo", "Covis vencidos: %d" % run.covis_vencidos)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var nova := Estilo.botao("NOVA JORNADA", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	nova.pressed.connect(func() -> void:
		Jogo.nova_run(run.guia)
		get_tree().reload_current_scene())
	h.add_child(nova)
	var menu := Estilo.botao("MENU", Estilo.F_NORMAL)
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(Jogo.CENA_MENU))
	h.add_child(menu)
	if _pasta != "":
		await _print("p20_fim")
		get_tree().quit()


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
