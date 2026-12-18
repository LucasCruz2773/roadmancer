class_name Procissao
extends RefCounted
## Uma volta da caravana pelo laço: as casas disparam em ordem e somam Brilho e Fervor; na Fogueira,
## Luz = Brilho × Fervor (docs/GDD.md, "A Procissão: regras de pontuação"). Não desenha nada: devolve
## eventos, e a tela (scripts/mundo/procissao_visual.gd) anima cada um.
##
## Anda casa a casa, para a tela animar cada disparo e para o combate com aparo pausar a volta:
##   var p := run.nova_procissao()
##   var ev := p.iniciar()
##   while not p.acabou_o_laco():
##       ev = p.passo()                       # uma casa e o que ela provoca
##       while p.aguardando_combate:          # Covil (ou o Guardião): a tela roda o aparo e devolve
##           ev = p.resolver_combate(lista)   # um resultado por golpe: "perfeito", "esquiva", "salto" ou "acerto"
##   ev = p.fechar()                          # a Fogueira; o último evento é {"tipo": "fim", "luz": ...}
##
## Todo evento é um Dictionary com "tipo" e o placar depois dele ("B" e "F"). Os tipos:
##   inicio, moeda, casa, dispara, silencio, bonus, constelacao, covil, combate, impeto, desfile,
##   revoada, espantalho, cinzas, roubo, maldicao, fim.

const CASAS := 16
## Guardião (Espantalho Faminto): a Revoada de Corvos ataca quando a caravana chega a esta casa (índice).
const CASA_REVOADA := 7

var run: Run
var brilho := 0
var fervor := 1.0
var luz := 0
var indice := -1 ## casa atual (0 a 15)
var aguardando_combate := false
var combate := {} ## o combate em andamento (para a tela): tipo, casa, golpes, forca, escolta, fintas, dourados
var impeto := 0 ## aparos perfeitos (máximo 5): +10% de Fervor cada, no fim da volta
var seguidos := 0 ## aparos perfeitos seguidos (5 = Desfile Perfeito)
var desfile_feito := false
var covis_vencidos := 0
var constelacoes: Array[String] = [] ## as que já dispararam nesta volta
var contribuicao: Array[float] = [] ## o quanto cada casa rendeu (a Bruma devora a mais fraca)
var disparos_total := 0 ## para a escada sonora: cada disparo é a próxima nota
## COMBO: cartas que disparam uma atrás da outra, sem casa vazia, calada ou devorada no meio. A cada 4 seguidas
## o Fervor multiplica: ×1,1 no 4, ×1,2 no 8, ×1,3 no 12, ×1,4 no 16 (a estrada cheia de cartas rende ×2,4).
## `combos` = false volta às regras do GDD (o teste confere o exemplo do GDD sem eles).
const COMBO_PASSO := 4
const COMBO_MULT := 0.1
var combos := true
var combo := 0
var combo_max := 0

var _eventos: Array = []
var _bonus_brilho := {} ## casa -> +Brilho pendente (Rio)
var _extra := {} ## casa -> disparos extras (Templo)
var _colina := {} ## casa -> disparos extras se for Povoado (Colina dos Ventos)
var _ultimo := {} ## casa -> último efeito aplicado (o Lago Espelhado copia)
var _disparou := {} ## casa -> true
var _venceu := {} ## casa (Covil) -> venceu nesta volta
var _escolta := 0
var _coracao := -1 ## casa do Coração do Cometa
var _alvo_espantalho := -1
var _guardiao := false
var _cometa := false
var _passos: Array[String] = [] ## o que falta fazer na casa atual
var _iniciada := false
var _fechada := false


func _init(p_run: Run) -> void:
	run = p_run
	contribuicao.resize(CASAS)
	contribuicao.fill(0.0)


# ======================================================================
# a volta
# ======================================================================

func iniciar() -> Array:
	_eventos = []
	_iniciada = true
	brilho = 0
	fervor = 1.0 + float(run.cantil)
	_escolta = run.escolta_total()
	_guardiao = run.eh_guardiao()
	_cometa = run.cometa
	if run.tem_amuleto("coracao"):
		_coracao = _casa_mais_brilhante(false)
	if _guardiao:
		_alvo_espantalho = _casa_mais_brilhante(true)
	_ev({"tipo": "inicio", "escolta": _escolta, "limiar": run.limiar(), "coracao": _coracao,
		"espantalho": _alvo_espantalho})
	if run.tem_amuleto("moeda"):
		var cara := run.rng.randf() < 0.5
		fervor *= 2.0 if cara else 0.5
		_ev({"tipo": "moeda", "cara": cara})
	return _eventos


func acabou_o_laco() -> bool:
	return indice >= CASAS - 1 and not aguardando_combate and _passos.is_empty()


## Leva a caravana à próxima casa e resolve o que dá (até um combate, se houver).
func passo() -> Array:
	assert(_iniciada and not aguardando_combate, "Procissao.passo() fora de hora")
	_eventos = []
	indice += 1
	_ev({"tipo": "casa", "casa": indice})
	_passos = []
	if _guardiao and indice == CASA_REVOADA:
		_passos.append("revoada")
	if _guardiao and indice == _alvo_espantalho:
		_passos.append("espantalho")
	_passos.append("casa")
	_continuar()
	return _eventos


## O resultado do aparo, um por golpe: "perfeito", "esquiva", "salto" (Golpe Dourado saltado) ou "acerto".
func resolver_combate(resultados: Array) -> Array:
	assert(aguardando_combate, "Procissao.resolver_combate() sem combate")
	_eventos = []
	aguardando_combate = false
	var c := combate
	var golpes: int = c["golpes"]
	var res: Array = resultados.duplicate()
	while res.size() < golpes:
		res.append("acerto")
	match c["tipo"]:
		"revoada":
			var perfeitos := 0
			for r in res:
				if r == "perfeito" or r == "salto":
					perfeitos += 1
					_aparo_perfeito()
				elif r == "acerto":
					seguidos = 0
			_ev({"tipo": "revoada", "perfeitos": perfeitos, "golpes": golpes})
		"espantalho":
			var i: int = c["casa"]
			if res[0] == "salto":
				_aparo_perfeito()
				_mult(1.5, "espantalho", i)
				_ev({"tipo": "espantalho", "casa": i, "salvou": true})
			else:
				seguidos = 0
				run.estrada[i].devorada = true
				_ev({"tipo": "espantalho", "casa": i, "salvou": false})
		"covil":
			_resolver_covil(c, res)
	_continuar()
	return _eventos


## A Fogueira: Relógio de Sol, Estrada Completa, Ímpeto, Coroa e Pacto; depois Luz = Brilho × Fervor.
func fechar() -> Array:
	assert(acabou_o_laco() and not _fechada, "Procissao.fechar() fora de hora")
	_eventos = []
	_fechada = true
	if _na_estrada("relogio") and _ativa(0):
		_disparar(0, "relogio")
	var completa := true
	for i in CASAS:
		var c: Casa = run.estrada[i]
		if c.vazia() or c.devorada or c.cinzas:
			completa = false
			break
	if completa:
		var todas: Array[int] = []
		for i in CASAS:
			todas.append(i)
		_constelacao("completa", todas)
	if impeto > 0:
		_mult(1.0 + 0.1 * impeto, "impeto")
	if run.tem_amuleto("coroa") and run.ouro >= 10:
		_mult(1.0 + floorf(run.ouro / 10.0), "coroa")
	if run.pacto:
		_mult(3.0, "pacto")
	luz = int(floor(float(brilho) * fervor))
	_atualizar_permanentes()
	_ev({"tipo": "fim", "luz": luz})
	return _eventos


# ======================================================================
# uma casa
# ======================================================================

func _continuar() -> void:
	while not _passos.is_empty():
		var p: String = _passos.pop_front()
		match p:
			"revoada":
				_pedir_combate({"tipo": "revoada", "casa": indice, "golpes": 3, "forca": 0, "rapido": true,
					"fintas": false, "dourados": []})
				return
			"espantalho":
				_pedir_combate({"tipo": "espantalho", "casa": indice, "golpes": 1, "forca": 0, "rapido": false,
					"fintas": false, "dourados": [0]})
				return
			"casa":
				_passos.push_front("depois")
				var c: Casa = run.estrada[indice]
				if Cartas.eh(c.id_efetivo(), Cartas.Tipo.COVIL) and _ativa(indice):
					_pedir_combate(_dados_covil(indice))
					return
				_disparar_casa(indice)
			"depois":
				_depois_da_casa(indice)


func _pedir_combate(c: Dictionary) -> void:
	c["escolta"] = _escolta
	combate = c
	aguardando_combate = true
	var ev := c.duplicate()
	ev["tipo"] = "covil" if c["tipo"] == "covil" else c["tipo"] + "_ataca"
	_ev(ev)


func _dados_covil(i: int) -> Dictionary:
	var c: Casa = run.estrada[i]
	var id := c.id_efetivo()
	var d := Cartas.dados(id)
	var forca: int = int(d["forca"]) + int(run.dados_estagio().get("forca", 0))
	if id == "lobos":
		forca += c.voltas
	var golpes: int = d["golpes"] + _vizinhas(i, "arena")
	var dourados: Array = []
	if d.has("dourado"):
		dourados.append(int(d["dourado"]) + (golpes - int(d["golpes"])))
	return {"tipo": "covil", "casa": i, "id": id, "forca": forca, "golpes": golpes,
		"fintas": bool(d.get("fintas", false)), "dourados": dourados, "rapido": false,
		"monstro": d.get("monstro", "lobo")}


func _resolver_covil(c: Dictionary, res: Array) -> void:
	var i: int = c["casa"]
	var golpes: int = c["golpes"]
	var perfeitos := 0
	var dourado_ok := false
	for k in golpes:
		var r: String = res[k]
		var dourado: bool = (c["dourados"] as Array).has(k)
		if dourado:
			if r == "salto":
				perfeitos += 1
				dourado_ok = true
				_aparo_perfeito()
			else:
				seguidos = 0
		elif r == "perfeito":
			perfeitos += 1
			_aparo_perfeito()
		elif r == "acerto" or r == "salto":
			seguidos = 0
	if dourado_ok:
		_mult(1.5, "salto", i) # o Golpe Dourado devolvido
	var todos := golpes > 0 and perfeitos == golpes
	var vitoria := todos or _escolta >= int(c["forca"])
	_venceu[i] = vitoria
	var disparos := _vezes(i) + (1 if todos else 0) + (1 if _vizinhas(i, "arena") > 0 else 0)
	_ev({"tipo": "combate", "casa": i, "id": c["id"], "vitoria": vitoria, "contra_ataque": todos,
		"disparos": disparos if vitoria else 0, "forca": c["forca"], "escolta": _escolta})
	_disparou[i] = true
	if vitoria:
		covis_vencidos += 1
		run.covis_vencidos += 1
		if c["id"] == "mimico":
			run.estrada[i].copia = _carta_mais_forte(i)
		for k in disparos:
			_disparar(i, "vitoria" if k == 0 else ("contra_ataque" if todos and k == 1 else "de_novo"))
		if covis_vencidos == 3:
			_constelacao("cacada", [i])
	else:
		_derrota(i, String(c["id"]))


func _derrota(i: int, id: String) -> void:
	match id:
		"goblins":
			_somar(0, 0.0, -3, "derrota", i)
		"cripta":
			_somar(-10, 0.0, 0, "derrota", i)
		"harpias":
			for j in _vizinhos(i):
				run.estrada[j].silenciar_proxima = true
			_ev({"tipo": "silencio", "casa": i, "motivo": "harpias", "alvos": _vizinhos(i)})
		"mimico":
			var roubada := run.roubar_carta()
			_ev({"tipo": "roubo", "casa": i, "carta": roubada.id if roubada else ""})
		"dragao":
			var queimadas: Array[int] = []
			for j in _vizinhos(i):
				var v: Casa = run.estrada[j]
				if not v.vazia():
					run.destruir_carta(v.tirar())
				v.cinzas = true
				queimadas.append(j)
			_ev({"tipo": "cinzas", "casa": i, "alvos": queimadas})
		_:
			_ev({"tipo": "silencio", "casa": i, "motivo": "derrota"})


## A casa dispara (as vezes que tiver de disparar), se puder.
func _disparar_casa(i: int) -> void:
	if not _ativa(i):
		var c: Casa = run.estrada[i]
		var motivo := "devorada" if c.devorada else ("cinzas" if c.cinzas else "silenciada")
		_ev({"tipo": "silencio", "casa": i, "motivo": motivo})
		_quebrar_combo(i)
		return
	_disparou[i] = true
	var vezes := _vezes(i)
	var antes := disparos_total
	for k in vezes:
		_disparar(i, "" if k == 0 else "de_novo")
	# o combo: só carta conta (casa vazia quebra), e a carta tem que ter disparado de verdade
	if (run.estrada[i] as Casa).id_efetivo() != "" and disparos_total > antes:
		_somar_combo(i)
	else:
		_quebrar_combo(i)
	var id := (run.estrada[i] as Casa).id_efetivo()
	if id == "moinho":
		for j in _vizinhos(i):
			if (run.estrada[j] as Casa).id() == "trigo":
				run.estrada[j].bonus_brilho += _n(i, 2)
	if id == "ponte":
		var oposta := (i + CASAS / 2) % CASAS
		if _ativa(oposta):
			_disparar(oposta, "ponte")


func _depois_da_casa(i: int) -> void:
	_conferir_constelacoes(i)


func _somar_combo(i: int) -> void:
	if not combos:
		return
	combo += 1
	combo_max = maxi(combo_max, combo)
	var marco := combo % COMBO_PASSO == 0
	var m := 1.0 + COMBO_MULT * float(combo / COMBO_PASSO) if marco else 1.0
	_ev({"tipo": "combo", "casa": i, "n": combo, "marco": marco, "mult": m})
	if marco:
		_mult(m, "combo", i)


func _quebrar_combo(i: int) -> void:
	if not combos:
		return
	if combo > 0:
		_ev({"tipo": "combo", "casa": i, "n": 0, "marco": false, "fervor": 0.0, "quebrou": combo})
	combo = 0


## Quantas vezes a casa dispara nesta volta.
func _vezes(i: int) -> int:
	var c: Casa = run.estrada[i]
	var v := 1 + int(_extra.get(i, 0))
	if Cartas.eh(c.id_efetivo(), Cartas.Tipo.POVOADO):
		v += int(_colina.get(i, 0))
	if c.edicao() == "amaldicoada":
		v += 2 if _cometa else 1
		if _vizinhas(i, "pantano") > 0:
			v += 1
	if c.eco > 0:
		v += 1
	if i == _coracao:
		v += 2
	return v


# ======================================================================
# um disparo
# ======================================================================

## Aplica uma vez o efeito da casa i. `motivo`: "" (a vez dela), "de_novo", "bosque", "ponte",
## "relogio", "cripta", "vitoria", "contra_ataque"...
func _disparar(i: int, motivo: String) -> void:
	var c: Casa = run.estrada[i]
	var id := c.id_efetivo()
	var ef := _efeito(i, id, motivo)
	if ef.is_empty():
		_ev({"tipo": "silencio", "casa": i, "motivo": "sem_efeito"})
		return
	if _bonus_brilho.has(i):
		ef["brilho"] += int(_bonus_brilho[i])
		_bonus_brilho.erase(i)
	# edições
	var edicao := c.edicao()
	var forca_ed := 2.0 if _cometa else 1.0
	match edicao:
		"dourada":
			ef["ouro"] += int(3 * forca_ed)
		"encantada":
			ef["fervor"] += 4.0 * forca_ed
		"estelar":
			ef["mult"] *= pow(1.5, forca_ed)
	if id == "floresta" and _na_estrada("arvore"):
		ef["mult"] *= 1.1
	_ultimo[i] = {"brilho": ef["brilho"], "fervor": ef["fervor"], "mult": ef["mult"], "ouro": ef["ouro"]}
	_aplicar(i, ef, motivo)


## O que a carta faz ao disparar: {"brilho", "fervor", "mult", "ouro"} ({} = nada).
func _efeito(i: int, id: String, motivo: String) -> Dictionary:
	var ef := {"brilho": 0, "fervor": 0.0, "mult": 1.0, "ouro": 0}
	var c: Casa = run.estrada[i]
	if id == "":
		if c.cinzas:
			return {}
		ef["brilho"] = 1 + (1 if run.guia == "mira" else 0) + (2 if run.tem_amuleto("mapa") else 0)
		return ef
	var tipo := Cartas.tipo(id)
	if tipo == Cartas.Tipo.COVIL:
		if not _venceu.get(i, false):
			return {}
		return _vitoria(i, id, motivo)
	ef["brilho"] = _n(i, Cartas.brilho(id))
	ef["fervor"] = _nf(i, Cartas.fervor(id))
	ef["mult"] = _nm(i, Cartas.mult(id))
	match id:
		"floresta":
			ef["brilho"] += _n(i, 3) * _vizinhas(i, "floresta")
		"trigo":
			ef["brilho"] += c.colheitas + c.bonus_brilho
		"rio":
			if i + 1 < CASAS:
				_bonus_brilho[i + 1] = int(_bonus_brilho.get(i + 1, 0)) + _n(i, 4)
		"colina":
			if i + 1 < CASAS:
				_colina[i + 1] = int(_colina.get(i + 1, 0)) + 1
		"cogumelos":
			ef["fervor"] += float(c.esporos)
		"girassois":
			ef["brilho"] += _n(i, 8) * _vizinhas(i, "trigo")
		"lago":
			var ant := i - 1
			if ant < 0 or not _ultimo.has(ant):
				return {}
			var u: Dictionary = _ultimo[ant]
			ef = {"brilho": u["brilho"], "fervor": u["fervor"], "mult": u["mult"], "ouro": u["ouro"]}
		"vila":
			ef["fervor"] += float(mini(5, _na_estrada_quantas("trigo")))
		"mercado":
			ef["ouro"] += 2
			if run.guia == "corvin":
				ef["fervor"] += 1.0
		"templo":
			if i + 1 < CASAS:
				_extra[i + 1] = int(_extra.get(i + 1, 0)) + 1
		"farol":
			if i == CASAS - 1:
				ef["mult"] = _nm(i, 2.0)
		"estatua":
			ef["fervor"] += float(run.estatua)
		"fonte":
			var r := run.rng.randf()
			var resultado := "ouro"
			if r < 0.5:
				ef["ouro"] += 5
			elif r < 0.85:
				ef["mult"] *= 2.0
				resultado = "dobro"
			else:
				ef["mult"] *= 5.0
				resultado = "jackpot"
			_ev({"tipo": "fonte", "casa": i, "resultado": resultado})
		"obelisco":
			ef["mult"] *= 1.0 + constelacoes.size()
		"vinhedo":
			ef["fervor"] += _nf(i, 1.0) * _vizinhas(i, "vila")
		"poco":
			ef["ouro"] += 1
			if run.ouro >= 10:
				ef["mult"] *= _nm(i, 1.5)
		"acampamento":
			if i > 0 and _venceu.get(i - 1, false):
				ef["fervor"] += _nf(i, 3.0)
		"ruinas":
			var devoradas := 0
			for c2: Casa in run.estrada:
				if c2.devorada:
					devoradas += 1
			ef["brilho"] += _n(i, 3) * devoradas
	return ef


## Efeito de vitória de um Covil (dispara 1 vez, 2 com contra-ataque, +1 com Arena vizinha...).
func _vitoria(i: int, id: String, _motivo: String) -> Dictionary:
	var ef := {"brilho": 0, "fervor": 0.0, "mult": 1.0, "ouro": 0}
	var c: Casa = run.estrada[i]
	match id:
		"goblins":
			ef["ouro"] = 3
		"lobos":
			ef["mult"] = _nm(i, 1.5 + 0.25 * c.voltas)
		"cripta":
			if i > 0 and _ativa(i - 1):
				_disparar(i - 1, "cripta")
			return {"brilho": 0, "fervor": 0.0, "mult": 1.0, "ouro": 0, "so_evento": true}
		"harpias":
			ef["mult"] = _nm(i, 2.0)
		"dragao":
			ef["mult"] = _nm(i, 4.0)
			ef["ouro"] = 10
	return ef


func _aplicar(i: int, ef: Dictionary, motivo: String) -> void:
	var b0 := brilho
	var f0 := fervor
	brilho = maxi(0, brilho + int(ef["brilho"]))
	fervor = maxf(0.0, fervor + float(ef["fervor"]))
	fervor *= float(ef["mult"])
	var ouro: int = ef["ouro"]
	if ouro != 0:
		run.ouro = maxi(0, run.ouro + ouro)
	contribuicao[i] += float(brilho - b0) + (fervor - f0) * 5.0
	disparos_total += 1
	_ev({"tipo": "dispara", "casa": i, "id": (run.estrada[i] as Casa).id_efetivo(), "motivo": motivo,
		"brilho": brilho - b0, "fervor": float(ef["fervor"]), "mult": float(ef["mult"]), "ouro": ouro,
		"nota": disparos_total - 1})


## Bônus que não é de uma casa (Constelações, Ímpeto, Coroa, Pacto...).
func _mult(m: float, origem: String, casa := -1) -> void:
	fervor *= m
	_ev({"tipo": "bonus", "origem": origem, "casa": casa, "brilho": 0, "fervor": 0.0, "mult": m, "ouro": 0})


func _somar(b: int, f: float, ouro: int, origem: String, casa := -1) -> void:
	var b0 := brilho
	brilho = maxi(0, brilho + b)
	fervor = maxf(0.0, fervor + f)
	if ouro != 0:
		run.ouro = maxi(0, run.ouro + ouro)
	_ev({"tipo": "bonus", "origem": origem, "casa": casa, "brilho": brilho - b0, "fervor": f, "mult": 1.0,
		"ouro": ouro})


func _aparo_perfeito() -> void:
	impeto = mini(5, impeto + 1)
	seguidos += 1
	_ev({"tipo": "impeto", "valor": impeto})
	if run.tem_amuleto("tambor"):
		_somar(0, 2.0, 0, "tambor")
	if seguidos >= 5 and not desfile_feito:
		desfile_feito = true
		_ev({"tipo": "desfile"})
		_mult(2.0, "desfile")


# ======================================================================
# Constelações
# ======================================================================

func _conferir_constelacoes(i: int) -> void:
	if not _ativa(i):
		return
	if i >= 2 and _triade(i - 2, i):
		_constelacao("triade", [i - 2, i - 1, i])
	if i >= 3 and _todas_como(i - 3, i, "floresta"):
		_constelacao("bosque", [i - 3, i - 2, i - 1, i])
	if i >= 2 and _conta_como(i - 2, "vila") and _conta_como(i - 1, "mercado") and _conta_como(i, "vila"):
		_constelacao("rota", [i - 2, i - 1, i])
	if i >= 4 and _arco_iris(i - 4, i):
		_constelacao("arco", [i - 4, i - 3, i - 2, i - 1, i])


func _constelacao(chave: String, casas: Array) -> void:
	if constelacoes.has(chave):
		return
	constelacoes.append(chave)
	run.registrar_constelacao(chave)
	var d: Dictionary = Cartas.CONSTELACOES[chave]
	var vezes := 2 if run.tem_amuleto("sino") else 1
	_ev({"tipo": "constelacao", "chave": chave, "nome": d["nome"], "grito": d["grito"], "casas": casas,
		"vezes": vezes})
	for k in vezes:
		match chave:
			"triade", "cacada", "completa":
				_mult(2.0, chave)
				if chave == "cacada":
					run.escolta_perm += 1
					_escolta += 1
			"arco":
				_mult(3.0, chave)
			"rota":
				_somar(0, 5.0, 10, chave)
			"bosque":
				for j in casas:
					if _ativa(j):
						_disparar(j, "bosque")


func _triade(a: int, b: int) -> bool:
	var candidatos := {}
	var curinga := false
	for j in range(a, b + 1):
		if not _ativa(j) or (run.estrada[j] as Casa).vazia():
			return false
		candidatos[(run.estrada[j] as Casa).id_efetivo()] = true
		curinga = curinga or _curinga(j)
	if curinga:
		for t in Cartas.ids_do_tipo(Cartas.Tipo.TERRENO):
			candidatos[t] = true
	for id in candidatos:
		if _todas_como(a, b, id):
			return true
	return false


func _todas_como(a: int, b: int, id: String) -> bool:
	for j in range(a, b + 1):
		if not _conta_como(j, id):
			return false
	return true


func _arco_iris(a: int, b: int) -> bool:
	var vistos := {}
	for j in range(a, b + 1):
		if not _ativa(j) or (run.estrada[j] as Casa).vazia():
			return false
		var id := (run.estrada[j] as Casa).id_efetivo()
		if Cartas.eh(id, Cartas.Tipo.TERRENO) and not _curinga(j):
			if vistos.has(id):
				return false
			vistos[id] = true
		elif not _curinga(j):
			return false
	return true


## A casa conta como `id` numa Constelação (vizinhas do Círculo de Fadas contam como qualquer Terreno).
func _conta_como(j: int, id: String) -> bool:
	if j < 0 or j >= CASAS or not _ativa(j):
		return false
	var c: Casa = run.estrada[j]
	if c.vazia():
		return false
	if c.id_efetivo() == id:
		return true
	return Cartas.eh(id, Cartas.Tipo.TERRENO) and _curinga(j)


func _curinga(j: int) -> bool:
	return not (run.estrada[j] as Casa).vazia() and _vizinhas(j, "fadas") > 0


# ======================================================================
# depois da volta
# ======================================================================

func _atualizar_permanentes() -> void:
	for i in CASAS:
		var c: Casa = run.estrada[i]
		c.passagens += 1
		c.silenciada = c.silenciar_proxima
		c.silenciar_proxima = false
		if c.vazia():
			continue
		c.voltas += 1
		if c.id() == "trigo" and _disparou.get(i, false):
			c.colheitas += 1
		if c.id() == "cogumelos":
			c.esporos = mini(10, c.esporos + 1)
		if c.eco > 0:
			c.eco -= 1
		if c.edicao() == "amaldicoada" and c.voltas >= 3:
			var some := c.tirar()
			run.destruir_carta(some)
			_ev({"tipo": "maldicao", "casa": i, "carta": some.id})


# ======================================================================
# ajudantes
# ======================================================================

func _ev(e: Dictionary) -> void:
	e["B"] = brilho
	e["F"] = fervor
	_eventos.append(e)


## A casa pode disparar nesta volta.
func _ativa(i: int) -> bool:
	if i < 0 or i >= CASAS:
		return false
	var c: Casa = run.estrada[i]
	return not c.devorada and not c.cinzas and not c.silenciada


func _vizinhos(i: int) -> Array[int]:
	return [(i + CASAS - 1) % CASAS, (i + 1) % CASAS]


## Quantas vizinhas (no laço, a 16 é vizinha da 1) têm a carta `id`.
func _vizinhas(i: int, id: String) -> int:
	var n := 0
	for j in _vizinhos(i):
		var c: Casa = run.estrada[j]
		if c.id_efetivo() == id and not c.devorada:
			n += 1
	return n


func _na_estrada(id: String) -> bool:
	return _na_estrada_quantas(id) > 0


func _na_estrada_quantas(id: String) -> int:
	var n := 0
	for c in run.estrada:
		if (c as Casa).id_efetivo() == id and not (c as Casa).devorada:
			n += 1
	return n


## Número da carta com a melhoria da Feira (+50%), arredondado para cima.
func _n(i: int, v: int) -> int:
	if v > 0 and (run.estrada[i] as Casa).melhorada():
		return int(ceil(v * 1.5))
	return v


func _nf(i: int, v: float) -> float:
	if v > 0.0 and (run.estrada[i] as Casa).melhorada():
		return v * 1.5
	return v


## ×Fervor com a melhoria: o que passa de 1 cresce 50% (×1,5 vira ×1,75).
func _nm(i: int, m: float) -> float:
	if m > 1.0 and (run.estrada[i] as Casa).melhorada():
		return 1.0 + (m - 1.0) * 1.5
	return m


func _brilho_esperado(i: int) -> int:
	var c: Casa = run.estrada[i]
	var id := c.id_efetivo()
	if id == "":
		return 0
	if Cartas.tipo(id) == Cartas.Tipo.COVIL:
		return 0
	var b := _n(i, Cartas.brilho(id)) + c.bonus_brilho
	if id == "trigo":
		b += c.colheitas
	return b


## A casa com mais Brilho (Coração do Cometa); `so_trigo`: o Campo de Trigo mais rico (Espantalho).
func _casa_mais_brilhante(so_trigo: bool) -> int:
	var melhor := -1
	var valor := 0
	for i in CASAS:
		var c: Casa = run.estrada[i]
		if not _ativa(i) or c.vazia():
			continue
		if so_trigo and c.id() != "trigo":
			continue
		var b := _brilho_esperado(i)
		if b > valor or (so_trigo and melhor < 0):
			valor = b
			melhor = i
	return melhor


## A carta mais forte da estrada (o Mímico vencido vira ela).
func _carta_mais_forte(fora: int) -> String:
	var melhor := "floresta"
	var valor := -1.0
	for i in CASAS:
		if i == fora:
			continue
		var c: Casa = run.estrada[i]
		var id := c.id()
		if id == "" or Cartas.tipo(id) == Cartas.Tipo.COVIL or Cartas.tipo(id) == Cartas.Tipo.FEITICO:
			continue
		var v := float(Cartas.brilho(id)) + Cartas.fervor(id) * 5.0 + (Cartas.mult(id) - 1.0) * 40.0
		if v > valor:
			valor = v
			melhor = id
	return melhor
