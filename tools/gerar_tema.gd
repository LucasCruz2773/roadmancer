extends SceneTree
## Gera o tema global da interface (assets/ui/tema.tres): a fonte de pixel como padrão e a dica do mouse
## (o tooltip) num retalho de pergaminho com tinta escura, no lugar da caixinha cinza do Godot.
##   Godot --headless --path . -s tools/gerar_tema.gd

func _init() -> void:
	var tema := Theme.new()
	var fonte: FontFile = load("res://assets/ui/fonte_pixel.fnt")
	tema.default_font = fonte
	tema.default_font_size = 20
	var dica := StyleBoxTexture.new()
	dica.texture = load("res://assets/ui/molduras/dica_3x.png")
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		dica.set_texture_margin(lado, 9)
	dica.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	dica.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	dica.content_margin_left = 16
	dica.content_margin_right = 16
	dica.content_margin_top = 12
	dica.content_margin_bottom = 12
	tema.set_stylebox("panel", "TooltipPanel", dica)
	tema.set_font("font", "TooltipLabel", fonte)
	tema.set_font_size("font_size", "TooltipLabel", 20)
	tema.set_color("font_color", "TooltipLabel", Color("#2a1d1b"))
	tema.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))
	var erro := ResourceSaver.save(tema, "res://assets/ui/tema.tres")
	print("tema salvo: ", erro == OK)
	quit()
