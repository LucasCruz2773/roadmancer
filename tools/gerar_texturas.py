#!/usr/bin/env python3
"""Gera as texturas provisórias em pixel art do tabuleiro (sem dependências: só a biblioteca padrão).

Uso:  python3 tools/gerar_texturas.py            (todas)
      python3 tools/gerar_texturas.py grama terra (só algumas)
Saída: assets/textures/*.png (32x32, emendam nas bordas)

Escala: 24 pixels por metro (o material usa uv1_scale 0,75 com projeção triplanar no mundo), a mesma
densidade dos sprites (1 pixel = 1/24 m). A arte final substitui estes arquivos mantendo os nomes.
O ruído das texturas é sorteado com semente fixa: cada execução gera os mesmos arquivos.
"""
import os
import random
import struct
import sys
import zlib

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(RAIZ, "assets", "textures")
N = 32


def hexa(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


class Img:
    def __init__(self, w=N, h=N, cor=(0, 0, 0)):
        self.w, self.h = w, h
        c = tuple(cor) + ((255,) if len(cor) == 3 else ())
        self.px = [list(c) for _ in range(w * h)]

    def set(self, x, y, c):
        x %= self.w  # tudo emenda nas bordas
        y %= self.h
        self.px[y * self.w + x] = list(c) + ([255] if len(c) == 3 else [])

    def get(self, x, y):
        return tuple(self.px[(y % self.h) * self.w + (x % self.w)][:3])

    def rect(self, x0, y0, w, h, c):
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                self.set(x, y, c)

    def salvar(self, nome):
        os.makedirs(TEX, exist_ok=True)
        raw = b"".join(
            b"\x00" + bytes(v for p in self.px[y * self.w:(y + 1) * self.w] for v in p) for y in range(self.h))

        def ch(t, d):
            return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

        with open(os.path.join(TEX, nome + ".png"), "wb") as f:
            f.write(b"\x89PNG\r\n\x1a\n")
            f.write(ch(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0)))
            f.write(ch(b"IDAT", zlib.compress(raw, 9)))
            f.write(ch(b"IEND", b""))


def mistura(r, cores, pesos=None):
    return r.choices(cores, weights=pesos)[0]


def manchas(im, r, base, outras, pesos):
    for y in range(im.h):
        for x in range(im.w):
            im.set(x, y, mistura(r, [base] + outras, pesos))


# ---------------------------------------------------------------- chão

def grama():
    r = random.Random(11)
    g0, g1, g2, g3 = hexa("2f3b33"), hexa("3a4a3d"), hexa("465845"), hexa("5b6a52")
    im = Img()
    manchas(im, r, g1, [g2, g0], [70, 20, 10])
    # tufos: risquinhos de 2 px com a ponta clara e a sombra embaixo
    for k in range(34):
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, g3)
        im.set(x, y + 1, g2)
        im.set(x, y + 2, g0)
    for cor in ("8c8460", "7d7a5a", "9a8f66"):  # capim seco, raro
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, hexa(cor))
    im.salvar("grama")


def grama_escura():
    r = random.Random(12)
    g0, g1, g2 = hexa("232d28"), hexa("2b3730"), hexa("35433a")
    im = Img()
    manchas(im, r, g1, [g2, g0], [65, 20, 15])
    for k in range(26):
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, g2)
        im.set(x, y + 1, g0)
    im.salvar("grama_escura")


def terra():
    r = random.Random(21)
    t0, t1, t2 = hexa("43392f"), hexa("4f443a"), hexa("5c5045")
    seixo, seixo_sombra = hexa("7a7268"), hexa("2f2822")
    im = Img()
    manchas(im, r, t1, [t2, t0], [60, 25, 15])
    for k in range(16):
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, seixo)
        if r.random() < 0.6:
            im.set(x + 1, y, seixo)
        im.set(x, y + 1, seixo_sombra)
    im.salvar("terra")


def calcada():
    """Pedras arredondadas de ~8x6 com rejunte escuro."""
    r = random.Random(31)
    rejunte = hexa("2a2d30")
    tons = [hexa("666b6f"), hexa("5b6064"), hexa("71767a"), hexa("62676b")]
    luz, sombra = hexa("8a8f92"), hexa("464a4e")
    im = Img(cor=rejunte)
    for linha in range(5):
        y0 = linha * 6 + (1 if linha % 2 else 0)
        desloca = 4 if linha % 2 else 0
        x = desloca
        while x < N + desloca:
            w = r.choice([7, 8, 8, 9])
            cor = r.choice(tons)
            for yy in range(5):
                for xx in range(w - 1):
                    canto = (xx == 0 or xx == w - 2) and (yy == 0 or yy == 4)
                    if canto:
                        continue
                    c = cor
                    if yy == 0 or xx == 0:
                        c = luz if r.random() < 0.7 else cor
                    elif yy == 4 or xx == w - 2:
                        c = sombra
                    im.set(x + xx, y0 + yy, c)
            x += w
    im.salvar("calcada")


def estrada_real():
    """Lajes grandes em fiada corrida, claras e um pouco quentes."""
    r = random.Random(41)
    rejunte = hexa("34373a")
    tons = [hexa("7f817d"), hexa("757772"), hexa("888a85")]
    luz, sombra = hexa("a3a5a0"), hexa("5c5e5a")
    im = Img(cor=rejunte)
    for linha in range(4):
        y0 = linha * 8
        desloca = 8 if linha % 2 else 0
        for k in range(2):
            x0 = desloca + k * 16
            cor = tons[(linha + k) % len(tons)]
            for yy in range(7):
                for xx in range(15):
                    c = cor
                    if yy == 0 or xx == 0:
                        c = luz
                    elif yy == 6 or xx == 14:
                        c = sombra
                    elif r.random() < 0.08:
                        c = sombra
                    im.set(x0 + xx, y0 + yy, c)
    im.salvar("estrada_real")


def praca():
    r = random.Random(51)
    t0, t1, t2 = hexa("2f2a26"), hexa("38322c"), hexa("413a33")
    pedra, pedra_luz, pedra_sombra = hexa("57534d"), hexa("6c6862"), hexa("221e1b")
    im = Img()
    manchas(im, r, t1, [t2, t0], [60, 25, 15])
    for k in range(7):  # pedras chatas
        x, y = r.randrange(N), r.randrange(N)
        w, h = r.choice([3, 4, 5]), r.choice([2, 3])
        im.rect(x, y, w, h, pedra)
        for xx in range(w):
            im.set(x + xx, y, pedra_luz)
            im.set(x + xx, y + h, pedra_sombra)
    im.salvar("praca")


def cinzas():
    r = random.Random(61)
    im = Img()
    manchas(im, r, hexa("35302e"), [hexa("4c4542"), hexa("26211f")], [60, 25, 15])
    for k in range(5):
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, hexa("d0532a"))
        im.set(x + 1, y, hexa("8f2f18"))
    im.salvar("cinzas")


# ---------------------------------------------------------------- pedra e terra (laterais da ilha e das casas)

def rocha():
    """Blocos de pedra roxo-acinzentada em fiadas, com musgo no alto de alguns."""
    r = random.Random(71)
    rejunte = hexa("151a1e")
    tons = [hexa("3c454d"), hexa("444e57"), hexa("353e46"), hexa("404a52")]
    luz, sombra, musgo = hexa("58636c"), hexa("272e35"), hexa("394a3c")
    im = Img(cor=rejunte)
    y0 = 0
    for linha, altura in enumerate([8, 8, 8, 8]):
        x = (linha * 5) % 11
        while x < N + 11:
            w = r.choice([9, 11, 13])
            cor = r.choice(tons)
            for yy in range(altura - 1):
                for xx in range(w - 1):
                    c = cor
                    if yy == 0:
                        c = luz
                    elif yy == altura - 2 or xx == w - 2:
                        c = sombra
                    elif r.random() < 0.06:
                        c = sombra
                    im.set(x + xx, y0 + yy, c)
            if r.random() < 0.35:
                for xx in range(r.randint(2, 4)):
                    im.set(x + 1 + xx, y0, musgo)
            x += w
        y0 += altura
    im.salvar("rocha")


def terra_lado():
    """Barranco de terra com pedrinhas e raízes (lado das casas, embaixo da grama)."""
    r = random.Random(81)
    im = Img()
    manchas(im, r, hexa("3a312a"), [hexa("443a31"), hexa("2f2822")], [60, 25, 15])
    for k in range(10):
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, hexa("7a6a58"))
        im.set(x + 1, y, hexa("7a6a58"))
        im.set(x, y + 1, hexa("3a2a1e"))
    for k in range(3):  # raízes
        x, y = r.randrange(N), r.randrange(N)
        for t in range(5):
            im.set(x + t, y + (t // 2), hexa("3d2b1f"))
    im.salvar("terra_lado")


# ---------------------------------------------------------------- construções

def madeira():
    r = random.Random(91)
    tons = [hexa("5e4c3d"), hexa("544435"), hexa("685545")]
    fresta, veio = hexa("261d17"), hexa("4a3c30")
    im = Img()
    for tabua in range(4):
        cor = tons[tabua % 3]
        for x in range(tabua * 8, tabua * 8 + 8):
            for y in range(N):
                c = cor
                if x == tabua * 8 + 7:
                    c = fresta
                elif r.random() < 0.12:
                    c = veio
                im.set(x, y, c)
        im.set(tabua * 8 + 3, (tabua * 11) % N, hexa("2e1d12"))  # prego
    im.salvar("madeira")


def madeira_escura():
    r = random.Random(92)
    im = Img()
    for x in range(N):
        cor = hexa("3d3028") if (x // 6) % 2 == 0 else hexa("372b24")
        for y in range(N):
            c = cor
            if x % 6 == 5:
                c = hexa("2f1e13")
            elif r.random() < 0.1:
                c = hexa("6a4630")
            im.set(x, y, c)
    im.salvar("madeira_escura")


def telhado():
    """Telhas de barro em fiadas desencontradas."""
    luz, base, escuro, sombra = hexa("8a4636"), hexa("74392c"), hexa("643125"), hexa("41201a")
    im = Img(cor=base)
    for linha in range(4):
        y0 = linha * 8
        desloca = 3 if linha % 2 else 0
        for k in range(6):
            x0 = desloca + k * 6
            for yy in range(8):
                for xx in range(6):
                    c = base
                    if xx == 0:
                        c = sombra
                    elif xx == 1 and yy < 6:
                        c = luz
                    elif yy >= 6:
                        c = escuro
                    im.set(x0 + xx, y0 + yy, c)
            im.set(x0 + 3, y0 + 7, sombra)
    im.salvar("telhado")


def palha():
    r = random.Random(101)
    tons = [hexa("8c7a4e"), hexa("7d6c44"), hexa("998756")]
    im = Img()
    for x in range(N):
        cor = r.choice(tons)
        for y in range(N):
            c = cor if r.random() > 0.15 else hexa("8a6a2c")
            im.set(x, y, c)
    for y in (7, 15, 23, 31):  # amarrações
        for x in range(N):
            if x % 2 == 0:
                im.set(x, y, hexa("6e5223"))
    im.salvar("palha")


def reboco():
    r = random.Random(111)
    im = Img()
    manchas(im, r, hexa("948b7c"), [hexa("8a8172"), hexa("9e9585")], [70, 18, 12])
    for k in range(2):
        x, y = r.randrange(N), r.randrange(N)
        for t in range(4):
            im.set(x + t, y + (t % 2), hexa("b39f79"))
    im.salvar("reboco")


def pedra_parede():
    r = random.Random(121)
    rejunte = hexa("2c2e30")
    tons = [hexa("63676a"), hexa("5a5e61"), hexa("6c7073")]
    luz, sombra = hexa("80858a"), hexa("44484b")
    im = Img(cor=rejunte)
    for linha in range(4):
        y0 = linha * 8
        x = (linha * 7) % 12
        while x < N + 12:
            w = r.choice([10, 12, 14])
            cor = r.choice(tons)
            for yy in range(7):
                for xx in range(w - 1):
                    c = cor
                    if yy == 0:
                        c = luz
                    elif yy == 6 or xx == w - 2:
                        c = sombra
                    im.set(x + xx, y0 + yy, c)
            x += w
    im.salvar("pedra_parede")


def lona():
    r = random.Random(131)
    im = Img()
    manchas(im, r, hexa("b4aa92"), [hexa("a89e86"), hexa("bdb39b")], [70, 20, 10])
    for y in (0, 16):
        for x in range(N):
            im.set(x, y, hexa("bcae8f"))
            if x % 3 == 0:
                im.set(x, y + 1, hexa("cbbd9e"))
    im.salvar("lona")


# ---------------------------------------------------------------- natureza

def trigo():
    r = random.Random(141)
    base, haste, espiga, sombra = hexa("806a36"), hexa("957d42"), hexa("ad9452"), hexa("5c4b27")
    im = Img(cor=base)
    for x in range(N):
        if x % 2 == 0:
            for y in range(N):
                im.set(x, y, haste if r.random() > 0.2 else base)
        else:
            for y in range(N):
                im.set(x, y, sombra if r.random() < 0.5 else base)
    for k in range(40):
        x, y = r.randrange(0, N, 2), r.randrange(N)
        im.set(x, y, espiga)
        im.set(x, y + 1, espiga)
    im.salvar("trigo")


def folhas():
    r = random.Random(151)
    g0, g1, g2, g3 = hexa("19261f"), hexa("213128"), hexa("2a3c31"), hexa("36493c")
    im = Img()
    manchas(im, r, g1, [g2, g0], [55, 25, 20])
    for k in range(40):  # agulhas em diagonal
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, g3)
        im.set(x + 1, y + 1, g2)
    im.salvar("folhas")


def folhas_claras():
    r = random.Random(152)
    g0, g1, g2, g3 = hexa("2c3a2c"), hexa("354535"), hexa("40513f"), hexa("4f604c")
    im = Img()
    manchas(im, r, g1, [g2, g0], [55, 25, 20])
    for k in range(30):
        x, y = r.randrange(N), r.randrange(N)
        im.set(x, y, g3)
        im.set(x, y + 1, g2)
    im.salvar("folhas_claras")


def casca():
    r = random.Random(161)
    im = Img()
    for x in range(N):
        cor = hexa("3f362f") if x % 4 else hexa("2f2823")
        for y in range(N):
            im.set(x, y, cor if r.random() > 0.12 else hexa("524840"))
    im.salvar("casca")


def neve():
    r = random.Random(171)
    im = Img()
    manchas(im, r, hexa("e6edf4"), [hexa("cfdbe8"), hexa("f6f9fc")], [60, 25, 15])
    im.salvar("neve")


def agua():
    r = random.Random(181)
    im = Img()
    manchas(im, r, hexa("1d3439"), [hexa("223d43"), hexa("182c31")], [60, 25, 15])
    for k in range(10):  # reflexos curtinhos
        x, y = r.randrange(N), r.randrange(N)
        for t in range(r.choice([3, 4, 5])):
            im.set(x + t, y, hexa("6f97a0"))
        im.set(x + 1, y + 1, hexa("3d5f66"))
    im.salvar("agua")


def lama():
    r = random.Random(191)
    im = Img()
    manchas(im, r, hexa("3f3a2a"), [hexa("4a4432"), hexa("332e21")], [60, 25, 15])
    for k in range(6):
        x, y = r.randrange(N), r.randrange(N)
        im.rect(x, y, 3, 2, hexa("2f4a3e"))
    im.salvar("lama")


TODAS = {
    "grama": grama, "grama_escura": grama_escura, "terra": terra, "calcada": calcada,
    "estrada_real": estrada_real, "praca": praca, "cinzas": cinzas, "rocha": rocha, "terra_lado": terra_lado,
    "madeira": madeira, "madeira_escura": madeira_escura, "telhado": telhado, "palha": palha, "reboco": reboco,
    "pedra_parede": pedra_parede, "lona": lona, "trigo": trigo, "folhas": folhas, "folhas_claras": folhas_claras,
    "casca": casca, "neve": neve, "agua": agua, "lama": lama,
}

if __name__ == "__main__":
    nomes = sys.argv[1:] or list(TODAS)
    for n in nomes:
        TODAS[n]()
    print("texturas geradas:", ", ".join(nomes))
