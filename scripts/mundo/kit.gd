class_name Kit
extends RefCounted
## Peças básicas do diorama: materiais em pixel art e formas low-poly (caixa, cilindro, cone, prisma,
## esfera facetada), luzes e as "dobras" do pop-up. Usado pelo tabuleiro, pelas peças das cartas
## (Pecas) e pela caravana. Medidas em metros; 24 pixels por metro (a escala da câmera e dos sprites).
##
## Dobra: um nó no chão que segura um pedaço do diorama. No pop-up da carta, cada dobra se levanta do
## chão (gira em volta da base), como as dobras de papel de um livro pop-up (Tabuleiro.popup).

const TEX := "res://assets/textures/"
const PIXEL := 1.0 / 24.0 ## metros por pixel
const SHADER_FOLHA := preload("res://shaders/folhagem.gdshader")
const SHADER_AGUA := preload("res://shaders/agua.gdshader")
const SHADER_FOGO := preload("res://shaders/fogo.gdshader")

static var _mats := {}
static var _malhas := {}


# ======================================================================
# materiais
# ======================================================================

## Material com textura em pixel art presa ao mundo (não estica com o tamanho da peça).
## `escala`: repetições por metro; 0,75 = 24 pixels por metro com a textura de 32.
static func mat(textura: String, cor := Color.WHITE, escala := 0.75) -> StandardMaterial3D:
	var chave := "t:%s:%s:%s" % [textura, cor.to_html(), escala]
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = load(TEX + textura + ".png")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * escala
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 1.0
	m.metallic_specular = 0.1
	_mats[chave] = m
	return m


static func cor(c: Color, rugosidade := 1.0) -> StandardMaterial3D:
	var chave := "c:%s:%s" % [c.to_html(), rugosidade]
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugosidade
	m.metallic_specular = 0.15
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[chave] = m
	return m


## Brilha sozinho (janelas acesas, lampiões, olhos de monstro, runas).
static func luz_mat(c: Color, energia := 2.0) -> StandardMaterial3D:
	var chave := "l:%s:%s" % [c.to_html(), energia]
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energia
	m.roughness = 1.0
	_mats[chave] = m
	return m


## Folhagem com vento (copas, trigo, juncos).
static func folha(textura := "folhas", tom := Color.WHITE, balanco := 0.03, calombos := 0.18) -> ShaderMaterial:
	var chave := "f:%s:%s:%s:%s" % [textura, tom.to_html(), balanco, calombos]
	if _mats.has(chave):
		return _mats[chave]
	var m := ShaderMaterial.new()
	m.shader = SHADER_FOLHA
	m.set_shader_parameter("textura", load(TEX + textura + ".png"))
	m.set_shader_parameter("tom", tom)
	m.set_shader_parameter("escala", 0.75)
	m.set_shader_parameter("balanco", balanco)
	m.set_shader_parameter("calombos", calombos)
	_mats[chave] = m
	return m


static func agua(tom := Color.WHITE, corrente := Vector2(0.06, 0.0)) -> ShaderMaterial:
	var chave := "a:%s:%s" % [tom.to_html(), corrente]
	if _mats.has(chave):
		return _mats[chave]
	var m := ShaderMaterial.new()
	m.shader = SHADER_AGUA
	m.set_shader_parameter("textura", load(TEX + "agua.png"))
	m.set_shader_parameter("tom", tom)
	m.set_shader_parameter("corrente", corrente)
	_mats[chave] = m
	return m


static func fogo_mat(intensidade := 1.0, semente := 0.0, pixels := 18.0, proporcao := 1.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_FOGO
	m.set_shader_parameter("intensidade", intensidade)
	m.set_shader_parameter("semente", semente)
	m.set_shader_parameter("pixels_largura", pixels)
	m.set_shader_parameter("proporcao", proporcao)
	return m


# ======================================================================
# formas
# ======================================================================

static func _mi(pai: Node3D, malha: Mesh, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


## Caixa com a base em `pos` (pos é o meio da face de baixo).
static func caixa(pai: Node3D, tam: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var chave := "caixa:%s" % tam
	if not _malhas.has(chave):
		var b := BoxMesh.new()
		b.size = tam
		_malhas[chave] = b
	var mi := _mi(pai, _malhas[chave], pos, m, rot)
	mi.position += mi.basis * Vector3(0, tam.y * 0.5, 0)
	return mi


## Caixa pelo centro.
static func bloco(pai: Node3D, tam: Vector3, centro: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var chave := "caixa:%s" % tam
	if not _malhas.has(chave):
		var b := BoxMesh.new()
		b.size = tam
		_malhas[chave] = b
	return _mi(pai, _malhas[chave], centro, m, rot)


## Cilindro (ou tronco de cone) com a base em `pos`. Poucos lados: o low poly facetado do estilo.
static func cilindro(pai: Node3D, r_base: float, r_topo: float, altura: float, pos: Vector3, m: Material,
		lados := 8, rot := Vector3.ZERO) -> MeshInstance3D:
	var chave := "cil:%s:%s:%s:%d" % [r_base, r_topo, altura, lados]
	if not _malhas.has(chave):
		var c := CylinderMesh.new()
		c.bottom_radius = r_base
		c.top_radius = r_topo
		c.height = altura
		c.radial_segments = lados
		c.rings = 1
		_malhas[chave] = c
	var mi := _mi(pai, _malhas[chave], pos, m, rot)
	mi.position += mi.basis * Vector3(0, altura * 0.5, 0)
	return mi


static func cone(pai: Node3D, r: float, altura: float, pos: Vector3, m: Material, lados := 6,
		rot := Vector3.ZERO) -> MeshInstance3D:
	return cilindro(pai, r, 0.0, altura, pos, m, lados, rot)


## Prisma de telhado: base `tam.x` por `tam.z`, cumeeira ao longo de x, altura `tam.y`; base em `pos`.
static func telhado(pai: Node3D, tam: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var chave := "prisma:%s" % tam
	if not _malhas.has(chave):
		var p := PrismMesh.new()
		p.size = Vector3(tam.z, tam.y, tam.x)
		_malhas[chave] = p
	var mi := _mi(pai, _malhas[chave], pos, m, rot)
	mi.rotate_object_local(Vector3.UP, PI * 0.5)
	mi.position += mi.basis * Vector3(0, tam.y * 0.5, 0)
	return mi


## Esfera facetada (poucos segmentos), com o centro em `centro`; `achata` < 1 achata em y.
static func esfera(pai: Node3D, raio: float, centro: Vector3, m: Material, achata := 1.0, segmentos := 8) -> MeshInstance3D:
	var chave := "esf:%s:%d" % [raio, segmentos]
	if not _malhas.has(chave):
		var s := SphereMesh.new()
		s.radius = raio
		s.height = raio * 2.0
		s.radial_segments = segmentos
		s.rings = maxi(3, segmentos / 2)
		_malhas[chave] = s
	var mi := _mi(pai, _malhas[chave], centro, m)
	mi.scale = Vector3(1.0, achata, 1.0)
	return mi


static func toro(pai: Node3D, r_dentro: float, r_fora: float, centro: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var chave := "toro:%s:%s" % [r_dentro, r_fora]
	if not _malhas.has(chave):
		var t := TorusMesh.new()
		t.inner_radius = r_dentro
		t.outer_radius = r_fora
		t.rings = 24
		t.ring_segments = 6
		_malhas[chave] = t
	return _mi(pai, _malhas[chave], centro, m, rot)


static func plano(pai: Node3D, tam: Vector2, centro: Vector3, m: Material) -> MeshInstance3D:
	var chave := "plano:%s" % tam
	if not _malhas.has(chave):
		var p := PlaneMesh.new()
		p.size = tam
		_malhas[chave] = p
	var mi := _mi(pai, _malhas[chave], centro, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Chama em pixel art (quadro em pé virado para a câmera), com a base em `pos`.
static func chama(pai: Node3D, largura: float, altura: float, pos: Vector3, intensidade := 1.0,
		semente := 0.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(largura, altura)
	q.center_offset = Vector3(0, altura * 0.5, 0)
	var mi := _mi(pai, q, pos, fogo_mat(intensidade, semente, maxf(6.0, largura / PIXEL * 0.5), altura / largura))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func luz(pai: Node3D, pos: Vector3, c: Color, energia: float, alcance: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.2
	l.shadow_enabled = sombra
	l.shadow_bias = 0.04
	l.position = pos
	pai.add_child(l)
	return l


## Um pedaço do diorama que se levanta no pop-up. `lado`: de que lado ele estava deitado
## (+1 = caído para a frente, a estrada; -1 = para trás). `ordem`: quem levanta primeiro.
static func dobra(pai: Node3D, pos := Vector3.ZERO, lado := 1.0, ordem := 0) -> Node3D:
	var d := Node3D.new()
	d.name = "Dobra%d" % pai.get_child_count()
	d.position = pos
	d.set_meta("dobra", true)
	d.set_meta("lado", lado)
	d.set_meta("ordem", ordem)
	pai.add_child(d)
	return d


## Todas as dobras de uma peça, na ordem de levantar.
static func dobras_de(raiz: Node) -> Array[Node3D]:
	var r: Array[Node3D] = []
	for n in raiz.find_children("*", "Node3D", true, false):
		if n.has_meta("dobra"):
			r.append(n)
	r.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return int(a.get_meta("ordem")) < int(b.get_meta("ordem")))
	return r


## Liga/desliga a sombra de tudo embaixo de `raiz` (peças pequenas não precisam projetar sombra).
static func sem_sombra(raiz: Node) -> void:
	for n in raiz.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
