extends Control
## Bancada dos sprites de pixel art no mundo 3D: a caravana (cavalo e escolta) no zoom do tabuleiro e de
## perto, e a fila dos monstros e do mercador, para conferir escala, luz, cor e leitura.
##   Godot --path . --audio-driver Dummy res://scenes/testes/teste_sprites.tscn -- --captura=<pasta>
## Com --fila=lobo,goblin,... mostra só esses na fila.

const FILA := ["lobo", "goblin", "esqueleto", "harpia", "mimico", "dragao", "corvo", "espantalho", "mercador"]

var tabuleiro: Tabuleiro
var vp: SubViewport
var fila: Array[SpritePixel] = []


func _ready() -> void:
	Carregando.pronto.call_deferred()
	var cont := SubViewportContainer.new()
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	cont.stretch = true
	cont.stretch_shrink = 3
	cont.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(cont)
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	cont.add_child(vp)
	tabuleiro = Tabuleiro.new()
	vp.add_child(tabuleiro)
	var r := Run.nova("mira", 2)
	for i in [1, 2, 3, 5, 6, 8]:
		r.estrada[i].por(r.nova_carta(["floresta", "trigo", "vila", "taverna", "lobos", "mercado"][[1, 2, 3, 5, 6, 8].find(i)]))
	tabuleiro.mostrar_tudo(r.estrada)
	# a comitiva: o mercenário da Taverna, dois recrutas e o caçador com o cão
	r.escolta_temp = 2
	r.escolta_perm = 1
	tabuleiro.caravana.comitiva(r)
	var nomes: Array = FILA
	var so := Entrada.argumento("--fila=")
	if so != "":
		nomes = so.split(",")
	# a fila na praça do meio, lado a lado, de frente para a câmera
	var base := Vector3(-1.6 * (nomes.size() - 1) * 0.5, 0, 0.4)
	for i in nomes.size():
		var m := SpritePixel.criar(String(nomes[i]))
		tabuleiro.add_child(m)
		m.global_position = base + Vector3(1.6 * i, 0, 0)
		fila.append(m)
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
	var car := tabuleiro.caravana
	for m in fila:
		m.virar_para(car.global_position - m.global_position)
	await _print(pasta, "s01_tabuleiro")
	tabuleiro.camera.focar(car.global_position + Vector3(0, 0.5, 0), 11.0)
	await get_tree().create_timer(1.0).timeout
	await _print(pasta, "s02_caravana")
	car.viajar(tabuleiro.ponto_estrada(1), 1.2)
	await get_tree().create_timer(0.5).timeout
	await _print(pasta, "s03_andando")
	await get_tree().create_timer(0.8).timeout
	car.encarar(car.global_position + Vector3(2, 0, 1))
	car.golpear()
	await get_tree().create_timer(0.22).timeout
	await _print(pasta, "s04_golpe")
	var metade := int(ceil(fila.size() / 2.0))
	if fila.size() > 0:
		tabuleiro.camera.focar(fila[0].global_position.lerp(fila[metade - 1].global_position, 0.5) + Vector3(0, 0.6, 0), 13.0)
		await get_tree().create_timer(1.0).timeout
		await _print(pasta, "s05_fila_a")
	if fila.size() > metade:
		tabuleiro.camera.focar(fila[metade].global_position.lerp(fila[-1].global_position, 0.5) + Vector3(0, 0.6, 0), 13.0)
		await get_tree().create_timer(1.0).timeout
		await _print(pasta, "s06_fila_b")
	get_tree().quit()
