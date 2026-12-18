class_name Run
extends RefCounted
## Uma jornada (run) pela Região da demo, o Vale das Lanternas: 5 Etapas e o Guardião
## (docs/GDD.md, "Loop principal" e "Região da demo"). Só regras, sem tela: a partida
## (scripts/partida.gd) chama estes métodos e mostra o resultado.
##
## Ciclo de uma Etapa: comecar_etapa() compra a mão; o jogador põe até 3 cartas (por_na_casa / lancar)
## e pode redesenhar 2; a Procissão (nova_procissao) dá a volta; encerrar_etapa(luz) decide se a Bruma
## recua (Excedente vira Ouro) ou se a caravana perde uma Lanterna; depois vem a Feira (abrir_feira).
##
## O baralho guarda as cartas que não estão na estrada nem na mão. Carta posta na estrada sai do
## baralho; carta coberta por outra volta para ele; as da mão voltam no fim da Etapa (docs/DECISOES.md).

const CASAS := 16
const ETAPAS := 6 ## 5 Etapas e o Guardião
const LIMIARES := [100, 300, 800, 2000, 4500, 8000]
const OURO_BASE := [3, 3, 4, 4, 5, 8]
const OURO_INICIO := 4
const LANTERNAS_INICIO := 3
const ESCOLTA_BASE := 3
const MAO := 5
const JOGADAS := 3
const REDESENHOS := 2
const MAX_AMULETOS := 5
const REGIAO := "Vale das Lanternas"
## Os cinco Estágios de cada guia (a dificuldade da jornada): cada um muda alguma coisa e aperta um pouco mais.
## O I é a porta de entrada (a primeira jornada é sempre nele); o II é o Vale como o GDD pensou. Vencer um
## Estágio com um guia libera o próximo para ele (Jogo.registrar_fim).
## limiar: multiplica os Limiares; lanternas; ouro: a mais no começo; devorada: casa que já começa devorada;
## forca: a mais nos Covis; feira: Ouro a mais nos preços; excedente: quanto do Ouro do Excedente fica.
const ESTAGIOS := [
	{"nome": "Primeira Luz", "limiar": 0.7, "lanternas": 4, "ouro": 2,
		"texto": "Limiares 30% menores, 4 Lanternas e +2 Ouro. Para aprender a estrada."},
	{"nome": "Vale das Lanternas", "limiar": 1.0,
		"texto": "A jornada como foi pensada: 3 Lanternas e os Limiares do Vale."},
	{"nome": "Bruma Espessa", "limiar": 1.15, "devorada": 13,
		"texto": "Limiares 15% maiores, e a jornada começa com uma casa já devorada pela Bruma."},
	{"nome": "Noite dos Covis", "limiar": 1.3, "forca": 1, "feira": 1,
		"texto": "Limiares 30% maiores, Covis com +1 de Força e a Feira 1 Ouro mais cara."},
	{"nome": "Coração da Bruma", "limiar": 1.5, "lanternas": 2, "excedente": 0.5,
		"texto": "Limiares 50% maiores, só 2 Lanternas e o Excedente rende metade do Ouro."},
]
## Os Terrenos que a Terra Fértil (Acampamento) já deixa na estrada: casa e carta, na ordem dos níveis.
const TERRA_FERTIL := [[1, "floresta"], [5, "trigo"], [9, "rio"]]
const GUARDIAO := "Espantalho Faminto"

var guia := "mira"
var estagio := 2 ## 1 a 5 (Run.ESTAGIOS); 2 é o Vale do GDD (o teste de regras usa este)
var jogadas_extra := 0 ## Mãos Firmes (Acampamento)
var redesenhos_extra := 0 ## Olho de Cartógrafo (Acampamento)
var etapas_vencidas := 0 ## Limiares vencidos na jornada (as Centelhas contam)
var rng := RandomNumberGenerator.new()
var semente := 0
var estrada: Array[Casa] = []
var baralho: Array[CartaMao] = []
var mao: Array[CartaMao] = []
var etapa := 1
var lanternas := LANTERNAS_INICIO
var lanternas_max := LANTERNAS_INICIO
var ouro := OURO_INICIO
var escolta_perm := 0
var escolta_temp := 0
var amuletos: Array[String] = []
var jogadas := JOGADAS
var redesenhos := REDESENHOS
var habilidade_usada := false
var pacto := false ## Pacto da Bruma: a próxima volta vale ×3; se falhar, −2 Lanternas
var cometa := false ## evento Cometa: as edições valem em dobro na próxima volta
var bruma_espessa := false ## evento: Limiar +20%, Excedente em dobro
var estatua := 0 ## Fervor da Estátua do Viajante
var cantil := 0 ## Fervor do Cantil do Peregrino
var covis_vencidos := 0
var constelacoes_feitas := {} ## chave -> vezes (na run)
var desbloqueios := {} ## do progresso salvo (Jogo): o que a Feira pode oferecer
var feira_cartas: Array[String] = []
var feira_amuletos: Array[String] = []
var feira_desconto := -1 ## índice do amuleto pela metade do preço (Mercador Errante)
var custo_troca := 2
var ultima_contribuicao: Array[float] = []
var recorde_luz := 0
var _uid := 0


## `extras` (Jogo.nova_run): o Estágio escolhido e o que foi comprado no Acampamento: {"estagio", "terreno",
## "jogadas", "ouro", "redesenho", "amuleto"}.
static func nova(p_guia: String, p_semente := 0, p_desbloqueios := {}, extras := {}) -> Run:
	var r := Run.new()
	r.guia = p_guia
	r.semente = p_semente if p_semente != 0 else randi()
	r.rng.seed = r.semente
	r.desbloqueios = p_desbloqueios
	for i in CASAS:
		r.estrada.append(Casa.new())
	var lista: Dictionary = Cartas.GUIAS.get(p_guia, {}).get("baralho", {})
	for id in lista:
		for k in int(lista[id]):
			r.baralho.append(r.nova_carta(id))
	r.estagio = clampi(int(extras.get("estagio", 2)), 1, ESTAGIOS.size())
	var e: Dictionary = ESTAGIOS[r.estagio - 1]
	r.lanternas = int(e.get("lanternas", LANTERNAS_INICIO))
	r.lanternas_max = r.lanternas
	r.ouro = OURO_INICIO + int(e.get("ouro", 0)) + 2 * int(extras.get("ouro", 0))
	if e.has("devorada"):
		r.estrada[int(e["devorada"])].devorada = true
	r.jogadas_extra = int(extras.get("jogadas", 0))
	r.redesenhos_extra = int(extras.get("redesenho", 0))
	for k in mini(int(extras.get("terreno", 0)), TERRA_FERTIL.size()):
		var casa: Casa = r.estrada[int(TERRA_FERTIL[k][0])]
		if not casa.devorada:
			casa.por(r.nova_carta(String(TERRA_FERTIL[k][1])))
	var amuleto := String(extras.get("amuleto", ""))
	if Cartas.AMULETOS.has(amuleto):
		r.ganhar_amuleto(amuleto)
	return r


func dados_estagio() -> Dictionary:
	return ESTAGIOS[clampi(estagio, 1, ESTAGIOS.size()) - 1]


## Um amuleto entra para a caravana (da Feira ou do Acampamento).
func ganhar_amuleto(id: String) -> void:
	amuletos.append(id)
	if id == "lanterna_eterna":
		lanternas_max += 1
		lanternas += 1


func nova_carta(id: String) -> CartaMao:
	_uid += 1
	return CartaMao.new(id, _uid)


# ======================================================================
# Etapa
# ======================================================================

func eh_guardiao() -> bool:
	return etapa >= ETAPAS


func limiar() -> int:
	var l: int = LIMIARES[mini(etapa, ETAPAS) - 1]
	l = int(round(l * float(dados_estagio().get("limiar", 1.0))))
	if bruma_espessa:
		l = int(round(l * 1.2))
	return l


func escolta_total() -> int:
	var t := 0
	for c in estrada:
		if c.id_efetivo() == "taverna" and not c.devorada:
			t += 1
	return ESCOLTA_BASE + escolta_perm + escolta_temp + t


func tamanho_mao() -> int:
	var n := MAO
	for c in estrada:
		if c.id() == "guilda" and not c.devorada:
			n += 1
	return n


func tem_amuleto(id: String) -> bool:
	return amuletos.has(id)


## Voltas da caravana nesta Etapa (a Bota de Sete Léguas dá uma extra a cada 3 Etapas).
func voltas_da_etapa() -> int:
	return 2 if tem_amuleto("bota") and etapa % 3 == 0 else 1


func comecar_etapa() -> void:
	jogadas = JOGADAS + jogadas_extra
	redesenhos = REDESENHOS + redesenhos_extra + (1 if tem_amuleto("bussola") else 0)
	habilidade_usada = false
	escolta_temp = 0
	_embaralhar()
	comprar(tamanho_mao())


## Etapa 1 é o tutorial embutido: só Terrenos na mão.
func _so_terrenos() -> bool:
	return etapa == 1


func _embaralhar() -> void:
	for k in range(baralho.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var t := baralho[k]
		baralho[k] = baralho[j]
		baralho[j] = t


## Compra n cartas do topo (o fim do array). Devolve as compradas.
func comprar(n: int) -> Array[CartaMao]:
	var novas: Array[CartaMao] = []
	for k in n:
		var idx := baralho.size() - 1
		if _so_terrenos():
			while idx >= 0 and baralho[idx].tipo() != Cartas.Tipo.TERRENO:
				idx -= 1
		if idx < 0:
			break
		var c: CartaMao = baralho[idx]
		baralho.remove_at(idx)
		mao.append(c)
		novas.append(c)
	return novas


## "" se pode; senão, o motivo (para a dica na tela).
func pode_por(c: CartaMao, i: int) -> String:
	if jogadas <= 0:
		return "Já foram 3 cartas nesta Etapa."
	if not Cartas.ocupa_casa(c.id):
		return "Feitiço não ocupa casa."
	if i < 0 or i >= CASAS:
		return "Fora da estrada."
	if estrada[i].devorada:
		return "A Bruma engoliu esta casa. Desbravar limpa."
	if Cartas.tipo(c.id) == Cartas.Tipo.MARAVILHA:
		for j in CASAS:
			if j != i and estrada[j].id() == c.id:
				return "Só uma %s na estrada." % c.nome()
	return ""


## Põe a carta da mão na casa i. Devolve a carta que estava lá (ela volta para o baralho), ou null.
func por_na_casa(c: CartaMao, i: int) -> CartaMao:
	assert(pode_por(c, i) == "", pode_por(c, i))
	mao.erase(c)
	jogadas -= 1
	var casa := estrada[i]
	var velha := casa.por(c)
	if velha:
		baralho.insert(0, velha)
	return velha


## Casas que servem de alvo para o feitiço (para a tela destacar).
func alvos_validos(c: CartaMao) -> Array[int]:
	var r: Array[int] = []
	var tipo_alvo: String = Cartas.dados(c.id).get("alvo_tipo", "")
	for i in CASAS:
		var casa := estrada[i]
		match tipo_alvo:
			"qualquer":
				r.append(i)
			"devorada":
				if casa.devorada:
					r.append(i)
			"carta":
				if not casa.vazia():
					r.append(i)
	return r


func pode_lancar(c: CartaMao, alvos: Array) -> String:
	if jogadas <= 0:
		return "Já foram 3 cartas nesta Etapa."
	var d := Cartas.dados(c.id)
	var precisa: int = d.get("alvo", 0)
	if alvos.size() < precisa:
		return "Escolha %d casa%s." % [precisa, "s" if precisa > 1 else ""]
	var validos := alvos_validos(c)
	for a in alvos:
		if not validos.has(a):
			return "Essa casa não serve."
	if c.id == "atalho" and alvos.size() >= 2 and alvos[0] == alvos[1]:
		return "Escolha duas casas diferentes."
	if c.id == "pacto" and pacto:
		return "O Pacto já está feito."
	return ""


## Lança um feitiço da mão. Devolve {"texto": o que aconteceu}.
func lancar(c: CartaMao, alvos: Array) -> Dictionary:
	assert(pode_lancar(c, alvos) == "", pode_lancar(c, alvos))
	mao.erase(c)
	jogadas -= 1
	baralho.insert(0, c) # feitiço usado volta para o baralho
	var d := Cartas.dados(c.id)
	match c.id:
		"atalho":
			estrada[alvos[0]].trocar_com(estrada[alvos[1]])
			return {"texto": "As casas %d e %d trocaram de lugar." % [alvos[0] + 1, alvos[1] + 1]}
		"chuva":
			var n := 0
			for casa in estrada:
				if casa.id() == "trigo":
					casa.bonus_brilho += 3
					n += 1
			return {"texto": "Chuva Boa: %d Campo%s de Trigo com +3 Brilho." % [n, "s" if n != 1 else ""]}
		"desbravar":
			estrada[alvos[0]].devorada = false
			return {"texto": "A casa %d voltou da Bruma." % (alvos[0] + 1)}
		"recrutamento":
			escolta_temp += 2
			return {"texto": "+2 Escolta até o fim da Etapa."}
		"queimada":
			destruir_carta(estrada[alvos[0]].tirar())
			ouro += 4
			return {"texto": "A carta queimou: +4 Ouro."}
		"eco":
			estrada[alvos[0]].eco = 2
			return {"texto": "A casa %d dispara 2 vezes nas próximas 2 voltas." % (alvos[0] + 1)}
		"douracao", "encanto", "po_estrela":
			var alvo := estrada[alvos[0]]
			alvo.carta.edicao = d["edicao"]
			return {"texto": "%s agora é %s." % [alvo.carta.nome(), Cartas.EDICOES[d["edicao"]]["nome"]]}
		"pacto":
			pacto = true
			return {"texto": "Pacto da Bruma: a próxima volta vale ×3."}
	return {"texto": ""}


func pode_redesenhar() -> bool:
	return redesenhos > 0 and not baralho.is_empty()


## Devolve a carta ao fundo do baralho e compra outra.
func redesenhar(c: CartaMao) -> CartaMao:
	assert(pode_redesenhar())
	mao.erase(c)
	redesenhos -= 1
	baralho.insert(0, c)
	var novas := comprar(1)
	return novas[0] if not novas.is_empty() else null


## Habilidade da Mira: uma vez por Etapa, devolve uma carta da estrada para a mão.
func pode_usar_habilidade(i := -1) -> bool:
	if guia != "mira" or habilidade_usada:
		return false
	return i < 0 or (i < CASAS and not estrada[i].vazia())


func habilidade_devolver(i: int) -> CartaMao:
	assert(pode_usar_habilidade(i))
	habilidade_usada = true
	var c := estrada[i].tirar()
	mao.append(c)
	return c


func nova_procissao() -> Procissao:
	return Procissao.new(self)


## Carta que sai do jogo de vez (Queimada, Dragão, maldição). Não volta ao baralho.
func destruir_carta(_c: CartaMao) -> void:
	pass


## Toca do Mímico vencedora: rouba uma carta da mão (ou do baralho).
func roubar_carta() -> CartaMao:
	var origem := mao if not mao.is_empty() else baralho
	if origem.is_empty():
		return null
	var k := rng.randi_range(0, origem.size() - 1)
	var c: CartaMao = origem[k]
	origem.remove_at(k)
	return c


func registrar_constelacao(chave: String) -> void:
	constelacoes_feitas[chave] = int(constelacoes_feitas.get(chave, 0)) + 1


## Fim da Etapa: a Luz total das voltas contra o Limiar. Devolve o resumo para a tela:
## venceu, luz, limiar, excedente (%), ouro (ganho), lanternas_perdidas, devorada (casa ou -1),
## juros, fim_de_jogo, vitoria_final.
func encerrar_etapa(luz: int, contribuicao: Array[float]) -> Dictionary:
	var lim := limiar()
	var r := {"luz": luz, "limiar": lim, "venceu": luz >= lim, "excedente": 0.0, "ouro_base": 0,
		"ouro_excedente": 0, "juros": 0, "lanternas_perdidas": 0, "devorada": -1, "fim_de_jogo": false,
		"vitoria_final": false, "etapa": etapa}
	ultima_contribuicao = contribuicao.duplicate()
	recorde_luz = maxi(recorde_luz, luz)
	r["ouro_base"] = OURO_BASE[mini(etapa, ETAPAS) - 1]
	if r["venceu"]:
		var pct := float(luz - lim) / float(lim)
		r["excedente"] = pct
		var bonus := mini(5, int(floor(pct / 0.25)))
		if bruma_espessa:
			bonus *= 2
		bonus = int(floor(bonus * float(dados_estagio().get("excedente", 1.0))))
		etapas_vencidas += 1
		r["ouro_excedente"] = bonus
		if pct > 0.5:
			for c in estrada:
				if c.id() == "estatua" and not c.devorada:
					estatua += 1
					break
		if tem_amuleto("cantil"):
			cantil += 1
	else:
		var perde := 2 if pacto else 1
		r["lanternas_perdidas"] = perde
		lanternas = maxi(0, lanternas - perde)
		cantil = 0
		var alvo := casa_mais_fraca()
		if alvo >= 0:
			estrada[alvo].devorada = true
			r["devorada"] = alvo
	ouro += int(r["ouro_base"]) + int(r["ouro_excedente"])
	if guia == "corvin":
		r["juros"] = mini(5, ouro / 5)
		ouro += int(r["juros"])
	# a mão volta para o baralho; o que valia só nesta Etapa acaba
	for c in mao:
		baralho.insert(0, c)
	mao.clear()
	escolta_temp = 0
	pacto = false
	cometa = false
	bruma_espessa = false
	for c in estrada:
		c.copia = ""
	if lanternas <= 0:
		r["fim_de_jogo"] = true
	elif eh_guardiao() and r["venceu"]:
		r["vitoria_final"] = true
	return r


## A casa mais fraca da última volta (a Bruma devora): a que menos rendeu. A Montanha não pode.
func casa_mais_fraca() -> int:
	var melhor := -1
	var valor := INF
	for i in CASAS:
		var c := estrada[i]
		if not c.pode_ser_devorada():
			continue
		var v: float = ultima_contribuicao[i] if i < ultima_contribuicao.size() else 0.0
		if v < valor:
			valor = v
			melhor = i
	return melhor


## Depois do resumo: a próxima Etapa (o Guardião se repete até ser vencido).
func avancar_etapa() -> void:
	if not eh_guardiao():
		etapa += 1


# ======================================================================
# Feira da Estrada
# ======================================================================

## A Feira depois da Etapa 1 só vende cartas (a primeira Feira completa é a da Etapa 2).
func feira_completa() -> bool:
	return etapa >= 2


func abrir_feira() -> void:
	custo_troca = 1 if tem_amuleto("dado") else 2
	feira_desconto = -1
	_sortear_ofertas()


func _sortear_ofertas() -> void:
	feira_cartas.clear()
	var pool := _cartas_a_venda()
	for k in 3:
		var id := _sortear_carta(pool, -1)
		if id == "":
			break
		feira_cartas.append(id)
		pool.erase(id)
	if etapa == 5 and not feira_cartas.is_empty():
		var tem_rara := false
		for id in feira_cartas:
			if Cartas.raridade(id) >= Cartas.Raridade.RARA:
				tem_rara = true
		if not tem_rara:
			var rara := _sortear_carta(pool, Cartas.Raridade.RARA)
			if rara != "":
				feira_cartas[feira_cartas.size() - 1] = rara
	feira_amuletos.clear()
	if feira_completa():
		var livres: Array[String] = []
		for id in Cartas.AMULETOS:
			if not amuletos.has(id):
				livres.append(id)
		for k in 2:
			var id := _sortear_amuleto(livres)
			if id == "":
				break
			feira_amuletos.append(id)
			livres.erase(id)


func _cartas_a_venda() -> Array[String]:
	var r: Array[String] = []
	for id in Cartas.CARTAS:
		if Cartas.tipo(id) == Cartas.Tipo.COVIL and etapa < 4:
			continue
		if not feira_completa() and Cartas.tipo(id) != Cartas.Tipo.TERRENO and Cartas.tipo(id) != Cartas.Tipo.POVOADO:
			continue
		if id in ["arena", "templo", "moinho"] and not desbloqueios.get("arena_templo_moinho", false):
			continue
		if id == "dragao" and not desbloqueios.get("dragao", false):
			continue
		if id in ["po_estrela", "pacto"] and not desbloqueios.get("po_pacto", false):
			continue
		if id == "arvore" and not desbloqueios.get("arvore", false):
			continue
		r.append(id)
	return r


## Sorteia pela raridade (60% Comum, 28% Incomum, 10% Rara, 2% Lendária); `so_raridade` força uma.
func _sortear_carta(pool: Array[String], so_raridade: int) -> String:
	if pool.is_empty():
		return ""
	var rar := so_raridade
	if rar < 0:
		var x := rng.randf()
		rar = Cartas.Raridade.COMUM if x < 0.6 else (Cartas.Raridade.INCOMUM if x < 0.88 else
			(Cartas.Raridade.RARA if x < 0.98 else Cartas.Raridade.LENDARIA))
	for tentativa in 4:
		var daquela: Array[String] = []
		for id in pool:
			if Cartas.raridade(id) == rar:
				daquela.append(id)
		if not daquela.is_empty():
			return daquela[rng.randi_range(0, daquela.size() - 1)]
		rar = maxi(0, rar - 1)
	return pool[rng.randi_range(0, pool.size() - 1)]


func _sortear_amuleto(livres: Array[String]) -> String:
	if livres.is_empty():
		return ""
	var pesos := [6.0, 3.0, 1.2, 0.3]
	var total := 0.0
	for id in livres:
		total += pesos[Cartas.AMULETOS[id]["rar"]]
	var x := rng.randf() * total
	for id in livres:
		x -= pesos[Cartas.AMULETOS[id]["rar"]]
		if x <= 0.0:
			return id
	return livres[livres.size() - 1]


func preco_oferta_amuleto(k: int) -> int:
	var p := Cartas.preco_amuleto(feira_amuletos[k]) + int(dados_estagio().get("feira", 0))
	if k == feira_desconto:
		p = int(ceil(p / 2.0))
	return p


## O preço de uma carta na Feira (o Estágio pode encarecer).
func preco_carta(id: String) -> int:
	return Cartas.preco(id) + int(dados_estagio().get("feira", 0))


func comprar_carta_da_feira(k: int) -> bool:
	if k < 0 or k >= feira_cartas.size():
		return false
	var id := feira_cartas[k]
	var p := preco_carta(id)
	if ouro < p:
		return false
	ouro -= p
	baralho.insert(0, nova_carta(id))
	feira_cartas.remove_at(k)
	return true


func comprar_amuleto_da_feira(k: int) -> bool:
	if k < 0 or k >= feira_amuletos.size() or amuletos.size() >= MAX_AMULETOS:
		return false
	var p := preco_oferta_amuleto(k)
	if ouro < p:
		return false
	ouro -= p
	var id := feira_amuletos[k]
	ganhar_amuleto(id)
	feira_amuletos.remove_at(k)
	if feira_desconto == k:
		feira_desconto = -1
	elif feira_desconto > k:
		feira_desconto -= 1
	return true


func trocar_ofertas() -> bool:
	if ouro < custo_troca:
		return false
	ouro -= custo_troca
	custo_troca += 1
	_sortear_ofertas()
	return true


const PRECO_REMOVER := 4
const PRECO_MELHORAR := 5


func remover_do_baralho(uid: int) -> bool:
	if ouro < PRECO_REMOVER:
		return false
	for c in baralho:
		if c.uid == uid:
			baralho.erase(c)
			ouro -= PRECO_REMOVER
			return true
	return false


func melhorar_carta(uid: int) -> bool:
	if ouro < PRECO_MELHORAR:
		return false
	for c in baralho:
		if c.uid == uid and not c.melhorada:
			c.melhorada = true
			ouro -= PRECO_MELHORAR
			return true
	return false


# ======================================================================
# eventos entre Etapas (a partir da Etapa 3)
# ======================================================================

const EVENTOS := {
	"cometa": {"nome": "Cometa", "chance": 1.0 / 8.0, "texto": "Na próxima volta, todas as edições valem em dobro."},
	"caravana_perdida": {"nome": "Caravana Perdida", "chance": 1.0 / 6.0,
		"texto": "Uma caravana perdida oferece ajuda: uma carta Rara ou 8 Ouro."},
	"bruma_espessa": {"nome": "Bruma Espessa", "chance": 1.0 / 6.0,
		"texto": "Limiar +20%, mas o Excedente vale o dobro."},
	"mercador": {"nome": "Mercador Errante", "chance": 1.0 / 8.0,
		"texto": "Um mercador errante: um amuleto pela metade do preço na Feira."},
}


## Sorteia um evento para antes da próxima Etapa ("" = nenhum). Depois da Etapa 3 em diante.
func sortear_evento() -> String:
	if etapa < 3 or eh_guardiao():
		return ""
	var x := rng.randf()
	for id in EVENTOS:
		x -= float(EVENTOS[id]["chance"])
		if x < 0.0:
			return id
	return ""


func aplicar_evento(id: String, escolha := "") -> String:
	match id:
		"cometa":
			cometa = true
			return EVENTOS[id]["texto"]
		"bruma_espessa":
			bruma_espessa = true
			return EVENTOS[id]["texto"]
		"caravana_perdida":
			if escolha == "carta":
				var rara := _sortear_carta(_cartas_a_venda(), Cartas.Raridade.RARA)
				baralho.insert(0, nova_carta(rara))
				return "Ganhou %s." % Cartas.nome(rara)
			ouro += 8
			return "+8 Ouro."
		"mercador":
			if not feira_amuletos.is_empty():
				feira_desconto = 0
			return EVENTOS[id]["texto"]
	return ""


# ======================================================================
# para o teste e para a tela
# ======================================================================

## Cópia para simular uma volta sem mexer na run de verdade (o simulador e, no futuro, a prévia da Luz).
## A estrada é copiada casa a casa; o sorteio continua do mesmo ponto, num gerador à parte.
func clonar() -> Run:
	var r := Run.new()
	for campo in _CAMPOS:
		r.set(campo, get(campo))
	r.amuletos = amuletos.duplicate()
	r.constelacoes_feitas = constelacoes_feitas.duplicate()
	r.desbloqueios = desbloqueios
	r.rng.seed = rng.seed
	r.rng.state = rng.state
	for c in estrada:
		r.estrada.append(c.clonar())
	r.mao = mao.duplicate()
	r.baralho = baralho.duplicate()
	return r


const _CAMPOS := ["guia", "semente", "etapa", "lanternas", "lanternas_max", "ouro", "escolta_perm", "escolta_temp",
	"jogadas", "redesenhos", "habilidade_usada", "pacto", "cometa", "bruma_espessa", "estatua", "cantil",
	"covis_vencidos", "custo_troca", "_uid", "estagio", "jogadas_extra", "redesenhos_extra", "etapas_vencidas"]


## Volta a run para uma cópia guardada antes (o Desfazer da partida). As cartas são as mesmas (a cópia
## não duplica as cartas); quem mexe em edição guarda e devolve à parte.
func restaurar(outra: Run) -> void:
	for campo in _CAMPOS:
		set(campo, outra.get(campo))
	amuletos = outra.amuletos.duplicate()
	constelacoes_feitas = outra.constelacoes_feitas.duplicate()
	rng.seed = outra.rng.seed
	rng.state = outra.rng.state
	estrada.clear()
	for c in outra.estrada:
		estrada.append(c.clonar())
	mao = outra.mao.duplicate()
	baralho = outra.baralho.duplicate()


## Prévia da Luz (a tela mostra antes de PARTIR): simula as voltas da Etapa numa cópia, sem aparo nenhum
## (os Covis se decidem por Escolta contra Força; o aparo só soma). O sorteio da cópia é outro, para a
## prévia não adivinhar a Fonte da Fortuna.
func prever() -> Dictionary:
	var copia := clonar()
	copia.rng.seed = rng.seed ^ 0x5bd1e995
	var luz := 0
	var contrib: Array[float] = []
	var brilho := 0
	var fervor := 1.0
	for v in voltas_da_etapa():
		var p := copia.nova_procissao()
		p.iniciar()
		while not p.acabou_o_laco():
			p.passo()
			while p.aguardando_combate:
				p.resolver_combate(["acerto", "acerto", "acerto", "acerto", "acerto", "acerto", "acerto", "acerto"])
		p.fechar()
		luz += p.luz
		contrib = p.contribuicao
		brilho = p.brilho
		fervor = p.fervor
	return {"luz": luz, "contribuicao": contrib, "brilho": brilho, "fervor": fervor}


## A jornada salva (o Continuar do menu): tudo o que a run precisa para recomeçar no começo de uma Etapa.
func para_dict() -> Dictionary:
	var d := {}
	for campo in _CAMPOS:
		d[campo] = get(campo)
	d["amuletos"] = Array(amuletos)
	d["constelacoes_feitas"] = constelacoes_feitas.duplicate()
	d["rng_seed"] = rng.seed
	d["rng_state"] = rng.state
	d["recorde_luz"] = recorde_luz
	d["ultima_contribuicao"] = Array(ultima_contribuicao)
	d["estrada"] = estrada.map(func(c: Casa) -> Dictionary: return c.para_dict())
	d["mao"] = mao.map(func(c: CartaMao) -> Dictionary: return c.para_dict())
	d["baralho"] = baralho.map(func(c: CartaMao) -> Dictionary: return c.para_dict())
	return d


## Os guias mudaram de nome (Bento virou Corvin, Sálvia virou Morwen): jornadas salvas antes ainda abrem.
const GUIAS_ANTIGAS := {"bento": "corvin", "salvia": "morwen"}


static func de_dict(d: Dictionary, p_desbloqueios := {}) -> Run:
	var r := Run.new()
	for campo in _CAMPOS:
		if d.has(campo):
			r.set(campo, d[campo])
	r.amuletos.assign(d.get("amuletos", []))
	r.constelacoes_feitas = d.get("constelacoes_feitas", {})
	r.rng.seed = d.get("rng_seed", 0)
	r.rng.state = d.get("rng_state", 0)
	r.recorde_luz = d.get("recorde_luz", 0)
	r.ultima_contribuicao.assign(d.get("ultima_contribuicao", []))
	r.desbloqueios = p_desbloqueios
	r.guia = String(GUIAS_ANTIGAS.get(r.guia, r.guia)) # jornadas salvas antes dos nomes novos
	for cd: Dictionary in d.get("estrada", []):
		r.estrada.append(Casa.de_dict(cd))
	for cd: Dictionary in d.get("mao", []):
		r.mao.append(CartaMao.de_dict(cd))
	for cd: Dictionary in d.get("baralho", []):
		r.baralho.append(CartaMao.de_dict(cd))
	return r


func todas_as_cartas() -> Array[CartaMao]:
	var r: Array[CartaMao] = []
	r.append_array(baralho)
	r.append_array(mao)
	for c in estrada:
		if c.carta:
			r.append(c.carta)
	return r
