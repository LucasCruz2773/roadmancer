extends Node
## Estado que atravessa as cenas: a run em andamento, o progresso salvo (desbloqueios da demo, recordes), as
## opções de quem joga (tela cheia, volume, prévia da Luz, tutorial) e a jornada salva (o Continuar do
## menu: a run é guardada no começo de cada Etapa e apagada quando a jornada acaba).
## O progresso e as opções ficam em user://progresso.cfg; a jornada, em user://jornada.sav.
##
## Desbloqueios da demo (docs/GDD.md, "Desbloqueios da demo"): o que a Feira pode oferecer e o Corvin.

const CENA_MENU := "res://scenes/menu_principal.tscn"
const CENA_PARTIDA := "res://scenes/partida.tscn"
const ARQUIVO := "user://progresso.cfg"
const ARQUIVO_JORNADA := "user://jornada.sav"

var run: Run
var progresso := {
	"corvin": false, ## vencer a Etapa 1 com a Mira
	"arena_templo_moinho": false, ## vencer a Etapa 3 pela primeira vez
	"dragao": false, ## vencer 15 Covis no total
	"po_pacto": false, ## completar 3 Constelações diferentes
	"arvore": false, ## completar Bosque Antigo 3 vezes
	"estrada_sem_fim": false, ## vencer o Espantalho Faminto
	"covis": 0,
	"bosques": 0,
	"constelacoes": {},
	"recorde_luz": 0,
	"vitorias": 0,
}


var preferencias := {
	"tela_cheia": true,
	"volume": 0.8,
	"previa": true, ## a barra do Limiar mostra a Luz prevista
	"tutorial": true, ## a Mira ensina na primeira jornada
	"tutorial_visto": false,
}


func _ready() -> void:
	carregar()
	_aplicar_preferencias()


func preferencia(nome: String, valor: Variant) -> void:
	preferencias[nome] = valor
	_aplicar_preferencias()
	salvar()


func pref(nome: String) -> Variant:
	return preferencias.get(nome)


func _aplicar_preferencias() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, float(preferencias["volume"]))))
	if Entrada.em_teste_automatico():
		return
	var w := get_window()
	var cheia := w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	if bool(preferencias["tela_cheia"]) != cheia:
		w.mode = Window.MODE_FULLSCREEN if preferencias["tela_cheia"] else Window.MODE_WINDOWED


# ======================================================================
# a jornada salva (Continuar)
# ======================================================================

func tem_jornada() -> bool:
	return FileAccess.file_exists(ARQUIVO_JORNADA)


func salvar_jornada() -> void:
	if run == null or Entrada.em_teste_automatico():
		return
	var f := FileAccess.open(ARQUIVO_JORNADA, FileAccess.WRITE)
	if f:
		f.store_var(run.para_dict())


func continuar_jornada() -> Run:
	var f := FileAccess.open(ARQUIVO_JORNADA, FileAccess.READ)
	if f == null:
		return null
	var d: Variant = f.get_var()
	if not d is Dictionary:
		return null
	run = Run.de_dict(d, desbloqueios())
	return run


func apagar_jornada() -> void:
	if FileAccess.file_exists(ARQUIVO_JORNADA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_JORNADA))


func nova_run(guia: String, semente := 0) -> Run:
	run = Run.nova(guia, semente, desbloqueios())
	return run


func desbloqueios() -> Dictionary:
	return {
		"arena_templo_moinho": progresso["arena_templo_moinho"],
		"dragao": progresso["dragao"],
		"po_pacto": progresso["po_pacto"],
		"arvore": progresso["arvore"],
	}


func guia_liberada(guia: String) -> bool:
	if guia == "mira":
		return true
	if guia == "corvin":
		return bool(progresso["corvin"])
	return false


## Depois de cada Etapa: atualiza o progresso e devolve os nomes do que acabou de ser liberado.
func registrar_etapa(r: Run, resumo: Dictionary) -> Array[String]:
	var novos: Array[String] = []
	progresso["recorde_luz"] = maxi(int(progresso["recorde_luz"]), int(resumo["luz"]))
	progresso["covis"] = r.covis_vencidos if r.covis_vencidos > int(progresso["covis"]) else progresso["covis"]
	var vistas: Dictionary = progresso["constelacoes"]
	for chave in r.constelacoes_feitas:
		vistas[chave] = maxi(int(vistas.get(chave, 0)), int(r.constelacoes_feitas[chave]))
	progresso["bosques"] = maxi(int(progresso["bosques"]), int(r.constelacoes_feitas.get("bosque", 0)))
	if resumo["venceu"]:
		if resumo["etapa"] == 1 and r.guia == "mira" and not progresso["corvin"]:
			progresso["corvin"] = true
			novos.append("Corvin, o Mercador")
		if resumo["etapa"] >= 3 and not progresso["arena_templo_moinho"]:
			progresso["arena_templo_moinho"] = true
			novos.append("Arena, Templo e Moinho na Feira")
		if resumo["vitoria_final"] and not progresso["estrada_sem_fim"]:
			progresso["estrada_sem_fim"] = true
			novos.append("Estrada Sem Fim")
		if resumo["vitoria_final"]:
			progresso["vitorias"] = int(progresso["vitorias"]) + 1
	if int(progresso["covis"]) >= 15 and not progresso["dragao"]:
		progresso["dragao"] = true
		novos.append("Caverna do Dragão na Feira")
	if vistas.size() >= 3 and not progresso["po_pacto"]:
		progresso["po_pacto"] = true
		novos.append("Pó de Estrela e Pacto da Bruma na Feira")
	if int(progresso["bosques"]) >= 3 and not progresso["arvore"]:
		progresso["arvore"] = true
		novos.append("Árvore-Mundo na Feira")
	r.desbloqueios = desbloqueios()
	salvar()
	return novos


func salvar() -> void:
	if Entrada.em_teste_automatico():
		return # o teste não mexe no progresso de quem joga
	var cfg := ConfigFile.new()
	for k in progresso:
		cfg.set_value("progresso", k, progresso[k])
	for k in preferencias:
		cfg.set_value("preferencias", k, preferencias[k])
	cfg.save(ARQUIVO)


func carregar() -> void:
	if Entrada.em_teste_automatico():
		return
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) != OK:
		return
	for k in progresso:
		progresso[k] = cfg.get_value("progresso", k, progresso[k])
	# o Bento virou Corvin: quem já tinha liberado continua com ele liberado
	if bool(cfg.get_value("progresso", "bento", false)):
		progresso["corvin"] = true
	for k in preferencias:
		preferencias[k] = cfg.get_value("preferencias", k, preferencias[k])
