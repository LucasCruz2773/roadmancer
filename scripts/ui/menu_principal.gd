extends Control
## A tela de início: a arte da estrada de cartas até Lume (ArteInicio: lembra o jogo sem ser um print dele),
## o logo animado feito no Aseprite (o O de ROAD é uma lanterna acesa) e o menu no meio, numa placa de ferro e
## madeira escura: JOGAR (a escolha do guia), CONTINUAR (a jornada salva, do começo da última Etapa), DIÁRIO
## (recordes e desbloqueios), GRIMÓRIO (o livro escuro com todas as cartas), OPÇÕES e SAIR. As telas de cada
## um abrem por cima da arte (escurecida) e voltam para o menu.

const LOGO := preload("res://assets/ui/logo_sheet.png")
const LOGO_QUADROS := 8
const LOGO_MS := 100.0
const LOGO_ESCALA := 6.0 ## o pixel do logo vale 2 pixels da interface
const GUIAS := ["mira", "corvin", "morwen"]

var _logo: TextureRect
var _atlas: AtlasTexture
var _t := 0.0
var _menu: PanelContainer
var _escuro: ColorRect
var _tela: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := ColorRect.new()
	fundo.color = Color("#05060a")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	add_child(ArteInicio.new())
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
	var rodape := Estilo.rotulo_sombra("Demo em construção · v0.3 · F11: tela cheia", Estilo.F_PEQUENA, Color("#7f8d99"), false)
	rodape.position = Vector2(30, 1040)
	add_child(rodape)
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
	(_tela as Grimorio).proxima()
	await get_tree().create_timer(0.9).timeout
	await foto.call("m07_grimorio_2")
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
	_logo.position = Vector2(floorf((1920.0 - tam.x) * 0.5 / 3.0) * 3.0, 42)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var jogar := Painel.entrada_menu("JOGAR")
	jogar.pressed.connect(func() -> void: _abrir(EscolhaGuia.new()))
	v.add_child(jogar)
	var continuar := Painel.entrada_menu("CONTINUAR")
	continuar.disabled = not Jogo.tem_jornada()
	continuar.tooltip_text = "Volta para o começo da última Etapa" if Jogo.tem_jornada() else "Nenhuma jornada salva"
	continuar.pressed.connect(_continuar)
	v.add_child(continuar)
	var diario := Painel.entrada_menu("DIÁRIO")
	diario.tooltip_text = "Recordes, desbloqueios e a jornada salva"
	diario.pressed.connect(func() -> void: _abrir(Diario.new()))
	v.add_child(diario)
	var grimorio := Painel.entrada_menu("GRIMÓRIO")
	grimorio.tooltip_text = "Todas as cartas e amuletos do jogo"
	grimorio.pressed.connect(func() -> void: _abrir(Grimorio.new()))
	v.add_child(grimorio)
	var opcoes := Painel.entrada_menu("OPÇÕES")
	opcoes.pressed.connect(func() -> void: _abrir(TelaOpcoes.new()))
	v.add_child(opcoes)
	var sair := Painel.entrada_menu("SAIR")
	sair.pressed.connect(func() -> void: get_tree().quit())
	v.add_child(sair)
	_menu.resized.connect(_arrumar_menu)
	_arrumar_menu.call_deferred()


func _arrumar_menu() -> void:
	_menu.position = Vector2(floorf((1920.0 - _menu.size.x) * 0.5 / 3.0) * 3.0, 345)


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


func _comecar(guia: String) -> void:
	Jogo.apagar_jornada()
	Jogo.nova_run(guia)
	Carregando.ir_para(Jogo.CENA_PARTIDA)
