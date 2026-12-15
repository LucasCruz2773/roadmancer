#!/usr/bin/env python3
"""Gera as fontes pixel do jogo (BMFont: .fnt + .png), com maiúsculas, minúsculas e os acentos do português.

Uso:  python3 tools/gerar_fonte.py
Saída: assets/ui/fonte_pixel.fnt/.png  (traço de 1 px, para textos)
       assets/ui/fonte_negrito.fnt/.png (traço de 2 px, para os números grandes da pontuação)

Grade de 11 linhas: 0-1 acento das maiúsculas, 2-8 corpo das maiúsculas (7 px), 4-8 altura das minúsculas
(5 px), 9-10 descendentes (g, j, p, q, y, ç). Linha de base: 9. No Godot, use tamanhos múltiplos de 10
(20, 30, 40, 60): a fonte nativa tem 10 px e só escala por inteiro.
"""
import os
import struct
import zlib

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets", "ui")
ALTURA = 11

# maiúsculas, algarismos e símbolos: 7 linhas (as linhas 2 a 8 da grade)
G7 = {
    "A": "01110 10001 10001 11111 10001 10001 10001",
    "B": "11110 10001 10001 11110 10001 10001 11110",
    "C": "01110 10001 10000 10000 10000 10001 01110",
    "D": "11110 10001 10001 10001 10001 10001 11110",
    "E": "11111 10000 10000 11110 10000 10000 11111",
    "F": "11111 10000 10000 11110 10000 10000 10000",
    "G": "01110 10001 10000 10111 10001 10001 01111",
    "H": "10001 10001 10001 11111 10001 10001 10001",
    "I": "111 010 010 010 010 010 111",
    "J": "00111 00010 00010 00010 00010 10010 01100",
    "K": "10001 10010 10100 11000 10100 10010 10001",
    "L": "10000 10000 10000 10000 10000 10000 11111",
    "M": "10001 11011 10101 10101 10001 10001 10001",
    "N": "10001 11001 10101 10011 10001 10001 10001",
    "O": "01110 10001 10001 10001 10001 10001 01110",
    "P": "11110 10001 10001 11110 10000 10000 10000",
    "Q": "01110 10001 10001 10001 10101 10010 01101",
    "R": "11110 10001 10001 11110 10100 10010 10001",
    "S": "01111 10000 10000 01110 00001 00001 11110",
    "T": "11111 00100 00100 00100 00100 00100 00100",
    "U": "10001 10001 10001 10001 10001 10001 01110",
    "V": "10001 10001 10001 10001 10001 01010 00100",
    "W": "10001 10001 10001 10101 10101 10101 01010",
    "X": "10001 10001 01010 00100 01010 10001 10001",
    "Y": "10001 10001 01010 00100 00100 00100 00100",
    "Z": "11111 00001 00010 00100 01000 10000 11111",
    "0": "01110 10001 10001 10001 10001 10001 01110",
    "1": "010 110 010 010 010 010 111",
    "2": "01110 10001 00001 00010 00100 01000 11111",
    "3": "11110 00001 00001 01110 00001 00001 11110",
    "4": "00010 00110 01010 10010 11111 00010 00010",
    "5": "11111 10000 11110 00001 00001 10001 01110",
    "6": "00110 01000 10000 11110 10001 10001 01110",
    "7": "11111 00001 00010 00100 01000 01000 01000",
    "8": "01110 10001 10001 01110 10001 10001 01110",
    "9": "01110 10001 10001 01111 00001 00010 01100",
    ".": "0 0 0 0 0 0 1",
    ",": "00 00 00 00 00 01 10",
    ":": "0 0 1 0 0 1 0",
    ";": "00 00 01 00 00 01 10",
    "!": "1 1 1 1 1 0 1",
    "?": "01110 10001 00001 00010 00100 00000 00100",
    "-": "000 000 000 111 000 000 000",
    "−": "0000 0000 0000 1111 0000 0000 0000",
    "+": "00000 00100 00100 11111 00100 00100 00000",
    "×": "00000 10001 01010 00100 01010 10001 00000",
    "=": "0000 0000 1111 0000 1111 0000 0000",
    "%": "11001 11010 00010 00100 01000 01011 10011",
    "/": "00001 00010 00010 00100 01000 01000 10000",
    "(": "01 10 10 10 10 10 01",
    ")": "10 01 01 01 01 01 10",
    "[": "11 10 10 10 10 10 11",
    "]": "11 01 01 01 01 01 11",
    "<": "0001 0010 0100 1000 0100 0010 0001",
    ">": "1000 0100 0010 0001 0010 0100 1000",
    "'": "1 1 0 0 0 0 0",
    '"': "101 101 000 000 000 000 000",
    "·": "0 0 0 1 0 0 0",
    "°": "010 101 010 000 000 000 000",
    "*": "00000 10101 01110 11111 01110 10101 00000",
    "#": "01010 01010 11111 01010 11111 01010 01010",
    "&": "01100 10010 10100 01000 10101 10010 01101",
    "_": "00000 00000 00000 00000 00000 00000 11111",
    "→": "00000 00100 00010 11111 00010 00100 00000",
    "←": "00000 00100 01000 11111 01000 00100 00000",
    "▶": "1000 1100 1110 1111 1110 1100 1000",
    "◀": "0001 0011 0111 1111 0111 0011 0001",
    "★": "00100 00100 11111 01110 01110 11011 10001",
    "♦": "00100 01110 11111 11111 11111 01110 00100",
    "≥": "1000 0110 0001 0110 1000 0000 1111",
    "≈": "00000 01001 10110 00000 01001 10110 00000",
    "~": "00000 00000 01001 10110 00000 00000 00000",

    "…": "00000 00000 00000 00000 00000 00000 10101",
    "—": "000000 000000 000000 111111 000000 000000 000000",
    "–": "0000 0000 0000 1111 0000 0000 0000",
}

# minúsculas: 9 linhas (as linhas 2 a 10 da grade: ascendente, altura de x e descendente)
G9 = {
    "a": "00000 00000 01110 00001 01111 10001 01111 00000 00000",
    "b": "10000 10000 10110 11001 10001 10001 11110 00000 00000",
    "c": "00000 00000 01111 10000 10000 10000 01111 00000 00000",
    "d": "00001 00001 01101 10011 10001 10001 01111 00000 00000",
    "e": "00000 00000 01110 10001 11111 10000 01110 00000 00000",
    "f": "0011 0100 1110 0100 0100 0100 0100 0000 0000",
    "g": "00000 00000 01111 10001 10001 01111 00001 10001 01110",
    "h": "10000 10000 10110 11001 10001 10001 10001 00000 00000",
    "i": "1 0 1 1 1 1 1 0 0",
    "j": "001 000 001 001 001 001 001 101 010",
    "k": "1000 1000 1001 1010 1100 1010 1001 0000 0000",
    "l": "10 10 10 10 10 10 01 00 00",
    "m": "00000 00000 11010 10101 10101 10101 10101 00000 00000",
    "n": "00000 00000 10110 11001 10001 10001 10001 00000 00000",
    "o": "00000 00000 01110 10001 10001 10001 01110 00000 00000",
    "p": "00000 00000 11110 10001 10001 11110 10000 10000 10000",
    "q": "00000 00000 01111 10001 10001 01111 00001 00001 00001",
    "r": "0000 0000 1011 1100 1000 1000 1000 0000 0000",
    "s": "00000 00000 01111 10000 01110 00001 11110 00000 00000",
    "t": "0100 0100 1110 0100 0100 0100 0011 0000 0000",
    "u": "00000 00000 10001 10001 10001 10011 01101 00000 00000",
    "v": "00000 00000 10001 10001 10001 01010 00100 00000 00000",
    "w": "00000 00000 10001 10001 10101 10101 01010 00000 00000",
    "x": "00000 00000 10001 01010 00100 01010 10001 00000 00000",
    "y": "00000 00000 10001 10001 10001 01111 00001 10001 01110",
    "z": "00000 00000 11111 00010 00100 01000 11111 00000 00000",
}

# acentos: 2 linhas, 5 de largura (centrados na letra)
ACENTOS = {
    "agudo": ["00010", "00100"],
    "grave": ["01000", "00100"],
    "circunflexo": ["00100", "01010"],
    "til": ["01101", "10110"],
}
ACENTUADAS = {
    "á": ("a", "agudo"), "à": ("a", "grave"), "â": ("a", "circunflexo"), "ã": ("a", "til"),
    "é": ("e", "agudo"), "ê": ("e", "circunflexo"), "í": ("i", "agudo"), "ó": ("o", "agudo"),
    "ô": ("o", "circunflexo"), "õ": ("o", "til"), "ú": ("u", "agudo"),
    "Á": ("A", "agudo"), "À": ("A", "grave"), "Â": ("A", "circunflexo"), "Ã": ("A", "til"),
    "É": ("E", "agudo"), "Ê": ("E", "circunflexo"), "Í": ("I", "agudo"), "Ó": ("O", "agudo"),
    "Ô": ("O", "circunflexo"), "Õ": ("O", "til"), "Ú": ("U", "agudo"),
}


def grade_vazia(w):
    return [[0] * w for _ in range(ALTURA)]


def glifos():
    g = {}
    for ch, s in G7.items():
        linhas = s.split()
        w = len(linhas[0])
        m = grade_vazia(w)
        for y, l in enumerate(linhas):
            for x, b in enumerate(l):
                m[2 + y][x] = int(b)
        g[ch] = m
    for ch, s in G9.items():
        linhas = s.split()
        w = len(linhas[0])
        m = grade_vazia(w)
        for y, l in enumerate(linhas):
            for x, b in enumerate(l):
                m[2 + y][x] = int(b)
        g[ch] = m
    for ch, (base, acento) in ACENTUADAS.items():
        b = g[base]
        w = len(b[0])
        if base == "i":  # o i ganha corpo de 2 px para caber o acento
            m = grade_vazia(2)
            for y in range(4, 9):
                m[y][0] = 1
            m[2][1] = 1
            m[3][0] = 1
            g[ch] = m
            continue
        m = [linha[:] for linha in b]
        topo = 0 if base.isupper() else 2
        if base.islower():  # tira o pingo/miolo de cima das minúsculas (linhas 2-3) antes do acento
            for y in (2, 3):
                m[y] = [0] * w
        ac = ACENTOS[acento]
        off = (w - 5) // 2
        for y in range(2):
            for x in range(5):
                if ac[y][x] == "1" and 0 <= x + off < w:
                    m[topo + y][x + off] = 1
        g[ch] = m
    # cedilha
    for base, ch in (("c", "ç"), ("C", "Ç")):
        m = [linha[:] for linha in g[base]]
        m[9][2] = 1
        m[10][1] = 1
        g[ch] = m
    return g


# no negrito, letras de hastes coladas (m, w) ganham desenho próprio, senão viram um bloco
NEGRITO_PROPRIO = {
    "m": "0000000 0000000 1111110 1101011 1101011 1101011 1101011 0000000 0000000",
    "w": "0000000 0000000 1100011 1100011 1101011 1101011 0110110 0000000 0000000",
    "M": "1100011 1110111 1111111 1101011 1100011 1100011 1100011",
    "W": "1100011 1100011 1100011 1101011 1101011 1111111 0110110",
}


def negrito_de(ch, m):
    if ch in NEGRITO_PROPRIO:
        linhas = NEGRITO_PROPRIO[ch].split()
        w = len(linhas[0])
        r = grade_vazia(w)
        for y, l in enumerate(linhas):
            for x, bit in enumerate(l):
                r[2 + y][x] = int(bit)
        return r
    return negrito(m)


def negrito(m):
    """Engrossa o traço: cada pixel aceso acende também o da direita (a letra fica 1 px mais larga)."""
    w = len(m[0]) + 1
    r = grade_vazia(w)
    for y in range(ALTURA):
        for x in range(w):
            r[y][x] = 1 if (x < w - 1 and m[y][x]) or (x > 0 and m[y][x - 1]) else 0
    return r


def salvar(nome, face, gs, espaco):
    cel_w, por_linha = 8, 16
    chars = list(gs.keys())
    W = cel_w * por_linha
    H = (ALTURA + 1) * ((len(chars) + por_linha - 1) // por_linha)
    px = bytearray(W * H * 4)
    entradas = []
    for i, ch in enumerate(chars):
        m = gs[ch]
        w = len(m[0])
        ox, oy = (i % por_linha) * cel_w, (i // por_linha) * (ALTURA + 1)
        for y in range(ALTURA):
            for x in range(w):
                if m[y][x]:
                    k = ((oy + y) * W + ox + x) * 4
                    px[k:k + 4] = b"\xff\xff\xff\xff"
        entradas.append((ch, ox, oy, w))
    os.makedirs(SAIDA, exist_ok=True)
    raw = b"".join(b"\x00" + bytes(px[y * W * 4:(y + 1) * W * 4]) for y in range(H))

    def ck(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    with open(os.path.join(SAIDA, nome + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))
                + ck(b"IDAT", zlib.compress(raw, 9)) + ck(b"IEND", b""))
    linhas = [
        f'info face="{face}" size=10 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 '
        'padding=0,0,0,0 spacing=1,1',
        f"common lineHeight={ALTURA + 1} base=9 scaleW={W} scaleH={H} pages=1 packed=0",
        f'page id=0 file="{nome}.png"',
        f"chars count={len(entradas) + 1}",
    ]
    for ch, ox, oy, w in entradas:
        linhas.append(f"char id={ord(ch)} x={ox} y={oy} width={w} height={ALTURA} xoffset=0 yoffset=0 "
                      f"xadvance={w + 1} page=0 chnl=15")
    linhas.append(f"char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance={espaco} page=0 chnl=15")
    with open(os.path.join(SAIDA, nome + ".fnt"), "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")
    return len(entradas) + 1


def main():
    gs = glifos()
    n1 = salvar("fonte_pixel", "RoadmancerPixel", gs, 4)
    n2 = salvar("fonte_negrito", "RoadmancerNegrito", {k: negrito_de(k, v) for k, v in gs.items()}, 5)
    print(f"fontes geradas: fonte_pixel ({n1} caracteres), fonte_negrito ({n2})")


if __name__ == "__main__":
    main()
