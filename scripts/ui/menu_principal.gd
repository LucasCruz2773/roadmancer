extends Control
## O menu principal: a ilha girando devagar na Bruma, com a estrada de exemplo do GDD montada, o nome do
## jogo e a escolha do Guia (Mira desde o começo; Bento depois de vencer a Etapa 1 com a Mira; Sálvia
## bloqueada à vista, como isca para a lista de desejos).

const ESTRADA := ["", "floresta", "floresta", "floresta", "rio", "trigo", "vila", "lobos", "mercado", "", "fonte",
	"taverna", "montanha", "", "templo", "farol"]

var tabuleiro: Tabuleiro


func _ready() -> void:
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
	tabuleiro = Tabuleiro.new()
	vp.add_child(tabuleiro)
	var r := Run.nova("mira", 3)
	for i in 16:
		if ESTRADA[i] != "":
			r.estrada[i].por(r.nova_carta(ESTRADA[i]))
		r.estrada[i].passagens = [0, 2, 4, 4][i % 4]
	tabuleiro.mostrar_tudo(r.estrada)
	tabuleiro.fogueira.definir_fervor(6.0)
	tabuleiro.camera.deslocamento = Vector2(-4.2, 0.9)
	Som.ambiente("bruma")
	_montar_titulo()
	var pasta := Entrada.argumento("--captura=")
	if pasta != "":
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(pasta)
		get_viewport().get_texture().get_image().save_png(pasta.path_join("m01_menu.png"))
		print("captura: m01_menu")
		get_tree().quit()


func _process(delta: float) -> void:
	tabuleiro.camera.girar_livre(4.0 * delta)


func _montar_titulo() -> void:
	var titulo := Estilo.rotulo_sombra("ROADMANCER", 120, Estilo.BRILHO_CLARO)
	titulo.position = Vector2(70, 250)
	add_child(titulo)
	var sub := Estilo.rotulo_sombra("Cartas que Viram Caminho", Estilo.F_MEDIA, Estilo.LUZ, false)
	sub.position = Vector2(78, 400)
	add_child(sub)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.position = Vector2(70, 560)
	v.custom_minimum_size = Vector2(620, 0)
	add_child(v)
	var mira := Estilo.botao("JORNADA COM MIRA, A CARTÓGRAFA", Estilo.F_NORMAL, Estilo.BRILHO_CLARO)
	mira.pressed.connect(_comecar.bind("mira"))
	v.add_child(mira)
	var bento := Estilo.botao("JORNADA COM BENTO OURO-FINO", Estilo.F_NORMAL, Estilo.PAPEL)
	bento.pressed.connect(_comecar.bind("bento"))
	if not Jogo.guia_liberada("bento"):
		bento.disabled = true
		bento.text = "BENTO: VENÇA A ETAPA 1 COM A MIRA"
	v.add_child(bento)
	var salvia := Estilo.botao("SÁLVIA, A DRUIDA (NO JOGO COMPLETO)", Estilo.F_PEQUENA, Estilo.PAPEL)
	salvia.disabled = true
	v.add_child(salvia)
	var sair := Estilo.botao("SAIR", Estilo.F_PEQUENA, Estilo.PAPEL)
	sair.pressed.connect(func() -> void: get_tree().quit())
	v.add_child(sair)
	var rodape := Estilo.rotulo_sombra("Demo em construção · base v0.1 · Q/E giram a câmera · roda do mouse: zoom",
		Estilo.F_PEQUENA, Color("#b8a8d8"), false)
	rodape.position = Vector2(30, 1030)
	add_child(rodape)
	if int(Jogo.progresso["recorde_luz"]) > 0:
		var rec := Estilo.rotulo_sombra("Maior Luz: " + Cartas.numero(Jogo.progresso["recorde_luz"]), Estilo.F_PEQUENA,
			Estilo.BRILHO_CLARO, false)
		rec.position = Vector2(1560, 1030)
		add_child(rec)


func _comecar(guia: String) -> void:
	Jogo.nova_run(guia)
	get_tree().change_scene_to_file(Jogo.CENA_PARTIDA)
