extends Control
## Bancada dos bonecos 3D: a escolta, o cavalo e os monstros em fila, andando e fazendo as ações, no
## visual do jogo (render 640x360 com contorno). Serve para olhar a animação de perto.
##   Godot --path . res://scenes/testes/teste_bonecos.tscn                       (olhar)
##   Godot --path . res://scenes/testes/teste_bonecos.tscn -- --captura=<pasta>  (quadros e fecha)
##   opções: --dist=11 (distância da câmera)  --tres-quartos (de 3/4 em vez de perfil)

const LISTA := ["escolta", "cavalo", "lobo", "goblin", "esqueleto", "harpia", "mimico", "dragao"]

var tabuleiro: Tabuleiro
var vp: SubViewport
var bonecos := {}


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
	tabuleiro.mostrar_tudo(r.estrada)
	tabuleiro.caravana.visible = false
	var cam := tabuleiro.camera
	var d := Entrada.argumento("--dist=")
	var dist := float(d) if d != "" else 11.0
	var frente := cam.frente_no_chao()
	var direita := cam.direita_no_chao()
	var centro := -frente * 2.4
	cam.foco = centro + Vector3(0, 0.45, 0)
	cam._distancia_alvo = dist
	cam.assentar()
	var olhar := direita
	if "--tres-quartos" in OS.get_cmdline_user_args():
		olhar = (direita - frente * 0.9).normalized()
	for k in LISTA.size():
		var b := Boneco.criar(LISTA[k])
		tabuleiro.add_child(b)
		b.position = centro + direita * ((k - 3.5) * 1.2)
		b.olhar_para(olhar, true)
		bonecos[LISTA[k]] = b
	var pasta := Entrada.argumento("--captura=")
	if pasta != "":
		_capturar(pasta)


func _print(pasta: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(pasta)
	vp.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


func _todos(acao: String) -> void:
	for b in bonecos.values():
		(b as Boneco).acao(acao)


func _capturar(pasta: String) -> void:
	await get_tree().create_timer(1.2).timeout
	await _print(pasta, "a00_parados")
	for b in bonecos.values():
		(b as Boneco).andar(true)
	await get_tree().create_timer(0.5).timeout
	for k in 8:
		await _print(pasta, "c%02d_andando" % k)
		await get_tree().create_timer(0.625 / 8.0 - 0.016).timeout
	for b in bonecos.values():
		(b as Boneco).andar(false)
	await get_tree().create_timer(0.6).timeout
	# a escolta: guarda e aparo; os monstros: o bote de cada um
	var e: Boneco = bonecos["escolta"]
	e.segurar("guarda")
	for n in ["cavalo", "lobo", "goblin", "esqueleto", "harpia", "mimico", "dragao"]:
		(bonecos[n] as Boneco).acao("bote")
	for k in 6:
		await _print(pasta, "d%02d_bote" % k)
		await get_tree().create_timer(0.07).timeout
	e.acao("aparo")
	await get_tree().create_timer(0.05).timeout
	await _print(pasta, "e00_aparo")
	await get_tree().create_timer(0.6).timeout
	e.acao("golpe")
	(bonecos["goblin"] as Boneco).acao("ferido")
	(bonecos["lobo"] as Boneco).acao("ferido")
	(bonecos["esqueleto"] as Boneco).acao("esquiva")
	for k in 6:
		await _print(pasta, "f%02d_golpe" % k)
		await get_tree().create_timer(0.07).timeout
	await get_tree().create_timer(0.6).timeout
	e.acao("comemora")
	(bonecos["cavalo"] as Boneco).acao("comemora")
	await get_tree().create_timer(0.1).timeout
	await _print(pasta, "g00_comemora")
	print("bonecos: fim")
	get_tree().quit()
