class_name Casa
extends RefCounted
## Uma das 16 casas do laço (GDD, "A Estrada"). A estrada fica de uma Etapa para a outra: a casa guarda a
## carta posta nela e o que essa carta acumulou (colheitas, esporos, Brilho fixo...).
## O nível da estrada (terra, calçada, estrada real) é do lugar, não da carta: sobe com as passagens.

const PASSAGENS_CALCADA := 2
const PASSAGENS_ESTRADA_REAL := 4

var carta: CartaMao = null
var devorada := false ## engolida pela Bruma: não dispara (Desbravar limpa)
var cinzas := false ## queimada pelo Dragão: casa vazia que não vale nada
var colheitas := 0 ## Campo de Trigo: +1 Brilho fixo por passagem
var esporos := 0 ## Bosque de Cogumelos: +1 Fervor fixo por volta (até +10)
var bonus_brilho := 0 ## Brilho fixo ganho (Chuva Boa, Moinho)
var voltas := 0 ## voltas desde que a carta entrou (Covil de Lobos cresce; Amaldiçoada some na 3ª)
var eco := 0 ## voltas restantes do feitiço Eco
var silenciada := false ## não dispara nesta volta (derrota no Ninho de Harpias)
var silenciar_proxima := false
var copia := "" ## Toca do Mímico vencida: id da carta copiada até o fim da Etapa
var passagens := 0 ## quantas vezes a caravana passou por aqui


func id() -> String:
	return carta.id if carta else ""


## O id que vale para os efeitos (o Mímico vencido vale como a carta que copiou).
func id_efetivo() -> String:
	return copia if copia != "" else id()


func vazia() -> bool:
	return carta == null


func edicao() -> String:
	return carta.edicao if carta else ""


func melhorada() -> bool:
	return carta.melhorada if carta else false


## 0 = trilha de terra, 1 = calçada, 2 = estrada real com lampiões.
func nivel_estrada() -> int:
	if passagens >= PASSAGENS_ESTRADA_REAL:
		return 2
	if passagens >= PASSAGENS_CALCADA:
		return 1
	return 0


func pode_ser_devorada() -> bool:
	return not devorada and id() != "montanha"


## Põe uma carta (a que estava volta para quem chamou). Os contadores são da carta, então zeram.
func por(c: CartaMao) -> CartaMao:
	var velha := carta
	carta = c
	cinzas = false
	_zerar_contadores()
	return velha


func tirar() -> CartaMao:
	var velha := carta
	carta = null
	_zerar_contadores()
	return velha


func _zerar_contadores() -> void:
	colheitas = 0
	esporos = 0
	bonus_brilho = 0
	voltas = 0
	eco = 0
	copia = ""
	silenciada = false
	silenciar_proxima = false


func clonar() -> Casa:
	var c := Casa.new()
	for campo in ["carta", "devorada", "cinzas", "colheitas", "esporos", "bonus_brilho", "voltas", "eco",
			"silenciada", "silenciar_proxima", "copia", "passagens"]:
		c.set(campo, get(campo))
	return c


func para_dict() -> Dictionary:
	var d := {"carta": carta.para_dict() if carta else null}
	for campo in ["devorada", "cinzas", "colheitas", "esporos", "bonus_brilho", "voltas", "eco", "silenciada",
			"silenciar_proxima", "copia", "passagens"]:
		d[campo] = get(campo)
	return d


static func de_dict(d: Dictionary) -> Casa:
	var c := Casa.new()
	for campo in d:
		if campo == "carta":
			c.carta = CartaMao.de_dict(d["carta"]) if d["carta"] != null else null
		else:
			c.set(campo, d[campo])
	return c


## Troca o conteúdo com outra casa (feitiço Atalho): a carta e o que ela acumulou mudam de lugar;
## o nível da estrada fica onde está.
func trocar_com(outra: Casa) -> void:
	for campo in ["carta", "devorada", "cinzas", "colheitas", "esporos", "bonus_brilho", "voltas", "eco",
			"silenciada", "silenciar_proxima", "copia"]:
		var a = get(campo)
		set(campo, outra.get(campo))
		outra.set(campo, a)
