class_name Cartas
extends RefCounted
## Banco de cartas, amuletos e Guias da demo (docs/GDD.md, "Cartas protótipo", "Amuletos da demo" e
## "Guias jogáveis"). Todos os números são o ponto de partida do balanceamento: mudou no GDD, muda aqui.
##
## Cada carta: nome, tipo, raridade e os números da carta (brilho, fervor e mult, o ×Fervor).
## O que cada carta faz ao disparar fica em Procissao._efeito() (procure pelo id).
## `texto` é o que vai escrito na carta (curto: a carta é lida em um segundo); `regra` é o texto
## inteiro do GDD, para a dica e para o Atlas.

enum Tipo { TERRENO, POVOADO, COVIL, MARAVILHA, FEITICO }
enum Raridade { COMUM, INCOMUM, RARA, LENDARIA }

const NOME_TIPO := ["Terreno", "Povoado", "Covil", "Maravilha", "Feitiço"]
const NOME_RARIDADE := ["Comum", "Incomum", "Rara", "Lendária"]
## Preço na Feira da Estrada, por raridade (GDD: Comum 3, Incomum 5, Rara 8, Lendária 12).
const PRECO_CARTA := [3, 5, 8, 12]
## Amuletos: o GDD não dá preço; provisório em docs/DECISOES.md.
const PRECO_AMULETO := [4, 6, 9, 13]

## Cor da borda por tipo (GDD: verde, âmbar, vermelho, violeta e azul).
const COR_TIPO := [
	Color("#5f9e3c"), # Terreno
	Color("#e39a2d"), # Povoado
	Color("#c8402e"), # Covil
	Color("#9156c7"), # Maravilha
	Color("#3f7fd0"), # Feitiço
]
## Cor da joia de raridade.
const COR_RARIDADE := [Color("#a9a4a0"), Color("#46b59b"), Color("#f0c64a"), Color("#e2489c")]

const CARTAS := {
	# ---------------------------------------------------------------- Terrenos (borda verde)
	"floresta": {"nome": "Floresta", "tipo": Tipo.TERRENO, "rar": Raridade.COMUM, "brilho": 6,
		"texto": "+3 Brilho por Floresta vizinha", "regra": "+3 Brilho por Floresta vizinha."},
	"trigo": {"nome": "Campo de Trigo", "tipo": Tipo.TERRENO, "rar": Raridade.COMUM, "brilho": 4,
		"texto": "Colheita: +1 Brilho fixo a cada passagem",
		"regra": "Colheita: +1 Brilho permanente sempre que a caravana passa."},
	"rio": {"nome": "Rio", "tipo": Tipo.TERRENO, "rar": Raridade.COMUM, "fervor": 2,
		"texto": "Próxima casa: +4 Brilho nesta volta", "regra": "A próxima casa ganha +4 Brilho nesta volta."},
	"montanha": {"nome": "Montanha", "tipo": Tipo.TERRENO, "rar": Raridade.COMUM, "brilho": 15, "fervor": -1,
		"texto": "A Bruma nunca devora esta casa", "regra": "A Bruma nunca devora esta casa."},
	"colina": {"nome": "Colina dos Ventos", "tipo": Tipo.TERRENO, "rar": Raridade.INCOMUM, "brilho": 3,
		"texto": "Povoado logo depois dispara 2 vezes",
		"regra": "Se a próxima casa for um Povoado, ela dispara 2 vezes."},
	"cogumelos": {"nome": "Bosque de Cogumelos", "tipo": Tipo.TERRENO, "rar": Raridade.INCOMUM, "brilho": 2,
		"fervor": 1, "texto": "Esporos: +1 Fervor fixo por volta (até +10)",
		"regra": "Esporos: +1 Fervor permanente a cada volta, até +10."},
	"pantano": {"nome": "Pântano", "tipo": Tipo.TERRENO, "rar": Raridade.INCOMUM, "fervor": 1,
		"texto": "Amaldiçoadas vizinhas disparam 2 vezes", "regra": "Cartas Amaldiçoadas vizinhas disparam 2 vezes."},
	"girassois": {"nome": "Campo de Papoulas", "tipo": Tipo.TERRENO, "rar": Raridade.INCOMUM, "brilho": 5,
		"texto": "+8 Brilho por Campo de Trigo vizinho", "regra": "+8 Brilho por Campo de Trigo vizinho."},
	"lago": {"nome": "Lago Espelhado", "tipo": Tipo.TERRENO, "rar": Raridade.RARA,
		"texto": "Copia o efeito da casa anterior", "regra": "Copia o efeito da casa anterior."},
	"vinhedo": {"nome": "Vinhedo", "tipo": Tipo.TERRENO, "rar": Raridade.COMUM, "brilho": 5,
		"texto": "+1 Fervor por Vila vizinha", "regra": "+1 Fervor por Vila vizinha."},
	"ruinas": {"nome": "Ruínas Antigas", "tipo": Tipo.TERRENO, "rar": Raridade.INCOMUM, "brilho": 2,
		"texto": "+3 Brilho por casa devorada", "regra": "+3 Brilho por casa da estrada devorada pela Bruma."},
	# ---------------------------------------------------------------- Povoados (borda âmbar)
	"vila": {"nome": "Vila", "tipo": Tipo.POVOADO, "rar": Raridade.COMUM, "fervor": 3,
		"texto": "+1 Fervor por Campo de Trigo na estrada (até +5)",
		"regra": "+1 Fervor por Campo de Trigo na estrada, até +5."},
	"taverna": {"nome": "Taverna", "tipo": Tipo.POVOADO, "rar": Raridade.COMUM, "fervor": 2,
		"texto": "+1 Escolta enquanto estiver na estrada", "regra": "+1 Escolta enquanto estiver na estrada."},
	"acampamento": {"nome": "Acampamento", "tipo": Tipo.POVOADO, "rar": Raridade.COMUM, "fervor": 2,
		"texto": "+3 Fervor depois de um Covil vencido",
		"regra": "+3 Fervor se a casa anterior for um Covil vencido nesta volta."},
	"mercado": {"nome": "Mercado", "tipo": Tipo.POVOADO, "rar": Raridade.COMUM, "fervor": 1,
		"texto": "+2 Ouro quando a caravana passa", "regra": "+2 Ouro quando a caravana passa."},
	"arena": {"nome": "Arena", "tipo": Tipo.POVOADO, "rar": Raridade.INCOMUM, "fervor": 2,
		"texto": "Covis vizinhos: +1 golpe e vitória 2 vezes",
		"regra": "Covis vizinhos ganham +1 golpe, e a vitória deles dispara 2 vezes."},
	"templo": {"nome": "Templo", "tipo": Tipo.POVOADO, "rar": Raridade.INCOMUM,
		"texto": "Bênção: a próxima casa dispara 2 vezes", "regra": "Bênção: a próxima casa dispara 2 vezes."},
	"moinho": {"nome": "Moinho", "tipo": Tipo.POVOADO, "rar": Raridade.INCOMUM, "brilho": 5,
		"texto": "Trigos vizinhos: +2 Brilho fixo por volta",
		"regra": "Campos de Trigo vizinhos ganham +2 Brilho permanente por volta."},
	"farol": {"nome": "Torre de Vigia", "tipo": Tipo.POVOADO, "rar": Raridade.RARA, "mult": 1.25,
		"texto": "Vira ×2 Fervor se for a última casa da volta",
		"regra": "Vira ×2 Fervor se for a última casa antes da Fogueira."},
	"guilda": {"nome": "Guilda dos Cartógrafos", "tipo": Tipo.POVOADO, "rar": Raridade.RARA,
		"texto": "+1 carta na mão em todas as Etapas", "regra": "+1 carta na mão em todas as Etapas."},
	# ---------------------------------------------------------------- Covis (borda vermelha)
	# forca e golpes; "dourado" = índice do golpe que é Golpe Dourado (pede Salto); "fintas" = golpes que enganam
	"goblins": {"nome": "Toca de Goblins", "tipo": Tipo.COVIL, "rar": Raridade.COMUM, "forca": 1, "golpes": 1,
		"texto": "Vence: +3 Ouro. Perde: −3 Ouro", "regra": "Vitória: +3 Ouro. Derrota: −3 Ouro.", "monstro": "goblin"},
	"lobos": {"nome": "Covil de Lobos", "tipo": Tipo.COVIL, "rar": Raridade.COMUM, "forca": 2, "golpes": 2,
		"texto": "Vence: ×1,5 Fervor. Cada volta: Força +1 e +×0,25",
		"regra": "Vitória: ×1,5 Fervor; a cada volta, Força +1 e mais ×0,25. Derrota: nada acontece.",
		"monstro": "lobo"},
	"cripta": {"nome": "Cripta Esquecida", "tipo": Tipo.COVIL, "rar": Raridade.INCOMUM, "forca": 3, "golpes": 2,
		"texto": "Vence: a anterior dispara de novo. Perde: −10 Brilho",
		"regra": "Vitória: a casa anterior dispara de novo. Derrota: −10 Brilho.", "monstro": "esqueleto"},
	"harpias": {"nome": "Ninho de Harpias", "tipo": Tipo.COVIL, "rar": Raridade.INCOMUM, "forca": 4, "golpes": 3,
		"fintas": true, "texto": "Vence: ×2 Fervor. Perde: vizinhas param 1 volta",
		"regra": "3 golpes, com fintas. Vitória: ×2 Fervor. Derrota: as 2 casas vizinhas não disparam na próxima volta.",
		"monstro": "harpia"},
	"mimico": {"nome": "Toca do Mímico", "tipo": Tipo.COVIL, "rar": Raridade.RARA, "forca": 5, "golpes": 3,
		"texto": "Vence: copia a melhor carta. Perde: rouba 1 carta",
		"regra": "Vitória: vira cópia da carta mais forte da estrada até o fim da Etapa. Derrota: rouba 1 carta da mão.",
		"monstro": "mimico"},
	"dragao": {"nome": "Caverna do Dragão", "tipo": Tipo.COVIL, "rar": Raridade.LENDARIA, "forca": 8, "golpes": 4,
		"dourado": 3, "texto": "Vence: ×4 Fervor, +10 Ouro. Perde: queima vizinhas",
		"regra": "4 golpes, o último é Golpe Dourado. Vitória: ×4 Fervor e +10 Ouro. Derrota: queima as 2 casas vizinhas, que viram Cinzas.",
		"monstro": "dragao"},
	# ---------------------------------------------------------------- Maravilhas (borda violeta; uma de cada na estrada)
	"poco": {"nome": "Poço dos Desejos", "tipo": Tipo.MARAVILHA, "rar": Raridade.INCOMUM, "brilho": 3,
		"texto": "+1 Ouro; ×1,5 Fervor com 10+ Ouro",
		"regra": "+1 Ouro ao disparar; com 10 Ouro ou mais guardados, ×1,5 Fervor."},
	"fonte": {"nome": "Fonte da Fortuna", "tipo": Tipo.MARAVILHA, "rar": Raridade.INCOMUM,
		"texto": "Gira: 50% +5 Ouro, 35% ×2 Fervor, 15% ×5",
		"regra": "Gira ao ser percorrida: 50% +5 Ouro, 35% ×2 Fervor, 15% JACKPOT ×5 Fervor."},
	"fadas": {"nome": "Círculo de Fadas", "tipo": Tipo.MARAVILHA, "rar": Raridade.INCOMUM,
		"texto": "Vizinhas contam como qualquer Terreno",
		"regra": "Casas vizinhas contam como qualquer Terreno para Constelações."},
	"estatua": {"nome": "Estátua do Viajante", "tipo": Tipo.MARAVILHA, "rar": Raridade.INCOMUM,
		"texto": "+1 Fervor fixo por Etapa com Excedente > 50%",
		"regra": "+1 Fervor permanente a cada Etapa vencida com Excedente acima de 50%."},
	"ponte": {"nome": "Ponte Espectral", "tipo": Tipo.MARAVILHA, "rar": Raridade.RARA,
		"texto": "Liga à casa oposta do laço: ela dispara junto",
		"regra": "Liga esta casa à casa oposta do laço: quando uma dispara, a outra dispara junto."},
	"relogio": {"nome": "Relógio Lunar", "tipo": Tipo.MARAVILHA, "rar": Raridade.RARA,
		"texto": "A primeira casa da volta dispara de novo no fim",
		"regra": "A primeira casa da volta dispara de novo no fim, antes da Fogueira."},
	"obelisco": {"nome": "Obelisco Estelar", "tipo": Tipo.MARAVILHA, "rar": Raridade.RARA,
		"texto": "×(1 + Constelações da volta) Fervor",
		"regra": "Multiplica o Fervor por 1 + o número de Constelações ativas na volta."},
	"arvore": {"nome": "Árvore-Mundo", "tipo": Tipo.MARAVILHA, "rar": Raridade.LENDARIA,
		"texto": "Cada Floresta dá ×1,1 Fervor ao disparar",
		"regra": "Cada Floresta da estrada dá ×1,1 Fervor ao disparar."},
	# ---------------------------------------------------------------- Feitiços (borda azul; uso único, não ocupam casa)
	# "alvo": quantas casas o feitiço pede (0 = efeito na hora); "alvo_tipo": que casa serve
	"atalho": {"nome": "Atalho", "tipo": Tipo.FEITICO, "rar": Raridade.COMUM, "alvo": 2, "alvo_tipo": "qualquer",
		"texto": "Troca duas casas de lugar", "regra": "Troca duas casas de lugar."},
	"chuva": {"nome": "Chuva Boa", "tipo": Tipo.FEITICO, "rar": Raridade.COMUM, "alvo": 0,
		"texto": "Campos de Trigo: +3 Brilho fixo", "regra": "Todos os Campos de Trigo ganham +3 Brilho permanente."},
	"desbravar": {"nome": "Desbravar", "tipo": Tipo.FEITICO, "rar": Raridade.COMUM, "alvo": 1, "alvo_tipo": "devorada",
		"texto": "Limpa uma casa devorada pela Bruma", "regra": "Limpa uma casa devorada pela Bruma."},
	"recrutamento": {"nome": "Recrutamento", "tipo": Tipo.FEITICO, "rar": Raridade.COMUM, "alvo": 0,
		"texto": "+2 Escolta até o fim da Etapa", "regra": "+2 Escolta até o fim da Etapa."},
	"queimada": {"nome": "Queimada", "tipo": Tipo.FEITICO, "rar": Raridade.COMUM, "alvo": 1, "alvo_tipo": "carta",
		"texto": "Destrói uma carta da estrada e dá 4 Ouro", "regra": "Destrói uma carta da estrada e dá 4 Ouro."},
	"eco": {"nome": "Eco", "tipo": Tipo.FEITICO, "rar": Raridade.INCOMUM, "alvo": 1, "alvo_tipo": "qualquer",
		"texto": "Uma casa dispara 2 vezes nas próximas 2 voltas",
		"regra": "Uma casa escolhida dispara 2 vezes nas próximas 2 voltas."},
	"douracao": {"nome": "Douração", "tipo": Tipo.FEITICO, "rar": Raridade.INCOMUM, "alvo": 1, "alvo_tipo": "carta",
		"edicao": "dourada", "texto": "Edição Dourada numa carta da estrada",
		"regra": "Aplica a edição Dourada a uma carta da estrada."},
	"encanto": {"nome": "Encanto", "tipo": Tipo.FEITICO, "rar": Raridade.INCOMUM, "alvo": 1, "alvo_tipo": "carta",
		"edicao": "encantada", "texto": "Edição Encantada numa carta da estrada",
		"regra": "Aplica a edição Encantada a uma carta da estrada."},
	"po_estrela": {"nome": "Pó de Estrela", "tipo": Tipo.FEITICO, "rar": Raridade.RARA, "alvo": 1,
		"alvo_tipo": "carta", "edicao": "estelar", "texto": "Edição Estelar numa carta da estrada",
		"regra": "Aplica a edição Estelar a uma carta da estrada."},
	"pacto": {"nome": "Pacto da Bruma", "tipo": Tipo.FEITICO, "rar": Raridade.RARA, "alvo": 0,
		"texto": "Próxima volta ×3. Falhou: −2 Lanternas",
		"regra": "A próxima volta vale ×3; se falhar o Limiar, perde 2 Lanternas."},
}

## Edições (GDD, "Edições"): efeito ao disparar.
const EDICOES := {
	"dourada": {"nome": "Dourada", "texto": "+3 Ouro ao disparar", "cor": Color("#f0c64a")},
	"encantada": {"nome": "Encantada", "texto": "+4 Fervor ao disparar", "cor": Color("#b07cf0")},
	"estelar": {"nome": "Estelar", "texto": "×1,5 Fervor ao disparar", "cor": Color("#9fe8ff")},
	"amaldicoada": {"nome": "Amaldiçoada", "texto": "Dispara 2 vezes; some depois de 3 voltas", "cor": Color("#6a3c8f")},
}

const AMULETOS := {
	"bussola": {"nome": "Bússola de Latão", "rar": Raridade.COMUM, "texto": "+1 redesenho por Etapa"},
	"lanterna_eterna": {"nome": "Lanterna Eterna", "rar": Raridade.COMUM, "texto": "+1 Lanterna máxima"},
	"mapa": {"nome": "Mapa Rasgado", "rar": Raridade.COMUM, "texto": "Casas vazias dão +3 Brilho"},
	"broquel": {"nome": "Broquel de Cobre", "rar": Raridade.COMUM, "texto": "Janela de aparo 30% maior"},
	"bota": {"nome": "Bota de Sete Léguas", "rar": Raridade.INCOMUM,
		"texto": "A cada 3 Etapas, a caravana dá uma volta extra"},
	"dado": {"nome": "Dado do Contrabandista", "rar": Raridade.INCOMUM, "texto": "Trocar ofertas na Feira custa 1 Ouro"},
	"cantil": {"nome": "Cantil do Peregrino", "rar": Raridade.INCOMUM,
		"texto": "+1 Fervor fixo a cada volta sem falhar o Limiar; zera ao falhar"},
	"moeda": {"nome": "Moeda de Duas Caras", "rar": Raridade.INCOMUM,
		"texto": "No início de cada volta: 50% ×2 Fervor, 50% ×0,5 Fervor"},
	"tambor": {"nome": "Tambor de Guerra", "rar": Raridade.RARA, "texto": "Cada aparo perfeito dá +2 Fervor na hora"},
	"sino": {"nome": "Sino da Caravana", "rar": Raridade.RARA, "texto": "Toda Constelação dispara 2 vezes"},
	"coroa": {"nome": "Coroa do Rei-Mendigo", "rar": Raridade.LENDARIA,
		"texto": "×1 Fervor extra a cada 10 Ouro guardado"},
	"coracao": {"nome": "Coração do Cometa", "rar": Raridade.LENDARIA,
		"texto": "Uma vez por volta, a casa com mais Brilho dispara 3 vezes"},
}

## Marcadores de cada carta: o que ela faz em ícones, para ler num relance (a regra inteira aparece ao
## passar o mouse). Cada pedaço é "i:<ícone>" (assets/ui/icones), um número ("+3", "×2"), uma palavra
## curta ou "|" (quebra de linha). Número antes de um ícone pega a cor dele (Brilho âmbar, Fervor vermelho).
const MARCAS := {
	"floresta": ["+3", "i:brilho", "por", "i:t_floresta", "i:vizinho"],
	"trigo": ["i:cresce", "+1", "i:brilho", "por passagem"],
	"rio": ["i:proxima", "+4", "i:brilho"],
	"montanha": ["i:sem_bruma"],
	"colina": ["i:proxima", "i:t_povoado", "i:repete", "×2"],
	"cogumelos": ["i:cresce", "+1", "i:chama", "por volta"],
	"pantano": ["i:vizinho", "i:t_maldita", "i:repete", "×2"],
	"girassois": ["+8", "i:brilho", "por", "i:t_trigo", "i:vizinho"],
	"lago": ["i:copia", "i:anterior"],
	"vinhedo": ["+1", "i:chama", "por", "i:t_povoado", "i:vizinho"],
	"ruinas": ["+3", "i:brilho", "por", "i:bruma"],
	"poco": ["+1", "i:moeda", "|", "10+", "i:moeda", "×1,5", "i:chama"],
	"vila": ["+1", "i:chama", "por", "i:t_trigo", "|", "na estrada (até 5)"],
	"taverna": ["+1", "i:escudo"],
	"acampamento": ["i:anterior", "i:t_covil", "i:vence", "+3", "i:chama"],
	"mercado": ["+2", "i:moeda"],
	"arena": ["i:vizinho", "i:t_covil", "+1", "i:golpe", "|", "i:vence", "i:repete", "×2"],
	"templo": ["i:proxima", "i:repete", "×2"],
	"moinho": ["i:vizinho", "i:t_trigo", "i:cresce", "+2", "i:brilho"],
	"farol": ["última casa:", "×2", "i:chama"],
	"guilda": ["+1", "i:baralho", "na mão"],
	"goblins": ["i:vence", "+3", "i:moeda", "|", "i:perde", "−3", "i:moeda"],
	"lobos": ["i:vence", "×1,5", "i:chama", "|", "i:cresce", "+1", "i:forca", "+×0,25"],
	"cripta": ["i:vence", "i:anterior", "i:repete", "|", "i:perde", "−10", "i:brilho"],
	"harpias": ["i:vence", "×2", "i:chama", "|", "i:perde", "i:vizinho", "i:pausa"],
	"mimico": ["i:vence", "i:copia", "a melhor", "|", "i:perde", "−1", "i:baralho"],
	"dragao": ["i:vence", "×4", "i:chama", "+10", "i:moeda", "|", "i:perde", "i:vizinho", "viram cinza"],
	"fonte": ["i:dado", "+5", "i:moeda", "|", "×2", "i:chama", "ou", "×5", "i:chama"],
	"fadas": ["i:vizinho", "=", "i:t_terreno", "qualquer"],
	"estatua": ["i:cresce", "+1", "i:chama", "|", "se", "i:luz", "passar 50%"],
	"ponte": ["i:oposta", "i:repete", "junto"],
	"relogio": ["1ª casa", "i:repete", "no fim"],
	"obelisco": ["i:chama", "×(1 +", "i:constelacao", ")"],
	"arvore": ["i:t_floresta", "×1,1", "i:chama"],
	"atalho": ["i:troca", "2 casas"],
	"chuva": ["i:t_trigo", "i:cresce", "+3", "i:brilho"],
	"desbravar": ["i:alvo", "limpa", "i:bruma"],
	"recrutamento": ["+2", "i:escudo", "na Etapa"],
	"queimada": ["i:alvo", "i:perde", "+4", "i:moeda"],
	"eco": ["i:alvo", "i:repete", "×2", "|", "por 2 voltas"],
	"douracao": ["i:alvo", "Dourada:", "+3", "i:moeda"],
	"encanto": ["i:alvo", "Encantada:", "+4", "i:chama"],
	"po_estrela": ["i:alvo", "Estelar:", "×1,5", "i:chama"],
	"pacto": ["×3", "i:luz", "|", "falhou:", "−2", "i:lanterna"],
}

## Emblema de cada tipo (o medalhão no alto da carta).
const EMBLEMA_TIPO := ["t_terreno", "t_povoado", "t_covil", "t_maravilha", "t_feitico"]

## Constelações da demo (GDD, "Constelações da demo"). Cada uma dispara uma vez por volta.
const CONSTELACOES := {
	"triade": {"nome": "Tríade", "grito": "TRÍADE!", "padrao": "3 cartas iguais seguidas", "bonus": "×2 Fervor"},
	"bosque": {"nome": "Bosque Antigo", "grito": "BOSQUE ANTIGO!", "padrao": "4 Florestas seguidas",
		"bonus": "Cada Floresta do padrão dispara 2 vezes"},
	"rota": {"nome": "Rota Comercial", "grito": "ROTA COMERCIAL!", "padrao": "Vila, Mercado e Vila em sequência",
		"bonus": "+10 Ouro e +5 Fervor"},
	"arco": {"nome": "Aurora", "grito": "AURORA!", "padrao": "5 Terrenos diferentes seguidos", "bonus": "×3 Fervor"},
	"cacada": {"nome": "Caçada", "grito": "CAÇADA!", "padrao": "3 Covis vencidos na mesma volta",
		"bonus": "×2 Fervor e +1 Escolta permanente"},
	"completa": {"nome": "Estrada Completa", "grito": "ESTRADA COMPLETA!", "padrao": "Nenhuma casa vazia ou devorada",
		"bonus": "×2 Fervor no fim da volta"},
}

const GUIAS := {
	"mira": {"nome": "Mira, a Cartógrafa", "estilo": "equilibrada",
		"texto": "Casas vazias dão +2 Brilho em vez de +1. Uma vez por Etapa, devolve uma carta da estrada para a mão.",
		"baralho": {"floresta": 4, "trigo": 3, "vila": 2, "rio": 1, "lobos": 1, "atalho": 1}},
	"corvin": {"nome": "Corvin, o Mercador", "estilo": "economia",
		"texto": "Mercados dão +1 Fervor extra. Juros: no fim de cada Etapa, +1 Ouro a cada 5 guardados, até +5.",
		"baralho": {"mercado": 3, "trigo": 2, "floresta": 2, "vila": 2, "taverna": 1, "goblins": 1, "fonte": 1},
		"desbloqueio": "Vencer a Etapa 1 com Mira"},
	"morwen": {"nome": "Morwen, a Druida", "estilo": "Terrenos que crescem", "texto": "No jogo completo.",
		"baralho": {}, "desbloqueio": "Completar Bosque Antigo 5 vezes", "bloqueada": true},
}


static func dados(id: String) -> Dictionary:
	return CARTAS.get(id, {})


static func existe(id: String) -> bool:
	return CARTAS.has(id)


static func nome(id: String) -> String:
	if id == "":
		return "Trilha"
	return CARTAS[id]["nome"]


static func tipo(id: String) -> int:
	return CARTAS[id]["tipo"]


static func raridade(id: String) -> int:
	return CARTAS[id]["rar"]


static func ocupa_casa(id: String) -> bool:
	return tipo(id) != Tipo.FEITICO


static func eh(id: String, t: int) -> bool:
	return id != "" and CARTAS.has(id) and CARTAS[id]["tipo"] == t


static func brilho(id: String) -> int:
	return int(CARTAS[id].get("brilho", 0))


static func fervor(id: String) -> float:
	return float(CARTAS[id].get("fervor", 0.0))


static func mult(id: String) -> float:
	return float(CARTAS[id].get("mult", 1.0))


static func preco(id: String) -> int:
	return PRECO_CARTA[raridade(id)]


static func preco_amuleto(id: String) -> int:
	return PRECO_AMULETO[AMULETOS[id]["rar"]]


static func cor(id: String) -> Color:
	return COR_TIPO[tipo(id)]


static func ids_do_tipo(t: int) -> Array[String]:
	var r: Array[String] = []
	for id in CARTAS:
		if CARTAS[id]["tipo"] == t:
			r.append(id)
	return r


## Número para mostrar: 1,5 em vez de 1.5; inteiros sem casa decimal; grandes encurtados ("1,2 mi").
static func marcas(id: String) -> Array:
	return MARCAS.get(id, [])


static func numero(v: float) -> String:
	var a := absf(v)
	if a >= 1e15:
		return String.num_scientific(v).replace(".", ",")
	if a >= 1e9:
		return ("%.1f bi" % (v / 1e9)).replace(".", ",")
	if a >= 1e6:
		return ("%.1f mi" % (v / 1e6)).replace(".", ",")
	if a >= 1000.0:
		var s := str(int(round(v)))
		var r := ""
		var n := 0
		for k in range(s.length() - 1, -1, -1):
			r = s[k] + r
			n += 1
			if n % 3 == 0 and k > 0 and s[k - 1] != "-":
				r = "." + r
		return r
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	var t := ("%.2f" % v).rstrip("0").rstrip(".")
	return t.replace(".", ",")
