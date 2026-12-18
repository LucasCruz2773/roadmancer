extends CanvasLayer
## A tela de carregamento é o próprio login: no escuro, o logo se enche de luz a partir da lanterna (LogoDeLuz),
## e a luz anda com o carregamento. Cobre o começo do jogo (até o menu dizer que está pronto: o menu abre com
## o logo já cheio, no mesmo lugar) e cada troca de cena (`ir_para`, que carrega a cena nova em segundo plano;
## a luz começa da chama e enche o logo). A cena nova chama `pronto()` quando o primeiro quadro dela já está
## desenhado (a partida, depois de fotografar as cartas); se não chamar, some sozinha.
## No teste automático, não aparece.

const TEMPO_MAXIMO := 12.0

var _tela: Tela
var _carregando := ""
var _esperando := false
var _espera := 0.0
var _vez := 0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tela = Tela.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela)
	if Entrada.em_teste_automatico():
		_tela.visible = false
		return
	# o começo do jogo: o logo vai se enchendo até o menu ficar pronto
	_tela.modulate.a = 1.0
	_tela.visible = true
	_esperando = true
	_espera = 0.0


## Troca de cena passando pela tela de carregamento.
func ir_para(cena: String) -> void:
	if Entrada.em_teste_automatico():
		get_tree().change_scene_to_file(cena)
		return
	_vez += 1
	_tela.progresso = 0.0
	_tela.progresso_alvo = 0.0
	_tela.visible = true
	var t := create_tween()
	t.tween_property(_tela, "modulate:a", 1.0, 0.25)
	await t.finished
	await get_tree().process_frame
	if ResourceLoader.load_threaded_request(cena) == OK:
		_carregando = cena
	else:
		get_tree().change_scene_to_file(cena)
		_esperar_cena()


## A cena nova avisa que já está desenhada: o logo termina de acender e a tela some.
func pronto() -> void:
	if not _esperando:
		return
	_esperando = false
	_tela.progresso_alvo = 1.0
	await get_tree().create_timer(0.35).timeout
	for k in 2:
		await RenderingServer.frame_post_draw
	var t := create_tween()
	t.tween_property(_tela, "modulate:a", 0.0, 0.4)
	await t.finished
	_tela.visible = false


func _esperar_cena() -> void:
	_esperando = true
	_espera = 0.0


func _process(delta: float) -> void:
	if not _tela.visible:
		return
	if _carregando != "":
		var p := []
		var estado := ResourceLoader.load_threaded_get_status(_carregando, p)
		if not p.is_empty():
			_tela.progresso_alvo = maxf(_tela.progresso_alvo, float(p[0]) * 0.7)
		if estado == ResourceLoader.THREAD_LOAD_LOADED:
			var cena := ResourceLoader.load_threaded_get(_carregando) as PackedScene
			_carregando = ""
			_esperar_cena()
			get_tree().change_scene_to_packed(cena)
		elif estado == ResourceLoader.THREAD_LOAD_FAILED or estado == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var caminho := _carregando
			_carregando = ""
			_esperar_cena()
			get_tree().change_scene_to_file(caminho)
	if _esperando:
		# a cena nova está se montando (o tabuleiro, as fotos das cartas): a luz continua andando devagar
		_tela.progresso_alvo = move_toward(_tela.progresso_alvo, 0.95, delta * 0.18)
		_espera += delta
		if _espera > TEMPO_MAXIMO:
			pronto()


## A tela: a noite quase preta, um halo quente em volta da lanterna que cresce com a luz, e o logo.
class Tela extends Control:
	var progresso := 0.0
	var progresso_alvo := 0.0
	var _logo: LogoDeLuz

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_logo = LogoDeLuz.new()
		add_child(_logo)

	func _process(delta: float) -> void:
		progresso = move_toward(progresso, progresso_alvo, delta * 1.2)
		_logo.raio = lerpf(LogoDeLuz.VAZIO, LogoDeLuz.CHEIO, progresso)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color("#05060a"))
		var l := _logo.luz()
		var c := _logo.lanterna_na_tela()
		for k in 8:
			draw_circle(Vector2(960, c.y), (700.0 - k * 80.0) * (0.4 + 0.6 * l), Color(1.0, 0.7, 0.35, 0.012 * l))
		for k in 5:
			draw_circle(c, (90.0 - k * 16.0) * (0.5 + 0.5 * l), Color(1.0, 0.75, 0.4, 0.03 + 0.02 * l))
