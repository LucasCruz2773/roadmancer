extends Control
## Mostra a tela de carregamento (o logo se enchendo de luz) no teste automático (normalmente ela some no
## teste) e tira um print no meio do carregamento.
##   Godot --path . --audio-driver Dummy res://scenes/testes/teste_carregando.tscn -- --captura=<pasta>

func _ready() -> void:
	var pasta := Entrada.argumento("--captura=")
	var tela: Control = Carregando._tela
	tela.visible = true
	tela.modulate.a = 1.0
	tela.set("progresso_alvo", 0.45)
	if pasta == "":
		return
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().get_texture().get_image().save_png(pasta.path_join("c01_carregando.png"))
	print("captura: c01_carregando")
	get_tree().quit()
