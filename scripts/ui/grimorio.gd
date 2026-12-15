class_name Grimorio
extends Control
## O Grimório: o livro escuro com todas as cartas e amuletos do jogo (sem montar baralho antes da jornada:
## é para conhecer e cobiçar). As cartas vêm por tipo (Terrenos, Povoados, Covis, Maravilhas, Feitiços),
## seis por página; as trancadas aparecem de costas (o verso escurecido) com o que falta para liberar; no
## fim, os amuletos.
## As setas (ou ← →) viram as páginas; Esc ou FECHAR volta para o menu.

signal fechou

const TAM := Vector2(1600, 860)
const POR_PAGINA := 6
const ESCALA_CARTA := 0.7
## As cartas que a demo tranca e o que libera cada uma (Jogo.progresso).
const TRANCAS := {
	"arena": ["arena_templo_moinho", "Vencer a\nEtapa 3"],
	"templo": ["arena_templo_moinho", "Vencer a\nEtapa 3"],
	"moinho": ["arena_templo_moinho", "Vencer a\nEtapa 3"],
	"dragao": ["dragao", "Vencer\n15 Covis"],
	"po_estrela": ["po_pacto", "Completar 3\nConstelações\ndiferentes"],
	"pacto": ["po_pacto", "Completar 3\nConstelações\ndiferentes"],
	"arvore": ["arvore", "Completar o\nBosque Antigo\n3 vezes"],
}

var _livro: Livro
var _folhas: Array[Dictionary] = []
var _abertas := 0 ## o índice da página da esquerda (sempre par)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.01, 0.02, 0.78)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_montar_folhas()
	var arte := ArteCartas.new()
	add_child(arte)
	arte.preparar(Cartas.CARTAS.keys())
	_livro = Livro.new(TAM)
	_livro.position = Vector2((1920 - TAM.x) * 0.5, 150)
	add_child(_livro)
	var titulo := Estilo.rotulo_sombra("GRIMÓRIO", Estilo.F_GRANDE, Livro.OURO, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 44)
	titulo.size = Vector2(1920, 70)
	add_child(titulo)
	var fechar := Estilo.botao("FECHAR", Estilo.F_NORMAL)
	fechar.position = Vector2(1640, 46)
	fechar.pressed.connect(_fechar)
	add_child(fechar)
	_montar_paginas()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_ESCAPE:
				_fechar()
			KEY_RIGHT:
				proxima()
			KEY_LEFT:
				anterior()
		get_viewport().set_input_as_handled()


func _fechar() -> void:
	fechou.emit()


func _montar_folhas() -> void:
	var tipos := [[Cartas.Tipo.TERRENO, "Terrenos"], [Cartas.Tipo.POVOADO, "Povoados"], [Cartas.Tipo.COVIL, "Covis"],
		[Cartas.Tipo.MARAVILHA, "Maravilhas"], [Cartas.Tipo.FEITICO, "Feitiços"]]
	for par in tipos:
		var ids: Array[String] = Cartas.ids_do_tipo(int(par[0]))
		var n := ids.size()
		var k := 0
		while k < n:
			_folhas.append({"titulo": String(par[1]), "cartas": ids.slice(k, mini(k + POR_PAGINA, n))})
			k += POR_PAGINA
	var amuletos: Array = Cartas.AMULETOS.keys()
	var a := 0
	while a < amuletos.size():
		_folhas.append({"titulo": "Amuletos", "amuletos": amuletos.slice(a, mini(a + 6, amuletos.size()))})
		a += 6
	if _folhas.size() % 2 == 1:
		_folhas.append({"titulo": "", "fim": true})


func proxima() -> void:
	if _abertas + 2 < _folhas.size():
		_abertas += 2
		_livro.virar(_montar_paginas)


func anterior() -> void:
	if _abertas >= 2:
		_abertas -= 2
		_livro.virar(_montar_paginas, true)


func _montar_paginas() -> void:
	_pagina(_livro.esquerda, _folhas[_abertas], _abertas, true)
	if _abertas + 1 < _folhas.size():
		_pagina(_livro.direita, _folhas[_abertas + 1], _abertas + 1, false)


func _pagina(v: VBoxContainer, folha: Dictionary, numero: int, da_esquerda: bool) -> void:
	v.add_child(Livro.titulo(String(folha["titulo"]), Estilo.F_NORMAL))
	v.add_child(Livro.filete())
	if folha.has("cartas"):
		var grade := GridContainer.new()
		grade.columns = 3
		grade.add_theme_constant_override("h_separation", 26)
		grade.add_theme_constant_override("v_separation", 8)
		grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for cid in folha["cartas"]:
			grade.add_child(_carta(String(cid)))
		v.add_child(grade)
	elif folha.has("amuletos"):
		for aid in folha["amuletos"]:
			v.add_child(_amuleto(String(aid)))
	else:
		v.add_child(Livro.texto("A estrada continua no jogo completo.", Estilo.F_PEQUENA, Livro.OSSO_SUAVE, true))
	var mola := Control.new()
	mola.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(mola)
	# rodapé: a seta e o número da página
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 12)
	if da_esquerda:
		var ant := Estilo.botao("◀", Estilo.F_PEQUENA)
		ant.disabled = _abertas == 0
		ant.pressed.connect(anterior)
		pe.add_child(ant)
	var meio := Control.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(meio)
	pe.add_child(Estilo.rotulo("— %d —" % (numero + 1), Estilo.F_PEQUENA, Livro.OSSO_SUAVE))
	var meio2 := Control.new()
	meio2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(meio2)
	if not da_esquerda:
		var prox := Estilo.botao("▶", Estilo.F_PEQUENA)
		prox.disabled = _abertas + 2 >= _folhas.size()
		prox.pressed.connect(proxima)
		pe.add_child(prox)
	v.add_child(pe)


func _trancada(cid: String) -> bool:
	if not TRANCAS.has(cid):
		return false
	return not bool(Jogo.progresso.get(String(TRANCAS[cid][0]), false))


## Uma carta do grimório: de frente, ou em silhueta com o que libera (as trancadas).
func _carta(cid: String) -> Control:
	var caixa := Control.new()
	caixa.custom_minimum_size = CartaVisual.TAM * ESCALA_CARTA + Vector2(0, 6)
	caixa.mouse_filter = Control.MOUSE_FILTER_PASS
	var cv := CartaVisual.new()
	cv.configurar(cid)
	cv.arrastavel = false
	cv.flutuar = false
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.scale = Vector2.ONE * ESCALA_CARTA
	cv.pivot_offset = Vector2.ZERO
	caixa.add_child(cv)
	if _trancada(cid):
		cv.virada = true
		cv.modulate = Color(0.42, 0.38, 0.44)
		var aviso := Estilo.rotulo_sombra("TRANCADA\n\n" + String(TRANCAS[cid][1]), Estilo.F_PEQUENA, Estilo.PERGAMINHO, false)
		aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		aviso.position = Vector2(0, 0)
		aviso.size = CartaVisual.TAM * ESCALA_CARTA
		caixa.add_child(aviso)
		caixa.tooltip_text = "CARTA TRANCADA\n" + String(TRANCAS[cid][1]).replace("\n", " ")
	else:
		var d := Cartas.dados(cid)
		caixa.tooltip_text = "%s  (%s, %s)\n%s" % [Cartas.nome(cid).to_upper(), Cartas.NOME_TIPO[Cartas.tipo(cid)],
			Cartas.NOME_RARIDADE[Cartas.raridade(cid)], String(d.get("regra", d.get("texto", "")))]
	return caixa


func _amuleto(aid: String) -> Control:
	var d: Dictionary = Cartas.AMULETOS[aid]
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	var quadro := PanelContainer.new()
	quadro.add_theme_stylebox_override("panel", Estilo.kit("placa_simples", 4))
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.add_child(Estilo.icone("amuleto_" + aid, 72))
	linha.add_child(quadro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Estilo.rotulo(String(d["nome"]), Estilo.F_PEQUENA, Livro.OURO, true))
	v.add_child(Livro.texto(String(d["texto"]), Estilo.F_PEQUENA, Livro.OSSO))
	linha.add_child(v)
	return linha
