class_name Tutorial
extends Control
## A Mira ensina o jogo na primeira jornada: o retrato dela em pixel art (tools/pixel/retratos.lua, pisca),
## um balão de pergaminho com uma frase curta e uma seta dourada pulando em cima do que importa.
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
var _retrato: TextureRect
var _atlas: AtlasTexture
var _t := 0.0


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
	# o retrato da Mira, em pixel art, ampliado 3x (pisca de vez em quando)
	var moldura := PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", Estilo.moldura(Estilo.UI_NOITE, true, 6))
	h.add_child(moldura)
	_atlas = AtlasTexture.new()
	_atlas.atlas = load("res://assets/sprites/retrato_mira_sheet.png")
	_atlas.region = Rect2(0, 0, 48, 48)
	_retrato = TextureRect.new()
	_retrato.texture = _atlas
	_retrato.custom_minimum_size = Vector2(144, 144)
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_SCALE
	moldura.add_child(_retrato)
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


func _process(delta: float) -> void:
	if not visible or _atlas == null:
		return
	_t += delta
	var q := 1 if fmod(_t, 2.8) > 2.65 else 0
	_atlas.region = Rect2(q * 48, 0, 48, 48)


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
