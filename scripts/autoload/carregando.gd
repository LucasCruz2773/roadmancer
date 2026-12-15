extends CanvasLayer
## A tela de carregamento, no estilo do jogo (nada de tela cinza): o fundo da noite, o logo animado, uma
## estrada que vai acendendo enquanto carrega (a lanterna da caravana anda por ela: é a barra de progresso),
## vagalumes e uma dica curta. Cobre o começo do jogo (até o menu dizer que está pronto) e cada troca de cena
## (`ir_para`, que carrega a cena nova em segundo plano). A cena nova chama `pronto()` quando o primeiro
## quadro dela já está desenhado (a partida, depois de fotografar as cartas); se não chamar, some sozinha.
## No teste automático, não aparece.

const LOGO := preload("res://assets/ui/logo_sheet.png")
const LOGO_QUADROS := 8
const LOGO_ESCALA := 6.0
const LOGO_Y := 300.0
const DICAS := [
	"Arraste a carta da mão até uma casa da estrada.",
	"Brilho × Fervor = Luz. Passe do Limiar e a Bruma recua.",
	"Cartas iguais lado a lado formam Constelações.",
	"Nos Covis, aperte Espaço quando o anel fechar na escolta.",
	"Errou a carta? Z desfaz.",
	"A barra do Limiar mostra a Luz que a estrada vai fazer.",
	"Na Feira, o sino troca as ofertas e o braseiro queima uma carta.",
	"Q e E giram a câmera; a roda do mouse chega mais perto.",
]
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
	# o começo do jogo: já aparece cheia, até o menu ficar pronto
	_tela.modulate.a = 1.0
	_tela.visible = true
	_tela.dica = DICAS[0]
	_esperando = true
	_espera = 0.0


## Troca de cena passando pela tela de carregamento.
func ir_para(cena: String) -> void:
	if Entrada.em_teste_automatico():
		get_tree().change_scene_to_file(cena)
		return
	_vez += 1
	_tela.dica = DICAS[_vez % DICAS.size()]
	_tela.progresso = 0.0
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


## A cena nova avisa que já está desenhada: a estrada termina de acender e a tela some.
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
		# a cena nova está se montando (o tabuleiro, as fotos das cartas): a estrada continua andando devagar
		_tela.progresso_alvo = move_toward(_tela.progresso_alvo, 0.95, delta * 0.18)
		_espera += delta
		if _espera > TEMPO_MAXIMO:
			pronto()


## O desenho da tela (tudo em pixel de 3 px, como o resto da interface).
class Tela extends Control:
	var progresso := 0.0
	var progresso_alvo := 0.0
	var dica := ""
	var _t := 0.0
	var _atlas: AtlasTexture

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_atlas = AtlasTexture.new()
		_atlas.atlas = LOGO

	func _process(delta: float) -> void:
		_t += delta
		progresso = move_toward(progresso, progresso_alvo, delta * 1.6)
		queue_redraw()

	func _estrada_y(x: float) -> float:
		return 760.0 + sin(x / 150.0) * 18.0

	func _draw() -> void:
		var tam := size
		draw_rect(Rect2(Vector2.ZERO, tam), Color("#0a1116"))
		# névoa em faixas lentas
		for k in 6:
			var y := 560.0 + k * 70.0 + sin(_t * 0.3 + k) * 10.0
			draw_rect(Rect2(0, y, tam.x, 60), Color(0.45, 0.55, 0.6, 0.025))
		# o logo animado
		var w := float(LOGO.get_width()) / LOGO_QUADROS
		var q := int(_t * 10.0) % LOGO_QUADROS
		_atlas.region = Rect2(q * w, 0, w, LOGO.get_height())
		var lt := Vector2(w, LOGO.get_height()) * LOGO_ESCALA
		draw_texture_rect(_atlas, Rect2(Vector2(floorf((tam.x - lt.x) * 0.5), LOGO_Y), lt), false)
		# a estrada (barra de progresso): escura e enevoada adiante, quente onde a lanterna já passou
		var x0 := 420.0
		var x1 := 1500.0
		var px_lanterna := lerpf(x0, x1, progresso)
		var x := x0
		while x < x1:
			var y := floorf(_estrada_y(x) / 3.0) * 3.0
			var acesa := x < px_lanterna
			draw_rect(Rect2(x, y - 15, 3, 30), Color("#0c0a10"))
			draw_rect(Rect2(x, y - 12, 3, 24), Color("#5b4632") if acesa else Color("#2a2a30"))
			draw_rect(Rect2(x, y - 12, 3, 3), Color("#7a5e40") if acesa else Color("#34343c"))
			if int(x / 3.0) % 9 < 3:
				draw_rect(Rect2(x, y - 1, 3, 3), Color("#e8b84a") if acesa else Color("#3c3c44"))
			x += 3.0
		# postes de lanterna em espaço igual: acendem quando a lanterna da caravana passa
		for k in 7:
			var xp := lerpf(x0 + 60, x1 - 60, k / 6.0)
			var yp := floorf(_estrada_y(xp) / 3.0) * 3.0 - 27.0
			var acesa := xp < px_lanterna
			draw_rect(Rect2(xp - 3, yp - 36, 6, 39), Color("#0c0a10"))
			draw_rect(Rect2(xp - 6, yp - 45, 12, 12), Color("#0c0a10"))
			draw_rect(Rect2(xp - 3, yp - 42, 6, 6), Color("#ffd27a") if acesa else Color("#3a3540"))
			if acesa:
				draw_circle(Vector2(xp, yp - 39), 22.0, Color(1.0, 0.75, 0.35, 0.12))
		# a lanterna da caravana andando
		var yl := _estrada_y(px_lanterna) - 9.0
		var tremor := 0.85 + 0.15 * sin(_t * 9.0)
		draw_circle(Vector2(px_lanterna, yl), 46.0 * tremor, Color(1.0, 0.72, 0.32, 0.1))
		draw_circle(Vector2(px_lanterna, yl), 26.0 * tremor, Color(1.0, 0.8, 0.42, 0.18))
		draw_rect(Rect2(px_lanterna - 9, yl - 12, 18, 21), Color("#0c0a10"))
		draw_rect(Rect2(px_lanterna - 6, yl - 9, 12, 15), Color("#ffcf6a"))
		draw_rect(Rect2(px_lanterna - 3, yl - 6, 6, 9), Color("#fff6d8"))
		# vagalumes em caminhos fixos
		for k in 14:
			var fx := fmod(k * 137.0 + _t * (12.0 + k), tam.x)
			var fy := 520.0 + fmod(k * 53.0, 380.0) + sin(_t * 1.3 + k) * 20.0
			var a := 0.4 + 0.6 * absf(sin(_t * 2.0 + k * 1.7))
			draw_rect(Rect2(floorf(fx / 3.0) * 3.0, floorf(fy / 3.0) * 3.0, 3, 3), Color(1.0, 0.85, 0.5, a))
		# "Carregando" e a dica
		var pontos := ".".repeat(1 + int(_t * 2.0) % 3)
		var fn := Estilo.negrito()
		var texto := "Carregando" + pontos
		draw_string(fn, Vector2(0, 856) + Vector2(3, 3), texto, HORIZONTAL_ALIGNMENT_CENTER, tam.x, 30, Color("#0c0a10"))
		draw_string(fn, Vector2(0, 856), texto, HORIZONTAL_ALIGNMENT_CENTER, tam.x, 30, Estilo.UI_OURO_CLARO)
		if dica != "":
			draw_string(Estilo.fonte(), Vector2(0, 910), "Dica: " + dica, HORIZONTAL_ALIGNMENT_CENTER, tam.x, 30,
				Estilo.PERGAMINHO)
