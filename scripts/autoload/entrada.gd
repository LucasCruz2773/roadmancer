extends Node
## Registra as ações de controle do jogo, caso ainda não existam no Mapa de Entrada do projeto
## (assim funciona sem configurar nada no editor; o que existir lá é respeitado).
## O mouse faz quase tudo (escolher carta, pôr na casa, botões); o teclado e o controle têm atalhos.
##
## No teste automático (`-- --captura=<pasta>`), teclado, mouse e controle de verdade não fazem nada
## (o teste aperta as ações direto), o som fica mudo e a janela abre pequena num canto, sem pegar o foco.

const ACOES := {
	"aparar": [KEY_SPACE, KEY_J], ## Aparo / Esquiva no golpe de um Covil
	"saltar": [KEY_W, KEY_UP, KEY_K], ## Salto, contra o Golpe Dourado
	"partir": [KEY_ENTER, KEY_KP_ENTER], ## começa a Procissão
	"pular": [KEY_TAB], ## pula para o resultado da volta
	"velocidade": [KEY_V], ## 1x, 2x, 4x
	"girar_esquerda": [KEY_Q], ## gira a câmera 90°
	"girar_direita": [KEY_E],
	"zoom_mais": [KEY_EQUAL, KEY_KP_ADD],
	"zoom_menos": [KEY_MINUS, KEY_KP_SUBTRACT],
	"cancelar": [KEY_ESCAPE],
	"tela_cheia": [KEY_F11], ## tela cheia / janela (Alt+Enter também)
	"desfazer": [KEY_Z, KEY_BACKSPACE], ## desfaz a última carta posta na estrada
}

const JOYPAD_BOTOES := {
	"aparar": JOY_BUTTON_A,
	"saltar": JOY_BUTTON_B,
	"partir": JOY_BUTTON_START,
	"pular": JOY_BUTTON_BACK,
	"velocidade": JOY_BUTTON_Y,
	"girar_esquerda": JOY_BUTTON_LEFT_SHOULDER,
	"girar_direita": JOY_BUTTON_RIGHT_SHOULDER,
}

const MOUSE_BOTOES := {
	"zoom_mais": MOUSE_BUTTON_WHEEL_UP,
	"zoom_menos": MOUSE_BUTTON_WHEEL_DOWN,
}


func _enter_tree() -> void:
	_registrar()
	if em_teste_automatico():
		for acao in InputMap.get_actions():
			InputMap.action_erase_events(acao)
		AudioServer.set_bus_mute(0, true)
		# sem foco o quanto antes: quem roda o teste está usando outro programa (tools/rodar_sem_foco.sh)
		get_window().unfocusable = true


func _ready() -> void:
	if em_teste_automatico():
		_janela_de_teste.call_deferred()
	elif OS.has_feature("editor") and not OS.has_feature("embedded_in_editor") and DisplayServer.get_name() != "embedded":
		# aberto pelo editor: abre maximizado numa janela própria (window/size/mode.editor=2: maximizado o editor não
		# embute o jogo na aba Game, e não é a tela cheia do Mac, que troca de mesa e parecia minimizar), vem
		# para a frente e pega o foco
		_trazer_para_frente.call_deferred()


func _trazer_para_frente() -> void:
	await get_tree().process_frame
	DisplayServer.window_move_to_foreground()
	get_window().grab_focus()


## Janela pequena no canto, sem ficar por cima e sem pegar o foco (quem roda o teste pode estar usando
## outro programa). A imagem continua em 1920x1080, só mostrada reduzida.
func _janela_de_teste() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_size = Vector2i(1920, 1080)
	w.unfocusable = true
	var tela := DisplayServer.screen_get_usable_rect(w.current_screen)
	var tam := Vector2i(Vector2(480, 270) * DisplayServer.screen_get_scale(w.current_screen))
	w.size = tam
	w.position = tela.end - tam - Vector2i(24, 24)


func em_teste_automatico() -> bool:
	return argumento("--captura=") != ""


func argumento(prefixo: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefixo):
			return a.trim_prefix(prefixo)
	return ""


func _registrar() -> void:
	for acao in ACOES:
		if InputMap.has_action(acao):
			continue
		InputMap.add_action(acao, 0.4)
		for tecla in ACOES[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			InputMap.action_add_event(acao, ev)
		if JOYPAD_BOTOES.has(acao):
			var jb := InputEventJoypadButton.new()
			jb.button_index = JOYPAD_BOTOES[acao]
			InputMap.action_add_event(acao, jb)
		if MOUSE_BOTOES.has(acao):
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BOTOES[acao]
			InputMap.action_add_event(acao, mb)


## Tela cheia (o jogo abre assim) e janela: F11 ou Alt+Enter, em qualquer tela.
func _unhandled_input(event: InputEvent) -> void:
	if em_teste_automatico():
		return
	var alt_enter := false
	if event is InputEventKey:
		var k := event as InputEventKey
		alt_enter = k.pressed and not k.echo and k.keycode == KEY_ENTER and k.alt_pressed
	if event.is_action_pressed("tela_cheia") or alt_enter:
		alternar_tela_cheia()
		get_viewport().set_input_as_handled()


func alternar_tela_cheia() -> void:
	var w := get_window()
	var cheia := w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	w.mode = Window.MODE_WINDOWED if cheia else Window.MODE_FULLSCREEN
	Jogo.preferencia("tela_cheia", not cheia)
