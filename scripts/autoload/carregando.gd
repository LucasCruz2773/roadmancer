extends CanvasLayer
## A tela de carregamento, no estilo do jogo (nada de tela cinza): a caravana atravessando a noite (o cavalo
## preto puxa a carroça acesa e a escolta vai atrás, nos mesmos sprites do jogo), com as montanhas, os
## morros de árvores secas e o chão passando em camadas (parallax), a lua, a Bruma em faixas e vagalumes; o
## progresso é uma fileira de lanternas que vão acendendo, e uma dica curta num retalho de pergaminho.
## Cobre o começo do jogo (até o menu dizer que está pronto) e cada troca de cena
## (`ir_para`, que carrega a cena nova em segundo plano). A cena nova chama `pronto()` quando o primeiro
## quadro dela já está desenhado (a partida, depois de fotografar as cartas); se não chamar, some sozinha.
## No teste automático, não aparece.

const LOGO := preload("res://assets/ui/logo_sheet.png")
const LOGO_QUADROS := 8
const LOGO_ESCALA := 3.0
const LOGO_Y := 54.0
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


## O desenho da tela (tudo em pixel de 3 px, como o resto da interface). As camadas do cenário são feitas
## uma vez em imagens pequenas (640 pixels de largura, que se emendam) e correm em velocidades diferentes.
class Tela extends Control:
	const CHAO := 840.0 ## a linha do chão onde a caravana anda (pixels da tela)
	const LANTERNAS := 7
	var progresso := 0.0
	var progresso_alvo := 0.0
	var dica := ""
	var _t := 0.0
	var _atlas: AtlasTexture
	var _ceu: ImageTexture
	var _montanhas: ImageTexture
	var _morros: ImageTexture
	var _chao: ImageTexture
	var _sprites := {}
	var _papel: StyleBox

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_atlas = AtlasTexture.new()
		_atlas.atlas = LOGO
		_ceu = ImageTexture.create_from_image(_fazer_ceu())
		_montanhas = ImageTexture.create_from_image(_fazer_silhueta(110, Color("#1a2533"), 46.0, [1, 3, 7], false))
		_morros = ImageTexture.create_from_image(_fazer_silhueta(90, Color("#0e151f"), 26.0, [2, 5, 9], true))
		_chao = ImageTexture.create_from_image(_fazer_chao())
		for n in ["cavalo", "escolta", "carroca2d"]:
			var f := FileAccess.open("res://assets/sprites/%s.json" % n, FileAccess.READ)
			var d: Dictionary = JSON.parse_string(f.get_as_text()) if f else {}
			_sprites[n] = {"folha": load("res://assets/sprites/%s_sheet.png" % n), "w": int(d.get("w", 48)),
				"h": int(d.get("h", 48)), "pes": int(d.get("pes", 48)), "anims": d.get("anims", {})}
		_papel = Estilo.kit("pergaminho", 18)

	func _process(delta: float) -> void:
		_t += delta
		progresso = move_toward(progresso, progresso_alvo, delta * 1.6)
		queue_redraw()

	# ---------------- as camadas (feitas uma vez) ----------------
	static func _fazer_ceu() -> Image:
		var img := Image.create(640, 300, false, Image.FORMAT_RGBA8)
		var cima := Color("#05070c")
		var baixo := Color("#121b26")
		for y in 300:
			var c := cima.lerp(baixo, floorf(y / 12.0) * 12.0 / 300.0)
			img.fill_rect(Rect2i(0, y, 640, 1), c)
		# estrelas em lugares fixos
		for k in 46:
			var x := (k * 197 + 31) % 640
			var y := (k * 89 + 17) % 170
			img.set_pixel(x, y, Color(0.85, 0.88, 0.95, 0.35 + 0.5 * float(k % 3) / 2.0))
		# a lua com crateras e o halo
		var cx := 478
		var cy := 62
		for y in range(-30, 31):
			for x in range(-30, 31):
				var d := sqrt(x * x + y * y)
				var p := Vector2i(cx + x, cy + y)
				if d <= 18.5:
					var c := Color("#d9dee8")
					if x + y > 8:
						c = Color("#b9c0cc")
					if Vector2(x + 5, y - 3).length() < 4.2 or Vector2(x - 6, y + 5).length() < 3.0 or Vector2(x - 2, y - 9).length() < 2.2:
						c = Color("#a3aab8")
					img.set_pixelv(p, c)
				elif d <= 30.0 and (x + y) % 2 == 0:
					var a := 0.08 * (1.0 - (d - 18.5) / 11.5)
					img.set_pixelv(p, Color(0.8, 0.85, 0.95, a))
		return img

	## Uma silhueta que se emenda nas pontas (senos com períodos inteiros em 640 pixels); `arvores`: árvores
	## secas em espaço igual.
	static func _fazer_silhueta(alt: int, cor: Color, amp: float, periodos: Array, arvores: bool) -> Image:
		var img := Image.create(640, alt + 40, false, Image.FORMAT_RGBA8)
		for x in 640:
			var h := 0.0
			for k in periodos.size():
				h += sin(TAU * x * int(periodos[k]) / 640.0 + k * 1.7) / float(k + 1)
			var topo := int(40 + alt * 0.45 - h * amp * 0.5)
			img.fill_rect(Rect2i(x, topo, 1, alt + 40 - topo), cor)
		if arvores:
			for k in 8:
				var x0 := 40 + k * 80
				var base := 0
				for y in range(alt + 39, 0, -1):
					if img.get_pixel(x0, y).a == 0.0:
						base = y + 1
						break
				var alto := 34 + (k % 3) * 8
				img.fill_rect(Rect2i(x0, base - alto, 2, alto), cor)
				for g in 4:
					var gy := base - alto + 6 + g * 7
					var lado := 1 if g % 2 == 0 else -1
					for s in 7 - g:
						img.set_pixel(clampi(x0 + lado * (s + 1), 0, 639), gy - s / 2, cor)
		return img

	static func _fazer_chao() -> Image:
		var img := Image.create(640, 90, false, Image.FORMAT_RGBA8)
		img.fill(Color("#07090d"))
		img.fill_rect(Rect2i(0, 0, 640, 2), Color("#1a2026"))
		img.fill_rect(Rect2i(0, 2, 640, 2), Color("#11161b"))
		# tufos de capim e pedrinhas em espaço igual
		for k in 40:
			var x := k * 16 + (k % 3) * 3
			img.set_pixel(x, 0, Color("#2a3328"))
			img.set_pixel(x + 1, 0, Color("#2a3328"))
			if x > 0:
				img.set_pixel(x, 1, Color("#222a20"))
			if k % 4 == 1:
				img.fill_rect(Rect2i(x + 6, 6, 3, 2), Color("#161b20"))
		return img

	func _rolar(tex: Texture2D, y: float, velocidade: float) -> void:
		var largura := 1920.0
		var off := fmod(_t * velocidade, largura)
		var h := tex.get_height() * 3.0
		draw_texture_rect(tex, Rect2(-off, y, largura, h), false)
		draw_texture_rect(tex, Rect2(largura - off, y, largura, h), false)

	func _sprite(nome: String, anim: String, pos_pes: Vector2, escala := 3.0) -> void:
		var sp: Dictionary = _sprites[nome]
		var anims: Dictionary = sp["anims"]
		if not anims.has(anim):
			return
		var info: Array = anims[anim]
		var ms: Variant = info[2]
		var passo := float(ms) if not ms is Array else float((ms as Array)[0])
		var q := int(info[0]) + int(_t * 1000.0 / passo) % int(info[1])
		var w := float(sp["w"])
		var h := float(sp["h"])
		var tam := Vector2(w, h) * escala
		var pos := Vector2(pos_pes.x - tam.x * 0.5, pos_pes.y - float(sp["pes"]) * escala)
		draw_texture_rect_region(sp["folha"], Rect2(pos.floor(), tam), Rect2(q * w, 0, w, h))

	func _draw() -> void:
		var tam := size
		draw_texture_rect(_ceu, Rect2(0, 0, 1920, 900), false)
		# o brilho frio da Bruma no horizonte
		for k in 6:
			draw_rect(Rect2(0, 540 + k * 21, tam.x, 21), Color(0.45, 0.58, 0.7, 0.018 * (k + 1)))
		_rolar(_montanhas, 520.0, 8.0)
		# a Bruma em faixas lentas
		for k in 5:
			var y := 600.0 + k * 54.0 + sin(_t * 0.35 + k) * 9.0
			draw_rect(Rect2(0, floorf(y / 3.0) * 3.0, tam.x, 42), Color(0.55, 0.62, 0.7, 0.05))
		_rolar(_morros, 600.0, 22.0)
		_rolar(_chao, CHAO - 6.0, 70.0)
		# a caravana: a escolta atrás, a carroça acesa e o cavalo puxando
		var cx := 960.0
		var luz := 0.85 + 0.15 * sin(_t * 7.0)
		draw_circle(Vector2(cx - 150, CHAO - 80), 120.0 * luz, Color(1.0, 0.72, 0.32, 0.05))
		draw_circle(Vector2(cx - 150, CHAO - 80), 60.0 * luz, Color(1.0, 0.78, 0.4, 0.07))
		_sprite("escolta", "anda", Vector2(cx - 300, CHAO + 4))
		_sprite("carroca2d", "anda", Vector2(cx - 70, CHAO + 4))
		_sprite("cavalo", "anda", Vector2(cx + 140, CHAO + 4))
		# vagalumes em caminhos fixos
		for k in 16:
			var fx := fmod(k * 137.0 + _t * (10.0 + k), tam.x)
			var fy := 480.0 + fmod(k * 53.0, 300.0) + sin(_t * 1.3 + k) * 18.0
			var a := 0.35 + 0.65 * absf(sin(_t * 2.0 + k * 1.7))
			draw_rect(Rect2(floorf(fx / 3.0) * 3.0, floorf(fy / 3.0) * 3.0, 3, 3), Color(1.0, 0.85, 0.5, a))
		# o logo, pequeno, em cima
		var w := float(LOGO.get_width()) / LOGO_QUADROS
		var q := int(_t * 10.0) % LOGO_QUADROS
		_atlas.region = Rect2(q * w, 0, w, LOGO.get_height())
		var lt := Vector2(w, LOGO.get_height()) * LOGO_ESCALA
		draw_texture_rect(_atlas, Rect2(Vector2(floorf((tam.x - lt.x) * 0.5), LOGO_Y), lt), false)
		# "Carregando" e a fileira de lanternas que acendem (o progresso)
		var fn := Estilo.negrito()
		var texto := "Carregando" + ".".repeat(1 + int(_t * 2.0) % 3)
		draw_string(fn, Vector2(3, 902), texto, HORIZONTAL_ALIGNMENT_CENTER, tam.x, 30, Color("#0c0a10"))
		draw_string(fn, Vector2(0, 899), texto, HORIZONTAL_ALIGNMENT_CENTER, tam.x, 30, Estilo.UI_OURO_CLARO)
		var acesa := CartaVisual.icone("hud_lanterna")
		var apagada := CartaVisual.icone("hud_lanterna_apagada")
		var x0 := tam.x * 0.5 - (LANTERNAS - 1) * 36.0
		for k in LANTERNAS:
			var p := Vector2(x0 + k * 72.0, 944.0)
			var ok := progresso >= float(k + 1) / float(LANTERNAS) - 0.001
			if ok:
				draw_circle(p, 30.0 * luz, Color(1.0, 0.75, 0.35, 0.12))
			var tex := acesa if ok else apagada
			if tex:
				draw_texture_rect(tex, Rect2(p - Vector2(32, 32), Vector2(64, 64)), false)
		# a dica num retalho de pergaminho
		if dica != "":
			var fonte := Estilo.fonte()
			var t := "Dica: " + dica
			var largura := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 60.0
			var r := Rect2(floorf((tam.x - largura) * 0.5 / 3.0) * 3.0, 993, largura, 54)
			draw_style_box(_papel, r)
			draw_string(fonte, Vector2(r.position.x, r.position.y + 35), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20,
				Estilo.TINTA)
