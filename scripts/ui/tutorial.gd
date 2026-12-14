class_name Tutorial
extends Control
## A Mira ensina o jogo na primeira jornada: o retrato dela (um Boneco 3D renderizado pequeno, que acena e
## respira), um balão de pergaminho com uma frase curta e uma seta dourada pulando em cima do que importa.
## Cada passo aparece uma vez. "Pular" desliga o resto; nas Opções dá para rever. No teste automático, nada.

signal entendeu

const PASSOS := {
	"boas_vindas": {"texto": "Sou a Mira, a cartógrafa. A Bruma engole o que fica no escuro: a nossa luz vem das cartas que viram estrada.",
		"seta": Vector2(-1, -1)},
	"arrastar": {"texto": "Arraste uma carta da mão até uma casa da estrada. Ela se desdobra e vira um pedaço do caminho.",
		"seta": Vector2(960, 760)},
	"selos": {"texto": "Os selos da carta dizem o que ela rende: Brilho (âmbar) e Fervor (vermelho). No fim da volta, Brilho × Fervor = Luz.",
		"seta": Vector2(760, 70)},
	"previa": {"texto": "Esta barra mostra a Luz que a estrada vai fazer. Encha até a estrela do Limiar e a Bruma recua.",
		"seta": Vector2(1330, 150)},
	"desfazer": {"texto": "Errou? Aperte a seta (ou Z) para desfazer. Cartas que combinam lado a lado rendem mais.",
		"seta": Vector2(238, 980)},
	"partir": {"texto": "Estrada pronta! Aperte PARTIR e veja a caravana dar a volta.", "seta": Vector2(1755, 890)},
	"covil": {"texto": "Um Covil! Quando o anel vermelho fechar na escolta, aperte ESPAÇO para aparar. Aparo perfeito rende Ímpeto.",
		"seta": Vector2(-1, -1)},
	"feira": {"texto": "A Feira do Mercador! Clique numa carta ou amuleto para comprar com Ouro. Depois, siga viagem.",
		"seta": Vector2(1600, 190)},
}

var _feitos := {}
var _ativo := ""
var _painel: Control
var _texto: Label
var _seta: Seta
var _retrato: SubViewport
var _mira: Boneco


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 90


func _ready() -> void:
	_montar()
	visible = false


## Se a Mira ainda ensina (primeira jornada, opção ligada e fora do teste).
func ligado() -> bool:
	return bool(Jogo.pref("tutorial")) and not bool(Jogo.pref("tutorial_visto")) and not Entrada.em_teste_automatico()


## Mostra o passo (uma vez só) e não segura o jogo.
func mostrar(passo: String) -> void:
	if not ligado() or _feitos.has(passo):
		return
	_feitos[passo] = true
	_ativo = passo
	var d: Dictionary = PASSOS[passo]
	_texto.text = d["texto"]
	var alvo: Vector2 = d["seta"]
	_seta.visible = alvo.x >= 0.0
	_seta.alvo = alvo
	visible = true
	_painel.scale = Vector2(0.6, 0.6)
	_painel.create_tween().tween_property(_painel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _mira:
		_mira.acao("acena")
	Som.efeito("ui_passa", -2.0, 0.9)
	if passo == "feira":
		Jogo.preferencia("tutorial_visto", true)


## Mostra o passo e espera o "Entendi" (o Covil não começa antes de a pessoa ler).
func esperar(passo: String) -> void:
	if not ligado() or _feitos.has(passo):
		return
	mostrar(passo)
	await entendeu


func fechar() -> void:
	if _ativo == "":
		return
	_ativo = ""
	visible = false
	entendeu.emit()


func pular() -> void:
	Jogo.preferencia("tutorial_visto", true)
	fechar()


func _montar() -> void:
	_painel = PanelContainer.new()
	_painel.add_theme_stylebox_override("panel", Estilo.moldura(Estilo.PAPEL, true, 18))
	_painel.position = Vector2(24, 300)
	_painel.custom_minimum_size = Vector2(620, 0)
	_painel.pivot_offset = Vector2(0, 120)
	_painel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_painel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	_painel.add_child(h)
	# o retrato: a Mira em 3D, pequena, ampliada 3x sem borrar
	var moldura := PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", Estilo.moldura(Estilo.UI_NOITE, true, 6))
	h.add_child(moldura)
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(144, 180)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	moldura.add_child(tr)
	_retrato = SubViewport.new()
	_retrato.size = Vector2i(48, 60)
	_retrato.own_world_3d = true
	_retrato.transparent_bg = false
	_retrato.msaa_3d = Viewport.MSAA_DISABLED
	_retrato.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_retrato)
	_montar_retrato()
	tr.texture = _retrato.get_texture()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Estilo.rotulo("MIRA, A CARTÓGRAFA", Estilo.F_PEQUENA, Color("#2f5a52"), true))
	_texto = Estilo.rotulo("", Estilo.F_PEQUENA, Estilo.TINTA)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD
	_texto.custom_minimum_size = Vector2(420, 96)
	v.add_child(_texto)
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 12)
	v.add_child(botoes)
	var ok := Estilo.botao("ENTENDI", Estilo.F_PEQUENA, Estilo.BRILHO_CLARO)
	ok.pressed.connect(fechar)
	botoes.add_child(ok)
	var pula := Estilo.botao("PULAR TUTORIAL", Estilo.F_PEQUENA)
	pula.pressed.connect(pular)
	botoes.add_child(pula)
	_seta = Seta.new()
	add_child(_seta)


func _montar_retrato() -> void:
	var raiz := Node3D.new()
	_retrato.add_child(raiz)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#16222a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7d93a3")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("#ffd2a0")
	sol.light_energy = 1.2
	raiz.add_child(sol)
	sol.basis = Basis.looking_at(Vector3(-0.5, -0.4, -1.0).normalized(), Vector3.UP)
	_mira = Boneco.criar("mira")
	raiz.add_child(_mira)
	_mira.olhar_para(Vector3(0.35, 0, 1), true)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.62
	cam.position = Vector3(0, 0.74, 3.0)
	raiz.add_child(cam)
	cam.look_at(Vector3(0, 0.74, 0), Vector3.UP)
	cam.current = true


## A seta dourada que pula em cima do que a Mira está mostrando.
class Seta extends Control:
	var alvo := Vector2.ZERO
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		var p := alvo + Vector2(0, -40 - absf(sin(_t * 5.0)) * 18.0)
		var pts := PackedVector2Array([p + Vector2(-24, -30), p + Vector2(24, -30), p + Vector2(0, 6)])
		var contorno := PackedVector2Array([p + Vector2(-30, -34), p + Vector2(30, -34), p + Vector2(0, 12)])
		draw_colored_polygon(contorno, Estilo.UI_CONTORNO)
		draw_colored_polygon(pts, Estilo.UI_OURO_CLARO)
		draw_rect(Rect2(p + Vector2(-9, -60), Vector2(18, 30)), Estilo.UI_CONTORNO)
		draw_rect(Rect2(p + Vector2(-6, -57), Vector2(12, 27)), Estilo.UI_OURO)
