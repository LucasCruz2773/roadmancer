extends Node
## Estado que atravessa as cenas: a run em andamento e o progresso salvo (desbloqueios da demo,
## recordes). O progresso fica em user://progresso.cfg.
##
## Desbloqueios da demo (docs/GDD.md, "Desbloqueios da demo"): o que a Feira pode oferecer e o Bento.

const CENA_MENU := "res://scenes/menu_principal.tscn"
const CENA_PARTIDA := "res://scenes/partida.tscn"
const ARQUIVO := "user://progresso.cfg"

var run: Run
var progresso := {
	"bento": false, ## vencer a Etapa 1 com a Mira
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


func _ready() -> void:
	carregar()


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
	if guia == "bento":
		return bool(progresso["bento"])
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
		if resumo["etapa"] == 1 and r.guia == "mira" and not progresso["bento"]:
			progresso["bento"] = true
			novos.append("Bento Ouro-Fino, o Mercador")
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
	cfg.save(ARQUIVO)


func carregar() -> void:
	if Entrada.em_teste_automatico():
		return
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) != OK:
		return
	for k in progresso:
		progresso[k] = cfg.get_value("progresso", k, progresso[k])
