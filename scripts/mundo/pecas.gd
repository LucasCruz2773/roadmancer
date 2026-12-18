class_name Pecas
extends RefCounted
## O diorama de cada carta (GDD: "Cada carta vira mundo"): o kit modular de peças 3D low-poly com
## texturas em pixel, montado no lote de uma casa. A mesma peça vira a ilustração da carta
## (ArteCartas fotografa cada uma), então carta e diorama são sempre a mesma arte.
##
## Espaço do lote: x de -0,96 a 0,96 (ao longo da estrada), z de -0,67 (borda de fora) a 0,67 (a estrada
## passa logo depois, em +z); y = 0 é o chão da casa. Frentes (portas, bocas de caverna) viram para +z.
## Composição com intenção (fileiras, espaço igual, nada sorteado): pedido da equipe no Last Night Hotel
## que vale aqui também.

const LARGURA := 1.92
const FUNDO := 1.34

static var _janela: StandardMaterial3D


static func construir(id: String) -> Node3D:
	var r := Node3D.new()
	r.name = "Peca_" + (id if id != "" else "trilha")
	match id:
		"": _trilha(r)
		"floresta": _floresta(r)
		"trigo": _trigo(r)
		"rio": _rio(r)
		"montanha": _montanha(r)
		"colina": _colina(r)
		"cogumelos": _cogumelos(r)
		"pantano": _pantano(r)
		"girassois": _girassois(r)
		"lago": _lago(r)
		"vila": _vila(r)
		"taverna": _taverna(r)
		"mercado": _mercado(r)
		"arena": _arena(r)
		"templo": _templo(r)
		"moinho": _moinho(r)
		"farol": _farol(r)
		"guilda": _guilda(r)
		"goblins": _goblins(r)
		"lobos": _lobos(r)
		"cripta": _cripta(r)
		"harpias": _harpias(r)
		"mimico": _mimico(r)
		"dragao": _dragao(r)
		"fonte": _fonte(r)
		"fadas": _fadas(r)
		"estatua": _estatua(r)
		"ponte": _ponte(r)
		"relogio": _relogio(r)
		"obelisco": _obelisco(r)
		"arvore": _arvore_mundo(r)
		"vinhedo": _vinhedo(r)
		"ruinas": _ruinas(r)
		"acampamento": _acampamento(r)
		"poco": _poco(r)
		_: _marco(r, Cartas.cor(id) if Cartas.existe(id) else Color.WHITE)
	return r


# ======================================================================
# peças pequenas que se repetem
# ======================================================================

static func janela() -> StandardMaterial3D:
	if _janela == null:
		_janela = Kit.luz_mat(Color("#ffc46b"), 2.6)
	return _janela


static func _pinheiro(pai: Node3D, pos: Vector3, h := 1.0, ordem := 0, lado := -1.0, giro := 0.0) -> Node3D:
	var d := Kit.dobra(pai, pos, lado, ordem)
	var folhas := Kit.folha("folhas", Color.WHITE, 0.025, 0.06)
	Kit.cilindro(d, 0.055 * h, 0.04 * h, 0.24 * h, Vector3.ZERO, Kit.mat("casca"), 5)
	Kit.cone(d, 0.31 * h, 0.40 * h, Vector3(0, 0.16 * h, 0), folhas, 6, Vector3(0, giro, 0))
	Kit.cone(d, 0.24 * h, 0.36 * h, Vector3(0, 0.38 * h, 0), folhas, 6, Vector3(0, giro + 0.5, 0))
	Kit.cone(d, 0.16 * h, 0.32 * h, Vector3(0, 0.60 * h, 0), folhas, 6, Vector3(0, giro + 1.0, 0))
	return d


static func _arvore_redonda(pai: Node3D, pos: Vector3, h := 1.0, ordem := 0, lado := -1.0) -> Node3D:
	var d := Kit.dobra(pai, pos, lado, ordem)
	Kit.cilindro(d, 0.07 * h, 0.05 * h, 0.42 * h, Vector3.ZERO, Kit.mat("casca"), 5)
	var copa := Kit.folha("folhas_claras", Color.WHITE, 0.03, 0.2)
	Kit.esfera(d, 0.3 * h, Vector3(0, 0.62 * h, 0), copa, 0.85, 7)
	Kit.esfera(d, 0.2 * h, Vector3(0.16 * h, 0.5 * h, 0.08 * h), copa, 0.85, 6)
	return d


static func _arbusto(pai: Node3D, pos: Vector3, raio := 0.14, ordem := 2) -> Node3D:
	var d := Kit.dobra(pai, pos, 1.0, ordem)
	Kit.esfera(d, raio, Vector3(0, raio * 0.6, 0), Kit.folha("folhas_claras", Color(0.85, 0.95, 0.85), 0.02, 0.25), 0.75, 6)
	return d


static func _tufo(pai: Node3D, pos: Vector3, ordem := 2) -> void:
	var d := Kit.dobra(pai, pos, 1.0, ordem)
	var m := Kit.folha("grama", Color(1.05, 1.1, 1.0), 0.02, 0.0)
	for k in 3:
		var a := k * TAU / 3.0
		Kit.cone(d, 0.035, 0.14, Vector3(cos(a) * 0.03, 0, sin(a) * 0.03), m, 3)


static func _pedra(pai: Node3D, pos: Vector3, tam := 0.12, ordem := 2, giro := 0.4) -> void:
	var d := Kit.dobra(pai, pos, 1.0, ordem)
	Kit.esfera(d, tam, Vector3(0, tam * 0.45, 0), Kit.mat("rocha"), 0.7, 5).rotation.y = giro


## Casinha: corpo de reboco, telhado de telha (ou palha), porta e janela acesa viradas para +z.
static func _casinha(pai: Node3D, pos: Vector3, tam: Vector3, ordem := 1, palha := false, giro := 0.0) -> Node3D:
	var d := Kit.dobra(pai, pos, -1.0, ordem)
	d.rotation.y = giro
	Kit.caixa(d, tam, Vector3.ZERO, Kit.mat("reboco"))
	Kit.caixa(d, Vector3(tam.x + 0.04, 0.05, tam.z + 0.04), Vector3.ZERO, Kit.mat("pedra_parede"))
	Kit.telhado(d, Vector3(tam.x + 0.1, tam.y * 0.7, tam.z + 0.12), Vector3(0, tam.y, 0),
		Kit.mat("palha" if palha else "telhado"))
	Kit.caixa(d, Vector3(0.13, 0.22, 0.02), Vector3(-tam.x * 0.22, 0, tam.z * 0.5), Kit.mat("madeira_escura"))
	Kit.caixa(d, Vector3(0.11, 0.1, 0.02), Vector3(tam.x * 0.22, tam.y * 0.42, tam.z * 0.5), janela())
	if not palha:
		Kit.caixa(d, Vector3(0.09, tam.y * 0.5, 0.09), Vector3(tam.x * 0.28, tam.y + tam.y * 0.2, -tam.z * 0.15),
			Kit.mat("pedra_parede"))
	return d


static func _lampiao(pai: Node3D, pos: Vector3, ordem := 3, com_luz := true) -> Node3D:
	var d := Kit.dobra(pai, pos, 1.0, ordem)
	Kit.cilindro(d, 0.022, 0.02, 0.5, Vector3.ZERO, Kit.cor(Color("#2b2430")), 4)
	Kit.caixa(d, Vector3(0.08, 0.09, 0.08), Vector3(0, 0.5, 0), Kit.luz_mat(Color("#ffd27a"), 3.0))
	Kit.cone(d, 0.07, 0.06, Vector3(0, 0.59, 0), Kit.cor(Color("#2b2430")), 4)
	if com_luz:
		Kit.luz(d, Vector3(0, 0.55, 0.05), Color("#ffb85c"), 0.55, 1.6)
	return d


static func _cerca(pai: Node3D, de: Vector3, ate: Vector3, postes := 5, ordem := 0) -> void:
	var d := Kit.dobra(pai, (de + ate) * 0.5, -1.0, ordem)
	var m := Kit.mat("madeira")
	for k in postes:
		var p := de.lerp(ate, k / float(maxi(1, postes - 1))) - d.position
		Kit.caixa(d, Vector3(0.04, 0.18, 0.04), p, m)
	var comp := de.distance_to(ate)
	var giro := atan2(-(ate - de).z, (ate - de).x)
	for y in [0.07, 0.14]:
		Kit.caixa(d, Vector3(comp, 0.025, 0.02), Vector3(0, y, 0), m, Vector3(0, giro, 0))


static func _tocha(pai: Node3D, pos: Vector3, ordem := 3) -> void:
	var d := Kit.dobra(pai, pos, 1.0, ordem)
	Kit.cilindro(d, 0.02, 0.025, 0.34, Vector3.ZERO, Kit.mat("madeira_escura"), 4)
	Kit.chama(d, 0.1, 0.16, Vector3(0, 0.33, 0), 1.0, pos.x * 3.1)
	Kit.luz(d, Vector3(0, 0.42, 0.04), Color("#ff9a45"), 0.5, 1.4)


## Árvore seca e torta (o dark fantasy da Bruma): tronco em três gomos que vão afinando e entortando,
## galhos abertos com gravetos, raízes saindo do chão. Ângulos escolhidos, não sorteados (`giro` vira a árvore).
static func arvore_seca(pai: Node3D, pos: Vector3, h := 1.0, giro := 0.0) -> Node3D:
	var d := Node3D.new()
	d.name = "ArvoreSeca"
	d.position = pos
	d.rotation.y = giro
	pai.add_child(d)
	var casca := Kit.mat("casca", Color(0.92, 0.92, 0.98))
	var gomos := [[0.12, 0.085, 0.5, 0.0, 0.1], [0.085, 0.06, 0.42, 0.22, -0.18], [0.06, 0.035, 0.36, -0.16, 0.26]]
	var ponta := Vector3.ZERO
	var base := Basis()
	for k in gomos.size():
		var g: Array = gomos[k]
		base = base * Basis.from_euler(Vector3(g[3], 0.0, g[4]))
		Kit.cilindro(d, g[0] * h, g[1] * h, g[2] * h, ponta, casca, 5, base.get_euler())
		ponta += base * Vector3(0, g[2] * h, 0)
		if k >= 1:
			for lado in [-1.0, 1.0]:
				var b := base * Basis.from_euler(Vector3(0.35 * lado, 0.9 * k + (0.6 if lado > 0 else 2.4), 1.0 * lado))
				var meio := ponta - base * Vector3(0, g[2] * h * 0.3, 0)
				Kit.cilindro(d, 0.035 * h, 0.012 * h, 0.42 * h, meio, casca, 4, b.get_euler())
				var fim := meio + b * Vector3(0, 0.42 * h, 0)
				var b2 := b * Basis.from_euler(Vector3(0.0, 0.0, -0.8 * lado))
				Kit.cilindro(d, 0.014 * h, 0.006 * h, 0.22 * h, fim, casca, 3, b2.get_euler())
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		Kit.cone(d, 0.06 * h, 0.22 * h, Vector3(cos(a) * 0.06, 0.0, sin(a) * 0.06) * h, casca, 4,
			Vector3(sin(a) * 1.25, 0.0, -cos(a) * 1.25))
	return d


## Poste de madeira com a lanterna pendurada, acesa (o âmbar contra o frio).
static func poste_lanterna(pai: Node3D, pos: Vector3, h := 1.0, energia := 0.9) -> Node3D:
	var d := Node3D.new()
	d.name = "PosteLanterna"
	d.position = pos
	pai.add_child(d)
	var madeira := Kit.mat("madeira_escura")
	Kit.caixa(d, Vector3(0.07, 1.05 * h, 0.07), Vector3.ZERO, madeira)
	Kit.caixa(d, Vector3(0.36 * h, 0.05, 0.05), Vector3(0.14 * h, 1.0 * h, 0), madeira)
	Kit.caixa(d, Vector3(0.03, 0.08 * h, 0.03), Vector3(0.28 * h, 0.92 * h, 0), Kit.cor(Color("#1c1a1c")))
	Kit.caixa(d, Vector3(0.11, 0.13, 0.11) * h, Vector3(0.28 * h, 0.79 * h, 0), Kit.luz_mat(Color("#ffc46b"), 3.2))
	Kit.cone(d, 0.09 * h, 0.06 * h, Vector3(0.28 * h, 0.92 * h, 0), Kit.cor(Color("#1c1a1c")), 4)
	var l := Kit.luz(d, Vector3(0.28 * h, 0.82 * h, 0.05), Color("#ffb260"), energia, 2.6 * h)
	l.light_volumetric_fog_energy = 2.0
	return d


## Peça genérica para o que ainda não tem diorama: um marco de pedra com a bandeira na cor do tipo.
static func _marco(r: Node3D, c: Color) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.1), -1.0, 0)
	Kit.caixa(d, Vector3(0.4, 0.12, 0.4), Vector3.ZERO, Kit.mat("pedra_parede"))
	Kit.cilindro(d, 0.03, 0.03, 0.9, Vector3(0, 0.12, 0), Kit.mat("madeira"), 4)
	Kit.caixa(d, Vector3(0.36, 0.22, 0.02), Vector3(0.19, 0.74, 0), Kit.cor(c))


# ======================================================================
# Terrenos
# ======================================================================

static func _trilha(r: Node3D) -> void:
	_tufo(r, Vector3(-0.62, 0, -0.38), 0)
	_tufo(r, Vector3(0.58, 0, 0.18), 1)
	_pedra(r, Vector3(0.2, 0, -0.45), 0.07, 1)


static func _floresta(r: Node3D) -> void:
	# fileira de trás, mais alta; fileira da frente, desencontrada
	_pinheiro(r, Vector3(-0.62, 0, -0.38), 1.05, 0, -1.0, 0.0)
	_pinheiro(r, Vector3(0.0, 0, -0.42), 1.25, 0, -1.0, 0.7)
	_pinheiro(r, Vector3(0.62, 0, -0.38), 1.0, 0, -1.0, 1.4)
	_pinheiro(r, Vector3(-0.31, 0, 0.12), 0.85, 1, 1.0, 2.1)
	_pinheiro(r, Vector3(0.31, 0, 0.12), 0.9, 1, 1.0, 2.8)
	_arbusto(r, Vector3(-0.72, 0, 0.45), 0.12)
	_arbusto(r, Vector3(0.72, 0, 0.45), 0.12)
	_tufo(r, Vector3(0, 0, 0.5))


static func _trigo(r: Node3D) -> void:
	var trigo := Kit.folha("trigo", Color.WHITE, 0.025, 0.04)
	for k in 4:
		var z := -0.5 + k * 0.3
		var d := Kit.dobra(r, Vector3(-0.08, 0, z), -1.0 if k < 2 else 1.0, k)
		Kit.caixa(d, Vector3(1.4, 0.3 - k * 0.015, 0.2), Vector3.ZERO, trigo)
	# espantalho no fundo, à direita; cerca na borda de fora
	var e := Kit.dobra(r, Vector3(0.78, 0, -0.32), -1.0, 4)
	var pano := Kit.cor(Color("#7a4a8a"))
	Kit.cilindro(e, 0.02, 0.02, 0.62, Vector3.ZERO, Kit.mat("madeira"), 4)
	Kit.caixa(e, Vector3(0.36, 0.03, 0.03), Vector3(0, 0.46, 0), Kit.mat("madeira"))
	Kit.caixa(e, Vector3(0.14, 0.18, 0.08), Vector3(0, 0.33, 0), pano)
	Kit.esfera(e, 0.06, Vector3(0, 0.6, 0), Kit.mat("palha"))
	Kit.cone(e, 0.1, 0.08, Vector3(0, 0.63, 0), Kit.mat("palha"), 6)
	_cerca(r, Vector3(-0.9, 0, -0.64), Vector3(0.9, 0, -0.64), 6, 0)


static func _rio(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, 0), -1.0, 0)
	Kit.caixa(d, Vector3(0.52, 0.03, FUNDO), Vector3(0, 0.0, 0), Kit.agua(Color.WHITE, Vector2(0.0, 0.08)))
	var pedra := Kit.mat("pedra_parede")
	for lado in [-1.0, 1.0]:
		Kit.caixa(d, Vector3(0.07, 0.06, FUNDO), Vector3(lado * 0.29, 0, 0), pedra)
	# ponte de madeira no meio e pedras na correnteza
	var p := Kit.dobra(r, Vector3(0, 0, -0.08), 1.0, 1)
	Kit.caixa(p, Vector3(0.72, 0.04, 0.26), Vector3(0, 0.1, 0), Kit.mat("madeira"))
	for x in [-0.33, 0.33]:
		Kit.caixa(p, Vector3(0.04, 0.12, 0.04), Vector3(x, 0, -0.1), Kit.mat("madeira_escura"))
		Kit.caixa(p, Vector3(0.04, 0.12, 0.04), Vector3(x, 0, 0.1), Kit.mat("madeira_escura"))
	_pedra(r, Vector3(0.1, 0, 0.42), 0.06, 2)
	_pedra(r, Vector3(-0.12, 0, -0.5), 0.05, 2)
	for z in [-0.45, 0.0, 0.45]:
		_junco(r, Vector3(-0.42, 0, z), 2)
		_junco(r, Vector3(0.42, 0, z + 0.2), 2)
	_pinheiro(r, Vector3(-0.72, 0, -0.35), 0.8, 0, -1.0, 0.3)
	_pinheiro(r, Vector3(0.72, 0, -0.4), 0.9, 0, -1.0, 1.1)


static func _junco(pai: Node3D, pos: Vector3, ordem := 2) -> void:
	var d := Kit.dobra(pai, pos, 1.0, ordem)
	var m := Kit.folha("grama_escura", Color(1.1, 1.15, 1.0), 0.04, 0.0)
	for k in 3:
		Kit.caixa(d, Vector3(0.015, 0.2 + k * 0.04, 0.015), Vector3((k - 1) * 0.03, 0, 0), m)


static func _montanha(r: Node3D) -> void:
	var rocha := Kit.mat("rocha")
	var neve := Kit.mat("neve")
	var d := Kit.dobra(r, Vector3(-0.15, 0, -0.18), -1.0, 0)
	Kit.cone(d, 0.78, 1.45, Vector3.ZERO, rocha, 6, Vector3(0, 0.3, 0))
	Kit.cone(d, 0.31, 0.58, Vector3(0, 0.87, 0), neve, 6, Vector3(0, 0.3, 0))
	var d2 := Kit.dobra(r, Vector3(0.52, 0, 0.05), -1.0, 1)
	Kit.cone(d2, 0.46, 0.85, Vector3.ZERO, rocha, 5, Vector3(0, 1.1, 0))
	Kit.cone(d2, 0.17, 0.32, Vector3(0, 0.53, 0), neve, 5, Vector3(0, 1.1, 0))
	_pinheiro(r, Vector3(-0.78, 0, 0.35), 0.7, 2, 1.0, 0.4)
	_pinheiro(r, Vector3(0.82, 0, 0.45), 0.6, 2, 1.0, 1.9)
	_pedra(r, Vector3(0.15, 0, 0.5), 0.09, 2)


static func _colina(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(-0.1, 0, -0.15), -1.0, 0)
	Kit.esfera(d, 0.7, Vector3(0, -0.12, 0), Kit.mat("grama"), 0.55, 10)
	# mastros com bandeirolas ao vento
	for k in 2:
		var m := Kit.dobra(r, Vector3(-0.35 + k * 0.6, 0, -0.2 + k * 0.12), -1.0, 1 + k)
		Kit.cilindro(m, 0.02, 0.018, 0.85, Vector3(0, 0.2, 0), Kit.mat("madeira"), 4)
		var pano := Kit.folha("lona", Color("#e7a548") if k == 0 else Color("#5aa0d8"), 0.06, 0.0)
		Kit.caixa(m, Vector3(0.3, 0.12, 0.015), Vector3(0.16, 0.86, 0), pano)
	_arbusto(r, Vector3(0.7, 0, 0.42), 0.12)
	_tufo(r, Vector3(-0.7, 0, 0.45))


static func _cogumelos(r: Node3D) -> void:
	var caule := Kit.cor(Color("#e9dcc5"))
	var chapeu := Kit.cor(Color("#c8402e"))
	var pinta := Kit.cor(Color("#fff3dc"))
	var tam := [[Vector3(-0.42, 0, -0.25), 1.2], [Vector3(0.25, 0, -0.35), 1.0], [Vector3(0.62, 0, 0.18), 0.7]]
	for k in tam.size():
		var p: Vector3 = tam[k][0]
		var h: float = tam[k][1]
		var d := Kit.dobra(r, p, -1.0 if p.z < 0 else 1.0, k)
		Kit.cilindro(d, 0.07 * h, 0.06 * h, 0.4 * h, Vector3.ZERO, caule, 6)
		Kit.esfera(d, 0.26 * h, Vector3(0, 0.42 * h, 0), chapeu, 0.55, 8)
		for a in 4:
			var ang := a * TAU / 4.0 + 0.4
			Kit.esfera(d, 0.035 * h, Vector3(cos(ang) * 0.16 * h, 0.52 * h, sin(ang) * 0.16 * h), pinta, 1.0, 4)
	# cogumelinhos que brilham na frente (esporos)
	var brilho := Kit.luz_mat(Color("#7fe8d8"), 2.5)
	for x in [-0.6, -0.3, 0.0, 0.3]:
		var d := Kit.dobra(r, Vector3(x, 0, 0.42), 1.0, 3)
		Kit.cilindro(d, 0.015, 0.012, 0.08, Vector3.ZERO, caule, 4)
		Kit.esfera(d, 0.04, Vector3(0, 0.09, 0), brilho, 0.6, 5)
	Kit.luz(r, Vector3(-0.15, 0.25, 0.35), Color("#7fe8d8"), 0.4, 1.3)


static func _pantano(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3.ZERO, -1.0, 0)
	Kit.caixa(d, Vector3(1.5, 0.02, 1.0), Vector3(0, 0.0, -0.05), Kit.mat("lama"))
	Kit.caixa(d, Vector3(0.6, 0.025, 0.4), Vector3(-0.35, 0.0, -0.15), Kit.agua(Color(0.55, 0.75, 0.55), Vector2(0.01, 0.01)))
	Kit.caixa(d, Vector3(0.45, 0.025, 0.3), Vector3(0.45, 0.0, 0.2), Kit.agua(Color(0.55, 0.75, 0.55), Vector2(0.01, 0.01)))
	# árvore seca no fundo
	var a := Kit.dobra(r, Vector3(0.45, 0, -0.38), -1.0, 1)
	var galho := Kit.mat("casca", Color(0.7, 0.7, 0.75))
	Kit.cilindro(a, 0.06, 0.035, 0.85, Vector3.ZERO, galho, 5)
	Kit.cilindro(a, 0.025, 0.012, 0.35, Vector3(0, 0.5, 0), galho, 4, Vector3(0, 0, 0.9))
	Kit.cilindro(a, 0.022, 0.01, 0.3, Vector3(0, 0.62, 0), galho, 4, Vector3(0, 0, -0.8))
	for p in [Vector3(-0.75, 0, -0.45), Vector3(-0.1, 0, 0.35), Vector3(0.0, 0, -0.5), Vector3(0.78, 0, 0.45)]:
		_junco(r, p, 2)


## Campo de Papoulas (o antigo Girassóis, no tom do dark fantasy): fileiras de flores vermelho-sangue de
## miolo preto, caules finos e algumas cabeças caídas.
static func _girassois(r: Node3D) -> void:
	var caule := Kit.folha("grama_escura", Color(0.8, 0.9, 0.8), 0.02, 0.0)
	var petala := Kit.cor(Color("#a8241e"))
	var petala2 := Kit.cor(Color("#7a1a18"))
	var miolo := Kit.cor(Color("#140f12"))
	for fila in 3:
		var d := Kit.dobra(r, Vector3(0, 0, -0.45 + fila * 0.38), -1.0 if fila == 0 else 1.0, fila)
		for k in 6:
			var x := -0.76 + k * 0.3 + (0.15 if fila % 2 else 0.0)
			if x > 0.85:
				continue
			var h := 0.34 - fila * 0.04 + (0.05 if k % 3 == 0 else 0.0)
			var caida := (k + fila) % 4 == 0
			Kit.cilindro(d, 0.012, 0.01, h, Vector3(x, 0, 0), caule, 4, Vector3(0, 0, 0.25 if caida else 0.0))
			var topo := Vector3(x - (h * 0.25 if caida else 0.0), h, 0.01)
			var flor := Kit.esfera(d, 0.07, topo, petala if k % 2 == 0 else petala2, 0.55, 6)
			flor.rotation.x = 0.5
			flor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Kit.esfera(d, 0.025, topo + Vector3(0, 0.035, 0.01), miolo, 0.8, 4)


static func _lago(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.05), -1.0, 0)
	Kit.cilindro(d, 0.62, 0.62, 0.02, Vector3(0, 0.0, 0), Kit.agua(Color(0.85, 1.05, 1.25), Vector2(0.015, 0.01)), 12)
	var pedra := Kit.mat("pedra_parede")
	for k in 12:
		var a := k * TAU / 12.0
		Kit.caixa(d, Vector3(0.14, 0.06, 0.08), Vector3(cos(a) * 0.66, 0, sin(a) * 0.66), pedra, Vector3(0, -a, 0))
	var vit := Kit.dobra(r, Vector3(0.15, 0, 0.05), 1.0, 1)
	Kit.cilindro(vit, 0.08, 0.08, 0.012, Vector3(0, 0.025, 0), Kit.cor(Color("#4f8a3a")), 7)
	Kit.esfera(vit, 0.025, Vector3(0.02, 0.05, 0), Kit.cor(Color("#f0a8c8")), 1.0, 4)
	Kit.luz(r, Vector3(0, 0.3, 0), Color("#9fd8ff"), 0.35, 1.5)
	_arvore_redonda(r, Vector3(-0.82, 0, -0.45), 0.8, 2)


# ======================================================================
# Povoados
# ======================================================================

static func _vila(r: Node3D) -> void:
	_casinha(r, Vector3(-0.45, 0, -0.2), Vector3(0.5, 0.42, 0.44), 0, false)
	_casinha(r, Vector3(0.42, 0, -0.25), Vector3(0.42, 0.36, 0.38), 1, true)
	_lampiao(r, Vector3(0.05, 0, 0.42))
	_arbusto(r, Vector3(-0.78, 0, 0.4), 0.1)
	_arbusto(r, Vector3(0.82, 0, 0.3), 0.09)
	_cerca(r, Vector3(-0.92, 0, 0.55), Vector3(-0.25, 0, 0.55), 4, 2)


static func _taverna(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(-0.1, 0, -0.18), -1.0, 0)
	var corpo := Vector3(0.95, 0.4, 0.62)
	Kit.caixa(d, corpo, Vector3.ZERO, Kit.mat("pedra_parede"))
	Kit.caixa(d, Vector3(0.95, 0.32, 0.62), Vector3(0, 0.4, 0), Kit.mat("madeira"))
	Kit.telhado(d, Vector3(1.06, 0.42, 0.74), Vector3(0, 0.72, 0), Kit.mat("telhado"))
	Kit.caixa(d, Vector3(0.16, 0.26, 0.02), Vector3(0, 0, 0.31), Kit.mat("madeira_escura"))
	for x in [-0.3, 0.3]:
		Kit.caixa(d, Vector3(0.13, 0.11, 0.02), Vector3(x, 0.16, 0.31), janela())
		Kit.caixa(d, Vector3(0.13, 0.11, 0.02), Vector3(x, 0.5, 0.31), janela())
	# placa pendurada e barris na porta
	var p := Kit.dobra(r, Vector3(0.5, 0, 0.32), 1.0, 1)
	Kit.cilindro(p, 0.02, 0.02, 0.6, Vector3.ZERO, Kit.mat("madeira_escura"), 4)
	Kit.caixa(p, Vector3(0.22, 0.02, 0.02), Vector3(0.1, 0.56, 0), Kit.mat("madeira_escura"))
	Kit.caixa(p, Vector3(0.16, 0.12, 0.02), Vector3(0.14, 0.4, 0), Kit.cor(Color("#c9a24a")))
	for k in 2:
		var b := Kit.dobra(r, Vector3(-0.72 + k * 0.17, 0, 0.32), 1.0, 2)
		Kit.cilindro(b, 0.075, 0.075, 0.16, Vector3.ZERO, Kit.mat("madeira"), 7)
	Kit.luz(r, Vector3(0, 0.35, 0.45), Color("#ffb85c"), 0.6, 1.8)


static func _mercado(r: Node3D) -> void:
	# o mesmo pano da barraca do Mercador Errante: vinho e verde-escuro
	var listras := [Kit.cor(Color("#6a2028")), Kit.cor(Color("#1f4a4e"))]
	for k in 2:
		var x := -0.45 + k * 0.9
		var d := Kit.dobra(r, Vector3(x, 0, -0.12), -1.0, k)
		Kit.caixa(d, Vector3(0.62, 0.2, 0.3), Vector3(0, 0, 0.05), Kit.mat("madeira"))
		for px in [-0.28, 0.28]:
			Kit.caixa(d, Vector3(0.035, 0.52, 0.035), Vector3(px, 0, -0.12), Kit.mat("madeira_escura"))
			Kit.caixa(d, Vector3(0.035, 0.44, 0.035), Vector3(px, 0, 0.18), Kit.mat("madeira_escura"))
		for s in 6:
			Kit.caixa(d, Vector3(0.11, 0.02, 0.46), Vector3(-0.275 + s * 0.11, 0.46, 0.03), listras[s % 2],
				Vector3(-0.28, 0, 0))
		# mercadoria no balcão
		for m in 3:
			var cores := [Color("#e0a040"), Color("#8fbf5a"), Color("#c8402e")]
			Kit.esfera(d, 0.045, Vector3(-0.18 + m * 0.18, 0.24, 0.08), Kit.cor(cores[(m + k) % 3]), 1.0, 5)
	for k in 3:
		var c := Kit.dobra(r, Vector3(-0.3 + k * 0.3, 0, 0.42), 1.0, 2)
		Kit.caixa(c, Vector3(0.14, 0.12, 0.14), Vector3.ZERO, Kit.mat("madeira"))
	_lampiao(r, Vector3(0.0, 0, -0.4), 3)


static func _arena(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.05), -1.0, 0)
	Kit.cilindro(d, 0.6, 0.6, 0.02, Vector3.ZERO, Kit.mat("terra"), 12)
	for k in 14:
		var a := k * TAU / 14.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.3:
			continue # portão virado para a estrada
		Kit.caixa(d, Vector3(0.07, 0.34, 0.07), Vector3(cos(a) * 0.6, 0, sin(a) * 0.6), Kit.mat("madeira"),
			Vector3(0, -a, 0))
	for k in 2:
		var b := Kit.dobra(r, Vector3(-0.3 + k * 0.6, 0, -0.62), -1.0, 1)
		Kit.cilindro(b, 0.015, 0.015, 0.7, Vector3.ZERO, Kit.mat("madeira_escura"), 4)
		Kit.caixa(b, Vector3(0.18, 0.12, 0.01), Vector3(0.09, 0.56, 0), Kit.cor(Color("#c8402e")))
	_tocha(r, Vector3(-0.22, 0, 0.58))
	_tocha(r, Vector3(0.22, 0, 0.58))


static func _templo(r: Node3D) -> void:
	var pedra := Kit.mat("estrada_real")
	var d := Kit.dobra(r, Vector3(0, 0, -0.15), -1.0, 0)
	Kit.caixa(d, Vector3(1.0, 0.06, 0.8), Vector3.ZERO, pedra)
	Kit.caixa(d, Vector3(0.9, 0.06, 0.7), Vector3(0, 0.06, 0), pedra)
	for x in [-0.34, -0.12, 0.12, 0.34]:
		Kit.cilindro(d, 0.055, 0.05, 0.5, Vector3(x, 0.12, 0.26), pedra, 6)
	for x in [-0.34, 0.34]:
		Kit.cilindro(d, 0.055, 0.05, 0.5, Vector3(x, 0.12, -0.26), pedra, 6)
	Kit.caixa(d, Vector3(0.86, 0.07, 0.66), Vector3(0, 0.62, 0), pedra)
	Kit.telhado(d, Vector3(0.92, 0.22, 0.72), Vector3(0, 0.69, 0), pedra)
	var a := Kit.dobra(r, Vector3(0, 0, -0.2), 1.0, 1)
	Kit.caixa(a, Vector3(0.2, 0.16, 0.14), Vector3(0, 0.12, 0), pedra)
	Kit.esfera(a, 0.05, Vector3(0, 0.34, 0), Kit.luz_mat(Color("#ffe9a8"), 3.0), 1.0, 5)
	Kit.luz(r, Vector3(0, 0.45, -0.1), Color("#ffe1a0"), 0.6, 1.6)
	for x in [-0.8, 0.8]:
		_arbusto(r, Vector3(x, 0, 0.4), 0.11)


static func _moinho(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(-0.15, 0, -0.2), -1.0, 0)
	Kit.cilindro(d, 0.27, 0.19, 0.95, Vector3.ZERO, Kit.mat("reboco"), 8)
	Kit.cone(d, 0.25, 0.28, Vector3(0, 0.95, 0), Kit.mat("telhado"), 8)
	Kit.caixa(d, Vector3(0.12, 0.2, 0.02), Vector3(0, 0, 0.26), Kit.mat("madeira_escura"))
	Kit.caixa(d, Vector3(0.08, 0.08, 0.02), Vector3(0, 0.5, 0.22), janela())
	var helice := Gira.new()
	helice.name = "Helice"
	helice.eixo = Vector3.BACK
	helice.velocidade = 0.9
	helice.position = Vector3(0, 0.78, 0.24)
	d.add_child(helice)
	var lona := Kit.mat("lona")
	for k in 4:
		var pa := Node3D.new()
		pa.rotation.z = k * PI * 0.5
		helice.add_child(pa)
		Kit.caixa(pa, Vector3(0.03, 0.5, 0.02), Vector3.ZERO, Kit.mat("madeira_escura"))
		Kit.caixa(pa, Vector3(0.12, 0.36, 0.01), Vector3(0.07, 0.12, 0.012), lona)
	Kit.esfera(helice, 0.04, Vector3.ZERO, Kit.mat("madeira_escura"), 1.0, 5)
	for k in 2:
		var s := Kit.dobra(r, Vector3(0.45 + k * 0.2, 0, 0.32), 1.0, 1)
		Kit.esfera(s, 0.08, Vector3(0, 0.07, 0), Kit.mat("lona", Color("#d8c49c")), 0.9, 6)


## Torre de Vigia (o antigo Farol): uma torre de pedra velha com a fogueira de sinal acesa no alto, que
## vira ×2 no fim da volta. Ameias, uma bandeira rasgada e a escada de madeira.
static func _farol(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0.05, 0, -0.18), -1.0, 0)
	var pedra := Kit.mat("pedra_parede")
	Kit.cilindro(d, 0.4, 0.34, 0.12, Vector3.ZERO, Kit.mat("rocha"), 7)
	Kit.cilindro(d, 0.26, 0.22, 0.95, Vector3(0, 0.12, 0), pedra, 6)
	Kit.cilindro(d, 0.31, 0.31, 0.08, Vector3(0, 1.07, 0), pedra, 6)
	for k in 6:
		var a := k * TAU / 6.0
		Kit.caixa(d, Vector3(0.1, 0.1, 0.08), Vector3(cos(a) * 0.27, 1.15, sin(a) * 0.27), pedra, Vector3(0, -a, 0))
	# a fogueira de sinal no topo
	Kit.cilindro(d, 0.14, 0.16, 0.06, Vector3(0, 1.15, 0), Kit.cor(Color("#2b2430")), 6)
	Kit.chama(d, 0.22, 0.32, Vector3(0, 1.2, 0), 1.2)
	Kit.luz(d, Vector3(0, 1.4, 0), Color("#ffb260"), 1.4, 3.2)
	# janelas acesas e a porta
	var janela := Kit.luz_mat(Color("#ffc46b"), 2.4)
	Kit.caixa(d, Vector3(0.06, 0.1, 0.02), Vector3(0, 0.55, 0.22), janela)
	Kit.caixa(d, Vector3(0.06, 0.1, 0.02), Vector3(0, 0.82, 0.2), janela)
	Kit.caixa(d, Vector3(0.12, 0.2, 0.02), Vector3(0, 0.12, 0.25), Kit.mat("madeira_escura"))
	# a bandeira rasgada no mastro
	var mastro := Kit.dobra(r, Vector3(0.3, 0, -0.18), -1.0, 1)
	Kit.cilindro(mastro, 0.012, 0.012, 0.5, Vector3(0, 1.1, 0), Kit.mat("madeira_escura"), 4)
	Kit.caixa(mastro, Vector3(0.18, 0.1, 0.01), Vector3(0.1, 1.45, 0), Kit.cor(Color("#6a2028")))
	_pedra(r, Vector3(-0.6, 0, 0.35), 0.12, 1)
	_pedra(r, Vector3(0.62, 0, 0.3), 0.1, 1)


static func _guilda(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.2), -1.0, 0)
	Kit.caixa(d, Vector3(0.9, 0.5, 0.55), Vector3.ZERO, Kit.mat("pedra_parede"))
	Kit.telhado(d, Vector3(1.0, 0.32, 0.65), Vector3(0, 0.5, 0), Kit.mat("telhado", Color(0.7, 0.75, 1.0)))
	Kit.caixa(d, Vector3(0.18, 0.28, 0.02), Vector3(0, 0, 0.28), Kit.mat("madeira_escura"))
	# o mapa grande pendurado na fachada
	Kit.caixa(d, Vector3(0.5, 0.22, 0.015), Vector3(0, 0.3, 0.285), Kit.mat("lona", Color("#e8d8a8")))
	Kit.caixa(d, Vector3(0.12, 0.08, 0.017), Vector3(-0.1, 0.36, 0.287), Kit.cor(Color("#3f7fd0")))
	Kit.caixa(d, Vector3(0.1, 0.06, 0.017), Vector3(0.12, 0.33, 0.287), Kit.cor(Color("#5f9e3c")))
	# a esfera armilar no telhado
	var g := Gira.new()
	g.velocidade = 0.5
	g.position = Vector3(0, 0.92, 0)
	d.add_child(g)
	Kit.toro(g, 0.1, 0.12, Vector3.ZERO, Kit.cor(Color("#e8b84a")), Vector3(PI * 0.5, 0, 0))
	Kit.toro(g, 0.1, 0.12, Vector3.ZERO, Kit.cor(Color("#e8b84a")), Vector3(0, 0, PI * 0.5))
	Kit.esfera(g, 0.05, Vector3.ZERO, Kit.cor(Color("#3f7fd0")), 1.0, 6)
	_lampiao(r, Vector3(-0.6, 0, 0.4))
	_lampiao(r, Vector3(0.6, 0, 0.4))


# ======================================================================
# Covis
# ======================================================================

## Boca de caverna de pedra (Covil de Lobos, Dragão): blocos em arco virados para a estrada.
static func _caverna(pai: Node3D, pos: Vector3, tam: float, cor_dentro: Color, olhos: Color, ordem := 0) -> Node3D:
	var d := Kit.dobra(pai, pos, -1.0, ordem)
	var rocha := Kit.mat("rocha")
	Kit.esfera(d, 0.62 * tam, Vector3(0, 0.05, -0.1 * tam), rocha, 0.85, 7)
	Kit.esfera(d, 0.32 * tam, Vector3(-0.42 * tam, 0.05, 0.05), rocha, 0.9, 6)
	Kit.esfera(d, 0.28 * tam, Vector3(0.44 * tam, 0.02, 0.08), rocha, 0.9, 6)
	var boca := Kit.cor(cor_dentro)
	Kit.caixa(d, Vector3(0.34 * tam, 0.34 * tam, 0.02), Vector3(0, 0, 0.47 * tam), boca)
	Kit.esfera(d, 0.17 * tam, Vector3(0, 0.34 * tam, 0.462 * tam), boca, 0.6, 6)
	if olhos.a > 0.0:
		var ol := Kit.luz_mat(olhos, 4.0)
		for x in [-0.06, 0.06]:
			Kit.caixa(d, Vector3(0.035, 0.025, 0.02), Vector3(x * tam, 0.19 * tam, 0.485 * tam), ol)
	return d


static func _goblins(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(-0.1, 0, -0.15), -1.0, 0)
	Kit.cone(d, 0.5, 0.75, Vector3.ZERO, Kit.mat("palha", Color(0.75, 0.7, 0.55)), 7)
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		Kit.cilindro(d, 0.02, 0.01, 0.9, Vector3(cos(a) * 0.1, 0.35, sin(a) * 0.1), Kit.mat("madeira"), 3,
			Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
	Kit.caixa(d, Vector3(0.2, 0.24, 0.02), Vector3(0, 0, 0.42), Kit.cor(Color("#140d10")))
	var ol := Kit.luz_mat(Color("#c8f04a"), 4.0)
	for x in [-0.04, 0.04]:
		Kit.caixa(d, Vector3(0.025, 0.02, 0.02), Vector3(x, 0.15, 0.435), ol)
	var b := Kit.dobra(r, Vector3(0.55, 0, 0.1), 1.0, 1)
	Kit.cilindro(b, 0.015, 0.015, 0.6, Vector3.ZERO, Kit.mat("madeira_escura"), 3)
	Kit.caixa(b, Vector3(0.16, 0.16, 0.01), Vector3(0.08, 0.42, 0), Kit.cor(Color("#5a7a2a")))
	_tocha(r, Vector3(-0.6, 0, 0.42))
	_pedra(r, Vector3(0.75, 0, 0.45), 0.07, 2)


static func _lobos(r: Node3D) -> void:
	_caverna(r, Vector3(0, 0, -0.15), 1.0, Color("#0e0a10"), Color("#ff4030"))
	# ossos na entrada
	var o := Kit.dobra(r, Vector3(0.0, 0, 0.42), 1.0, 1)
	var osso := Kit.cor(Color("#e8e0cc"))
	Kit.caixa(o, Vector3(0.14, 0.02, 0.025), Vector3(-0.15, 0, 0), osso, Vector3(0, 0.5, 0))
	Kit.caixa(o, Vector3(0.12, 0.02, 0.025), Vector3(0.18, 0, 0.05), osso, Vector3(0, -0.8, 0))
	_pinheiro(r, Vector3(-0.8, 0, -0.45), 0.8, 2, -1.0, 0.5)
	_pinheiro(r, Vector3(0.82, 0, -0.4), 0.9, 2, -1.0, 1.7)


static func _cripta(r: Node3D) -> void:
	var pedra := Kit.mat("pedra_parede", Color(0.8, 0.82, 0.9))
	var d := Kit.dobra(r, Vector3(0, 0, -0.25), -1.0, 0)
	Kit.caixa(d, Vector3(0.62, 0.5, 0.48), Vector3.ZERO, pedra)
	Kit.telhado(d, Vector3(0.7, 0.24, 0.56), Vector3(0, 0.5, 0), pedra)
	Kit.caixa(d, Vector3(0.22, 0.32, 0.02), Vector3(0, 0, 0.245), Kit.cor(Color("#0e0a10")))
	Kit.caixa(d, Vector3(0.08, 0.08, 0.02), Vector3(0, 0.4, 0.245), Kit.luz_mat(Color("#7fe8d8"), 3.0))
	for k in 3:
		var t := Kit.dobra(r, Vector3(-0.6 + k * 0.6, 0, 0.32), 1.0, 1 + k)
		Kit.caixa(t, Vector3(0.14, 0.2, 0.05), Vector3.ZERO, pedra, Vector3(0, 0, (k - 1) * 0.12))
	Kit.luz(r, Vector3(0, 0.4, 0.1), Color("#7fe8d8"), 0.4, 1.4)


static func _harpias(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.15), -1.0, 0)
	var rocha := Kit.mat("rocha")
	Kit.cilindro(d, 0.32, 0.2, 0.7, Vector3.ZERO, rocha, 6)
	Kit.cilindro(d, 0.22, 0.26, 0.3, Vector3(0, 0.7, 0), rocha, 6)
	Kit.toro(d, 0.12, 0.27, Vector3(0, 1.04, 0), Kit.mat("palha", Color(0.65, 0.55, 0.45)))
	for k in 3:
		Kit.esfera(d, 0.05, Vector3(-0.06 + k * 0.06, 1.08, 0.02), Kit.cor(Color("#e8dcc0")), 1.2, 5)
	_pedra(r, Vector3(-0.55, 0, 0.3), 0.12, 1)
	_pedra(r, Vector3(0.6, 0, 0.35), 0.1, 1)


static func _mimico(r: Node3D) -> void:
	_caverna(r, Vector3(0, 0, -0.25), 0.85, Color("#0e0a10"), Color(0, 0, 0, 0))
	var d := Kit.dobra(r, Vector3(0, 0, 0.25), 1.0, 1)
	Kit.caixa(d, Vector3(0.36, 0.2, 0.24), Vector3.ZERO, Kit.mat("madeira"))
	Kit.caixa(d, Vector3(0.38, 0.1, 0.26), Vector3(0, 0.26, -0.06), Kit.mat("madeira"), Vector3(-0.5, 0, 0))
	var dente := Kit.cor(Color("#f2ead6"))
	for k in 5:
		Kit.caixa(d, Vector3(0.03, 0.05, 0.02), Vector3(-0.12 + k * 0.06, 0.2, 0.11), dente)
	Kit.caixa(d, Vector3(0.06, 0.06, 0.02), Vector3(0, 0.08, 0.125), Kit.cor(Color("#e8b84a")))
	Kit.esfera(d, 0.05, Vector3(0, 0.2, -0.02), Kit.luz_mat(Color("#c8402e"), 2.0), 0.4, 5)


static func _dragao(r: Node3D) -> void:
	_caverna(r, Vector3(0, 0, -0.2), 1.2, Color("#ff7a1a"), Color("#fff0a0"))
	var ouro := Kit.cor(Color("#e8b84a"), 0.4)
	var d := Kit.dobra(r, Vector3(0.55, 0, 0.3), 1.0, 1)
	Kit.esfera(d, 0.16, Vector3(0, 0.02, 0), ouro, 0.5, 7)
	Kit.luz(r, Vector3(0, 0.25, 0.45), Color("#ff7a1a"), 1.0, 2.0)
	_tocha(r, Vector3(-0.62, 0, 0.42))


# ======================================================================
# Maravilhas
# ======================================================================

static func _fonte(r: Node3D) -> void:
	var pedra := Kit.mat("estrada_real")
	var d := Kit.dobra(r, Vector3(0, 0, -0.05), -1.0, 0)
	Kit.cilindro(d, 0.5, 0.5, 0.12, Vector3.ZERO, pedra, 10)
	Kit.cilindro(d, 0.42, 0.42, 0.02, Vector3(0, 0.1, 0), Kit.agua(Color(1.0, 1.1, 1.2), Vector2(0.02, 0.02)), 10)
	Kit.cilindro(d, 0.08, 0.06, 0.45, Vector3(0, 0.12, 0), pedra, 6)
	Kit.cilindro(d, 0.18, 0.18, 0.04, Vector3(0, 0.38, 0), pedra, 8)
	var e := Kit.dobra(r, Vector3(0, 0.57, -0.05), -1.0, 1)
	Kit.cilindro(e, 0.11, 0.11, 0.025, Vector3.ZERO, Kit.cor(Color("#e8b84a"), 0.4), 10, Vector3(PI * 0.5, 0, 0))
	Kit.luz(r, Vector3(0, 0.5, 0.2), Color("#ffe1a0"), 0.5, 1.6)
	_lampiao(r, Vector3(-0.72, 0, 0.35), 2)
	_lampiao(r, Vector3(0.72, 0, 0.35), 2)


static func _fadas(r: Node3D) -> void:
	var brilho := Kit.luz_mat(Color("#d8a8ff"), 3.0)
	var chapeu := Kit.cor(Color("#b05ad0"))
	for k in 9:
		var a := k * TAU / 9.0
		var d := Kit.dobra(r, Vector3(cos(a) * 0.5, 0, -0.05 + sin(a) * 0.45), 1.0, k % 3)
		Kit.cilindro(d, 0.02, 0.02, 0.09, Vector3.ZERO, Kit.cor(Color("#efe4cc")), 4)
		Kit.esfera(d, 0.06, Vector3(0, 0.1, 0), chapeu, 0.5, 6)
	for k in 5:
		var a := k * TAU / 5.0 + 0.6
		var d := Kit.dobra(r, Vector3(cos(a) * 0.22, 0.25 + 0.08 * (k % 2), -0.05 + sin(a) * 0.2), 1.0, 3)
		Kit.caixa(d, Vector3(0.03, 0.03, 0.03), Vector3.ZERO, brilho)
	Kit.luz(r, Vector3(0, 0.3, 0), Color("#d8a8ff"), 0.6, 1.6)


static func _estatua(r: Node3D) -> void:
	var pedra := Kit.mat("pedra_parede", Color(0.9, 0.9, 0.95))
	var d := Kit.dobra(r, Vector3(0, 0, -0.1), -1.0, 0)
	Kit.caixa(d, Vector3(0.42, 0.22, 0.42), Vector3.ZERO, pedra)
	Kit.caixa(d, Vector3(0.34, 0.06, 0.34), Vector3(0, 0.22, 0), pedra)
	var bronze := Kit.cor(Color("#5f8a7a"), 0.6)
	Kit.cilindro(d, 0.13, 0.08, 0.42, Vector3(0, 0.28, 0), bronze, 6)
	Kit.esfera(d, 0.075, Vector3(0, 0.78, 0), bronze, 1.0, 6)
	Kit.cilindro(d, 0.015, 0.015, 0.55, Vector3(0.14, 0.28, 0.03), bronze, 4, Vector3(0, 0, -0.15))
	Kit.caixa(d, Vector3(0.12, 0.14, 0.03), Vector3(-0.1, 0.4, 0.06), bronze)
	for x in [-0.7, 0.7]:
		_arbusto(r, Vector3(x, 0, 0.3), 0.12)
	Kit.luz(r, Vector3(0, 0.5, 0.4), Color("#ffe1a0"), 0.35, 1.4)


## Ponte Espectral (o antigo Arco-Íris): uma ponte de pedra quebrada que se completa com tábuas de luz
## fantasma (azul-esverdeada) sobre a Bruma, ligando a casa à oposta.
static func _ponte(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.1), -1.0, 0)
	var pedra := Kit.mat("pedra_parede")
	# os pilares e o começo do arco de pedra
	for x in [-0.7, 0.7]:
		Kit.caixa(d, Vector3(0.2, 0.42, 0.34), Vector3(x, 0, 0), pedra)
	Kit.caixa(d, Vector3(0.36, 0.08, 0.34), Vector3(-0.52, 0.42, 0), pedra, Vector3(0, 0, -0.25))
	# o meio é de luz: tábuas fantasmas e um brilho frio
	var fantasma := Kit.luz_mat(Color(0.55, 1.0, 0.9, 0.55), 1.8)
	fantasma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for k in 6:
		var x := -0.32 + k * 0.13
		var y := 0.5 + sin((x + 0.7) / 1.4 * PI) * 0.1
		var t := Kit.caixa(d, Vector3(0.1, 0.025, 0.32), Vector3(x, y, 0), fantasma)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Kit.luz(r, Vector3(0.1, 0.6, 0.1), Color("#8ff0d8"), 0.6, 1.8)


## Relógio Lunar (o antigo Relógio de Sol): um mostrador de pedra com as fases da lua em prata e um
## ponteiro de ferro; a lua cheia brilha frio no meio.
static func _relogio(r: Node3D) -> void:
	var pedra := Kit.mat("pedra_parede")
	var d := Kit.dobra(r, Vector3(0, 0, -0.05), -1.0, 0)
	Kit.cilindro(d, 0.22, 0.26, 0.3, Vector3.ZERO, pedra, 8)
	Kit.cilindro(d, 0.4, 0.4, 0.05, Vector3(0, 0.3, 0), Kit.cor(Color("#4a5058")), 12)
	var prata := Kit.luz_mat(Color("#c8d8f0"), 1.2)
	for k in 8:
		var a := k * TAU / 8.0
		var p := Vector3(cos(a) * 0.31, 0.36, sin(a) * 0.31)
		Kit.esfera(d, 0.035, p, prata, 0.4, 5)
		if k % 2 == 1:
			Kit.esfera(d, 0.03, p + Vector3(0.015, 0.01, 0), Kit.cor(Color("#4a5058")), 0.4, 5)
	Kit.esfera(d, 0.08, Vector3(0, 0.37, 0), Kit.luz_mat(Color("#e0ecff"), 2.2), 0.4, 8)
	Kit.caixa(d, Vector3(0.02, 0.2, 0.22), Vector3(0, 0.35, 0), Kit.cor(Color("#2b2430"), 0.5), Vector3(0.6, 0, 0))
	Kit.luz(r, Vector3(0, 0.6, 0.1), Color("#b8d0ff"), 0.5, 1.6)
	for x in [-0.72, 0.72]:
		_arbusto(r, Vector3(x, 0, -0.35), 0.13)


static func _obelisco(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.15), -1.0, 0)
	var pedra := Kit.mat("rocha", Color(0.85, 0.85, 1.05))
	Kit.caixa(d, Vector3(0.36, 0.1, 0.36), Vector3.ZERO, pedra)
	Kit.cilindro(d, 0.13, 0.07, 1.05, Vector3(0, 0.1, 0), pedra, 4, Vector3(0, PI * 0.25, 0))
	Kit.cone(d, 0.07, 0.12, Vector3(0, 1.15, 0), pedra, 4, Vector3(0, PI * 0.25, 0))
	var runa := Kit.luz_mat(Color("#8fd8ff"), 3.0)
	for k in 4:
		Kit.caixa(d, Vector3(0.04, 0.04, 0.015), Vector3(0, 0.3 + k * 0.2, 0.1 - k * 0.012), runa)
	var e := Gira.new()
	e.velocidade = 1.2
	e.position = Vector3(0, 1.45, 0)
	d.add_child(e)
	Kit.caixa(e, Vector3(0.08, 0.08, 0.08), Vector3.ZERO, Kit.luz_mat(Color("#fff0a8"), 4.0), Vector3(0.6, 0, 0.6))
	Kit.luz(r, Vector3(0, 1.2, 0.1), Color("#8fd8ff"), 0.5, 2.0)


static func _arvore_mundo(r: Node3D) -> void:
	var d := Kit.dobra(r, Vector3(0, 0, -0.15), -1.0, 0)
	var casca := Kit.mat("casca")
	Kit.cilindro(d, 0.24, 0.14, 0.95, Vector3.ZERO, casca, 7)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Kit.cilindro(d, 0.07, 0.02, 0.4, Vector3(cos(a) * 0.18, 0, sin(a) * 0.18), casca, 4, Vector3(sin(a) * 1.1, 0, -cos(a) * 1.1))
	var copa := Kit.folha("folhas_claras", Color(0.95, 1.05, 1.0), 0.03, 0.22)
	Kit.esfera(d, 0.55, Vector3(0, 1.2, 0), copa, 0.8, 9)
	Kit.esfera(d, 0.36, Vector3(-0.42, 1.0, 0.05), copa, 0.8, 8)
	Kit.esfera(d, 0.38, Vector3(0.44, 1.05, -0.05), copa, 0.8, 8)
	var fruto := Kit.luz_mat(Color("#ffe9a8"), 3.0)
	for p in [Vector3(-0.25, 1.0, 0.42), Vector3(0.3, 1.25, 0.38), Vector3(0.05, 0.95, 0.5)]:
		Kit.esfera(d, 0.035, p, fruto, 1.0, 4)
	Kit.luz(r, Vector3(0, 1.0, 0.5), Color("#ffe9a8"), 0.5, 2.0)


# ======================================================================
# as cartas novas (Vinhedo, Ruínas Antigas, Acampamento, Poço dos Desejos)
# ======================================================================

## Vinhedo: fileiras de parreiras em estacas, com cachos roxos, e um lagar de madeira no fundo.
static func _vinhedo(r: Node3D) -> void:
	var folha := Kit.cor(Color("#3f6a34"))
	var uva := Kit.cor(Color("#5a2a6e"))
	var estaca := Kit.mat("madeira_escura")
	for k in 3:
		var z := -0.42 + k * 0.32
		var d := Kit.dobra(r, Vector3(0, 0, z), -1.0 if k < 2 else 1.0, k)
		Kit.caixa(d, Vector3(1.5, 0.012, 0.012), Vector3(0, 0.3, 0), estaca)
		for x in [-0.66, -0.22, 0.22, 0.66]:
			Kit.cilindro(d, 0.015, 0.015, 0.34, Vector3(x, 0, 0), estaca, 4)
		for x in [-0.44, 0.0, 0.44]:
			Kit.esfera(d, 0.11, Vector3(x, 0.24, 0), folha, 1.0, 5)
			Kit.esfera(d, 0.04, Vector3(x + 0.06, 0.17, 0.06), uva, 1.1, 4)
	var l := Kit.dobra(r, Vector3(0.74, 0, -0.5), -1.0, 3)
	Kit.cilindro(l, 0.14, 0.12, 0.2, Vector3.ZERO, Kit.mat("madeira"), 7)
	Kit.cilindro(l, 0.145, 0.145, 0.02, Vector3(0, 0.08, 0), Kit.cor(Color("#3a373e")), 7)


## Ruínas Antigas: colunas quebradas e um arco caído, com musgo e uma luz fria de Bruma no meio.
static func _ruinas(r: Node3D) -> void:
	var pedra := Kit.mat("pedra_parede")
	var musgo := Kit.cor(Color("#3d5a3a"))
	var alturas := [0.62, 0.38, 0.5, 0.24]
	var lugares := [Vector3(-0.6, 0, -0.35), Vector3(-0.2, 0, -0.45), Vector3(0.25, 0, -0.4), Vector3(0.62, 0, -0.3)]
	for k in 4:
		var d := Kit.dobra(r, lugares[k], -1.0, k)
		Kit.cilindro(d, 0.09, 0.1, float(alturas[k]), Vector3.ZERO, pedra, 6)
		Kit.caixa(d, Vector3(0.24, 0.05, 0.24), Vector3(0, 0.0, 0), pedra)
		Kit.esfera(d, 0.05, Vector3(0.05, float(alturas[k]) * 0.4, 0.08), musgo, 1.2, 4)
	var arco := Kit.dobra(r, Vector3(0.0, 0, 0.15), 1.0, 4)
	Kit.caixa(arco, Vector3(0.7, 0.1, 0.14), Vector3(0, 0.05, 0), pedra, Vector3(0, 0.25, 0.12))
	Kit.esfera(r, 0.05, Vector3(0.0, 0.28, -0.1), Kit.luz_mat(Color("#9fd8e8"), 1.6), 1.0, 4)


## Acampamento: duas tendas de lona, a fogueirinha acesa entre elas e um troféu de caça pendurado.
static func _acampamento(r: Node3D) -> void:
	var lona := Kit.mat("lona", Color(0.78, 0.7, 0.58))
	var lona2 := Kit.mat("lona", Color(0.6, 0.52, 0.44))
	for k in 2:
		var x := -0.5 + k * 1.0
		var d := Kit.dobra(r, Vector3(x, 0, -0.3), -1.0, k)
		Kit.cone(d, 0.34, 0.5, Vector3(0, 0.0, 0), lona if k == 0 else lona2, 4, Vector3(0, PI * 0.25, 0))
		Kit.caixa(d, Vector3(0.12, 0.2, 0.02), Vector3(0, 0.1, 0.25), Kit.cor(Color("#2a1e16")))
	var f := Kit.dobra(r, Vector3(0, 0, 0.12), 1.0, 2)
	for a in 5:
		var ang := TAU * float(a) / 5.0
		Kit.esfera(f, 0.04, Vector3(cos(ang) * 0.12, 0.02, sin(ang) * 0.12), Kit.mat("rocha"), 0.8, 4)
	Kit.cone(f, 0.07, 0.16, Vector3(0, 0.02, 0), Kit.luz_mat(Color("#ffb04a"), 3.0), 5)
	Kit.luz(f, Vector3(0, 0.2, 0), Color("#ffb260"), 0.7, 1.6)
	var t := Kit.dobra(r, Vector3(0.0, 0, -0.55), -1.0, 3)
	Kit.cilindro(t, 0.015, 0.015, 0.6, Vector3(0, 0, 0), Kit.mat("madeira_escura"), 4)
	Kit.esfera(t, 0.07, Vector3(0, 0.56, 0.02), Kit.cor(Color("#cfc8b4")), 0.9, 5)


## Poço dos Desejos: o poço de pedra com telhadinho, o balde e moedas brilhando no fundo d'água.
static func _poco(r: Node3D) -> void:
	var pedra := Kit.mat("pedra_parede")
	var d := Kit.dobra(r, Vector3(0, 0, -0.15), -1.0, 0)
	Kit.cilindro(d, 0.28, 0.3, 0.24, Vector3.ZERO, pedra, 8)
	Kit.cilindro(d, 0.22, 0.22, 0.02, Vector3(0, 0.2, 0), Kit.agua(Color.WHITE, Vector2(0.0, 0.03)), 8)
	for k in 3:
		Kit.cilindro(d, 0.03, 0.03, 0.01, Vector3(-0.08 + k * 0.08, 0.215, 0.04 * (k - 1)), Kit.luz_mat(Color("#ffd27a"), 2.0), 6)
	var t := Kit.dobra(r, Vector3(0, 0, -0.15), -1.0, 1)
	for x in [-0.27, 0.27]:
		Kit.cilindro(t, 0.025, 0.025, 0.62, Vector3(x, 0.0, 0), Kit.mat("madeira_escura"), 4)
	Kit.caixa(t, Vector3(0.7, 0.04, 0.5), Vector3(0, 0.64, 0), Kit.cor(Color("#6a2028")), Vector3(0.0, 0.0, 0.0))
	Kit.caixa(t, Vector3(0.56, 0.02, 0.02), Vector3(0, 0.48, 0), Kit.mat("madeira"))
	Kit.cilindro(t, 0.05, 0.045, 0.08, Vector3(0.1, 0.32, 0), Kit.mat("madeira"), 6)
	_pedra(r, Vector3(-0.6, 0, 0.3), 0.07, 2)
	_arbusto(r, Vector3(0.62, 0, 0.32), 0.12, 2)
