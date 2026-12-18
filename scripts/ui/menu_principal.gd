extends Control
## A tela de início, bem minimalista: no escuro, só o logo (LogoDeLuz: o O de ROAD é uma lanterna). A luz que
## encheu o logo é a do carregamento (Carregando), então o login já abre com ele cheio, no mesmo lugar: uma
## onda de brilho passa por ele de tempos em tempos e aparece "aperte qualquer tecla". Apertando, o logo sobe e
## o menu aparece (quem volta de uma jornada cai direto no menu)
## embaixo: JOGAR (a escolha do guia), CONTINUAR (a jornada salva, do começo da última Etapa), ACAMPAMENTO (as
## Centelhas: o que se compra fora da jornada), DIÁRIO (recordes e desbloqueios), GRIMÓRIO (o livro escuro com
## todas as cartas), OPÇÕES e SAIR. As telas de cada um abrem por cima (escurecida) e voltam para o menu.

const LOGO_Y_MENU := 96.0
const GUIAS := ["mira", "corvin", "morwen"]
const ALTURA_ENTRADA := 54

var _logo: LogoDeLuz
var _t := 0.0
var _menu: PanelContainer
var _escuro: ColorRect
var _tela: Control
var _fundo: FundoLogin
var _aperte: Label
var _fase := "login" ## login (o logo cheio, "aperte qualquer tecla") -> menu


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo = FundoLogin.new()
	add_child(_fundo)
	var arte := ArteCartas.new()
	add_child(arte)
	var ids := []
	for g in GUIAS:
		ids.append_array((Cartas.GUIAS[g]["baralho"] as Dictionary).keys())
	arte.preparar(ids)
	_escuro = ColorRect.new()
	_escuro.color = Color(0.01, 0.01, 0.02, 0.0)
	_escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_escuro)
	_montar_logo()
	_montar_menu()
	_menu.visible = false
	_aperte = Estilo.rotulo_sombra("APERTE QUALQUER TECLA", Estilo.F_NORMAL, Color("#d8cbab"), true)
	_aperte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aperte.position = Vector2(0, 700)
	_aperte.size = Vector2(1920, 40)
	_aperte.modulate.a = 0.0
	add_child(_aperte)
	var rodape := Estilo.rotulo_sombra("Demo em construção · v0.3 · F11: tela cheia", Estilo.F_PEQUENA, Color("#7f8d99"), false)
	rodape.position = Vector2(30, 1040)
	add_child(rodape)
	_avisar_pronto()
	var pasta := Entrada.argumento("--captura=")
	if Jogo.passou_login and pasta == "":
		_entrar(false)
	else:
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if _fase == "login":
				create_tween().tween_property(_aperte, "modulate:a", 1.0, 0.5))
	if pasta != "":
		_capturar(pasta)


func _input(event: InputEvent) -> void:
	if _fase != "login":
		return
	var apertou: bool = (event is InputEventKey and event.pressed and not event.echo) or \
		(event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed)
	if apertou:
		get_viewport().set_input_as_handled()
		_entrar()


## Da tela de login para o menu: o logo sobe e o menu aparece embaixo (`animar` false: já no lugar, para quem
## volta de uma jornada).
func _entrar(animar := true) -> void:
	if _fase != "login":
		return
	_fase = "menu"
	Jogo.passou_login = true
	_menu.visible = true
	if not animar:
		_aperte.modulate.a = 0.0
		_logo.position.y = LOGO_Y_MENU
		_fundo.subiu = 1.0
		return
	Som.efeito("ui_clique")
	var t := create_tween().set_parallel()
	t.tween_property(_aperte, "modulate:a", 0.0, 0.2)
	t.tween_property(_logo, "position:y", LOGO_Y_MENU, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_fundo, "subiu", 1.0, 0.55)
	_menu.modulate.a = 0.0
	t.tween_property(_menu, "modulate:a", 1.0, 0.4).set_delay(0.3)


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
	# o login: o logo enchendo (como no carregamento), cheio com "aperte qualquer tecla"; depois o menu
	_logo.raio = 330.0
	await get_tree().create_timer(0.4).timeout
	await foto.call("m00_login_enchendo")
	_logo.raio = LogoDeLuz.CHEIO
	await get_tree().create_timer(1.4).timeout
	await foto.call("m00_login")
	_entrar()
	await get_tree().create_timer(1.0).timeout
	await foto.call("m01_menu")
	_abrir(Acampamento.new())
	await get_tree().create_timer(0.6).timeout
	await foto.call("m01_acampamento")
	_abrir(EscolhaGuia.new())
	await get_tree().create_timer(0.9).timeout
	await foto.call("m02_guias")
	(_tela as EscolhaGuia).escolher(2)
	await get_tree().create_timer(0.5).timeout
	await foto.call("m03_guia_trancada")
	_abrir(Diario.new())
	await get_tree().create_timer(0.6).timeout
	await foto.call("m04_diario")
	_abrir(TelaOpcoes.new())
	await get_tree().create_timer(0.6).timeout
	await foto.call("m05_opcoes")
	_abrir(Grimorio.new())
	await get_tree().create_timer(1.6).timeout
	await foto.call("m06_grimorio")
	(_tela as Grimorio).escolher(4)
	await get_tree().create_timer(0.5).timeout
	await foto.call("m06_grimorio_escolhida")
	(_tela as Grimorio).proxima()
	await get_tree().create_timer(0.12).timeout
	await foto.call("m07_grimorio_virando")
	await get_tree().create_timer(0.8).timeout
	(_tela as Grimorio).escolher(3)
	await get_tree().create_timer(0.5).timeout
	await foto.call("m07_grimorio_trancada")
	for k in 4:
		(_tela as Grimorio).proxima()
		await get_tree().create_timer(0.6).timeout
	await foto.call("m08_grimorio_amuletos")
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta
	_fundo.luz = _logo.luz()
	_fundo.centro = _logo.lanterna_na_tela()
	if _fase == "login" and _aperte.modulate.a > 0.5:
		_aperte.modulate.a = 0.65 + 0.35 * sin(_t * 3.0)


func _montar_logo() -> void:
	_logo = LogoDeLuz.new()
	_logo.raio = LogoDeLuz.CHEIO
	_logo.brilhar = true
	add_child(_logo)


## O menu no meio: as entradas em letra grande sobre uma faixa escura que some nas bordas, entre dois
## filetes de ouro (Painel.FundoMenu).
func _montar_menu() -> void:
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_menu.custom_minimum_size = Vector2(600, 0)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	_menu.add_child(Painel.FundoMenu.new())
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 30)
	m.add_theme_constant_override("margin_bottom", 26)
	_menu.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	m.add_child(v)
	var jogar := Painel.entrada_menu("JOGAR", ALTURA_ENTRADA)
	jogar.pressed.connect(func() -> void: _abrir(EscolhaGuia.new()))
	v.add_child(jogar)
	var continuar := Painel.entrada_menu("CONTINUAR", ALTURA_ENTRADA)
	continuar.disabled = not Jogo.tem_jornada()
	continuar.tooltip_text = "Volta para o começo da última Etapa" if Jogo.tem_jornada() else "Nenhuma jornada salva"
	continuar.pressed.connect(_continuar)
	v.add_child(continuar)
	var acampamento := Painel.entrada_menu("ACAMPAMENTO", ALTURA_ENTRADA)
	acampamento.tooltip_text = "Gaste as Centelhas: mais terreno, mais jogadas, Ouro de partida e um amuleto para levar"
	acampamento.pressed.connect(func() -> void: _abrir(Acampamento.new()))
	v.add_child(acampamento)
	var diario := Painel.entrada_menu("DIÁRIO", ALTURA_ENTRADA)
	diario.tooltip_text = "Recordes, desbloqueios e a jornada salva"
	diario.pressed.connect(func() -> void: _abrir(Diario.new()))
	v.add_child(diario)
	var grimorio := Painel.entrada_menu("GRIMÓRIO", ALTURA_ENTRADA)
	grimorio.tooltip_text = "Todas as cartas e amuletos do jogo"
	grimorio.pressed.connect(func() -> void: _abrir(Grimorio.new()))
	v.add_child(grimorio)
	var opcoes := Painel.entrada_menu("OPÇÕES", ALTURA_ENTRADA)
	opcoes.pressed.connect(func() -> void: _abrir(TelaOpcoes.new()))
	v.add_child(opcoes)
	var sair := Painel.entrada_menu("SAIR", ALTURA_ENTRADA)
	sair.pressed.connect(func() -> void: get_tree().quit())
	v.add_child(sair)
	_menu.resized.connect(_arrumar_menu)
	_arrumar_menu.call_deferred()


func _arrumar_menu() -> void:
	_menu.position = Vector2(floorf((1920.0 - _menu.size.x) * 0.5 / 3.0) * 3.0, 330)


## Abre uma tela (a escolha do guia, o Diário, as opções, o Grimório) por cima da arte escurecida.
func _abrir(tela: Control) -> void:
	if _tela:
		_tela.queue_free()
	_tela = tela
	_menu.visible = false
	_logo.visible = false
	create_tween().tween_property(_escuro, "color:a", 0.6, 0.2)
	add_child(tela)
	if tela.has_signal("voltar"):
		tela.connect("voltar", _fechar_tela)
	if tela.has_signal("fechou"):
		tela.connect("fechou", _fechar_tela)
	if tela.has_signal("partir"):
		tela.connect("partir", _comecar)


func _fechar_tela() -> void:
	if _tela and is_instance_valid(_tela) and not _tela.is_queued_for_deletion():
		_tela.queue_free()
	_tela = null
	_menu.visible = true
	_logo.visible = true
	create_tween().tween_property(_escuro, "color:a", 0.0, 0.2)


func _continuar() -> void:
	if Jogo.continuar_jornada():
		Carregando.ir_para(Jogo.CENA_PARTIDA)


func _comecar(guia: String, estagio := -1) -> void:
	Jogo.apagar_jornada()
	Jogo.nova_run(guia, 0, estagio)
	Carregando.ir_para(Jogo.CENA_PARTIDA)



## O fundo da tela de login: a noite quase preta e um halo quente em volta da lanterna do logo, que cresce
## com a luz (e acompanha o logo quando ele sobe).
class FundoLogin extends Control:
	var luz := 0.0
	var centro := Vector2(960, 500)
	var subiu := 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color("#05060a"))
		var meio := Vector2(960, centro.y)
		for k in 8:
			draw_circle(meio, (700.0 - k * 80.0) * (0.4 + 0.6 * luz), Color(1.0, 0.7, 0.35, 0.012 * luz))
		for k in 5:
			draw_circle(centro, (90.0 - k * 16.0) * (0.5 + 0.5 * luz), Color(1.0, 0.75, 0.4, 0.03 + 0.02 * luz))
