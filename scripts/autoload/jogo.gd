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
var passou_login := false ## já apertou a tecla do login nesta sessão (voltando da jornada, vai direto ao menu)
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
	"jornadas": 0, ## jornadas terminadas (a primeira é sempre no Estágio I)
	"centelhas": 0, ## a moeda de fora da jornada (Acampamento)
	"melhorias": {}, ## melhoria do Acampamento -> nível comprado
	"amuleto_partida": "", ## o amuleto pago para levar na próxima jornada (gasta ao partir)
	"estagios": {}, ## guia -> maior Estágio liberado (1 a 5)
}

## O Acampamento: o que as Centelhas compram fora da jornada (fica para sempre). Cada nível custa o seu preço.
const MELHORIAS := {
	"terreno": {"nome": "Terra Fértil", "custos": [6, 12, 20],
		"texto": "A jornada começa com Terrenos já na estrada (Floresta, Campo de Trigo e Rio, um por nível)."},
	"jogadas": {"nome": "Mãos Firmes", "custos": [10, 24],
		"texto": "+1 carta posta na estrada por Etapa, por nível."},
	"ouro": {"nome": "Bolsa de Partida", "custos": [4, 8, 14],
		"texto": "+2 Ouro no começo da jornada, por nível."},
	"redesenho": {"nome": "Olho de Cartógrafo", "custos": [8],
		"texto": "+1 redesenho por Etapa."},
}
## O amuleto para levar (pago a cada jornada): o preço pela raridade (os Lendários não vão).
const PRECO_AMULETO_PARTIDA := [5, 8, 12]


var preferencias := {
	"tela_cheia": true,
	"volume": 0.8,
	"previa": true, ## a barra do Limiar mostra a Luz prevista
	"tutorial": true, ## a Mira ensina na primeira jornada
	"tutorial_visto": false,
}


func _ready() -> void:
	carregar()
	# rodando pelo editor (F5), a janela fica como abriu (maximizada, numa janela própria, na frente): a tela
	# cheia do Mac troca de mesa e parecia que o jogo minimizava. O jogo exportado abre em tela cheia.
	_aplicar_preferencias(not OS.has_feature("editor"))


func preferencia(nome: String, valor: Variant) -> void:
	preferencias[nome] = valor
	_aplicar_preferencias()
	salvar()


func pref(nome: String) -> Variant:
	return preferencias.get(nome)


func _aplicar_preferencias(janela := true) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.001, float(preferencias["volume"]))))
	if Entrada.em_teste_automatico() or not janela:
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


## Uma jornada nova. `estagio` -1: o maior liberado para o guia (a primeira jornada é sempre no I). O que foi
## comprado no Acampamento entra, e o amuleto de partida é gasto.
func nova_run(guia: String, semente := 0, estagio := -1) -> Run:
	if estagio < 1:
		estagio = estagio_liberado(guia) if semente == 0 else 2
	var extras := {"estagio": estagio}
	for m in MELHORIAS:
		extras[m] = nivel_melhoria(m)
	var amuleto := String(progresso["amuleto_partida"])
	if amuleto != "" and semente == 0:
		extras["amuleto"] = amuleto
		progresso["amuleto_partida"] = ""
		salvar()
	run = Run.nova(guia, semente, desbloqueios(), extras)
	return run


# ======================================================================
# Estágios e Acampamento (Centelhas)
# ======================================================================

func estagio_liberado(guia: String) -> int:
	if int(progresso["jornadas"]) == 0:
		return 1
	return clampi(int((progresso["estagios"] as Dictionary).get(guia, 1)), 1, Run.ESTAGIOS.size())


func nivel_melhoria(id: String) -> int:
	return int((progresso["melhorias"] as Dictionary).get(id, 0))


## O preço do próximo nível (-1: já está no máximo).
func custo_melhoria(id: String) -> int:
	var custos: Array = MELHORIAS[id]["custos"]
	var n := nivel_melhoria(id)
	return int(custos[n]) if n < custos.size() else -1


func comprar_melhoria(id: String) -> bool:
	var c := custo_melhoria(id)
	if c < 0 or int(progresso["centelhas"]) < c:
		return false
	progresso["centelhas"] = int(progresso["centelhas"]) - c
	(progresso["melhorias"] as Dictionary)[id] = nivel_melhoria(id) + 1
	salvar()
	return true


func preco_amuleto_partida(id: String) -> int:
	var rar := int(Cartas.AMULETOS[id]["rar"])
	return int(PRECO_AMULETO_PARTIDA[rar]) if rar < PRECO_AMULETO_PARTIDA.size() else -1


## Paga um amuleto para levar na próxima jornada (troca o que estava escolhido: devolve as Centelhas dele).
func comprar_amuleto_partida(id: String) -> bool:
	var p := preco_amuleto_partida(id)
	if p < 0:
		return false
	var antes := String(progresso["amuleto_partida"])
	var devolve := preco_amuleto_partida(antes) if antes != "" else 0
	if int(progresso["centelhas"]) + devolve < p:
		return false
	progresso["centelhas"] = int(progresso["centelhas"]) + devolve - p
	progresso["amuleto_partida"] = id
	salvar()
	return true


## Quantas Centelhas a jornada rende: 2 por Limiar vencido, 1 por Covil vencido e, vencendo o Guardião, 5 e mais
## 1 por Estágio acima do I.
static func centelhas_da_jornada(r: Run, vitoria: bool) -> int:
	var n := 2 * r.etapas_vencidas + r.covis_vencidos
	if vitoria:
		n += 5 + (r.estagio - 1)
	return n


## O fim da jornada: soma as Centelhas, conta a jornada e, vencendo, libera o próximo Estágio do guia.
## Devolve {"centelhas": ganhas, "total": saldo, "estagio_novo": 0 ou o Estágio liberado}.
func registrar_fim(r: Run, vitoria: bool) -> Dictionary:
	var ganhas := centelhas_da_jornada(r, vitoria)
	progresso["centelhas"] = int(progresso["centelhas"]) + ganhas
	progresso["jornadas"] = int(progresso["jornadas"]) + 1
	var novo := 0
	var estagios: Dictionary = progresso["estagios"]
	var atual := int(estagios.get(r.guia, 1))
	if vitoria and r.estagio >= atual and atual < Run.ESTAGIOS.size():
		novo = atual + 1
		estagios[r.guia] = novo
	salvar()
	return {"centelhas": ganhas, "total": int(progresso["centelhas"]), "estagio_novo": novo}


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
