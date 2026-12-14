#!/usr/bin/env python3
"""Gera os sons provisórios do jogo (sem dependências: só a biblioteca padrão).

Uso:  python3 tools/gerar_audio.py              (todos)
      python3 tools/gerar_audio.py aparo moeda   (só alguns)
Saída: assets/audio/notas/*.wav, assets/audio/sfx/*.wav, assets/audio/ambiente/*.wav (mono, 22.050 Hz)

As notas da escada sonora são gravadas em dó (C4) e o autoload Som muda o tom (pitch_scale) para cada
degrau da pentatônica. Timbres do GDD: flauta (Terreno), alaúde (Povoado), tambor (Covil), harpa
(Maravilha), sino (Feitiço). A mixagem (o volume de cada som no jogo) fica em scripts/autoload/som.gd.
Depois de gerar arquivos novos: Godot --headless --import --path .
"""
import math
import os
import random
import struct
import sys
import wave

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(RAIZ, "assets", "audio")
SR = 22050
DO4 = 261.63


def salvar(pasta, nome, amostras, pico=0.85):
    m = max(1e-9, max(abs(a) for a in amostras))
    k = pico / m
    os.makedirs(os.path.join(AUDIO, pasta), exist_ok=True)
    with wave.open(os.path.join(AUDIO, pasta, nome + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, a * k)) * 32767)) for a in amostras))


def silencio(seg):
    return [0.0] * int(SR * seg)


def env(n, ataque, queda, sustento=0.0, soltar=None):
    """Envelope: sobe em `ataque` s e cai exponencialmente (constante `queda` s) até `sustento`."""
    r = []
    a = max(1, int(ataque * SR))
    for i in range(n):
        t = i / SR
        if i < a:
            v = i / a
        else:
            v = sustento + (1 - sustento) * math.exp(-(t - ataque) / max(queda, 1e-4))
        if soltar and t > (n / SR) - soltar:
            v *= max(0.0, ((n / SR) - t) / soltar)
        r.append(v)
    return r


def ruido(n, semente):
    r = random.Random(semente)
    return [r.uniform(-1, 1) for _ in range(n)]


def passa_baixa(x, corte):
    a = 1 - math.exp(-2 * math.pi * corte / SR)
    y, s = [], 0.0
    for v in x:
        s += a * (v - s)
        y.append(s)
    return y


def passa_alta(x, corte):
    lp = passa_baixa(x, corte)
    return [a - b for a, b in zip(x, lp)]


def mix(*faixas):
    n = max(len(f) for f in faixas)
    r = [0.0] * n
    for f in faixas:
        for i, v in enumerate(f):
            r[i] += v
    return r


def mul(x, e):
    return [a * b for a, b in zip(x, e)]


def tom(freq, seg, forma="seno", fase=0.0):
    n = int(seg * SR)
    r = []
    for i in range(n):
        t = i / SR
        f = freq(t) if callable(freq) else freq
        fase += 2 * math.pi * f / SR
        if forma == "seno":
            r.append(math.sin(fase))
        elif forma == "triangulo":
            p = (fase / (2 * math.pi)) % 1.0
            r.append(4 * abs(p - 0.5) - 1)
        elif forma == "serra":
            p = (fase / (2 * math.pi)) % 1.0
            r.append(2 * p - 1)
    return r


def parciais(freq, seg, lista):
    """Soma de parciais [(multiplicador, amplitude, queda)] — sinos, gongos, metal."""
    n = int(seg * SR)
    r = [0.0] * n
    for mult, amp, queda in lista:
        f = freq * mult
        for i in range(n):
            t = i / SR
            r[i] += amp * math.sin(2 * math.pi * f * t) * math.exp(-t / queda)
    return r


def karplus(freq, seg, brilho=0.5, semente=1, queda=0.996):
    """Corda dedilhada (Karplus-Strong): alaúde e harpa."""
    rnd = random.Random(semente)
    p = max(2, int(SR / freq))
    buf = [rnd.uniform(-1, 1) for _ in range(p)]
    buf = passa_baixa(buf, 2000 + 6000 * brilho)
    n = int(seg * SR)
    r = []
    for i in range(n):
        v = buf[i % p]
        prox = buf[(i + 1) % p]
        buf[i % p] = queda * 0.5 * (v + prox)
        r.append(v)
    return r


# ---------------------------------------------------------------- notas (dó 4)

def flauta():
    seg = 0.9
    n = int(seg * SR)
    vib = lambda t: DO4 * (1 + 0.004 * math.sin(2 * math.pi * 5.2 * t) * min(1, t * 4))
    corpo = mix(tom(vib, seg), [0.25 * v for v in tom(lambda t: vib(t) * 2, seg)],
                [0.08 * v for v in tom(lambda t: vib(t) * 3, seg)])
    sopro = [0.06 * v for v in passa_baixa(passa_alta(ruido(n, 3), 1500), 5000)]
    return mul(mix(corpo, sopro), env(n, 0.04, 0.5, 0.35, soltar=0.25))


def alaude():
    seg = 1.0
    x = karplus(DO4, seg, semente=4)
    x = passa_baixa(x, 3500)
    return mul(x, env(len(x), 0.002, 0.45, 0.0, soltar=0.1))


def tambor():
    seg = 0.5
    n = int(seg * SR)
    corpo = tom(lambda t: DO4 * 0.5 * (1 + 0.9 * math.exp(-t / 0.03)), seg)
    pele = [0.35 * v for v in passa_baixa(ruido(n, 5), 1800)]
    return mul(mix(corpo, mul(pele, env(n, 0.001, 0.03))), env(n, 0.002, 0.14))


def harpa():
    seg = 1.4
    x = karplus(DO4, seg, semente=6)
    x = passa_baixa(x, 6000)
    brilho = [0.15 * v for v in tom(DO4 * 2, seg)]
    return mul(mix(x, mul(brilho, env(int(seg * SR), 0.002, 0.3))), env(int(seg * SR), 0.002, 0.8, 0.0, soltar=0.2))


def sino():
    return parciais(DO4 * 2, 1.4, [(1.0, 1.0, 0.7), (2.76, 0.5, 0.35), (5.40, 0.25, 0.18), (8.93, 0.12, 0.09)])


# ---------------------------------------------------------------- efeitos

def carta_voa():
    seg = 0.28
    n = int(seg * SR)
    x = ruido(n, 10)
    y = []
    s = 0.0
    for i, v in enumerate(x):
        corte = 800 + 4000 * (i / n)
        a = 1 - math.exp(-2 * math.pi * corte / SR)
        s += a * (v - s)
        y.append(s)
    return mul(y, env(n, 0.12, 0.08))


def carta_bate():
    seg = 0.22
    n = int(seg * SR)
    baque = tom(lambda t: 110 * (1 + 1.5 * math.exp(-t / 0.02)), seg)
    tapa = passa_alta(ruido(n, 11), 1200)
    return mix(mul(baque, env(n, 0.001, 0.06)), mul([0.5 * v for v in tapa], env(n, 0.001, 0.025)))


def popup():
    seg = 0.42
    n = int(seg * SR)
    r = [0.0] * n
    rnd = random.Random(12)
    for k in range(7):  # dobras de papel abrindo
        ini = int((0.02 + k * 0.05) * SR)
        m = int(0.03 * SR)
        rajada = passa_alta(ruido(m, 100 + k), 2000 + k * 300)
        for i in range(m):
            if ini + i < n:
                r[ini + i] += rajada[i] * (1 - i / m) * (0.5 + 0.5 * rnd.random())
    sobe = mul([0.25 * v for v in tom(lambda t: 500 + 900 * t / seg, seg, "triangulo")], env(n, 0.05, 0.2))
    return mix(r, sobe)


def gongo():
    return parciais(98.0, 2.0, [(1.0, 1.0, 1.2), (1.48, 0.6, 0.9), (2.13, 0.5, 0.6), (2.89, 0.3, 0.4),
                                (4.1, 0.2, 0.25)])


def sopro_fogo():
    seg = 0.45
    n = int(seg * SR)
    x = passa_baixa(ruido(n, 13), 900)
    return mul(x, env(n, 0.08, 0.15))


def aparo():
    seg = 0.7
    metal = parciais(1250.0, seg, [(1.0, 1.0, 0.12), (1.51, 0.7, 0.1), (2.43, 0.5, 0.07), (3.7, 0.3, 0.05)])
    sinozinho = parciais(DO4 * 4, seg, [(1.0, 0.6, 0.35), (2.76, 0.2, 0.15)])
    estalo = mul(passa_alta(ruido(int(seg * SR), 14), 3000), env(int(seg * SR), 0.0005, 0.015))
    return mix(metal, sinozinho, [0.6 * v for v in estalo])


def esquiva():
    seg = 0.22
    n = int(seg * SR)
    x = passa_baixa(passa_alta(ruido(n, 15), 600), 3000)
    return mul(x, env(n, 0.06, 0.05))


def acerto():
    seg = 0.3
    n = int(seg * SR)
    baque = tom(lambda t: 70 * (1 + 1.2 * math.exp(-t / 0.03)), seg)
    estalo = passa_baixa(ruido(n, 16), 1500)
    return mix(mul(baque, env(n, 0.001, 0.08)), mul(estalo, env(n, 0.001, 0.05)))


def aviso():
    seg = 0.3
    n = int(seg * SR)
    x = tom(lambda t: 600 + 900 * (t / seg), seg, "triangulo")
    return mul(x, env(n, 0.03, 0.1, 0.6, soltar=0.05))


def contra_ataque():
    r = silencio(0.6)
    for k, t0 in enumerate((0.0, 0.14)):
        bum = tambor()
        ini = int(t0 * SR)
        for i, v in enumerate(bum):
            if ini + i < len(r):
                r[ini + i] += v * (1.0 if k else 0.8)
    corte = mul(passa_alta(ruido(len(r), 17), 2500), env(len(r), 0.2, 0.06))
    return mix(r, [0.3 * v for v in corte])


def acorde():
    seg = 1.5
    n = int(seg * SR)
    notas = [DO4, DO4 * 1.26, DO4 * 1.498, DO4 * 2.0]
    r = [0.0] * n
    for k, f in enumerate(notas):
        voz = passa_baixa(tom(f, seg, "serra"), 1800)
        e = env(n, 0.02 + k * 0.03, 0.9, 0.25, soltar=0.4)
        for i in range(n):
            r[i] += voz[i] * e[i] * 0.3
    return r


def coro():
    seg = 1.0
    n = int(seg * SR)
    r = [0.0] * n
    for k, f in enumerate([DO4, DO4 * 1.26, DO4 * 1.498]):
        vib = lambda t, f=f: f * (1 + 0.006 * math.sin(2 * math.pi * 5.5 * t + k))
        voz = mix(tom(vib, seg), [0.5 * v for v in tom(lambda t: vib(t) * 2, seg)],
                  [0.35 * v for v in tom(lambda t: vib(t) * 3, seg)], [0.2 * v for v in tom(lambda t: vib(t) * 4, seg)])
        voz = passa_baixa(voz, 2200)
        for i in range(n):
            r[i] += voz[i] * 0.3
    return mul(r, env(n, 0.12, 0.6, 0.3, soltar=0.3))


def bruma_recua():
    seg = 1.9
    n = int(seg * SR)
    vento = mul(passa_baixa(passa_alta(ruido(n, 18), 300), 1400), env(n, 0.5, 0.8, 0.2, soltar=0.5))
    pad = coro() + silencio(seg - 1.0)
    return mix([0.8 * v for v in vento], [0.7 * v for v in pad[:n]])


def moeda():
    return parciais(2093.0, 0.25, [(1.0, 1.0, 0.06), (2.4, 0.5, 0.04), (3.9, 0.3, 0.03)])


def fanfarra():
    r = silencio(1.1)
    for k, (f, t0) in enumerate([(DO4, 0.0), (DO4 * 1.26, 0.12), (DO4 * 1.498, 0.24), (DO4 * 2, 0.36)]):
        seg = 0.75 - t0
        n = int(seg * SR)
        voz = passa_baixa(mix(tom(f, seg, "serra"), [0.5 * v for v in tom(f * 2, seg, "serra")]), 2600)
        voz = mul(voz, env(n, 0.02, 0.4, 0.4, soltar=0.15))
        ini = int(t0 * SR)
        for i, v in enumerate(voz):
            if ini + i < len(r):
                r[ini + i] += 0.35 * v
    return r


def lanterna_apaga():
    seg = 0.9
    n = int(seg * SR)
    desce = tom(lambda t: 520 * math.exp(-t * 1.8), seg, "triangulo")
    sopro = passa_baixa(ruido(n, 19), 600)
    return mix(mul(desce, env(n, 0.01, 0.35)), mul([0.6 * v for v in sopro], env(n, 0.005, 0.12)))


def ui_clique():
    seg = 0.05
    n = int(seg * SR)
    return mul(tom(1400, seg, "triangulo"), env(n, 0.001, 0.012))


def ui_passa():
    seg = 0.04
    n = int(seg * SR)
    return mul(tom(2200, seg), env(n, 0.001, 0.008))


def devora():
    seg = 1.1
    n = int(seg * SR)
    ronco = passa_baixa(ruido(n, 20), 220)
    giro = tom(lambda t: 300 * math.exp(-t * 1.2) + 60, seg, "triangulo")
    return mix(mul(ronco, env(n, 0.3, 0.5)), mul([0.4 * v for v in giro], env(n, 0.05, 0.5)))


def salto():
    seg = 0.32
    n = int(seg * SR)
    sobe = tom(lambda t: 300 + 1200 * (t / seg) ** 1.5, seg, "triangulo")
    return mul(sobe, env(n, 0.01, 0.12))


# ---------------------------------------------------------------- ambiente

def bruma():
    """Vento baixo e um bordão grave (lá e mi), em laço de 8 s sem emenda."""
    seg = 8.0
    n = int(seg * SR)
    vento = passa_baixa(passa_alta(ruido(n + SR, 21), 120), 700)
    onda = [0.6 + 0.4 * math.sin(2 * math.pi * (i / n) * 2) for i in range(n + SR)]
    vento = mul(vento, onda)
    bordao = mix(tom(110.0, seg + 1), [0.6 * v for v in tom(164.81, seg + 1)], [0.25 * v for v in tom(220.5, seg + 1)])
    x = mix([1.4 * v for v in vento], [0.18 * v for v in bordao])
    # emenda: o último segundo se mistura ao começo
    r = x[:n]
    m = SR
    for i in range(m):
        a = i / m
        r[i] = r[i] * a + x[n + i] * (1 - a)
    return r


NOTAS = {"flauta": flauta, "alaude": alaude, "tambor": tambor, "harpa": harpa, "sino": sino}
EFEITOS = {
    "carta_voa": carta_voa, "carta_bate": carta_bate, "popup": popup, "gongo": gongo, "sopro_fogo": sopro_fogo,
    "aparo": aparo, "esquiva": esquiva, "acerto": acerto, "aviso": aviso, "contra_ataque": contra_ataque,
    "acorde": acorde, "coro": coro, "bruma_recua": bruma_recua, "moeda": moeda, "fanfarra": fanfarra,
    "lanterna_apaga": lanterna_apaga, "ui_clique": ui_clique, "ui_passa": ui_passa, "devora": devora,
    "salto": salto,
}
AMBIENTES = {"bruma": bruma}

if __name__ == "__main__":
    nomes = sys.argv[1:]
    feitos = []
    for grupo, pasta in ((NOTAS, "notas"), (EFEITOS, "sfx"), (AMBIENTES, "ambiente")):
        for nome, f in grupo.items():
            if nomes and nome not in nomes:
                continue
            salvar(pasta, nome, f(), 0.6 if pasta == "ambiente" else 0.85)
            feitos.append(nome)
    print(len(feitos), "sons gerados:", ", ".join(feitos))
