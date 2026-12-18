extends SceneTree
## Teste das regras, sem tela (só o motor: Run, Casa e Procissao).
##   Godot --headless --path . -s tests/teste_regras.gd
## Sai com código 1 se algo falhar. Confere o "Exemplo de um trecho de 8 casas" do GDD linha a linha
## (Luz 756 com os dois aparos, 504 sem) e as regras que mais mexem na pontuação.

var _ok := 0
var _falhas := 0


func _init() -> void:
	print("== teste das regras ==")
	_exemplo_do_gdd(true)
	_exemplo_do_gdd(false)
	_templo_e_farol()
	_bosque_antigo()
	_rota_comercial()
	_etapa_1_da_mira()
	_falhar_o_limiar()
	_feira()
	_feiticos()
	_combos()
	_cartas_novas()
	_estagios_e_acampamento()
	_numeros()
	print("== %d ok, %d falha%s ==" % [_ok, _falhas, "" if _falhas == 1 else "s"])
	quit(1 if _falhas > 0 else 0)


func _confere(cond: bool, texto: String) -> void:
	if cond:
		_ok += 1
	else:
		_falhas += 1
		push_error("FALHOU: " + texto)
		print("  FALHOU: ", texto)


func _run_sem_guia() -> Run:
	return Run.nova("", 1234)


func _por(r: Run, i: int, id: String) -> Casa:
	var c := r.estrada[i]
	c.por(r.nova_carta(id))
	return c


## Roda a volta inteira. `combates`: lista de resultados para cada combate, na ordem. `combos`: as regras do
## GDD não têm combo (os testes do GDD rodam sem; _combos() confere os combos à parte).
## Devolve {"luz", "placar": [[B, F] depois de cada casa], "p": a procissão}.
func _volta(r: Run, combates: Array = [], combos := false) -> Dictionary:
	var p := r.nova_procissao()
	p.combos = combos
	p.iniciar()
	var placar := []
	var k := 0
	while not p.acabou_o_laco():
		var ev := p.passo()
		while p.aguardando_combate:
			var res: Array = combates[k] if k < combates.size() else []
			k += 1
			ev = p.resolver_combate(res)
		placar.append([p.brilho, p.fervor])
	var fim := p.fechar()
	return {"luz": p.luz, "placar": placar, "p": p, "fim": fim}


## GDD, "Exemplo de um trecho de 8 casas": Fervor começa em 1; Escolta da caravana em 3.
func _exemplo_do_gdd(aparando: bool) -> void:
	var r := _run_sem_guia()
	_por(r, 1, "floresta")
	_por(r, 2, "floresta")
	_por(r, 3, "floresta")
	_por(r, 4, "rio")
	_por(r, 5, "trigo").colheitas = 3
	_por(r, 6, "vila")
	_por(r, 7, "lobos")
	var res := ["perfeito", "perfeito"] if aparando else ["acerto", "acerto"]
	var v := _volta(r, [res])
	var esperado := [[1, 1.0], [10, 1.0], [22, 1.0], [31, 2.0], [31, 4.0], [42, 4.0], [42, 8.0],
		[42, 18.0 if aparando else 12.0]]
	var nome := "com aparo" if aparando else "sem aparo"
	for i in esperado.size():
		var b: int = v["placar"][i][0]
		var f: float = v["placar"][i][1]
		_confere(b == esperado[i][0] and is_equal_approx(f, esperado[i][1]),
			"exemplo do GDD (%s), casa %d: Brilho %d Fervor %s (esperado %d e %s)" % [
				nome, i + 1, b, f, esperado[i][0], esperado[i][1]])
	var b8: int = v["placar"][7][0]
	var f8: float = v["placar"][7][1]
	_confere(int(b8 * f8) == (756 if aparando else 504),
		"Luz do trecho (%s): %d (esperado %d)" % [nome, int(b8 * f8), 756 if aparando else 504])
	if aparando:
		_confere((v["p"] as Procissao).impeto == 2, "dois aparos perfeitos dão 2 de Ímpeto")


## GDD: "o Templo na casa 15 abençoa o Farol: o ×2 da última casa dispara duas vezes".
func _templo_e_farol() -> void:
	var r := _run_sem_guia()
	_por(r, 0, "vila") # Fervor 1 + 3 = 4 (sem Trigo)
	_por(r, 14, "templo")
	_por(r, 15, "farol")
	var v := _volta(r)
	var f_antes: float = v["placar"][14][1]
	var f_depois: float = v["placar"][15][1]
	_confere(is_equal_approx(f_antes, 4.0), "Vila na casa 1 deixa o Fervor em 4 (deu %s)" % f_antes)
	_confere(is_equal_approx(f_depois, 16.0), "Farol abençoado na casa 16: ×2 duas vezes (deu %s)" % f_depois)


## 4 Florestas seguidas: Tríade na 3ª (×2 Fervor) e Bosque Antigo na 4ª (cada uma dispara de novo).
func _bosque_antigo() -> void:
	var r := _run_sem_guia()
	for i in 4:
		_por(r, i, "floresta")
	var v := _volta(r)
	_confere(int(v["placar"][2][0]) == 33 and is_equal_approx(v["placar"][2][1], 2.0),
		"Tríade na 3ª Floresta (B %d F %s)" % [v["placar"][2][0], v["placar"][2][1]])
	_confere(int(v["placar"][3][0]) == 84, "Bosque Antigo: as 4 Florestas disparam de novo (B %d)" % v["placar"][3][0])
	_confere(v["luz"] == 192, "Luz da volta com 4 Florestas e 12 Trilhas: %d (esperado 192)" % v["luz"])
	var p: Procissao = v["p"]
	_confere(p.constelacoes.has("triade") and p.constelacoes.has("bosque"), "Tríade e Bosque Antigo registradas")


func _rota_comercial() -> void:
	var r := _run_sem_guia()
	_por(r, 0, "vila")
	_por(r, 1, "mercado")
	_por(r, 2, "vila")
	var ouro0 := r.ouro
	var v := _volta(r)
	# Vila +3 (F 4), Mercado +1 (F 5, +2 Ouro), Vila +3 (F 8), Rota: +5 Fervor e +10 Ouro (F 13)
	_confere(is_equal_approx(v["placar"][2][1], 13.0), "Rota Comercial: +5 Fervor (F %s)" % v["placar"][2][1])
	_confere(r.ouro - ouro0 == 12, "Rota Comercial e Mercado: +12 Ouro (deu %d)" % (r.ouro - ouro0))


## Mira, Etapa 1: só Terrenos na mão; 3 Florestas seguidas passam do Limiar de 100.
func _etapa_1_da_mira() -> void:
	var r := Run.nova("mira", 99)
	_confere(r.baralho.size() == 12, "baralho da Mira tem 12 cartas")
	r.comecar_etapa()
	var so_terrenos := true
	for c in r.mao:
		if c.tipo() != Cartas.Tipo.TERRENO:
			so_terrenos = false
	_confere(so_terrenos and r.mao.size() == 5, "Etapa 1: 5 cartas na mão, só Terrenos")
	# monta a estrada na mão (independente do sorteio): 3 Florestas nas casas 2 a 4
	r.mao.clear()
	for k in 3:
		r.mao.append(r.nova_carta("floresta"))
	for k in 3:
		r.por_na_casa(r.mao[0], k + 1)
	_confere(r.jogadas == 0, "3 jogadas por Etapa")
	var v := _volta(r)
	# 13 Trilhas a +2 (Mira) = 26; Florestas 9 + 12 + 9 = 30; Tríade ×2 → 56 × 2 = 112
	_confere(v["luz"] == 112, "Mira com 3 Florestas: Luz %d (esperado 112)" % v["luz"])
	var resumo := r.encerrar_etapa(v["luz"], (v["p"] as Procissao).contribuicao)
	_confere(resumo["venceu"], "Luz 112 passa do Limiar 100")
	# Ouro: 4 do início + 3 de base (o Excedente de 12% não dá Ouro)
	_confere(r.ouro == 7, "Ouro depois da Etapa 1: %d (esperado 7)" % r.ouro)


func _falhar_o_limiar() -> void:
	var r := _run_sem_guia()
	_por(r, 0, "montanha")
	_por(r, 5, "vila")
	var v := _volta(r)
	var resumo := r.encerrar_etapa(10, (v["p"] as Procissao).contribuicao)
	_confere(not resumo["venceu"] and r.lanternas == 2, "falhar o Limiar apaga uma Lanterna")
	var dev: int = resumo["devorada"]
	_confere(dev >= 0 and dev != 0 and r.estrada[dev].devorada, "a Bruma devora uma casa, nunca a Montanha")
	_confere(r.pode_por(r.nova_carta("floresta"), dev) != "", "não dá para pôr carta numa casa devorada")


func _feira() -> void:
	var r := Run.nova("mira", 7)
	r.etapa = 2
	r.ouro = 20
	r.abrir_feira()
	_confere(r.feira_cartas.size() == 3 and r.feira_amuletos.size() == 2, "Feira completa: 3 cartas e 2 amuletos")
	var preco := Cartas.preco(r.feira_cartas[0])
	var tam := r.baralho.size()
	_confere(r.comprar_carta_da_feira(0) and r.ouro == 20 - preco and r.baralho.size() == tam + 1,
		"comprar carta tira o preço e põe no baralho")
	_confere(r.trocar_ofertas() and r.custo_troca == 3, "trocar ofertas custa 2 e sobe para 3")
	r.etapa = 1
	r.abrir_feira()
	_confere(r.feira_amuletos.is_empty(), "a Feira da Etapa 1 só vende cartas")


func _feiticos() -> void:
	var r := _run_sem_guia()
	_por(r, 2, "floresta")
	_por(r, 9, "trigo")
	var atalho := r.nova_carta("atalho")
	r.mao.append(atalho)
	r.lancar(atalho, [2, 9])
	_confere(r.estrada[2].id() == "trigo" and r.estrada[9].id() == "floresta", "Atalho troca duas casas")
	var chuva := r.nova_carta("chuva")
	r.mao.append(chuva)
	r.lancar(chuva, [])
	_confere(r.estrada[2].bonus_brilho == 3, "Chuva Boa dá +3 Brilho fixo ao Trigo")
	var ouro := r.nova_carta("douracao")
	r.mao.append(ouro)
	_confere(r.pode_lancar(ouro, [0]) != "", "Douração não serve numa casa vazia")
	r.lancar(ouro, [9])
	_confere(r.estrada[9].edicao() == "dourada", "Douração aplica a edição Dourada")
	_confere(r.jogadas == 0, "feitiços também gastam jogada")


func _numeros() -> void:
	_confere(Cartas.numero(1.5) == "1,5", "1,5 com vírgula (%s)" % Cartas.numero(1.5))
	_confere(Cartas.numero(8000) == "8.000", "8.000 com ponto (%s)" % Cartas.numero(8000))
	_confere(Cartas.numero(1234567) == "1,2 mi", "1,2 mi (%s)" % Cartas.numero(1234567))
	_confere(Cartas.numero(18.0) == "18", "18 sem casa decimal (%s)" % Cartas.numero(18.0))
	_confere(Cartas.CARTAS.size() == 44, "44 cartas na demo (%d)" % Cartas.CARTAS.size())
	_confere(Cartas.AMULETOS.size() == 12, "12 amuletos na demo (%d)" % Cartas.AMULETOS.size())


## COMBO: 4 cartas seguidas multiplicam o Fervor por 1,1; casa vazia quebra a corrente.
func _combos() -> void:
	var r := _run_sem_guia()
	_por(r, 0, "rio")
	_por(r, 1, "rio")
	_por(r, 2, "vila")
	_por(r, 3, "vila")
	var com := _volta(r, [], true)
	var sem := _volta(r, [], false)
	var p: Procissao = com["p"]
	_confere(p.combo_max == 4, "4 cartas seguidas fazem COMBO ×4 (deu %d)" % p.combo_max)
	_confere(is_equal_approx(float(com["placar"][3][1]), float(sem["placar"][3][1]) * 1.1),
		"COMBO ×4: Fervor ×1,1 (com %s, sem %s)" % [com["placar"][3][1], sem["placar"][3][1]])
	var r2 := _run_sem_guia()
	_por(r2, 0, "floresta")
	_por(r2, 1, "floresta")
	_por(r2, 3, "floresta")
	_por(r2, 4, "floresta")
	var p2: Procissao = _volta(r2, [], true)["p"]
	_confere(p2.combo_max == 2, "casa vazia no meio quebra o combo (máximo %d)" % p2.combo_max)


## As cartas novas: Vinhedo (Fervor por Vila vizinha), Ruínas (Brilho por casa devorada), Acampamento (Fervor
## depois de Covil vencido) e Poço dos Desejos (Ouro; ×1,5 com 10+ Ouro).
func _cartas_novas() -> void:
	var r := _run_sem_guia()
	_por(r, 0, "vila")
	_por(r, 1, "vinhedo")
	_por(r, 2, "vila")
	var v := _volta(r)
	# Vila: +3 (Fervor 4); Vinhedo: +5 Brilho e +2 Fervor (duas Vilas vizinhas): Fervor 6; Vila: 9
	_confere(is_equal_approx(float(v["placar"][1][1]), 6.0), "Vinhedo entre duas Vilas: +2 Fervor (deu %s)" % v["placar"][1][1])
	var r2 := _run_sem_guia()
	r2.estrada[5].devorada = true
	r2.estrada[9].devorada = true
	_por(r2, 0, "ruinas")
	var v2 := _volta(r2)
	_confere(int(v2["placar"][0][0]) == 2 + 6, "Ruínas com 2 casas devoradas: 2 + 6 Brilho (deu %d)" % v2["placar"][0][0])
	var r3 := _run_sem_guia()
	_por(r3, 0, "goblins")
	_por(r3, 1, "acampamento")
	var v3 := _volta(r3, [["perfeito"]])
	_confere(is_equal_approx(float(v3["placar"][1][1]), 1.0 + 2.0 + 3.0),
		"Acampamento depois do Covil vencido: +2 e +3 Fervor (deu %s)" % v3["placar"][1][1])
	var r4 := _run_sem_guia()
	r4.ouro = 12
	_por(r4, 0, "poco")
	var v4 := _volta(r4)
	_confere(is_equal_approx(float(v4["placar"][0][1]), 1.5) and r4.ouro == 13,
		"Poço com 12 Ouro: ×1,5 Fervor e +1 Ouro (F %s, Ouro %d)" % [v4["placar"][0][1], r4.ouro])


## Os Estágios (Run.ESTAGIOS) e o que o Acampamento põe na jornada.
func _estagios_e_acampamento() -> void:
	var r1 := Run.nova("mira", 7, {}, {"estagio": 1})
	_confere(r1.limiar() == 70 and r1.lanternas == 4 and r1.ouro == Run.OURO_INICIO + 2,
		"Estágio I: Limiar 70, 4 Lanternas, +2 Ouro (%d, %d, %d)" % [r1.limiar(), r1.lanternas, r1.ouro])
	var r3 := Run.nova("mira", 7, {}, {"estagio": 3})
	_confere(r3.limiar() == 115 and r3.estrada[13].devorada, "Estágio III: Limiar 115 e uma casa já devorada")
	var r5 := Run.nova("mira", 7, {}, {"estagio": 5})
	_confere(r5.lanternas == 2 and r5.limiar() == 150, "Estágio V: 2 Lanternas e Limiar 150")
	var rm := Run.nova("mira", 7, {}, {"estagio": 2, "terreno": 2, "jogadas": 1, "ouro": 2, "redesenho": 1,
		"amuleto": "lanterna_eterna"})
	_confere(rm.estrada[1].id() == "floresta" and rm.estrada[5].id() == "trigo" and rm.estrada[9].vazia(),
		"Terra Fértil 2: Floresta e Campo de Trigo já na estrada")
	_confere(rm.ouro == Run.OURO_INICIO + 4, "Bolsa de Partida 2: +4 Ouro (%d)" % rm.ouro)
	_confere(rm.tem_amuleto("lanterna_eterna") and rm.lanternas == 4, "amuleto de partida (Lanterna Eterna: 4 Lanternas)")
	rm.comecar_etapa()
	_confere(rm.jogadas == Run.JOGADAS + 1 and rm.redesenhos == Run.REDESENHOS + 1,
		"Mãos Firmes e Olho de Cartógrafo: +1 jogada e +1 redesenho (%d, %d)" % [rm.jogadas, rm.redesenhos])
