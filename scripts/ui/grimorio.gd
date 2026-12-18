class_name Grimorio
extends Control
## O Grimório: o livro negro com tudo o que existe na estrada (cartas e amuletos), para conhecer e cobiçar.
## Feito como os compêndios dos jogos (o Diário do Caçador de Hollow Knight, o bestiário de The Witcher, a
## biblioteca de cartas de Slay the Spire): um capítulo por tipo, com um marcador de couro na borda do livro
## para cada um; a página da esquerda é o índice do capítulo (as ilustrações em molduras de ouro; as trancadas
## em silhueta, com cadeado) e a da direita é a prancha da escolhida: a carta grande, o número, o nome, o tipo
## e a raridade, os números, a regra e uma linha de lenda.
## Tudo em pixel de 3 px: capa de couro negro com cantoneiras de ferro e filete de ouro, o corte dourado das
## folhas, páginas de velino escuro com a sombra da lombada e a fita de marcador.
## Teclado: ← → ↑ ↓ escolhem, Q/E trocam de capítulo (vira a página), Esc fecha.

signal fechou

const CAPA := Rect2(90, 102, 1740, 918)
const PAG_ESQ := Rect2(135, 138, 825, 846)
const PAG_DIR := Rect2(960, 138, 825, 846)
const MIOLO_ESQ := Rect2(195, 178, 720, 772)
const MIOLO_DIR := Rect2(1005, 178, 720, 772)
const COLUNAS := 3
const MINI := Vector2(204, 152) ## a moldura (204x108) e o nome embaixo
const MOLDURA_MINI := Vector2(204, 108)
const VAO := Vector2(26, 8)
const ESCALA_CARTA := 1.5 ## a carta desenha em pixel de 2 px: 1,5x dá o pixel de 3 px da interface
const ABA := Vector2(54, 90)
const ABA_Y := 196.0
const ABA_PASSO := 102.0

const OSSO := Color("#d8cbab")
const OSSO_SUAVE := Color("#9a8d72")
const OURO := Color("#e0b864")
const OURO_ESCURO := Color("#8a6a2c")
const LENDA_COR := Color("#b9a27a")

## As cartas que a demo tranca e o que libera cada uma (Jogo.progresso).
const TRANCAS := {
	"arena": ["arena_templo_moinho", "Vencer a Etapa 3"],
	"templo": ["arena_templo_moinho", "Vencer a Etapa 3"],
	"moinho": ["arena_templo_moinho", "Vencer a Etapa 3"],
	"dragao": ["dragao", "Vencer 15 Covis"],
	"po_estrela": ["po_pacto", "Completar 3 Constelações diferentes"],
	"pacto": ["po_pacto", "Completar 3 Constelações diferentes"],
	"arvore": ["arvore", "Completar o Bosque Antigo 3 vezes"],
}

## Os capítulos (tipo -1: os amuletos).
const CAPITULOS := [
	{"titulo": "Terrenos", "tipo": 0, "icone": "t_terreno", "cor": Color("#4f7f34"),
		"texto": "A terra que a caravana atravessa. Dão Brilho e mudam com os vizinhos."},
	{"titulo": "Povoados", "tipo": 1, "icone": "t_povoado", "cor": Color("#a8702a"),
		"texto": "Onde ainda há gente acordada. Dão Fervor e ajudam na viagem."},
	{"titulo": "Covis", "tipo": 2, "icone": "t_covil", "cor": Color("#9a3426"),
		"texto": "Monstros na beira da estrada. Apare os golpes para vencer e ganhar mais."},
	{"titulo": "Maravilhas", "tipo": 3, "icone": "t_maravilha", "cor": Color("#6e4598"),
		"texto": "Coisas raras e antigas que dobram as regras da estrada."},
	{"titulo": "Feitiços", "tipo": 4, "icone": "t_feitico", "cor": Color("#335f9a"),
		"texto": "Lançados da mão, antes da caravana partir. Não ocupam casa."},
	{"titulo": "Amuletos", "tipo": -1, "icone": "lanterna", "cor": Color("#7d6422"),
		"texto": "Comprados na Feira. Ficam com a caravana a jornada inteira."},
]

## Uma linha de lenda para cada coisa da estrada.
const LENDAS := {
	"floresta": "Pinheiros velhos guardam a estrada. Juntos, brilham mais.",
	"trigo": "Cada passagem da caravana deixa a colheita mais dourada.",
	"rio": "A água fria corre para Lume e leva o fervor junto.",
	"montanha": "Pedra que brilha alto, mas pesa no coração de quem passa.",
	"colina": "O vento da colina empurra a caravana para a frente.",
	"cogumelos": "Brotam no escuro e acendem um pouco a cada volta.",
	"pantano": "Lama, névoa e coisas que não deviam se mexer.",
	"girassois": "Papoulas vermelhas que só abrem perto do trigo.",
	"lago": "O lago devolve o que a estrada levou.",
	"vinhedo": "O vinho da vila esquenta mais que qualquer fogueira.",
	"ruinas": "O que a Bruma comeu ainda brilha por baixo das pedras.",
	"acampamento": "Depois da caçada, a canção mais alta da estrada.",
	"poco": "Uma moeda no fundo, um desejo na volta.",
	"vila": "Gente teimosa que ainda acende as janelas na Bruma.",
	"taverna": "Um copo, uma canção e um escudo a mais para a viagem.",
	"mercado": "Tudo se vende na beira da estrada, até coragem.",
	"arena": "Lutadores apostam a vida para aquecer a multidão.",
	"templo": "Os sinos repetem a última prece da estrada.",
	"moinho": "As pás giram com o vento e moem a luz do trigo.",
	"farol": "Do alto da torre, a última casa nunca fica no escuro.",
	"guilda": "Cartógrafos que desenham a estrada antes dela existir.",
	"goblins": "Pequenos, rápidos e sempre de olho no ouro.",
	"lobos": "A matilha caça em bando e nunca desiste.",
	"cripta": "Os mortos levantam quando a lanterna passa.",
	"harpias": "Gritam do alto e mergulham sem aviso.",
	"mimico": "O baú mais bonito da estrada tem dentes.",
	"dragao": "Dorme sobre brasas. Acordá-lo custa caro.",
	"fonte": "Uma moeda na água e a sorte muda de lado.",
	"fadas": "Quem pisa no círculo dança até o amanhecer.",
	"estatua": "O viajante de pedra aponta sempre o mesmo caminho.",
	"ponte": "Uma ponte que só existe enquanto alguém acredita nela.",
	"relogio": "Conta as horas pela lua, nunca pelo sol.",
	"obelisco": "As estrelas descem pela pedra quando a noite é longa.",
	"arvore": "Suas raízes seguram o mundo. Seus galhos, o céu.",
	"atalho": "Todo mapa tem um caminho que ninguém desenhou.",
	"chuva": "Chuva mansa que acorda os campos de trigo.",
	"desbravar": "Luz bastante para tomar a terra de volta da Bruma.",
	"recrutamento": "Mãos a mais na estrada, escudos a mais na noite.",
	"queimada": "Fogo que limpa o caminho e deixa cinza fértil.",
	"eco": "A estrada lembra e repete o que viu.",
	"douracao": "Um toque de ouro que a Bruma não apaga.",
	"encanto": "Palavras antigas, sussurradas sobre a carta.",
	"po_estrela": "Poeira de estrela caída, guardada num frasco.",
	"pacto": "A Bruma dá. A Bruma cobra.",
	"bussola": "A agulha aponta para onde a estrada ainda não foi.",
	"lanterna_eterna": "Uma chama que nem a Bruma consegue apagar.",
	"mapa": "Metade de um mapa. A outra metade é a estrada.",
	"broquel": "Pequeno, amassado e sempre no lugar certo.",
	"bota": "Sete léguas num passo, se o passo for decidido.",
	"dado": "Contrabandista não joga dado. Escolhe o número.",
	"cantil": "Água de uma fonte que ninguém mais acha.",
	"moeda": "Cara ou coroa: a estrada sempre cobra.",
	"tambor": "Marca o passo da caravana noite adentro.",
	"sino": "Toca sozinho quando as estrelas se alinham.",
	"coroa": "De um rei que mendigava ouro e guardava tudo.",
	"coracao": "Caiu do céu ainda quente e nunca esfriou.",
}

var _cap := 0
var _sel := 0
var _ids: Array[String] = []
var _livro: LivroNegro
var _esq: Control
var _dir: Control
var _minis: Array[Miniatura] = []
var _virando := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.01, 0.01, 0.02, 0.8)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var arte := ArteCartas.new()
	add_child(arte)
	arte.preparar(Cartas.CARTAS.keys())
	_livro = LivroNegro.new()
	_livro.grimorio = self
	add_child(_livro)
	for k in CAPITULOS.size():
		var aba := Button.new()
		aba.flat = true
		aba.focus_mode = Control.FOCUS_NONE
		for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
			aba.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		aba.position = Vector2(CAPA.end.x - 6, ABA_Y + k * ABA_PASSO)
		aba.size = ABA + Vector2(12, 0)
		aba.tooltip_text = String(CAPITULOS[k]["titulo"])
		aba.mouse_entered.connect(func() -> void:
			_livro.aba_sobre = k
			_livro.queue_redraw())
		aba.mouse_exited.connect(func() -> void:
			_livro.aba_sobre = -1
			_livro.queue_redraw())
		aba.pressed.connect(_ir_capitulo.bind(k))
		add_child(aba)
	_esq = _miolo(MIOLO_ESQ)
	_dir = _miolo(MIOLO_DIR)
	var titulo := Estilo.rotulo_sombra("GRIMÓRIO", Estilo.F_GRANDE, OURO, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 24)
	titulo.size = Vector2(1920, 70)
	add_child(titulo)
	var fechar := Estilo.botao("FECHAR", Estilo.F_NORMAL)
	fechar.position = Vector2(1656, 26)
	fechar.pressed.connect(_fechar)
	add_child(fechar)
	var dica := Estilo.rotulo("← → escolher   ·   Q E ou os marcadores: capítulos   ·   Esc: fechar", Estilo.F_PEQUENA,
		OSSO_SUAVE)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dica.position = Vector2(1000, 1036)
	dica.size = Vector2(890, 30)
	add_child(dica)
	_abrir_capitulo(0)
	_montar()


func _miolo(r: Rect2) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match (event as InputEventKey).keycode:
		KEY_ESCAPE:
			_fechar()
		KEY_RIGHT:
			_mover(1)
		KEY_LEFT:
			_mover(-1)
		KEY_DOWN:
			_mover(COLUNAS, false)
		KEY_UP:
			_mover(-COLUNAS, false)
		KEY_E, KEY_PAGEDOWN:
			proxima()
		KEY_Q, KEY_PAGEUP:
			anterior()
		_:
			return
	get_viewport().set_input_as_handled()


func _fechar() -> void:
	fechou.emit()


## Próximo capítulo (vira a página).
func proxima() -> void:
	_ir_capitulo(posmod(_cap + 1, CAPITULOS.size()))


func anterior() -> void:
	_ir_capitulo(posmod(_cap - 1, CAPITULOS.size()))


func _ir_capitulo(k: int, sel := 0) -> void:
	if k == _cap or _virando:
		return
	var para_tras := k < _cap
	_virar(func() -> void:
		_abrir_capitulo(k, sel)
		_montar(false), para_tras)


func _abrir_capitulo(k: int, sel := 0) -> void:
	_cap = k
	var tipo: int = CAPITULOS[k]["tipo"]
	_ids.clear()
	if tipo < 0:
		for a in Cartas.AMULETOS:
			_ids.append(String(a))
	else:
		_ids = Cartas.ids_do_tipo(tipo)
	_sel = clampi(sel if sel >= 0 else _ids.size() - 1, 0, _ids.size() - 1)
	var achadas := 0
	for id in _ids:
		if not _trancada(id):
			achadas += 1
	_livro.capitulo = k
	_livro.rodape_esq = "%d de %d descobertas" % [achadas, _ids.size()]
	_livro.rodape_dir = _romano(k * 2 + 2)
	_livro.queue_redraw()


## ← →: a vizinha (no fim do capítulo, passa para o próximo); ↑ ↓: a de cima ou de baixo.
func _mover(passo: int, atravessa := true) -> void:
	if _virando:
		return
	var n := _sel + passo
	if n >= _ids.size():
		if atravessa:
			_ir_capitulo(posmod(_cap + 1, CAPITULOS.size()), 0)
		return
	if n < 0:
		if atravessa:
			_ir_capitulo(posmod(_cap - 1, CAPITULOS.size()), -1)
		return
	escolher(n)


func escolher(i: int) -> void:
	if i == _sel or i < 0 or i >= _ids.size():
		return
	_sel = i
	Som.efeito("ui_passa")
	for m in _minis:
		m.escolhida = m.indice == _sel
		m.queue_redraw()
	_montar_prancha(true)


func _montar(animar := false) -> void:
	_montar_indice()
	_montar_prancha(animar)


func _trancada(id: String) -> bool:
	if not TRANCAS.has(id):
		return false
	return not bool(Jogo.progresso.get(String(TRANCAS[id][0]), false))


func _amuletos() -> bool:
	return int(CAPITULOS[_cap]["tipo"]) < 0


# ======================================================================
# a página da esquerda: o índice do capítulo
# ======================================================================

func _montar_indice() -> void:
	for c in _esq.get_children():
		c.queue_free()
	_minis.clear()
	var cap: Dictionary = CAPITULOS[_cap]
	var titulo := Estilo.rotulo_sombra(String(cap["titulo"]).to_upper(), Estilo.F_MEDIA, OURO, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 22)
	titulo.size = Vector2(MIOLO_ESQ.size.x, 50)
	_esq.add_child(titulo)
	var texto := Estilo.rotulo(String(cap["texto"]), Estilo.F_PEQUENA, OSSO_SUAVE)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.position = Vector2(50, 76)
	texto.size = Vector2(MIOLO_ESQ.size.x - 100, 50)
	_esq.add_child(texto)
	var n := _ids.size()
	var linhas := ceili(float(n) / COLUNAS)
	var largura := COLUNAS * MINI.x + (COLUNAS - 1) * VAO.x
	var altura := linhas * MINI.y + (linhas - 1) * VAO.y
	var x0 := floorf((MIOLO_ESQ.size.x - largura) * 0.5 / 3.0) * 3.0
	var topo := 138.0
	var y0 := topo + floorf((MIOLO_ESQ.size.y - topo - altura) * 0.5 / 3.0) * 3.0
	for k in n:
		var m := Miniatura.new()
		m.configurar(self, k, _ids[k], _amuletos(), _trancada(_ids[k]))
		m.escolhida = k == _sel
		var lin := k / COLUNAS
		var col := k % COLUNAS
		# a última fileira incompleta fica no meio
		var nessa := mini(COLUNAS, n - lin * COLUNAS)
		var sobra := (COLUNAS - nessa) * (MINI.x + VAO.x) * 0.5
		m.position = Vector2(x0 + sobra + col * (MINI.x + VAO.x), y0 + lin * (MINI.y + VAO.y))
		_esq.add_child(m)
		_minis.append(m)


# ======================================================================
# a página da direita: a prancha da escolhida
# ======================================================================

func _montar_prancha(animar: bool) -> void:
	for c in _dir.get_children():
		c.queue_free()
	if _ids.is_empty():
		return
	var id := _ids[_sel]
	var amuleto := _amuletos()
	var trancada := not amuleto and _trancada(id)
	var prancha := Control.new()
	prancha.size = MIOLO_DIR.size
	prancha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dir.add_child(prancha)
	var placa := Placa.new()
	placa.position = Vector2(0, 12)
	placa.size = Vector2(396, 576)
	prancha.add_child(placa)
	if amuleto:
		var med := Medalhao.new()
		med.icone = CartaVisual.icone("amuleto_" + id)
		med.position = Vector2(48, 138)
		med.size = Vector2(300, 300)
		prancha.add_child(med)
	else:
		var cv := CartaVisual.new()
		cv.configurar(id)
		cv.arrastavel = false
		cv.flutuar = false
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.scale = Vector2.ONE * ESCALA_CARTA
		cv.pivot_offset = Vector2.ZERO
		cv.position = Vector2(18, 30)
		prancha.add_child(cv)
		if trancada:
			cv.virada = true
			cv.modulate = Color(0.55, 0.5, 0.56)
			var selo := Selo.new()
			selo.position = Vector2(18 + 180 - 60, 30 + 270 - 60)
			selo.size = Vector2(120, 120)
			prancha.add_child(selo)
	prancha.add_child(_coluna(id, amuleto, trancada))
	var lenda_txt := "Algumas páginas só se abrem para quem já foi longe na estrada." if trancada \
		else String(LENDAS.get(id, ""))
	if lenda_txt != "":
		var lenda := Estilo.rotulo("\"%s\"" % lenda_txt, Estilo.F_PEQUENA, LENDA_COR)
		lenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lenda.position = Vector2(60, 612)
		lenda.size = Vector2(MIOLO_DIR.size.x - 120, 80)
		prancha.add_child(lenda)
		var orn := Ornamento.new()
		orn.position = Vector2(MIOLO_DIR.size.x * 0.5 - 90, 700)
		orn.size = Vector2(180, 18)
		prancha.add_child(orn)
	if animar:
		prancha.modulate.a = 0.0
		prancha.position.y = 9
		var t := prancha.create_tween().set_parallel()
		t.tween_property(prancha, "modulate:a", 1.0, 0.16)
		t.tween_property(prancha, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A coluna do texto ao lado da carta: o número, o nome, o tipo e a raridade, os números e a regra.
func _coluna(id: String, amuleto: bool, trancada: bool) -> Control:
	var v := VBoxContainer.new()
	v.position = Vector2(426, 30)
	v.size = Vector2(294, 556)
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(Estilo.rotulo("— %02d de %02d —" % [_sel + 1, _ids.size()], Estilo.F_PEQUENA, OSSO_SUAVE))
	var nome := "Carta trancada" if trancada else (String(Cartas.AMULETOS[id]["nome"]) if amuleto else Cartas.nome(id))
	var titulo := Estilo.rotulo_sombra(nome, Estilo.F_NORMAL, OSSO_SUAVE if trancada else OURO, true)
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo.custom_minimum_size = Vector2(294, 0)
	v.add_child(titulo)
	# o tipo e a raridade
	var rar: int = int(Cartas.AMULETOS[id]["rar"]) if amuleto else Cartas.raridade(id)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	var nome_tipo := "Amuleto" if amuleto else String(Cartas.NOME_TIPO[Cartas.tipo(id)])
	var cor_tipo: Color = (CAPITULOS[_cap]["cor"] as Color).lightened(0.45)
	linha.add_child(Estilo.rotulo(nome_tipo, Estilo.F_PEQUENA, cor_tipo))
	linha.add_child(Estilo.rotulo("·", Estilo.F_PEQUENA, OSSO_SUAVE))
	linha.add_child(Estilo.rotulo("?" if trancada else String(Cartas.NOME_RARIDADE[rar]), Estilo.F_PEQUENA,
		OSSO_SUAVE if trancada else Cartas.COR_RARIDADE[rar]))
	v.add_child(linha)
	var filete := Ornamento.new()
	filete.custom_minimum_size = Vector2(294, 18)
	v.add_child(filete)
	if trancada:
		v.add_child(_texto("Para liberar:", OURO))
		v.add_child(_texto(String(TRANCAS[id][1]) + "."))
		return v
	if not amuleto:
		var numeros := _numeros(id)
		if numeros.get_child_count() > 0:
			v.add_child(numeros)
	var d: Dictionary = Cartas.AMULETOS[id] if amuleto else Cartas.dados(id)
	v.add_child(_texto(String(d.get("regra", d.get("texto", "")))))
	return v


func _texto(t: String, cor := OSSO) -> Label:
	var l := Estilo.rotulo(t, Estilo.F_PEQUENA, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(294, 0)
	return l


## Os números da carta em selos com ícone: Brilho, Fervor, multiplicador; Força e Golpes nos Covis.
func _numeros(id: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var d := Cartas.dados(id)
	var itens := []
	if d.has("brilho"):
		itens.append(["hud_brilho", "%+d" % int(d["brilho"]), Color("#f3d27a")])
	if d.has("fervor"):
		itens.append(["hud_fervor", "%+d" % int(d["fervor"]), Color("#ff8a5a")])
	if d.has("mult"):
		itens.append(["hud_fervor", "×" + String.num(float(d["mult"]), 2).replace(".", ","), Color("#ff8a5a")])
	if d.has("forca"):
		itens.append(["hud_forca", str(int(d["forca"])), OSSO])
	if d.has("golpes"):
		itens.append(["hud_golpe", str(int(d["golpes"])), Color("#e0645a")])
	for it in itens:
		var par := HBoxContainer.new()
		par.add_theme_constant_override("separation", 4)
		par.add_child(Estilo.icone(String(it[0]), 32))
		par.add_child(Estilo.rotulo_sombra(String(it[1]), Estilo.F_NORMAL, it[2], true))
		h.add_child(par)
	return h


# ======================================================================
# virar a página (troca de capítulo)
# ======================================================================

func _virar(montar: Callable, para_tras: bool) -> void:
	_virando = true
	Som.efeito("ui_clique")
	var folha := Folha.new()
	folha.esquerda = para_tras
	var r := PAG_ESQ if para_tras else PAG_DIR
	folha.position = r.position
	folha.size = r.size
	folha.pivot_offset = Vector2(r.size.x if para_tras else 0.0, r.size.y * 0.5)
	add_child(folha)
	move_child(folha, _dir.get_index() + 1)
	var t := create_tween()
	t.tween_property(folha, "scale:x", 0.0, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(folha, "modulate", Color(0.6, 0.56, 0.52), 0.15)
	t.tween_callback(func() -> void:
		montar.call()
		var r2 := PAG_DIR if para_tras else PAG_ESQ
		folha.esquerda = not para_tras
		folha.position = r2.position
		folha.pivot_offset = Vector2(0.0 if para_tras else r2.size.x, r2.size.y * 0.5)
		folha.queue_redraw())
	t.tween_property(folha, "scale:x", 1.0, 0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(folha, "modulate", Color.WHITE, 0.17)
	t.tween_property(folha, "modulate:a", 0.0, 0.08)
	t.tween_callback(func() -> void:
		folha.queue_free()
		_virando = false)


static func _romano(n: int) -> String:
	var valores := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	var s := ""
	for v in valores:
		while n >= int(v[0]):
			s += String(v[1])
			n -= int(v[0])
	return s


# ======================================================================
# desenho (pixel de 3 px)
# ======================================================================

static func _px(ci: CanvasItem, r: Rect2, c: Color) -> void:
	ci.draw_rect(Rect2((r.position / 3.0).floor() * 3.0, (r.size / 3.0).floor() * 3.0), c)


## Uma página de velino escuro: a borda mais escura e o miolo mais claro em degraus, a sombra da lombada, os
## pontinhos do papel (em lugares marcados) e o filete duplo de ouro com os cantos.
static func desenhar_pagina(ci: CanvasItem, r: Rect2, esquerda: bool) -> void:
	var degraus := [Color("#2b221b"), Color("#30261e"), Color("#352a21"), Color("#392e24"), Color("#3c3026")]
	for k in degraus.size():
		_px(ci, r.grow(-k * 12.0), degraus[k])
	# o papel: pontinhos um tom acima e um abaixo
	var w := int(r.size.x / 3.0)
	var h := int(r.size.y / 3.0)
	for k in 420:
		var x := (k * 7919 + (13 if esquerda else 71)) % w
		var y := (k * 104729 + 37) % h
		var c := Color(1, 0.92, 0.8, 0.045) if k % 2 == 0 else Color(0, 0, 0, 0.12)
		_px(ci, Rect2(r.position + Vector2(x, y) * 3.0, Vector2(3, 3)), c)
	# a sombra da lombada
	for k in 10:
		var x := r.end.x - (k + 1) * 6.0 if esquerda else r.position.x + k * 6.0
		_px(ci, Rect2(x, r.position.y, 6, r.size.y), Color(0.03, 0.02, 0.015, 0.55 - k * 0.055))
	# a borda de fora da folha, mais escura
	var fora := r.position.x if esquerda else r.end.x - 3.0
	_px(ci, Rect2(fora, r.position.y, 3, r.size.y), Color("#1d1712"))
	_px(ci, Rect2(r.position.x, r.position.y, r.size.x, 3), Color("#241c16"))
	_px(ci, Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color("#1d1712"))
	# o filete duplo de ouro (mais perto da lombada do lado de dentro)
	var dentro := Rect2(r.position + Vector2(27 if esquerda else 39, 24), r.size - Vector2(66, 48))
	for k in 2:
		var q := dentro.grow(-k * 9.0)
		var cor := Color(OURO_ESCURO, 0.85) if k == 0 else Color(OURO_ESCURO, 0.45)
		_px(ci, Rect2(q.position, Vector2(q.size.x, 3)), cor)
		_px(ci, Rect2(Vector2(q.position.x, q.end.y - 3), Vector2(q.size.x, 3)), cor)
		_px(ci, Rect2(q.position, Vector2(3, q.size.y)), cor)
		_px(ci, Rect2(Vector2(q.end.x - 3, q.position.y), Vector2(3, q.size.y)), cor)
	for canto in [dentro.position, Vector2(dentro.end.x, dentro.position.y), Vector2(dentro.position.x, dentro.end.y),
			dentro.end]:
		_losango(ci, (canto / 3.0).floor() * 3.0 + Vector2(1.5, 1.5) * (Vector2.ONE), 12.0, OURO_ESCURO)
		_losango(ci, (canto / 3.0).floor() * 3.0 + Vector2(1.5, 1.5), 6.0, OURO)


static func _losango(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]),
		cor)


## O livro aberto: a sombra na mesa, a luz da vela, a capa de couro com as cantoneiras e o filete de ouro, os
## marcadores dos capítulos, o corte dourado das folhas, as duas páginas, a fita e os rodapés.
class LivroNegro extends Control:
	var grimorio: Grimorio
	var capitulo := 0
	var aba_sobre := -1
	var rodape_esq := ""
	var rodape_dir := ""
	var _icones: Array[Texture2D] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		for cap in Grimorio.CAPITULOS:
			_icones.append(CartaVisual.icone(String(cap["icone"])))

	func _draw() -> void:
		var capa := Grimorio.CAPA
		# a luz da vela atrás do livro e a sombra na mesa
		for k in 8:
			draw_circle(capa.get_center() + Vector2(-120, -80), 1100.0 - k * 110.0, Color(1.0, 0.7, 0.35, 0.012))
		Grimorio._px(self, Rect2(capa.position + Vector2(-12, 24), capa.size + Vector2(24, 12)), Color(0, 0, 0, 0.45))
		Grimorio._px(self, Rect2(capa.position + Vector2(6, 36), capa.size + Vector2(-12, 12)), Color(0, 0, 0, 0.3))
		_abas(false)
		_capa(capa)
		_abas(true)
		# o corte das folhas, dourado (um pouco para fora das páginas)
		var esq := Grimorio.PAG_ESQ
		var dir := Grimorio.PAG_DIR
		var cortes := [Color("#5c4519"), Color("#a07c34"), Color("#7a5c22"), Color("#c49a46")]
		for k in cortes.size():
			var d := float(cortes.size() - k) * 3.0
			Grimorio._px(self, Rect2(esq.position.x - d, esq.position.y - d * 0.5, esq.size.x + d, esq.size.y + d * 2.0),
				cortes[k])
			Grimorio._px(self, Rect2(dir.position.x, dir.position.y - d * 0.5, dir.size.x + d, dir.size.y + d * 2.0),
				cortes[k])
		Grimorio.desenhar_pagina(self, esq, true)
		Grimorio.desenhar_pagina(self, dir, false)
		# a lombada: o vinco escuro entre as páginas
		Grimorio._px(self, Rect2(957, esq.position.y, 6, esq.size.y), Color("#120d0a"))
		_medalhao(Vector2(esq.get_center().x + 15, esq.position.y + 24))
		_rodape(Vector2(esq.get_center().x + 15, esq.end.y - 24), rodape_esq)
		_rodape(Vector2(dir.get_center().x - 15, dir.end.y - 24), rodape_dir)
		_fita()

	func _capa(r: Rect2) -> void:
		var couro := Color("#24171a")
		Grimorio._px(self, r, Color("#120b0d"))
		Grimorio._px(self, r.grow(-3), couro)
		Grimorio._px(self, Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 3)), Color("#3a2528"))
		# o couro: marquinhas em lugares marcados
		for k in 160:
			var x := float((k * 7919 + 5) % int(r.size.x / 3.0)) * 3.0
			var y := float((k * 6271 + 11) % int(r.size.y / 3.0)) * 3.0
			Grimorio._px(self, Rect2(r.position + Vector2(x, y), Vector2(3, 3)), Color(0, 0, 0, 0.22))
		# o filete de ouro da capa
		var f := r.grow(-12)
		for lado in [Rect2(f.position, Vector2(f.size.x, 3)), Rect2(Vector2(f.position.x, f.end.y - 3), Vector2(f.size.x, 3)),
				Rect2(f.position, Vector2(3, f.size.y)), Rect2(Vector2(f.end.x - 3, f.position.y), Vector2(3, f.size.y))]:
			Grimorio._px(self, lado, Color("#7d5f2a"))
		# as cantoneiras de ferro com rebites de ouro
		for canto in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var p := r.position + Vector2(canto.x * (r.size.x - 66), canto.y * (r.size.y - 66))
			var ferro := Color("#3a373e")
			Grimorio._px(self, Rect2(p, Vector2(66, 66)), Color("#141216"))
			Grimorio._px(self, Rect2(p + Vector2(3, 3), Vector2(60, 60)), ferro)
			Grimorio._px(self, Rect2(p + Vector2(3, 3), Vector2(60, 3)), Color("#5b5762"))
			Grimorio._px(self, Rect2(p + Vector2(3, 3), Vector2(3, 60)), Color("#4c4852"))
			var rebite := p + Vector2(15 if canto.x == 0 else 45, 15 if canto.y == 0 else 45)
			Grimorio._px(self, Rect2(rebite, Vector2(6, 6)), Color("#d9b062"))
			Grimorio._px(self, Rect2(rebite, Vector2(3, 3)), Color("#fff0b8"))
		# o fecho de couro do lado direito, com a fivela
		var y := r.get_center().y - 30
		Grimorio._px(self, Rect2(r.end.x - 3, y, 42, 60), Color("#120b0d"))
		Grimorio._px(self, Rect2(r.end.x - 3, y + 3, 39, 54), Color("#2e1d20"))
		Grimorio._px(self, Rect2(r.end.x + 12, y + 12, 18, 36), Color("#8a6a2c"))
		Grimorio._px(self, Rect2(r.end.x + 15, y + 15, 12, 30), Color("#24171a"))
		Grimorio._px(self, Rect2(r.end.x + 12, y + 12, 18, 3), Color("#e0b864"))

	## Os marcadores de couro saindo de baixo da página da direita (o do capítulo aberto, mais para fora).
	## `por_cima`: só o aberto, desenhado depois da capa.
	func _abas(por_cima: bool) -> void:
		for k in Grimorio.CAPITULOS.size():
			var aberto := k == capitulo
			if aberto != por_cima:
				continue
			var cap: Dictionary = Grimorio.CAPITULOS[k]
			var cor: Color = cap["cor"]
			if not aberto:
				cor = cor.darkened(0.35 if k != aba_sobre else 0.1)
			var x0 := Grimorio.CAPA.end.x - 30.0
			var fim := Grimorio.CAPA.end.x + Grimorio.ABA.x + (18.0 if aberto else (6.0 if k == aba_sobre else 0.0))
			var y := Grimorio.ABA_Y + k * Grimorio.ABA_PASSO
			var h := Grimorio.ABA.y
			Grimorio._px(self, Rect2(x0, y, fim - x0, h), Color("#0e090a"))
			Grimorio._px(self, Rect2(x0, y + 3, fim - x0 - 3, h - 6), cor)
			Grimorio._px(self, Rect2(x0, y + 3, fim - x0 - 3, 3), cor.lightened(0.25))
			Grimorio._px(self, Rect2(x0, y + h - 9, fim - x0 - 3, 6), cor.darkened(0.3))
			# os pontos da costura
			for s in range(int(x0) + 12, int(fim) - 9, 12):
				Grimorio._px(self, Rect2(s, y + 9, 3, 3), Color(cor.lightened(0.5), 0.6))
				Grimorio._px(self, Rect2(s, y + h - 15, 3, 3), Color(cor.lightened(0.5), 0.6))
			var ic := _icones[k]
			if ic:
				var lado := 48.0 if ic.get_width() <= 16 else 48.0
				var pos := Vector2(fim - 12 - lado, y + (h - lado) * 0.5).floor()
				draw_texture_rect(ic, Rect2(pos, Vector2(lado, lado)), false,
					Color.WHITE if aberto or k == aba_sobre else Color(0.7, 0.66, 0.62))

	## O medalhão no alto da página da esquerda, com o ícone do capítulo.
	func _medalhao(c: Vector2) -> void:
		c = (c / 3.0).floor() * 3.0
		Grimorio._losango(self, c, 33.0, Color("#120d0a"))
		Grimorio._losango(self, c, 27.0, Grimorio.OURO_ESCURO)
		Grimorio._losango(self, c, 21.0, Color("#2b221b"))
		var ic := _icones[capitulo]
		if ic:
			draw_texture_rect(ic, Rect2(c - Vector2(16, 16), Vector2(32, 32)), false)

	func _rodape(c: Vector2, texto: String) -> void:
		if texto == "":
			return
		var fonte := Estilo.fonte()
		var w := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.F_PEQUENA).x
		var r := Rect2(c.x - w * 0.5 - 18, c.y - 15, w + 36, 30)
		Grimorio._px(self, r, Color("#2b221b"))
		draw_string(fonte, Vector2(c.x - w * 0.5, c.y + 7), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.F_PEQUENA,
			Grimorio.OSSO_SUAVE)

	## A fita de marcador cor de sangue: sai do alto da lombada e cai por cima da borda de baixo.
	func _fita() -> void:
		var x := 975.0
		var topo := Grimorio.CAPA.position.y + 6
		var fim := Grimorio.CAPA.end.y + 27
		Grimorio._px(self, Rect2(x - 3, topo, 24, fim - topo - 6), Color("#2a0709"))
		Grimorio._px(self, Rect2(x, topo, 18, fim - topo - 6), Color("#6e1519"))
		Grimorio._px(self, Rect2(x, topo, 3, fim - topo - 6), Color("#9a2a2f"))
		Grimorio._px(self, Rect2(x + 15, topo, 3, fim - topo - 6), Color("#4a0e11"))
		# a ponta em forquilha
		Grimorio._px(self, Rect2(x, fim - 6, 6, 6), Color("#6e1519"))
		Grimorio._px(self, Rect2(x + 12, fim - 6, 6, 6), Color("#6e1519"))


## Uma ilustração do índice: a moldura de ouro (mais clara com o mouse em cima, brilhando na escolhida), a joia
## da raridade no canto e o nome embaixo; trancada, a silhueta escura com cadeado e "???".
class Miniatura extends Control:
	var grimorio: Grimorio
	var indice := 0
	var id := ""
	var amuleto := false
	var trancada := false
	var escolhida := false
	var sobre := false
	var _icone: Texture2D
	var _pronta := false
	var _nome: Label

	func _init() -> void:
		size = Grimorio.MINI
		custom_minimum_size = Grimorio.MINI
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func() -> void:
			sobre = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			sobre = false
			queue_redraw())

	func configurar(g: Grimorio, i: int, p_id: String, p_amuleto: bool, p_trancada: bool) -> void:
		grimorio = g
		indice = i
		id = p_id
		amuleto = p_amuleto
		trancada = p_trancada
		if amuleto:
			_icone = CartaVisual.icone("amuleto_" + id)
		elif not Cartas.ocupa_casa(id):
			_icone = CartaVisual.icone("f_" + id)
		var nome := "???" if trancada else (String(Cartas.AMULETOS[id]["nome"]) if amuleto else Cartas.nome(id))
		_nome = Estilo.rotulo(nome, Estilo.F_PEQUENA, Grimorio.OSSO_SUAVE if trancada else Grimorio.OSSO)
		_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_nome.position = Vector2(-12, Grimorio.MOLDURA_MINI.y + 2)
		_nome.size = Vector2(Grimorio.MINI.x + 24, 44)
		_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_nome)
		tooltip_text = "" if not trancada else "Para liberar: " + String(Grimorio.TRANCAS[id][1])

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			grimorio.escolher(indice)
			accept_event()

	func _process(_delta: float) -> void:
		if not _pronta and (amuleto or _icone or ArteCartas.pronta(id)):
			_pronta = true
			queue_redraw()
		if _nome:
			_nome.add_theme_color_override("font_color", Grimorio.OURO if escolhida else (Grimorio.OSSO_SUAVE if trancada else Grimorio.OSSO))

	func _draw() -> void:
		var m := Grimorio.MOLDURA_MINI
		var r := Rect2(Vector2.ZERO, m)
		if escolhida:
			for k in 3:
				Grimorio._px(self, r.grow(9 - k * 3), Color(1.0, 0.78, 0.4, 0.07 + k * 0.03))
		var ouro := Color("#ffe49a") if escolhida else (Grimorio.OURO if sobre else Grimorio.OURO_ESCURO)
		Grimorio._px(self, r, Color("#0e0a08"))
		Grimorio._px(self, r.grow(-3), ouro)
		Grimorio._px(self, r.grow(-6), Color("#0e0a08"))
		var arte := r.grow(-9)
		var escuro := Color(0.09, 0.08, 0.1) if trancada else Color.WHITE
		if amuleto or _icone:
			# feitiço: o céu estrelado; amuleto: o veludo
			var fundo := Color("#121a2e") if not amuleto else Color("#2a1416")
			Grimorio._px(self, arte, fundo)
			Grimorio._px(self, Rect2(arte.position, Vector2(arte.size.x, 24)), fundo.lightened(0.06))
			if not amuleto:
				for k in 14:
					var x := float((k * 53 + 7) % int(arte.size.x / 3.0)) * 3.0
					var y := float((k * 31 + 5) % int(arte.size.y / 3.0)) * 3.0
					Grimorio._px(self, Rect2(arte.position + Vector2(x, y), Vector2(3, 3)), Color(0.8, 0.85, 1.0, 0.35))
			if _icone:
				var lado := float(_icone.get_width()) * (2.0 if _icone.get_width() >= 32 else 3.0)
				draw_texture_rect(_icone, Rect2((arte.get_center() - Vector2(lado, lado) * 0.5).floor(), Vector2(lado, lado)),
					false, escuro)
		elif ArteCartas.pronta(id):
			var tex := ArteCartas.textura(id)
			draw_texture_rect_region(tex, Rect2(arte.position, Vector2(192, 90)), Rect2(4, 16, 96, 45), escuro)
		if trancada:
			_cadeado(arte.get_center())
		else:
			# a joia da raridade
			var rar: int = int(Cartas.AMULETOS[id]["rar"]) if amuleto else Cartas.raridade(id)
			var c := Vector2(m.x - 12, 12)
			Grimorio._losango(self, c, 9.0, Color("#0e0a08"))
			Grimorio._losango(self, c, 6.0, Cartas.COR_RARIDADE[rar])
		if escolhida:
			# a setinha embaixo da moldura
			var p := Vector2(m.x * 0.5, m.y + 1)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -3), p + Vector2(9, -3), p + Vector2(0, 6)]), Color("#ffe49a"))

	func _cadeado(c: Vector2) -> void:
		c = (c / 3.0).floor() * 3.0
		var aro := Color("#8f8577")
		Grimorio._px(self, Rect2(c + Vector2(-12, -27), Vector2(24, 6)), aro)
		Grimorio._px(self, Rect2(c + Vector2(-12, -27), Vector2(6, 21)), aro)
		Grimorio._px(self, Rect2(c + Vector2(6, -27), Vector2(6, 21)), aro)
		Grimorio._px(self, Rect2(c + Vector2(-21, -9), Vector2(42, 33)), Color("#0e0a08"))
		Grimorio._px(self, Rect2(c + Vector2(-18, -6), Vector2(36, 27)), Color("#b08d4a"))
		Grimorio._px(self, Rect2(c + Vector2(-18, -6), Vector2(36, 3)), Color("#e0b864"))
		Grimorio._px(self, Rect2(c + Vector2(-3, 0), Vector2(6, 12)), Color("#2b1d10"))


## A moldura da prancha atrás da carta grande: o fundo fundo, o filete de ouro e os cantos.
class Placa extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Grimorio._px(self, r, Color("#120d0a"))
		Grimorio._px(self, r.grow(-3), Color(Grimorio.OURO_ESCURO, 0.9))
		Grimorio._px(self, r.grow(-6), Color("#1d1713"))
		Grimorio._px(self, r.grow(-12), Color("#221b16"))
		for canto in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
			var c: Vector2 = canto + Vector2(-3 if canto.x > 0 else 3, -3 if canto.y > 0 else 3)
			Grimorio._losango(self, c, 12.0, Color("#120d0a"))
			Grimorio._losango(self, c, 8.0, Grimorio.OURO)


## O amuleto na prancha: um medalhão redondo de ouro com o ícone grande.
class Medalhao extends Control:
	var icone: Texture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := (size * 0.5).floor()
		for anel in [[150.0, Color("#0e0a08")], [144.0, Color("#8a6a2c")], [135.0, Color("#e0b864")], [129.0, Color("#5c4519")],
				[123.0, Color("#2a1416")], [100.0, Color("#331a1d")]]:
			_disco(c, float(anel[0]), anel[1])
		if icone:
			var lado := float(icone.get_width()) * (6.0 if icone.get_width() >= 32 else 8.0)
			draw_texture_rect(icone, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false)

	## Um disco em degraus de 3 px (sem borda lisa).
	func _disco(c: Vector2, r: float, cor: Color) -> void:
		var y := -r
		while y < r:
			var meia := floorf(sqrt(maxf(0.0, r * r - (y + 1.5) * (y + 1.5))) / 3.0) * 3.0
			draw_rect(Rect2(c.x - meia, c.y + y, meia * 2.0, 3), cor)
			y += 3.0


## O selo de cera em cima de uma carta trancada.
class Selo extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := (size * 0.5).floor()
		for anel in [[54.0, Color("#3c0b0e")], [48.0, Color("#7c1a1e")], [39.0, Color("#962328")], [30.0, Color("#7c1a1e")]]:
			var r: float = anel[0]
			var y := -r
			while y < r:
				var meia := floorf(sqrt(maxf(0.0, r * r - (y + 1.5) * (y + 1.5))) / 3.0) * 3.0
				# a cera escorre um pouco nas bordas (degraus marcados)
				var torto := 3.0 if int(y / 3.0) % 5 == 0 and r > 50.0 else 0.0
				draw_rect(Rect2(c.x - meia - torto, c.y + y, meia * 2.0 + torto, 3), anel[1])
				y += 3.0
		Grimorio._px(self, Rect2(c + Vector2(-30, -36), Vector2(24, 6)), Color("#c2464c"))
		# a lanterna gravada na cera
		var tinta := Color("#4a0d10")
		Grimorio._px(self, Rect2(c + Vector2(-6, -24), Vector2(12, 6)), tinta)
		Grimorio._px(self, Rect2(c + Vector2(-12, -18), Vector2(24, 3)), tinta)
		Grimorio._px(self, Rect2(c + Vector2(-12, -15), Vector2(3, 27)), tinta)
		Grimorio._px(self, Rect2(c + Vector2(9, -15), Vector2(3, 27)), tinta)
		Grimorio._px(self, Rect2(c + Vector2(-12, 12), Vector2(24, 3)), tinta)
		Grimorio._px(self, Rect2(c + Vector2(-3, -6), Vector2(6, 9)), Color("#c2464c"))


## Um filete com losango no meio (separa as partes da prancha).
class Ornamento extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := floorf(size.y * 0.5 / 3.0) * 3.0
		Grimorio._px(self, Rect2(0, y, size.x, 3), Color(Grimorio.OURO_ESCURO, 0.8))
		var m := Vector2(floorf(size.x * 0.5 / 3.0) * 3.0 + 1.5, y + 1.5)
		Grimorio._losango(self, m, 9.0, Color("#120d0a"))
		Grimorio._losango(self, m, 6.0, Grimorio.OURO)


## A folha que vira (troca de capítulo).
class Folha extends Control:
	var esquerda := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Grimorio.desenhar_pagina(self, Rect2(Vector2.ZERO, size), esquerda)
