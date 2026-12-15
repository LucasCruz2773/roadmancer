extends Control
## A tela de início: o Vale das Lanternas em 3D (Vale) com a caravana acampada perto da fogueira, o logo
## animado feito no Aseprite (o O de ROAD é uma lanterna acesa) e o menu num livro aberto, o "Diário da
## Jornada" (Livro): na página da esquerda, o desenho da caravana andando e os recordes; na da direita, as
## entradas JOGAR, CONTINUAR, GRIMÓRIO, OPÇÕES e SAIR, escritas a tinta (com o mouse, a fita do marcador).
## JOGAR vira a página para a escolha do guia (retrato, habilidade, baralho inicial; os trancados com o que
## falta para liberar); OPÇÕES vira para as opções e os controles; GRIMÓRIO abre o livro de todas as cartas.

const LOGO := preload("res://assets/ui/logo_sheet.png")
const LOGO_QUADROS := 8
const LOGO_MS := 100.0
const LOGO_ESCALA := 6.0 ## o pixel do logo vale 2 pixels da interface
const GUIAS := ["mira", "corvin", "morwen"]
const TAM_LIVRO := Vector2(1080, 600)

var vale: Vale
var _logo: TextureRect
var _atlas: AtlasTexture
var _t := 0.0
var _livro: Livro
var _guia := 0
var _grimorio: Grimorio


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cont := SubViewportContainer.new()
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	cont.stretch = true
	cont.stretch_shrink = 3
	cont.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cont)
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	cont.add_child(vp)
	vale = Vale.new()
	vp.add_child(vale)
	var arte := ArteCartas.new()
	add_child(arte)
	var ids := []
	for g in GUIAS:
		ids.append_array((Cartas.GUIAS[g]["baralho"] as Dictionary).keys())
	arte.preparar(ids)
	var vinheta := Vinheta.new()
	vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vinheta)
	_montar_logo()
	_livro = Livro.new(TAM_LIVRO)
	_livro.position = Vector2(120, 424)
	add_child(_livro)
	_pagina_inicio()
	_avisar_pronto()
	var pasta := Entrada.argumento("--captura=")
	if pasta != "":
		_capturar(pasta)


## Dois quadros desenhados depois: a tela de carregamento pode sumir.
func _avisar_pronto() -> void:
	for k in 3:
		await RenderingServer.frame_post_draw
	Carregando.pronto()


func _capturar(pasta: String) -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	var foto := func(nome: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
		print("captura: ", nome)
	await get_tree().create_timer(2.4).timeout
	await foto.call("m01_menu")
	_livro.virar(_pagina_guias)
	await get_tree().create_timer(0.8).timeout
	await foto.call("m02_guias")
	_guia = 2
	_livro.virar(_pagina_guias)
	await get_tree().create_timer(0.8).timeout
	await foto.call("m03_guia_trancada")
	_livro.virar(_pagina_opcoes)
	await get_tree().create_timer(0.8).timeout
	await foto.call("m04_opcoes")
	_abrir_grimorio()
	await get_tree().create_timer(1.6).timeout
	await foto.call("m05_grimorio")
	_grimorio.proxima()
	await get_tree().create_timer(0.9).timeout
	await foto.call("m06_grimorio_2")
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta
	var q := int(_t * 1000.0 / LOGO_MS) % LOGO_QUADROS
	_atlas.region = Rect2(q * _largura_logo(), 0, _largura_logo(), LOGO.get_height())


func _largura_logo() -> float:
	return float(LOGO.get_width()) / LOGO_QUADROS


func _montar_logo() -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = LOGO
	_atlas.region = Rect2(0, 0, _largura_logo(), LOGO.get_height())
	_logo = TextureRect.new()
	_logo.texture = _atlas
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_SCALE
	var tam := Vector2(_largura_logo(), LOGO.get_height()) * LOGO_ESCALA
	_logo.size = tam
	_logo.position = Vector2((1920.0 - tam.x) * 0.5, 70)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	var sub := Estilo.rotulo_sombra("Cartas que viram caminho", Estilo.F_NORMAL, Estilo.PERGAMINHO, false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 70 + tam.y + 8)
	sub.size = Vector2(1920, 40)
	add_child(sub)
	var rodape := Estilo.rotulo_sombra("Demo em construção · v0.3 · F11: tela cheia · Q/E giram a câmera · roda: zoom",
		Estilo.F_PEQUENA, Color("#9fb0bd"), false)
	rodape.position = Vector2(30, 1040)
	add_child(rodape)


# ======================================================================
# as páginas do diário
# ======================================================================

func _pagina_inicio() -> void:
	var e := _livro.esquerda
	e.add_child(Livro.titulo("Diário da Jornada"))
	e.add_child(Livro.filete())
	# o desenho: a caravana andando pela página
	var desenho := HBoxContainer.new()
	desenho.alignment = BoxContainer.ALIGNMENT_CENTER
	desenho.add_theme_constant_override("separation", 0)
	desenho.add_child(SpriteUI.criar("escolta", "anda", 3))
	desenho.add_child(SpriteUI.criar("cavalo", "anda", 3))
	e.add_child(desenho)
	e.add_child(Livro.texto("Leve Lume, a última semente de luz, através da Bruma. Cada carta que você joga vira um pedaço da estrada.",
		Estilo.F_PEQUENA, Estilo.TINTA_SUAVE, true))
	var rec := int(Jogo.progresso["recorde_luz"])
	if rec > 0:
		e.add_child(Livro.texto("Maior Luz: %s   ·   Covis vencidos: %d" % [Cartas.numero(rec), int(Jogo.progresso["covis"])],
			Estilo.F_PEQUENA, Color("#7a1a12"), true))
	var d := _livro.direita
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 14)
	d.add_child(espaco)
	var jogar := Livro.entrada("JOGAR", "lanterna")
	jogar.pressed.connect(func() -> void: _livro.virar(_pagina_guias))
	d.add_child(jogar)
	var continuar := Livro.entrada("CONTINUAR", "bota")
	continuar.disabled = not Jogo.tem_jornada()
	continuar.tooltip_text = "Volta para o começo da última Etapa" if Jogo.tem_jornada() else "Nenhuma jornada salva"
	continuar.pressed.connect(_continuar)
	d.add_child(continuar)
	var grimorio := Livro.entrada("GRIMÓRIO", "baralho")
	grimorio.tooltip_text = "Todas as cartas e amuletos do jogo"
	grimorio.pressed.connect(_abrir_grimorio)
	d.add_child(grimorio)
	var opcoes := Livro.entrada("OPÇÕES", "bussola")
	opcoes.pressed.connect(func() -> void: _livro.virar(_pagina_opcoes))
	d.add_child(opcoes)
	var sair := Livro.entrada("SAIR", "lanterna_apagada")
	sair.pressed.connect(func() -> void: get_tree().quit())
	d.add_child(sair)


func _voltar_ao_inicio() -> void:
	_livro.virar(_pagina_inicio, true)


## A escolha do guia: o retrato e o nome na esquerda; a habilidade, o baralho inicial e o PARTIR na
## direita. As setas trocam de guia; o trancado aparece em silhueta com o que falta para liberar.
func _pagina_guias() -> void:
	var id: String = GUIAS[_guia]
	var dados: Dictionary = Cartas.GUIAS[id]
	var liberada: bool = Jogo.guia_liberada(id) and not bool(dados.get("bloqueada", false))
	var e := _livro.esquerda
	e.add_child(Livro.titulo("Escolha o Guia"))
	e.add_child(Livro.filete())
	var quadro := PanelContainer.new()
	quadro.add_theme_stylebox_override("panel", Estilo.kit("placa", 6))
	quadro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var retrato := SpriteUI.criar("retrato_" + id, "parado" if liberada else "trancada", 4)
	if not retrato.anims.has("trancada") and not liberada:
		retrato.modulate = Color(0.08, 0.07, 0.1)
	quadro.add_child(retrato)
	e.add_child(quadro)
	var nome := Livro.titulo(String(dados["nome"]) if liberada or id != "morwen" else String(dados["nome"]), Estilo.F_NORMAL)
	e.add_child(nome)
	e.add_child(Livro.texto("Estilo: " + String(dados["estilo"]), Estilo.F_PEQUENA, Estilo.TINTA_SUAVE, true))
	var setas := HBoxContainer.new()
	setas.alignment = BoxContainer.ALIGNMENT_CENTER
	setas.add_theme_constant_override("separation", 24)
	var ant := Estilo.botao("◀", Estilo.F_NORMAL)
	ant.pressed.connect(func() -> void:
		_guia = (_guia + GUIAS.size() - 1) % GUIAS.size()
		_livro.virar(_pagina_guias, true))
	setas.add_child(ant)
	setas.add_child(Estilo.rotulo("%d / %d" % [_guia + 1, GUIAS.size()], Estilo.F_NORMAL, Estilo.TINTA, true))
	var prox := Estilo.botao("▶", Estilo.F_NORMAL)
	prox.pressed.connect(func() -> void:
		_guia = (_guia + 1) % GUIAS.size()
		_livro.virar(_pagina_guias))
	setas.add_child(prox)
	e.add_child(setas)
	var d := _livro.direita
	d.add_child(Livro.titulo("Habilidade", Estilo.F_PEQUENA))
	d.add_child(Livro.texto(String(dados["texto"]), Estilo.F_PEQUENA, Estilo.TINTA))
	d.add_child(Livro.filete())
	var baralho: Dictionary = dados["baralho"]
	if not baralho.is_empty():
		var total := 0
		for cid in baralho:
			total += int(baralho[cid])
		d.add_child(Livro.titulo("Baralho inicial (%d cartas)" % total, Estilo.F_PEQUENA))
		var grade := GridContainer.new()
		grade.columns = 5
		grade.add_theme_constant_override("h_separation", 10)
		grade.add_theme_constant_override("v_separation", 6)
		grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for cid in baralho:
			grade.add_child(_carta_mini(String(cid), int(baralho[cid])))
		d.add_child(grade)
	if not liberada:
		d.add_child(Livro.texto("Trancado: " + String(dados.get("desbloqueio", "no jogo completo")), Estilo.F_PEQUENA,
			Color("#7a1a12"), true))
	var mola := Control.new()
	mola.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_child(mola)
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 16)
	var voltar := Estilo.botao("VOLTAR", Estilo.F_PEQUENA)
	voltar.pressed.connect(_voltar_ao_inicio)
	botoes.add_child(voltar)
	var meio := Control.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(meio)
	var partir := Estilo.botao("PARTIR ▶", Estilo.F_NORMAL, Estilo.FERVOR)
	partir.disabled = not liberada
	partir.pressed.connect(_comecar.bind(id))
	botoes.add_child(partir)
	d.add_child(botoes)


## Uma carta pequena do baralho inicial, com quantas vêm.
func _carta_mini(cid: String, n: int) -> Control:
	var caixa := Control.new()
	var esc := 0.3
	caixa.custom_minimum_size = CartaVisual.TAM * esc + Vector2(0, 4)
	caixa.mouse_filter = Control.MOUSE_FILTER_PASS
	var cv := CartaVisual.new()
	cv.configurar(cid)
	cv.arrastavel = false
	cv.flutuar = false
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.scale = Vector2.ONE * esc
	cv.pivot_offset = Vector2.ZERO
	caixa.add_child(cv)
	caixa.tooltip_text = "%s\n%s" % [Cartas.nome(cid).to_upper(), String(Cartas.dados(cid).get("regra", Cartas.dados(cid).get("texto", "")))]
	var qtd := Estilo.rotulo_sombra("×%d" % n, Estilo.F_PEQUENA, Estilo.PERGAMINHO, true)
	qtd.position = Vector2(caixa.custom_minimum_size.x - 34, caixa.custom_minimum_size.y - 30)
	caixa.add_child(qtd)
	return caixa


func _pagina_opcoes() -> void:
	var e := _livro.esquerda
	e.add_child(Livro.titulo("Opções"))
	e.add_child(Livro.filete())
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 16)
	hv.add_child(Estilo.rotulo("Volume", Estilo.F_NORMAL, Estilo.TINTA))
	hv.add_child(Livro.regua(float(Jogo.pref("volume")), func(x: float) -> void: Jogo.preferencia("volume", x)))
	e.add_child(hv)
	e.add_child(Livro.chave("Tela cheia (F11)", bool(Jogo.pref("tela_cheia")),
		func(sim: bool) -> void: Jogo.preferencia("tela_cheia", sim)))
	e.add_child(Livro.chave("Prévia da Luz no Limiar", bool(Jogo.pref("previa")),
		func(sim: bool) -> void: Jogo.preferencia("previa", sim)))
	e.add_child(Livro.chave("A Mira ensina na primeira jornada", bool(Jogo.pref("tutorial")),
		func(sim: bool) -> void: Jogo.preferencia("tutorial", sim)))
	var rever := Estilo.botao("REVER O TUTORIAL", Estilo.F_PEQUENA)
	rever.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rever.pressed.connect(func() -> void:
		Jogo.preferencia("tutorial", true)
		Jogo.preferencia("tutorial_visto", false)
		rever.text = "VOLTA NA PRÓXIMA JORNADA")
	e.add_child(rever)
	var d := _livro.direita
	d.add_child(Livro.titulo("Controles"))
	d.add_child(Livro.filete())
	for par in [["Arrastar a carta", "põe na estrada"], ["Clique direito", "vira a carta"], ["Q / E", "giram a câmera"],
			["Roda do mouse", "aproxima"], ["Espaço", "apara o golpe"], ["W", "salta no Covil"], ["Ctrl + Z", "desfaz"],
			["Enter", "PARTIR"], ["F11", "tela cheia"]]:
		var linha := HBoxContainer.new()
		var k := Estilo.rotulo(String(par[0]), Estilo.F_PEQUENA, Estilo.TINTA, true)
		k.custom_minimum_size = Vector2(236, 0)
		linha.add_child(k)
		linha.add_child(Estilo.rotulo(String(par[1]), Estilo.F_PEQUENA, Estilo.TINTA_SUAVE))
		d.add_child(linha)
	var mola := Control.new()
	mola.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_child(mola)
	var voltar := Estilo.botao("VOLTAR", Estilo.F_PEQUENA)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	voltar.pressed.connect(_voltar_ao_inicio)
	d.add_child(voltar)


func _abrir_grimorio() -> void:
	if _grimorio:
		return
	_grimorio = Grimorio.new()
	_grimorio.fechou.connect(func() -> void:
		_grimorio = null
		_livro.visible = true
		_logo.visible = true)
	add_child(_grimorio)
	_livro.visible = false
	_logo.visible = false


func _continuar() -> void:
	if Jogo.continuar_jornada():
		Carregando.ir_para(Jogo.CENA_PARTIDA)


func _comecar(guia: String) -> void:
	Jogo.apagar_jornada()
	Jogo.nova_run(guia)
	Carregando.ir_para(Jogo.CENA_PARTIDA)


## As bordas da tela escurecem (o olho vai para o meio, como na foto de um diorama).
class Vinheta extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for k in 10:
			var a := 0.05
			draw_rect(Rect2(0, 0, 60 + k * 26, size.y), Color(0.01, 0.02, 0.03, a))
			draw_rect(Rect2(size.x - 60 - k * 26, 0, 60 + k * 26, size.y), Color(0.01, 0.02, 0.03, a))
			draw_rect(Rect2(0, 0, size.x, 30 + k * 12), Color(0.01, 0.02, 0.03, a * 0.8))
