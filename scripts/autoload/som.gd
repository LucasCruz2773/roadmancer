extends Node
## Música, ambiente e efeitos (autoload "Som"). Os sons provisórios são gerados por
## `python3 tools/gerar_audio.py` em assets/audio/ (notas/, sfx/, ambiente/); o som definitivo substitui
## os arquivos mantendo os nomes. Som que não existe é ignorado em silêncio.
##
## A escada sonora da Procissão (GDD, "Motor de dopamina"): cada disparo toca a próxima nota de uma
## escala pentatônica, com o timbre do tipo da carta (flauta para Terreno, alaúde para Povoado, tambor
## para Covil, harpa para Maravilha, sino para Feitiço). Uma volta longa vira uma melodia que sobe.
##   Som.nota(Cartas.Tipo.TERRENO, 3)   a 4ª nota da escada
##   Som.efeito("gongo")                efeito avulso; Som.efeito("moeda", -6.0, 1.2) com ajuste e tom
##   Som.ambiente("bruma")              som de fundo em laço

const PASTA := "res://assets/audio/"
const VOZES := 14
## Pentatônica maior (dó, ré, mi, sol, lá) em semitons; a escada sobe três oitavas e volta.
const PENTATONICA := [0, 2, 4, 7, 9]
const DEGRAUS := 15
const TIMBRE := ["flauta", "alaude", "tambor", "harpa", "sino"]
## Nível de cada som (dB), para a mixagem ficar toda aqui.
const MIXAGEM := {
	"notas/flauta": -9.0, "notas/alaude": -8.0, "notas/tambor": -6.0, "notas/harpa": -8.0, "notas/sino": -10.0,
	"sfx/carta_voa": -10.0, "sfx/carta_bate": -6.0, "sfx/popup": -8.0, "sfx/gongo": -6.0,
	"sfx/sopro_fogo": -8.0, "sfx/aparo": -4.0, "sfx/esquiva": -8.0, "sfx/acerto": -6.0, "sfx/aviso": -8.0,
	"sfx/contra_ataque": -5.0, "sfx/acorde": -6.0, "sfx/bruma_recua": -6.0, "sfx/moeda": -12.0,
	"sfx/fanfarra": -6.0, "sfx/lanterna_apaga": -5.0, "sfx/coro": -7.0, "sfx/ui_clique": -10.0,
	"sfx/ui_passa": -16.0, "sfx/devora": -6.0, "sfx/salto": -6.0,
	"ambiente/bruma": -14.0,
}

var volume_efeitos := 0.8:
	set(v):
		volume_efeitos = clampf(v, 0.0, 1.0)
		_aplicar_volume()

var _vozes: Array[AudioStreamPlayer] = []
var _proxima := 0
var _ambiente: AudioStreamPlayer
var _ambiente_atual := ""
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in VOZES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_vozes.append(p)
	_ambiente = AudioStreamPlayer.new()
	add_child(_ambiente)
	_aplicar_volume()


func _carregar(nome: String) -> AudioStream:
	if _cache.has(nome):
		return _cache[nome]
	var s: AudioStream = null
	for ext in [".wav", ".ogg", ".mp3"]:
		var caminho: String = PASTA + nome + str(ext)
		if ResourceLoader.exists(caminho):
			s = load(caminho)
			break
	_cache[nome] = s
	return s


func _voz() -> AudioStreamPlayer:
	for k in VOZES:
		var p := _vozes[(_proxima + k) % VOZES]
		if not p.playing:
			_proxima = (_proxima + k + 1) % VOZES
			return p
	var p := _vozes[_proxima]
	_proxima = (_proxima + 1) % VOZES
	return p


func efeito(nome: String, ajuste_db := 0.0, tom := 1.0) -> void:
	var s := _carregar("sfx/" + nome)
	if s == null:
		return
	var p := _voz()
	p.stream = s
	p.volume_db = float(MIXAGEM.get("sfx/" + nome, -8.0)) + ajuste_db
	p.pitch_scale = tom
	p.play()


## A nota `degrau` da escada sonora (0 = a mais grave), no timbre do tipo da carta.
func nota(tipo_carta: int, degrau: int, ajuste_db := 0.0) -> void:
	var timbre: String = TIMBRE[clampi(tipo_carta, 0, TIMBRE.size() - 1)]
	var s := _carregar("notas/" + timbre)
	if s == null:
		return
	var d := degrau % (DEGRAUS * 2 - 2)
	if d >= DEGRAUS:
		d = DEGRAUS * 2 - 2 - d # sobe e desce, sem estourar o agudo
	var semitons: int = PENTATONICA[d % 5] + 12 * (d / 5)
	var p := _voz()
	p.stream = s
	p.volume_db = float(MIXAGEM.get("notas/" + timbre, -8.0)) + ajuste_db
	p.pitch_scale = pow(2.0, semitons / 12.0)
	p.play()


func ambiente(nome: String) -> void:
	if nome == _ambiente_atual:
		return
	_ambiente_atual = nome
	var s := _carregar("ambiente/" + nome) if nome != "" else null
	if s == null:
		_ambiente.stop()
		return
	if s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	_ambiente.stream = s
	_ambiente.volume_db = float(MIXAGEM.get("ambiente/" + nome, -12.0))
	_ambiente.play()


func _aplicar_volume() -> void:
	var db := linear_to_db(maxf(volume_efeitos, 0.0001) / 0.8)
	AudioServer.set_bus_volume_db(0, db)
