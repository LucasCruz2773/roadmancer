extends Control
## Vitrine do diorama: o tabuleiro com uma estrada pronta, para olhar as peças, a luz e a Bruma sem
## jogar. Mostra a estrada de exemplo do GDD (Etapa 5) na página 1 e as outras peças nas páginas 2 e 3.
##   Godot --path . res://scenes/vitrine.tscn                       (Q/E giram, 1/2/3 trocam a página)
##   Godot --path . res://scenes/vitrine.tscn -- --captura=<pasta>  (salva prints de 4 lados e fecha)

const PAGINAS := [
	# a estrada de exemplo do GDD ("Tabuleiro da demo", Etapa 5)
	["", "floresta", "floresta", "floresta", "rio", "trigo", "vila", "lobos", "mercado", "", "fonte", "taverna",
		"montanha", "", "templo", "farol"],
	["colina", "cogumelos", "pantano", "girassois", "lago", "arena", "moinho", "guilda", "goblins", "cripta",
		"harpias", "mimico", "dragao", "fadas", "estatua", "ponte"],
	["relogio", "obelisco", "arvore", "trigo", "girassois", "moinho", "trigo", "vila", "mercado", "vila", "",
		"floresta", "floresta", "floresta", "floresta", "lago"],
]

var tabuleiro: Tabuleiro
var run: Run
var _container: SubViewportContainer
var _pagina := 0


func _ready() -> void:
	Carregando.pronto.call_deferred()
	_container = SubViewportContainer.new()
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.stretch = true
	_container.stretch_shrink = 3
	_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_container)
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.audio_listener_enable_3d = false
	_container.add_child(vp)
	tabuleiro = Tabuleiro.new()
	vp.add_child(tabuleiro)
	run = Run.nova("mira", 5)
	_montar(0)
	var pasta := Entrada.argumento("--captura=")
	if pasta != "":
		_capturar(pasta)


func _montar(p: int) -> void:
	_pagina = p
	var lista: Array = PAGINAS[p]
	for i in 16:
		var casa := run.estrada[i]
		casa.tirar()
		casa.devorada = false
		if lista[i] != "":
			casa.por(run.nova_carta(lista[i]))
		casa.passagens = [0, 2, 4][i % 3] if p == 0 else 0
	if p == 0:
		run.estrada[3].carta.edicao = "dourada"
		run.estrada[10].carta.edicao = "encantada"
		run.estrada[13].devorada = true
	tabuleiro.mostrar_tudo(run.estrada)
	tabuleiro.fogueira.definir_fervor(8.0 if p == 0 else 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("girar_esquerda"):
		tabuleiro.camera.girar(-1)
	elif event.is_action_pressed("girar_direita"):
		tabuleiro.camera.girar(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_3:
			_montar(k - KEY_1)
		elif k == KEY_P:
			_popup_de_teste()
	elif event is InputEventMouseMotion:
		tabuleiro.realcar(tabuleiro.casa_em((event as InputEventMouseMotion).position / 3.0))


func _popup_de_teste() -> void:
	var i := 6
	tabuleiro.mostrar(i, run.estrada[i])
	await tabuleiro.popup(i)


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _print(pasta: String, nome: String) -> void:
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
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("captura: ", nome)


func _capturar(pasta: String) -> void:
	await _espera(1.6)
	if Entrada.argumento("--so-um=") != "":
		await _print(pasta, "vitrine_rapida")
		get_tree().quit()
		return
	for lado in 4:
		await _print(pasta, "vitrine_p1_lado%d" % lado)
		tabuleiro.camera.girar(1)
		await _espera(0.7)
	for p in [1, 2]:
		_montar(p)
		await _espera(0.8)
		await _print(pasta, "vitrine_p%d" % (p + 1))
		tabuleiro.camera.girar(2)
		await _espera(0.7)
		await _print(pasta, "vitrine_p%d_costas" % (p + 1))
		tabuleiro.camera.girar(2)
		await _espera(0.6)
	# o pop-up no meio
	_montar(0)
	await _espera(0.5)
	var i := 6
	run.estrada[i].tirar()
	tabuleiro.mostrar(i, run.estrada[i])
	run.estrada[i].por(run.nova_carta("vila"))
	tabuleiro.mostrar(i, run.estrada[i])
	tabuleiro.popup(i)
	await _espera(0.12)
	await _print(pasta, "vitrine_popup_meio")
	await _espera(0.6)
	await _print(pasta, "vitrine_popup_fim")
	print("vitrine: fim")
	get_tree().quit()
