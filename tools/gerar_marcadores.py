#!/usr/bin/env python3
"""Gera os marcadores das cartas: ícones 16x16 que dizem o que a carta faz sem texto (vizinha, próxima casa,
dispara de novo, cresce para sempre, a Bruma, os tipos de carta...). Mesma paleta e mesmo jeito dos ícones
da interface (tools/gerar_icones.py): contorno escuro de 1 pixel e luz de cima à esquerda.

Uso:  python3 tools/gerar_marcadores.py             (todos)
      python3 tools/gerar_marcadores.py vizinho     (só alguns)
Saída: assets/ui/icones/<nome>.png

Cada marcador é uma silhueta (em texto ou desenhada com linhas e polígonos) com uma rampa de cor por letra;
o contorno e o sombreado saem sozinhos: borda de cima/esquerda clara, de baixo/direita escura.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_icones import salvar  # noqa: E402

# rampas (escuro, meio, claro) com as letras da paleta de gerar_icones.py
RAMPA = {
    "ouro": ("y", "Y", "L"), "verm": ("r", "R", "P"), "verde": ("g", "G", "H"), "azul": ("b", "B", "C"),
    "violeta": ("v", "V", "X"), "aco": ("s", "S", "T"), "papel": ("n", "c", "e"), "madeira": ("k", "w", "W"),
    "cinza": ("M", "m", "S"), "fogo": ("R", "o", "L"),
}


def grade():
    return [["." for _ in range(16)] for _ in range(16)]


def de_texto(linhas):
    g = grade()
    for y, l in enumerate(linhas):
        assert len(l) == 16, f"linha {y} com {len(l)}: {l}"
        for x, ch in enumerate(l):
            g[y][x] = ch
    assert len(linhas) == 16
    return g


def ponto(g, x, y, ch):
    if 0 <= x < 16 and 0 <= y < 16:
        g[y][x] = ch


def linha(g, x0, y0, x1, y1, ch, esp=1):
    passos = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    for i in range(passos + 1):
        t = i / passos
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t
        for dy in range(esp):
            for dx in range(esp):
                ponto(g, int(round(x)) + dx, int(round(y)) + dy, ch)


def poligono(g, pts, ch):
    for y in range(16):
        for x in range(16):
            px, py = x + 0.5, y + 0.5
            dentro = False
            j = len(pts) - 1
            for i in range(len(pts)):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi) + xi:
                    dentro = not dentro
                j = i
            if dentro:
                g[y][x] = ch


def anel(g, cx, cy, ro, ri, a0, a1, ch):
    """Anel entre os raios ri e ro, do ângulo a0 a a1 (graus, 0 = direita, anti-horário, y para cima)."""
    for y in range(16):
        for x in range(16):
            dx, dy = x + 0.5 - cx, cy - (y + 0.5)
            r = math.hypot(dx, dy)
            a = math.degrees(math.atan2(dy, dx)) % 360
            dentro_arco = (a0 <= a <= a1) if a0 <= a1 else (a >= a0 or a <= a1)
            if ri <= r <= ro and dentro_arco:
                g[y][x] = ch


def disco(g, cx, cy, r, ch):
    anel(g, cx, cy, r, -1, 0, 360, ch)


def espelhar(g):
    return [list(reversed(l)) for l in g]


def pintar(g, cores):
    """Contorno de 1 pixel (vizinhança de 4) e sombreado de borda; 'O' na silhueta fica como contorno."""
    cheio = lambda x, y: 0 <= x < 16 and 0 <= y < 16 and g[y][x] != "."
    out = grade()
    for y in range(16):
        for x in range(16):
            ch = g[y][x]
            if ch == ".":
                if any(cheio(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    out[y][x] = "O"
                continue
            if ch == "O" or ch not in cores:
                out[y][x] = "O" if ch not in cores else ch
                continue
            escuro, meio, claro = RAMPA[cores[ch]]
            vazio = lambda xx, yy: not cheio(xx, yy) or g[yy][xx] == "O"
            if vazio(x, y - 1) or vazio(x - 1, y):
                out[y][x] = claro
            elif vazio(x, y + 1) or vazio(x + 1, y):
                out[y][x] = escuro
            else:
                out[y][x] = meio
    return ["".join(l) for l in out]


# ======================================================================
# os marcadores
# ======================================================================

def proxima():
    return de_texto([
        "................",
        "................",
        "........#.......",
        "........##......",
        "........###.....",
        "........####....",
        ".############...",
        ".#############..",
        ".#############..",
        ".############...",
        "........####....",
        "........###.....",
        "........##......",
        "........#.......",
        "................",
        "................",
    ]), {"#": "ouro"}


def anterior():
    g, c = proxima()
    return espelhar(g), c


def vizinho():
    return de_texto([
        "................",
        "................",
        "................",
        "................",
        "....#......#....",
        "...##.++++.##...",
        "..###.++++.###..",
        ".####.++++.####.",
        ".####.++++.####.",
        "..###.++++.###..",
        "...##.++++.##...",
        "....#......#....",
        "................",
        "................",
        "................",
        "................",
    ]), {"#": "ouro", "+": "papel"}


def repete():
    g = grade()
    cx, cy = 7.6, 8.4
    anel(g, cx, cy, 6.2, 3.4, 55, 330, "#")
    # a ponta da seta sai do fim de cima e aponta no sentido horário, para dentro do vão
    a = math.radians(55)
    rm = 4.8
    c = (cx + rm * math.cos(a), cy - rm * math.sin(a))
    n = (math.cos(a), -math.sin(a))  # para fora (radial)
    t = (math.sin(a), math.cos(a))  # tangente no sentido horário (tela, y para baixo)
    poligono(g, [(c[0] + n[0] * 3.6, c[1] + n[1] * 3.6), (c[0] - n[0] * 3.6, c[1] - n[1] * 3.6),
                 (c[0] + t[0] * 4.2, c[1] + t[1] * 4.2)], "#")
    return g, {"#": "ouro"}


def cresce():
    return de_texto([
        "................",
        "................",
        ".......##.......",
        "......####......",
        ".....######.....",
        "....########....",
        "...##########...",
        "..############..",
        ".....######.....",
        ".....######.....",
        ".....######.....",
        ".....######.....",
        ".....######.....",
        ".....######.....",
        "................",
        "................",
    ]), {"#": "verde"}


def _nuvem(g, ch):
    for (cx, cy, r) in ((5.5, 8.0, 3.2), (8.5, 6.5, 3.6), (11.5, 8.5, 2.8)):
        disco(g, cx, cy, r, ch)
    for x in range(3, 14):
        for y in range(8, 11):
            ponto(g, x, y, ch)


def bruma():
    g = grade()
    for k, base in enumerate((3.5, 8.0, 12.5)):
        x0, x1 = (2, 13) if k != 1 else (1, 14)
        for x in range(x0, x1 + 1):
            y = int(round(base + math.sin((x + k * 2) * math.tau / 7.0) * 1.1))
            ponto(g, x, y, "#")
    return g, {"#": "aco"}


def sem_bruma():
    g, _ = bruma()
    linha(g, 2, 13, 13, 2, "+", 2)
    return g, {"#": "aco", "+": "verm"}


def copia():
    return de_texto([
        "................",
        "................",
        "..######........",
        "..######........",
        "..######........",
        "..###OOOOOOOO...",
        "..###O++++++O...",
        "..###O++++++O...",
        "..###O++++++O...",
        "..###O++++++O...",
        ".....O++++++O...",
        ".....O++++++O...",
        ".....O++++++O...",
        ".....OOOOOOOO...",
        "................",
        "................",
    ]), {"#": "aco", "+": "papel"}


def t_floresta():
    return de_texto([
        "................",
        ".......##.......",
        "......####......",
        ".....######.....",
        "......####......",
        ".....######.....",
        "....########....",
        ".....######.....",
        "....########....",
        "...##########...",
        "..############..",
        ".......++.......",
        ".......++.......",
        ".......++.......",
        "................",
        "................",
    ]), {"#": "verde", "+": "madeira"}


def t_trigo():
    return de_texto([
        "................",
        ".......#........",
        "......###.......",
        ".....##.##......",
        ".....##.##......",
        "......#.#.......",
        ".....##.##......",
        ".....##.##......",
        "......#.#.......",
        ".....##.##......",
        ".....##.##......",
        "......###.++....",
        ".......#.++.....",
        ".......#++......",
        ".......#........",
        "................",
    ]), {"#": "ouro", "+": "verde"}


def t_povoado():
    return de_texto([
        "................",
        "................",
        ".......##.......",
        "......####......",
        ".....######.....",
        "....########....",
        "...##########...",
        "..############..",
        "...++++++++++...",
        "...+OO+++++++...",
        "...+OO++OO+++...",
        "...+++++OO+++...",
        "...+++++OO+++...",
        "...+++++OO+++...",
        "................",
        "................",
    ]), {"#": "verm", "+": "papel"}


def _caveira(cor):
    return de_texto([
        "................",
        "................",
        ".....######.....",
        "....########....",
        "...##########...",
        "...##########...",
        "...#OO####OO#...",
        "...#OO####OO#...",
        "...####OO####...",
        "....########....",
        ".....######.....",
        ".....#O#O#O#....",
        ".....######.....",
        "................",
        "................",
        "................",
    ]), {"#": cor}


def t_covil():
    return _caveira("papel")


def t_maldita():
    return _caveira("violeta")


def t_terreno():
    g = grade()
    poligono(g, [(13.5, 2.0), (12.5, 8.0), (8.0, 12.0), (4.0, 12.0), (4.0, 8.0), (8.0, 3.5)], "#")
    linha(g, 2, 14, 9, 7, "+")
    return g, {"#": "verde", "+": "madeira"}


def t_maravilha():
    g = grade()
    poligono(g, [(3.0, 5.5), (5.5, 2.5), (10.5, 2.5), (13.0, 5.5), (8.0, 13.5)], "#")
    for x in range(4, 12):
        ponto(g, x, 5, "+")
    return g, {"#": "violeta", "+": "papel"}


def t_feitico():
    return de_texto([
        "................",
        ".......#........",
        ".......#....+...",
        "......###.......",
        "......###.......",
        ".....#####......",
        "...#########....",
        ".#############..",
        "...#########....",
        ".....#####......",
        "......###.......",
        "......###...+...",
        ".......#...+++..",
        ".......#....+...",
        "................",
        "................",
    ]), {"#": "azul", "+": "papel"}


def golpe():
    g = grade()
    linha(g, 12, 2, 6, 8, "#", 2)
    linha(g, 3, 7, 8, 12, "+", 1)
    linha(g, 4, 10, 2, 12, "*", 2)
    return g, {"#": "aco", "+": "ouro", "*": "madeira"}


def forca():
    g = grade()
    for k in range(3):
        linha(g, 6 + 4 * k - 1, 2, 2 + 4 * k - 1, 13, "#", 2)
    return g, {"#": "verm"}


def vence():
    g = grade()
    poligono(g, [(2.5, 8.5), (5.0, 6.0), (7.0, 8.5), (12.5, 2.5), (14.0, 4.5), (7.0, 12.5)], "#")
    return g, {"#": "verde"}


def perde():
    g = grade()
    linha(g, 3, 3, 12, 12, "#", 3)
    linha(g, 12, 3, 3, 12, "#", 3)
    return g, {"#": "verm"}


def pausa():
    return de_texto([
        "................",
        "................",
        "................",
        "....###..###....",
        "....###..###....",
        "....###..###....",
        "....###..###....",
        "....###..###....",
        "....###..###....",
        "....###..###....",
        "....###..###....",
        "....###..###....",
        "................",
        "................",
        "................",
        "................",
    ]), {"#": "aco"}


def fogueira():
    g = grade()
    poligono(g, [(8.0, 1.5), (11.5, 7.0), (10.5, 10.5), (5.5, 10.5), (4.5, 7.0)], "#")
    poligono(g, [(8.0, 5.5), (9.8, 8.5), (8.0, 10.5), (6.2, 8.5)], "*")
    linha(g, 2, 13, 13, 11, "+", 2)
    linha(g, 2, 11, 13, 13, "+", 2)
    return g, {"#": "fogo", "*": "papel", "+": "madeira"}


def oposta():
    g = grade()
    anel(g, 8.0, 11.0, 6.5, 4.2, 0, 180, "#")
    anel(g, 8.0, 11.0, 4.2, 2.6, 0, 180, "+")
    disco(g, 2.6, 12.0, 1.6, "*")
    disco(g, 13.4, 12.0, 1.6, "*")
    return g, {"#": "violeta", "+": "azul", "*": "papel"}


def constelacao():
    g = grade()
    pts = [(3, 11), (7, 4), (12, 7), (11, 13)]
    for (a, b) in zip(pts, pts[1:]):
        linha(g, a[0], a[1], b[0], b[1], "+")
    for (x, y) in pts:
        disco(g, x + 0.5, y + 0.5, 1.8, "#")
    return g, {"#": "ouro", "+": "azul"}


def troca():
    return de_texto([
        "................",
        "................",
        "..........#.....",
        "..........##....",
        "..###########...",
        "..############..",
        "..###########...",
        "..........##....",
        "....+.....#.....",
        "...++...........",
        "..++++++++++++..",
        ".+++++++++++++..",
        "..++++++++++++..",
        "...++...........",
        "....+...........",
        "................",
    ]), {"#": "ouro", "+": "azul"}


def alvo():
    g = grade()
    anel(g, 8.0, 8.0, 6.6, 5.0, 0, 360, "#")
    anel(g, 8.0, 8.0, 3.6, 2.0, 0, 360, "#")
    disco(g, 8.0, 8.0, 1.0, "+")
    for (x0, y0, x1, y1) in ((8, 0, 8, 2), (8, 13, 8, 15), (0, 8, 2, 8), (13, 8, 15, 8)):
        linha(g, x0, y0, x1, y1, "+")
    return g, {"#": "verm", "+": "papel"}


MARCADORES = {f.__name__: f for f in (
    proxima, anterior, vizinho, repete, cresce, bruma, sem_bruma, copia, t_floresta, t_trigo, t_povoado,
    t_covil, t_maldita, t_terreno, t_maravilha, t_feitico, golpe, forca, vence, perde, pausa, fogueira, oposta,
    constelacao, troca, alvo)}


if __name__ == "__main__":
    nomes = sys.argv[1:] or list(MARCADORES)
    for n in nomes:
        g, cores = MARCADORES[n]()
        salvar(n, pintar(g, cores))
    print(len(nomes), "marcadores gerados")
