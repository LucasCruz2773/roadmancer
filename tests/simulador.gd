extends SceneTree
## Simulador de runs automáticas (GDD, "Riscos": "Simulador de runs automáticas para balancear Limiares
## antes de cada playtest"). Um robô simples joga N jornadas inteiras só com as regras (sem tela):
## põe as cartas onde rendem mais, apara uma parte dos golpes, compra na Feira o que dá. Serve de teste
## de fumaça (nenhum caminho das regras pode quebrar) e de primeira régua do balanceamento.
##   Godot --headless --path . -s tests/simulador.gd -- --runs=200 --aparo=0.45 --guia=mira

var _stats := {}


func _init() -> void:
	var runs := int(_arg("--runs=", "100"))
	var taxa_aparo := float(_arg("--aparo=", "0.45"))
	var guia := _arg("--guia=", "mira")
	var estagio := int(_arg("--estagio=", "2"))
	var combos := _arg("--combos=", "1") != "0"
	var chegou := []
	chegou.resize(Run.ETAPAS + 2)
	chegou.fill(0)
	var luz_por_etapa := {}
	var vitorias := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for k in runs:
		var r := Run.nova(guia, 1000 + k, {"arena_templo_moinho": true, "dragao": true, "po_pacto": true, "arvore": true},
			{"estagio": estagio})
		var etapas_jogadas := 0
		var vistas := {}
		while etapas_jogadas < 12:
			etapas_jogadas += 1
			r.comecar_etapa()
			_jogar_mao(r)
			var luz := 0
			var contrib: Array[float] = []
			for v in r.voltas_da_etapa():
				var p := r.nova_procissao()
				p.combos = combos
				p.iniciar()
				while not p.acabou_o_laco():
					p.passo()
					while p.aguardando_combate:
						var res := []
						for g in int(p.combate["golpes"]):
							var x := rng.randf()
							var dourado: bool = (p.combate.get("dourados", []) as Array).has(g)
							res.append(("salto" if dourado else "perfeito") if x < taxa_aparo else ("esquiva" if x < taxa_aparo + 0.25 else "acerto"))
						p.resolver_combate(res)
				p.fechar()
				luz += p.luz
				contrib = p.contribuicao
			var e := r.etapa
			if not luz_por_etapa.has(e):
				luz_por_etapa[e] = []
			luz_por_etapa[e].append(luz)
			var resumo := r.encerrar_etapa(luz, contrib)
			if not vistas.has(e):
				vistas[e] = true
				chegou[e] += 1
			if resumo["fim_de_jogo"]:
				break
			if resumo["vitoria_final"]:
				vitorias += 1
				break
			var ev := r.sortear_evento()
			if ev != "":
				r.aplicar_evento(ev, "ouro")
			r.abrir_feira()
			_comprar(r)
			r.avancar_etapa()
	print("== simulador: %d jornadas com %s, Estágio %d, aparo perfeito em %d%% dos golpes, combos %s ==" % [runs, guia,
		estagio, int(taxa_aparo * 100), "sim" if combos else "não"])
	for e in range(1, Run.ETAPAS + 1):
		var l: Array = luz_por_etapa.get(e, [])
		var media := 0.0
		for x in l:
			media += float(x)
		media = media / maxf(1.0, float(l.size()))
		l.sort()
		var mediana: float = float(l[l.size() / 2]) if not l.is_empty() else 0.0
		print("  %s: chegaram %3d%% · Luz média %8s · mediana %8s · Limiar %s" % [
			"Guardião" if e == Run.ETAPAS else "Etapa %d" % e, int(100.0 * chegou[e] / runs), Cartas.numero(media),
			Cartas.numero(mediana), Cartas.numero(int(round(Run.LIMIARES[e - 1] * float(Run.ESTAGIOS[estagio - 1]["limiar"]))))])
	print("  vitórias: %d%%" % int(100.0 * vitorias / runs))
	quit()


func _arg(prefixo: String, padrao: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefixo):
			return a.trim_prefix(prefixo)
	return padrao


## O robô: feitiços úteis na hora, depois as cartas de casa onde a estrada rende mais (testa cada casa
## numa cópia da volta, sem combate).
func _jogar_mao(r: Run) -> void:
	for tentativa in 3:
		if r.jogadas <= 0 or r.mao.is_empty():
			return
		var melhor_c: CartaMao = null
		var melhor_i := -1
		var melhor_v := -1.0
		for c in r.mao:
			if not Cartas.ocupa_casa(c.id):
				continue
			for i in 16:
				if r.pode_por(c, i) != "":
					continue
				if not r.estrada[i].vazia() and Cartas.tipo(r.estrada[i].id()) != Cartas.Tipo.COVIL:
					continue
				var v := _valor_com(r, c, i)
				if v > melhor_v:
					melhor_v = v
					melhor_c = c
					melhor_i = i
		if melhor_c == null:
			for c in r.mao:
				if c.id in ["chuva", "recrutamento"] and r.pode_lancar(c, []) == "":
					r.lancar(c, [])
					break
			return
		r.por_na_casa(melhor_c, melhor_i)


func _valor_com(r: Run, c: CartaMao, i: int) -> float:
	var copia := r.clonar()
	copia.estrada[i].por(c)
	var p := copia.nova_procissao()
	p.iniciar()
	while not p.acabou_o_laco():
		p.passo()
		while p.aguardando_combate:
			p.resolver_combate(["esquiva", "esquiva", "esquiva", "esquiva", "esquiva"])
	return float(p.brilho) * p.fervor


func _comprar(r: Run) -> void:
	var k := 0
	while k < r.feira_cartas.size():
		var id := r.feira_cartas[k]
		if Cartas.tipo(id) != Cartas.Tipo.FEITICO and r.ouro >= Cartas.preco(id) + 2:
			r.comprar_carta_da_feira(k)
		else:
			k += 1
	if not r.feira_amuletos.is_empty() and r.ouro >= r.preco_oferta_amuleto(0):
		r.comprar_amuleto_da_feira(0)
