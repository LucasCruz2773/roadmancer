extends Control
## Bancada do efeito da Bruma avançando: a onda de névoa vem da borda, fecha sobre a casa 6 (uma Vila) e o
## terreno dela racha, afunda e se desfaz; depois o domo de névoa e o chão morto.
##   Godot --path . --audio-driver Dummy res://scenes/testes/teste_bruma.tscn -- --captura=<pasta>

var tabuleiro: Tabuleiro
var run: Run


func _ready() -> void:
	Carregando.pronto.call_deferred()
	var cont := SubViewportContainer.new()
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	cont.stretch = true
	cont.stretch_shrink = 3
	cont.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(cont)
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	cont.add_child(vp)
	tabuleiro = Tabuleiro.new()
	vp.add_child(tabuleiro)
	run = Run.nova("mira", 3)
	for i in [1, 2, 3, 5, 6, 8, 10, 12]:
		run.estrada[i].por(run.nova_carta(["floresta", "trigo", "vila", "rio", "vila", "mercado", "floresta", "trigo"][[1, 2, 3, 5, 6, 8, 10, 12].find(i)]))
	tabuleiro.mostrar_tudo(run.estrada)
	var pasta := Entrada.argumento("--captura=")
	if pasta != "":
		_capturar(pasta)


func _print(pasta: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("captura: ", nome)


func _capturar(pasta: String) -> void:
	await get_tree().create_timer(1.0).timeout
	await _print(pasta, "b01_antes")
	run.estrada[6].devorada = true
	var fim := func() -> void:
		await tabuleiro.bruma_avanca(6)
		tabuleiro.mostrar(6, run.estrada[6])
	fim.call()
	await get_tree().create_timer(0.45).timeout
	await _print(pasta, "b02_onda")
	await get_tree().create_timer(0.55).timeout
	await _print(pasta, "b03_fechando")
	await get_tree().create_timer(0.6).timeout
	await _print(pasta, "b04_desmoronando")
	await get_tree().create_timer(1.6).timeout
	await _print(pasta, "b05_engolida")
	get_tree().quit()
