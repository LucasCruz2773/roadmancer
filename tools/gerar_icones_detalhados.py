#!/usr/bin/env python3
"""Os ícones detalhados (24x24, mais tons e brilho que os ícones de 16x16): os feitiços (a janela grande da carta de feitiço, em 4x). O desenho é montado com
formas sombreadas pela luz de cima à esquerda (disco, anel, caixa, polígono) e os detalhes vão à mão por
cima; o contorno escuro sai sozinho.

Uso:  python3 tools/gerar_icones_detalhados.py               (todos)
      python3 tools/gerar_icones_detalhados.py sino f_chuva   (só alguns)
Saída: assets/ui/icones/f_<id>.png (os amuletos e os ícones do HUD vêm da folha da equipe:
       arte/icones/folha_amuletos_hud.png, recortada por tools/pixel/icones_da_folha.lua)
"""
import math
import os
import struct
import sys
import zlib

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets", "ui", "icones")
N = 24

PALETA = {
    "O": "1a1218",
    # ouro
    "1": "5a3a14", "2": "8a5e1e", "3": "c08a2e", "4": "e8b84a", "5": "fff0a8",
    # cobre
    "c": "3e1c10", "C": "6e3418", "d": "a0582a", "D": "cc8448", "E": "f0b070",
    # aço
    "s": "26262e", "S": "424250", "t": "6e6e7e", "T": "a6a6b6", "u": "dedeea",
    # couro e madeira
    "l": "24140c", "L": "422818", "m": "68442a", "M": "8e663e", "n": "b08a58",
    # vermelho
    "r": "4a1010", "R": "7e2018", "p": "b8382a", "P": "e06040", "q": "f49070",
    # azul (a chama eterna, o vidro)
    "b": "16305e", "B": "2e64b4", "e": "6eaaf0", "f": "b8dcff", "F": "eef8ff",
    # papel
    "k": "7a6a4a", "K": "a8926a", "w": "d0bc94", "W": "ecdcb8",
    # osso
    "x": "6e6856", "X": "a49c82", "y": "d0c8ae", "Y": "f2ecdc",
    # verde
    "g": "1f4024", "G": "386a34", "H": "5e9a48",
    # roxo
    "v": "3a2258", "V": "6a3e9a", "z": "a678d8",
    # vidro escuro
    "j": "18242e", "J": "2c4252", "i": "52788e",
    # brilho
    "h": "fffaf0",
}


class Arte:
    def __init__(self):
        self.c = [["."] * N for _ in range(N)]

    def put(self, x, y, ch):
        if 0 <= x < N and 0 <= y < N and ch != ".":
            self.c[y][x] = ch

    def get(self, x, y):
        return self.c[y][x] if 0 <= x < N and 0 <= y < N else "."

    def _tom(self, nx, ny, rampa):
        # luz de cima à esquerda
        v = -(nx * 0.72 + ny * 0.72)
        k = 4 if v > 0.62 else 3 if v > 0.18 else 2 if v > -0.28 else 1 if v > -0.68 else 0
        return rampa[min(k, len(rampa) - 1)]

    def disco(self, cx, cy, r, rampa):
        for y in range(N):
            for x in range(N):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                if dx * dx + dy * dy <= r * r:
                    self.put(x, y, self._tom(dx / r, dy / r, rampa))

    def anel(self, cx, cy, r1, r0, rampa):
        for y in range(N):
            for x in range(N):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                d = math.sqrt(dx * dx + dy * dy)
                if r0 <= d <= r1:
                    self.put(x, y, self._tom(dx / r1, dy / r1, rampa))

    def caixa(self, x0, y0, x1, y1, rampa):
        cx, cy = (x0 + x1 + 1) / 2, (y0 + y1 + 1) / 2
        hx, hy = max(1, (x1 - x0 + 1) / 2), max(1, (y1 - y0 + 1) / 2)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, self._tom((x + 0.5 - cx) / hx, (y + 0.5 - cy) / hy, rampa))

    def poligono(self, pts, rampa):
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        hx, hy = max(1, (max(xs) - min(xs)) / 2), max(1, (max(ys) - min(ys)) / 2)
        for y in range(N):
            for x in range(N):
                px, py = x + 0.5, y + 0.5
                dentro = False
                j = len(pts) - 1
                for i in range(len(pts)):
                    xi, yi = pts[i]; xj, yj = pts[j]
                    if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi) + xi:
                        dentro = not dentro
                    j = i
                if dentro:
                    self.put(x, y, self._tom((px - cx) / hx, (py - cy) / hy, rampa))

    def texto(self, x0, y0, linhas):
        for j, l in enumerate(linhas):
            for i, ch in enumerate(l):
                self.put(x0 + i, y0 + j, ch)

    def contornar(self):
        cheio = [[self.c[y][x] != "." for x in range(N)] for y in range(N)]
        for y in range(N):
            for x in range(N):
                if not cheio[y][x]:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < N and 0 <= yy < N and cheio[yy][xx]:
                            self.c[y][x] = "O"
                            break

    def linhas(self):
        return ["".join(l) for l in self.c]


OURO = "12345"
COBRE = "cCdDE"
ACO = "sStTu"
COURO = "lLmMn"
VERMELHO = "rRpPq"
AZUL = "bBefF"
PAPEL = "kKwWW"
OSSO = "xXyYY"
VIDRO = "jJiif"


def bussola():
    a = Arte()
    a.anel(12, 13.5, 3.2, 1.6, OURO)            # a argola de cima
    a.caixa(11, 3, 13, 5, OURO)
    a.anel(12, 14, 9.6, 7.6, OURO)              # a caixa de latão
    a.disco(12, 14, 7.6, "WWWWW")               # o mostrador
    a.anel(12, 14, 7.6, 6.9, "kkKKK")
    for (x, y, ch) in [(12, 8, "R"), (12, 20, "k"), (6, 14, "k"), (18, 14, "k")]:
        a.put(x, y, ch)
    # a agulha: vermelha para o norte, de aço para o sul
    for (x, y, ch) in [(12, 9, "p"), (12, 10, "p"), (11, 11, "R"), (12, 11, "P"), (13, 11, "R"), (12, 12, "p"), (12, 13, "3"),
                       (12, 14, "4"), (12, 15, "T"), (11, 16, "S"), (12, 16, "t"), (13, 16, "S"), (12, 17, "t"), (12, 18, "S")]:
        a.put(x, y, ch)
    a.put(8, 10, "h"); a.put(9, 9, "h")          # o reflexo no vidro
    a.contornar()
    return a


def lanterna_eterna():
    a = Arte()
    a.caixa(10, 1, 13, 2, OURO)                  # a argola
    a.put(11, 2, "."); a.put(12, 2, ".")
    a.poligono([(7, 6), (17, 6), (15, 3), (9, 3)], OURO)      # o teto
    a.caixa(6, 6, 17, 7, "12234")
    a.caixa(7, 8, 16, 18, "jJiif")              # o vidro
    for x in (7, 16):
        for y in range(8, 19):
            a.put(x, y, "2" if x == 7 else "1")
    for x in (11, 12):
        for y in range(8, 19):
            a.put(x, y, "3" if x == 11 else "2")
    # a chama eterna, azul-branca
    for (x, y, ch) in [(9, 11, "B"), (9, 12, "e"), (10, 12, "B"), (9, 13, "f"), (10, 13, "e"), (9, 14, "F"), (10, 14, "f"),
                       (9, 15, "f"), (10, 15, "e"), (13, 10, "B"), (14, 11, "e"), (13, 12, "f"), (14, 12, "e"), (13, 13, "F"),
                       (14, 13, "f"), (13, 14, "F"), (14, 14, "f"), (13, 15, "e"), (14, 15, "B")]:
        a.put(x, y, ch)
    a.caixa(6, 19, 17, 20, "12234")             # a base
    a.poligono([(8, 21), (16, 21), (15, 23), (9, 23)], OURO)
    a.contornar()
    return a


def mapa():
    a = Arte()
    a.poligono([(2, 5), (21, 3), (22, 19), (3, 21)], PAPEL)  # a folha, torta
    # rasgos na borda
    for (x, y) in [(2, 9), (3, 13), (21, 8), (22, 15), (10, 3), (14, 20)]:
        a.put(x, y, ".")
    # as dobras
    for y in range(4, 21):
        a.put(9, y, "K"); a.put(15, y - 1, "K")
    # a rota vermelha tracejada e o X
    for (x, y) in [(5, 17), (6, 16), (8, 15), (9, 14), (11, 13), (12, 12), (13, 10), (15, 9), (16, 8)]:
        a.put(x, y, "p")
    for (x, y) in [(17, 5), (19, 7), (18, 6), (17, 7), (19, 5)]:
        a.put(x, y, "R")
    # montanhas e floresta desenhadas a tinta
    for (x, y, ch) in [(5, 9, "k"), (6, 8, "k"), (7, 9, "k"), (11, 17, "G"), (12, 16, "G"), (12, 17, "g"), (13, 17, "G"),
                       (18, 14, "b"), (19, 14, "B"), (20, 15, "b"), (18, 16, "B")]:
        a.put(x, y, ch)
    a.contornar()
    return a


def broquel():
    a = Arte()
    a.disco(12, 12, 10.5, COBRE)                # o escudo de cobre
    a.anel(12, 12, 10.5, 9.0, "12345")          # a borda de ouro
    a.anel(12, 12, 6.6, 5.6, "cCCdd")           # o vinco
    a.disco(12, 12, 3.4, ACO)                   # o umbo de aço
    for (x, y) in [(5, 6), (18, 6), (5, 17), (18, 17), (12, 3), (12, 20), (3, 12), (20, 12)]:
        a.put(x, y, "4")                         # rebites
    a.put(10, 10, "u"); a.put(7, 6, "E"); a.put(6, 7, "E")
    a.contornar()
    return a


def bota():
    a = Arte()
    a.poligono([(7, 2), (15, 2), (15, 14), (21, 16), (22, 20), (21, 21), (5, 21), (6, 12)], COURO)
    a.caixa(6, 2, 15, 4, "lLMnn")               # o cano dobrado
    for (x, y) in [(8, 7), (8, 10), (13, 7), (13, 10)]:
        a.put(x, y, "3"); a.put(x + 1, y, "2")   # fivelas
    for x in range(9, 13):
        a.put(x, 8, "l"); a.put(x, 11, "l")     # tiras
    a.caixa(5, 20, 22, 21, "llLLm")             # a sola
    for (x, y) in [(18, 17), (19, 17), (20, 18)]:
        a.put(x, y, "n")
    a.contornar()
    return a


def dado():
    a = Arte()
    # um dado de osso, de canto: a face da frente e a de cima
    a.poligono([(4, 8), (13, 4), (21, 8), (12, 12)], "yyYYY")   # cima
    a.poligono([(4, 8), (12, 12), (12, 22), (4, 18)], "xXyyy")  # esquerda
    a.poligono([(12, 12), (21, 8), (21, 18), (12, 22)], "xxXXy")  # direita
    for (x, y) in [(12, 8), (9, 7), (16, 9)]:
        a.put(x, y, "r"); a.put(x + 1, y, "R")
    for (x, y) in [(7, 13), (9, 16), (7, 17)]:
        a.put(x, y, "r")
    for (x, y) in [(15, 13), (18, 12), (15, 18), (18, 17), (16, 15)]:
        a.put(x, y, "r")
    a.contornar()
    return a


def cantil():
    a = Arte()
    a.disco(12, 14, 8.5, COURO)                 # o corpo de couro
    a.anel(12, 14, 8.5, 7.5, "llLLM")
    a.caixa(10, 2, 13, 5, ACO)                  # o gargalo
    a.caixa(9, 1, 14, 2, "lLmMn")               # a tampa
    for y in range(6, 23):                       # a costura
        if y % 2 == 0:
            a.put(12, y, "n")
    for (x, y) in [(5, 6), (6, 5), (7, 4), (17, 4), (18, 5), (19, 6)]:
        a.put(x, y, "L")                         # a alça
    a.put(8, 10, "n"); a.put(7, 11, "n")
    a.contornar()
    return a


def moeda():
    a = Arte()
    a.disco(12, 12, 10.5, OURO)
    a.anel(12, 12, 10.5, 9.4, "11223")
    a.anel(12, 12, 8.2, 7.6, "22233")
    # a lanterna cunhada no meio
    a.texto(9, 6, ["..22..", ".2..2.", ".3333.", "322223", "3.44.2", "3.44.2", "322222", ".2222."])
    a.put(7, 6, "5"); a.put(6, 7, "5"); a.put(8, 5, "5")
    a.contornar()
    return a


def tambor():
    a = Arte()
    a.caixa(4, 8, 19, 20, COURO)                # o corpo de madeira
    a.caixa(4, 8, 19, 9, VERMELHO)              # as faixas vermelhas
    a.caixa(4, 19, 19, 20, VERMELHO)
    # a pele de cima: uma elipse fina
    for y in range(N):
        for x in range(N):
            dx, dy = x + 0.5 - 12, (y + 0.5 - 7) * 3.2
            if dx * dx + dy * dy <= 8.0 * 8.0:
                a.put(x, y, "w" if dx + dy > 3 else "W")
            elif dx * dx + dy * dy <= 9.0 * 9.0 and y >= 6:
                a.put(x, y, "R")
    # as cordas em zigue-zague
    for k in range(4):
        x0 = 5 + k * 4
        for s_ in range(4):
            a.put(x0 + s_, 10 + s_ * 2, "W")
            a.put(x0 + 3 - s_, 10 + s_ * 2, "K")
    # as baquetas cruzadas em cima
    for k in range(6):
        a.put(5 + k, 1 + k, "M"); a.put(18 - k, 1 + k, "M")
    a.put(4, 0, "n"); a.put(19, 0, "n")
    a.contornar()
    return a


def sino():
    a = Arte()
    a.caixa(11, 1, 12, 3, OURO)                 # a argola
    a.poligono([(8, 4), (16, 4), (18, 14), (21, 18), (3, 18), (6, 14)], OURO)
    a.caixa(2, 18, 21, 19, "12234")             # a boca
    a.disco(12, 21, 2.2, "22344")               # o badalo
    for y in range(6, 17):
        a.put(9, y, "4")                         # o reflexo
    a.put(8, 7, "5"); a.put(8, 8, "5")
    for x in range(6, 19):
        a.put(x, 15, "2")                        # o friso
    a.contornar()
    return a


def coroa():
    a = Arte()
    a.poligono([(3, 8), (7, 13), (12, 5), (17, 13), (21, 8), (20, 19), (4, 19)], OURO)
    a.caixa(4, 16, 20, 19, "12234")
    for (x, y, ch) in [(3, 7, "4"), (12, 4, "5"), (21, 7, "4")]:
        a.put(x, y, ch)
    # as pedras
    a.disco(12, 11, 1.6, VERMELHO)
    a.disco(7.5, 17.5, 1.2, AZUL)
    a.disco(16.5, 17.5, 1.2, "gGHHH")
    a.disco(12, 17.5, 1.2, VERMELHO)
    a.put(11, 10, "q")
    a.contornar()
    return a


def coracao():
    a = Arte()
    # um coração de rubi preso numa moldura de ouro (o relicário)
    pts = []
    for k in range(48):
        t = k / 48 * math.tau
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((12 + x * 0.62, 12.5 + y * 0.62))
    a.poligono(pts, "12345")
    pts2 = [(12 + (x - 12) * 0.78, 12.5 + (y - 12.5) * 0.78) for (x, y) in pts]
    a.poligono(pts2, VERMELHO)
    a.put(8, 8, "h"); a.put(9, 8, "q"); a.put(8, 9, "q")
    a.caixa(11, 1, 12, 3, OURO)
    a.contornar()
    return a


# ======================================================================
# os feitiços
# ======================================================================

def f_atalho():
    a = Arte()
    # uma trilha que corta caminho: a seta de estrada fazendo a curva, com pegadas
    a.poligono([(3, 19), (3, 14), (12, 7), (12, 3), (21, 10), (12, 17), (12, 13), (8, 16), (8, 19)], "bBeff")
    for (x, y) in [(5, 21), (7, 20), (16, 18), (18, 19), (20, 17)]:
        a.put(x, y, "K")
    a.put(13, 6, "F"); a.put(14, 7, "F")
    a.contornar()
    return a


def f_chuva():
    a = Arte()
    a.disco(8, 9, 5.2, "tTTuu")
    a.disco(14, 7, 6.2, "tTTuu")
    a.disco(18, 10, 4.2, "tTTuu")
    a.caixa(5, 9, 20, 13, "StTTu")
    for k in range(6):
        x = 5 + k * 3
        for s in range(3):
            a.put(x - s, 16 + s * 2, "e" if s else "f")
            a.put(x - s, 17 + s * 2, "B")
    a.put(11, 4, "h"); a.put(12, 3, "h")
    a.contornar()
    return a


def f_desbravar():
    a = Arte()
    # o machado na diagonal, abrindo caminho no mato
    for k in range(17):
        a.put(4 + k, 20 - k, "m"); a.put(5 + k, 20 - k, "L")
    a.poligono([(13, 4), (17, 1), (23, 6), (21, 12), (17, 9)], ACO)   # a lâmina
    a.put(20, 3, "u"); a.put(21, 4, "u"); a.put(18, 2, "T")
    for (x, y) in [(2, 14), (3, 13), (1, 13), (4, 16), (6, 22), (8, 21), (9, 22), (2, 20)]:
        a.put(x, y, "G")
    for (x, y) in [(3, 14), (7, 21)]:
        a.put(x, y, "H")
    a.contornar()
    return a


def f_douracao():
    a = Arte()
    # a gota de ouro derretido caindo sobre a carta
    a.poligono([(12, 2), (17, 11), (17, 15), (12, 20), (7, 15), (7, 11)], OURO)
    a.disco(12, 14, 5.2, OURO)
    a.put(10, 9, "h"); a.put(9, 11, "5"); a.put(10, 10, "5")
    for (x, y) in [(4, 5), (19, 4), (20, 18), (3, 18)]:
        a.put(x, y, "5"); a.put(x + 1, y, "4"); a.put(x, y + 1, "4")
    a.contornar()
    return a


def f_eco():
    a = Arte()
    for (r1, r0, ramp) in [(10.5, 9.4, "bbBBe"), (7.5, 6.4, "bBBee"), (4.5, 3.4, "BBeff")]:
        a.anel(12, 12, r1, r0, ramp)
    a.disco(12, 12, 1.8, "effFF")
    for y in range(N):
        for x in range(N):
            if x > 12 and abs(y - 12) < (x - 12) * 0.55:
                if a.get(x, y) != ".":
                    a.put(x, y, ".")
    a.contornar()
    return a


def f_encanto():
    a = Arte()
    a.poligono([(12, 1), (19, 12), (12, 23), (5, 12)], "vVVzz")
    a.poligono([(12, 5), (16, 12), (12, 19), (8, 12)], "VzzzF")
    a.put(10, 9, "h"); a.put(11, 8, "h")
    for (x, y) in [(3, 4), (20, 5), (21, 19), (2, 18)]:
        a.put(x, y, "z"); a.put(x + 1, y, "V"); a.put(x - 1, y, "V"); a.put(x, y + 1, "V"); a.put(x, y - 1, "V")
    a.contornar()
    return a


def f_pacto():
    a = Arte()
    # o contrato enrolado, selado com cera vermelha e uma gota de sangue
    a.caixa(4, 5, 19, 17, PAPEL)
    a.disco(4.5, 11, 3.2, "kKwWW")
    a.disco(19.5, 11, 3.2, "kKwWW")
    for y in (8, 10, 12, 14):
        for x in range(7, 17):
            if (x + y) % 3:
                a.put(x, y, "k")
    a.disco(15, 16, 3.6, VERMELHO)
    a.put(14, 15, "q"); a.put(15, 16, "r"); a.put(16, 17, "r")
    for (x, y, ch) in [(15, 20, "p"), (15, 21, "R"), (14, 22, "R"), (15, 22, "p"), (16, 22, "R")]:
        a.put(x, y, ch)
    a.contornar()
    return a


def f_po_estrela():
    a = Arte()
    # a bolsinha de pó de estrela, aberta, soltando faíscas
    a.disco(12, 16, 6.2, "lLmMn")
    a.caixa(9, 8, 15, 10, "lLmMn")
    for x in range(9, 16):
        a.put(x, 11, "4")
    for (x, y, ch) in [(12, 3, "F"), (11, 4, "f"), (13, 4, "f"), (12, 5, "e"), (7, 5, "5"), (17, 4, "5"), (18, 7, "4"),
                       (6, 8, "4"), (15, 2, "f"), (9, 2, "f")]:
        a.put(x, y, ch)
    a.put(9, 14, "n"); a.put(8, 15, "n")
    a.contornar()
    return a


def f_queimada():
    a = Arte()
    # o capim pegando fogo
    for k in range(7):
        x = 3 + k * 3
        a.poligono([(x, 22), (x + 2, 22), (x + 1, 15 - (k % 3) * 2)], "gGGHH")
    a.poligono([(5, 18), (9, 6), (11, 12), (13, 3), (16, 11), (18, 8), (20, 18)], "rRpPq")
    a.poligono([(8, 18), (11, 10), (13, 14), (15, 9), (17, 18)], "3344h")
    a.contornar()
    return a


def f_recrutamento():
    a = Arte()
    a.caixa(5, 2, 6, 22, "lLmMn")               # o mastro
    a.poligono([(7, 3), (20, 4), (17, 8), (20, 12), (7, 12)], VERMELHO)  # o estandarte
    for (x, y) in [(12, 6), (13, 7), (12, 8), (11, 7), (12, 7)]:
        a.put(x, y, "4")                          # a lanterna bordada
    a.put(12, 9, "3")
    a.caixa(4, 1, 7, 1, OURO)
    a.caixa(3, 21, 8, 22, "lLmMn")
    a.contornar()
    return a


# ======================================================================
# a interface
# ======================================================================

def ouro_bolsa():
    a = Arte()
    # a bolsa de couro amarrada, cheia, com moedas de ouro aparecendo na boca e uma na frente
    a.disco(12, 15, 8.2, COURO)
    a.poligono([(7, 9), (17, 9), (15, 5), (9, 5)], COURO)
    a.caixa(8, 8, 16, 9, "lLLmm")                # a dobra da boca
    for x in range(8, 17):
        a.put(x, 10, "3" if x % 2 else "2")        # o cordão de ouro
    a.put(17, 11, "3"); a.put(18, 12, "4"); a.put(18, 13, "2")
    a.disco(10, 5, 2.4, OURO)                    # moedas na boca
    a.disco(14, 4.5, 2.4, OURO)
    a.put(9, 4, "5"); a.put(13, 3, "5")
    a.disco(17.5, 18.5, 3.6, OURO)               # a moeda da frente
    a.anel(17.5, 18.5, 3.6, 2.6, "11223")
    a.put(16, 17, "5"); a.put(17, 18, "4")
    a.put(8, 13, "n"); a.put(7, 14, "n"); a.put(8, 15, "M")   # o brilho do couro
    a.contornar()
    return a


INTERFACE = {"ouro_bolsa": ouro_bolsa}


FEITICOS = {
    "f_atalho": f_atalho, "f_chuva": f_chuva, "f_desbravar": f_desbravar, "f_douracao": f_douracao, "f_eco": f_eco,
    "f_encanto": f_encanto, "f_pacto": f_pacto, "f_po_estrela": f_po_estrela, "f_queimada": f_queimada,
    "f_recrutamento": f_recrutamento,
}


AMULETOS = {
    "bussola": bussola, "lanterna_eterna": lanterna_eterna, "mapa": mapa, "broquel": broquel, "bota": bota,
    "dado": dado, "cantil": cantil, "moeda": moeda, "tambor": tambor, "sino": sino, "coroa": coroa,
    "coracao": coracao,
}


def hexa(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def salvar(nome, linhas):
    raw = b""
    for l in linhas:
        raw += b"\x00"
        for ch in l:
            raw += b"\x00\x00\x00\x00" if ch == "." else bytes(hexa(PALETA[ch]))
    os.makedirs(SAIDA, exist_ok=True)

    def ck(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    arquivo = nome if (nome.startswith("f_") or nome in INTERFACE) else "amuleto_" + nome
    with open(os.path.join(SAIDA, arquivo + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 6, 0, 0, 0))
                + ck(b"IDAT", zlib.compress(raw, 9)) + ck(b"IEND", b""))


if __name__ == "__main__":
    # os amuletos agora vêm da folha da equipe (arte/icones, tools/pixel/icones_da_folha.lua): os desenhos daqui
    # ficam só como rascunho e não entram mais por padrão (para gerar um deles: --rascunho nome)
    todos = {**AMULETOS, **FEITICOS, **INTERFACE}
    args = sys.argv[1:]
    if args[:1] == ["--rascunho"]:
        nomes = args[1:]
    else:
        nomes = [n for n in (args or list(todos)) if n not in AMULETOS]
    for n in nomes:
        salvar(n, todos[n]().linhas())
    print(len(nomes), "ícones detalhados gerados")
