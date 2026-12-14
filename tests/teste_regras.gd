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


## Roda a volta inteira. `combates`: lista de resultados para cada combate, na ordem.
## Devolve {"luz", "placar": [[B, F] depois de cada casa], "p": a procissão}.
func _volta(r: Run, combates: Array = []) -> Dictionary:
	var p := r.nova_procissao()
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
	_confere(Cartas.CARTAS.size() == 40, "40 cartas na demo (%d)" % Cartas.CARTAS.size())
	_confere(Cartas.AMULETOS.size() == 12, "12 amuletos na demo (%d)" % Cartas.AMULETOS.size())
