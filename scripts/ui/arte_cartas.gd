class_name ArteCartas
extends Node
## A ilustração de cada carta é o próprio diorama dela, fotografado (GDD, "Anatomia da carta": a mesma arte
## que se desdobra no diorama pop-up). Cada peça (Pecas) é montada numa casinha de grama, num mundo à parte,
## e uma câmera pequena (104x75 pixels) tira o retrato, com a luz da noite (lua fria, lanterna quente e um
## pouco de névoa). A carta mostra o retrato ampliado 2x, em pixel art.
## Os feitiços não têm diorama: a carta desenha o ícone deles (assets/ui/icones/f_<id>.png).

const TAM := Vector2i(104, 75)

static var _cache := {}


static func textura(id: String) -> Texture2D:
	return _cache.get(id)


static func pronta(id: String) -> bool:
	return _cache.has(id)


## Fotografa as peças que ainda não têm retrato (todas de uma vez: um quadro e pronto).
func preparar(ids: Array) -> void:
	var vps := {}
	for id in ids:
		if _cache.has(id) or not Cartas.existe(id) or not Cartas.ocupa_casa(id):
			continue
		var vp := SubViewport.new()
		vp.size = TAM
		vp.own_world_3d = true
		vp.transparent_bg = false
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		_montar(vp, id)
		vps[id] = vp
	if vps.is_empty():
		return
	for k in 3:
		await RenderingServer.frame_post_draw
	for id in vps:
		var img: Image = (vps[id] as SubViewport).get_texture().get_image()
		_cache[id] = ImageTexture.create_from_image(img)
		(vps[id] as SubViewport).queue_free()


func _montar(vp: SubViewport, id: String) -> void:
	var raiz := Node3D.new()
	vp.add_child(raiz)
	var tipo := Cartas.tipo(id)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Cartas.COR_TIPO[tipo].darkened(0.82).lerp(Color("#0c151b"), 0.65)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6d8394")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("#5d717c")
	env.fog_density = 0.035
	env.adjustment_enabled = true
	env.adjustment_color_correction = Tabuleiro.gradacao()
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("#b9cbe0")
	sol.light_energy = 0.9
	sol.shadow_enabled = true
	raiz.add_child(sol)
	sol.basis = Basis.looking_at(Vector3(0.6, -1.0, -0.7).normalized(), Vector3.UP)
	# a luz quente de lanterna pelo lado da estrada
	var quente := OmniLight3D.new()
	quente.light_color = Color("#ffb260")
	quente.light_energy = 1.4
	quente.omni_range = 3.2
	quente.position = Vector3(-0.9, 0.9, 1.3)
	raiz.add_child(quente)
	# a casinha de grama com a estrada na frente
	Kit.caixa(raiz, Vector3(2.4, 0.4, 1.9), Vector3(0, -0.48, 0.15), Kit.mat("terra_lado"))
	Kit.caixa(raiz, Vector3(2.42, 0.08, 1.92), Vector3(0, -0.08, 0.15), Kit.mat("grama"))
	Kit.bloco(raiz, Vector3(2.42, 0.024, 0.45), Vector3(0, 0.0, 0.92), Kit.mat("terra"))
	var peca := Pecas.construir(id)
	raiz.add_child(peca)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 2.5
	cam.near = 0.5
	cam.far = 40.0
	var alvo := Vector3(0.0, 0.42, 0.1)
	var g := deg_to_rad(28.0)
	var p := deg_to_rad(26.0)
	var dir := Vector3(sin(g) * cos(p), sin(p), cos(g) * cos(p))
	raiz.add_child(cam)
	cam.global_position = alvo + dir * 12.0
	cam.look_at(alvo, Vector3.UP)
	cam.current = true
