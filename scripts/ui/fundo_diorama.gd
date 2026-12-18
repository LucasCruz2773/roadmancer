class_name FundoDiorama
extends SubViewportContainer
## O fundo da tela de início: a ilha do jogo bem ao longe, nascendo da Bruma, sem ninguém nela (nem a
## caravana, nem os olhos na névoa). Um ciclo de escuro e luz, sem parar:
##   escuro: só a brasa da Fogueira e os lampiões aparecem na névoa grossa; as peças da estrada estão deitadas;
##   a luz volta: um anel de luz sai da Fogueira, a névoa recua e esquenta, e cada peça da estrada se levanta
##     de uma baforada de névoa, uma depois da outra, como um livro pop-up (a Bruma forma o diorama);
##   acesa: a ilha gira devagar, com a lua, os vaga-lumes e a Fogueira alta;
##   a Bruma volta: a onda de névoa corre da borda para o meio, as peças deitam de volta e a luz se apaga.
## `luz_mudou` (0 = escuro, 1 = aceso) deixa o céu, a lua e o logo acompanharem.

signal luz_mudou(f: float)

const DISTANCIA := 60.0 ## bem ao longe
const INCLINACAO := 30.0 ## mais de lado que no jogo: a ilha flutuando, com as pedras penduradas embaixo
const DESLOCAMENTO := Vector2(0.0, 7.0) ## a ilha fica no pé da tela, embaixo do menu
const GIRO_POR_SEGUNDO := 2.2
const ACESA := 6.5
const ESCURA := 1.8
## A estrada da tela de início (casa → carta), escolhida para a volta ter de tudo um pouco.
const ESTRADA := {0: "vila", 1: "floresta", 2: "trigo", 3: "moinho", 4: "farol", 5: "rio", 6: "lago",
	7: "floresta", 8: "templo", 9: "cogumelos", 10: "trigo", 11: "mercado", 12: "montanha", 13: "floresta",
	14: "fadas", 15: "taverna"}

var tabuleiro: Tabuleiro
var luz := 0.0
var _lampioes := {} ## luz → energia acesa


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	stretch = true
	stretch_shrink = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(vp)
	tabuleiro = Tabuleiro.new()
	vp.add_child(tabuleiro)
	tabuleiro.caravana.visible = false
	tabuleiro.caravana.process_mode = Node.PROCESS_MODE_DISABLED
	for par in tabuleiro._olhos:
		par.visible = false
	var run := Run.nova("mira", 3)
	for i: int in ESTRADA:
		run.estrada[i].por(run.nova_carta(String(ESTRADA[i])))
	tabuleiro.mostrar_tudo(run.estrada)
	var cam := tabuleiro.camera
	cam.inclinacao = INCLINACAO
	cam.fixar_distancia(DISTANCIA)
	cam.deslocamento = DESLOCAMENTO
	cam.assentar()
	for l in tabuleiro.find_children("*", "OmniLight3D", true, false):
		if not tabuleiro.fogueira.is_ancestor_of(l):
			_lampioes[l] = (l as OmniLight3D).light_energy
	_deitar_tudo()
	_aplicar_luz(0.0)
	_ciclo()


func _process(delta: float) -> void:
	if tabuleiro and tabuleiro.camera:
		tabuleiro.camera.girar_livre(GIRO_POR_SEGUNDO * delta)


func _ciclo() -> void:
	await _espera(0.6)
	while is_inside_tree():
		await _acender()
		await _espera(ACESA)
		await _apagar()
		await _espera(ESCURA)


func _espera(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s).timeout


## Quanto está aceso: a lua, o ambiente, a névoa (grossa no escuro), a Fogueira e os lampiões.
func _aplicar_luz(f: float) -> void:
	luz = f
	tabuleiro.lua.light_energy = lerpf(0.04, 0.8, f)
	tabuleiro.ambiente.ambient_light_energy = lerpf(0.05, 0.32, f)
	tabuleiro.ambiente.tonemap_exposure = lerpf(0.9, 1.2, f)
	tabuleiro._nevoa_forca(lerpf(2.6, 0.9, f))
	tabuleiro.fogueira._energia_base = lerpf(0.45, 2.6, f)
	tabuleiro.fogueira.definir_fervor(lerpf(0.0, 3.0, f))
	for l: OmniLight3D in _lampioes:
		if is_instance_valid(l):
			l.light_energy = float(_lampioes[l]) * lerpf(0.15, 1.0, f)
	luz_mudou.emit(f)


func _acender() -> void:
	tabuleiro._anel(Vector3(0, 0.15, 0), Color(1.0, 0.86, 0.55, 0.9), 1.0, 16.0, 1.6)
	tabuleiro.fogueira.coluna_de_fogo(0.9)
	var t := create_tween()
	t.tween_method(_aplicar_luz, luz, 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var calor := create_tween()
	calor.tween_method(tabuleiro._nevoa_calor, 0.0, 1.0, 0.5)
	calor.tween_method(tabuleiro._nevoa_calor, 1.0, 0.0, 2.2)
	await _espera(0.4)
	# a Bruma forma o diorama: cada peça sai de uma baforada de névoa, na ordem da volta
	for i in 16:
		_levantar(i)
		await _espera(0.11)
	if t.is_running():
		await t.finished


func _apagar() -> void:
	Efeitos.onda_de_bruma(tabuleiro, Vector3.ZERO, 6.6, 2.6, 1.6)
	var t := create_tween()
	t.tween_method(_aplicar_luz, luz, 0.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _espera(0.7)
	for i in range(15, -1, -1):
		_deitar(i)
		await _espera(0.07)
	if t.is_running():
		await t.finished


func _dobras(i: int) -> Array[Node3D]:
	var peca: Node3D = tabuleiro._pecas[i]
	if peca == null:
		return []
	return Kit.dobras_de(peca)


func _levantar(i: int) -> void:
	var dobras := _dobras(i)
	if dobras.is_empty():
		return
	Efeitos.baforada(tabuleiro, tabuleiro.posicao_da_peca(i), 0.8)
	for d in dobras:
		var atraso := 0.05 * float(int(d.get_meta("ordem")))
		var t := create_tween().set_parallel(true)
		t.tween_property(d, "rotation:x", 0.0, 0.34).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(d, "scale", Vector3.ONE, 0.34).set_delay(atraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _deitar(i: int) -> void:
	for d in _dobras(i):
		var t := create_tween().set_parallel(true)
		t.tween_property(d, "rotation:x", float(d.get_meta("lado")) * PI * 0.5, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(d, "scale", Vector3.ONE * 0.15, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _deitar_tudo() -> void:
	for i in 16:
		for d in _dobras(i):
			d.rotation.x = float(d.get_meta("lado")) * PI * 0.5
			d.scale = Vector3.ONE * 0.15
