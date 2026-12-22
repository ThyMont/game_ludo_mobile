"""Gera os sons temáticos de cada estilo em assets/sounds/<estilo>/.

Sons sintetizados aqui mesmo (sem gravações de terceiros), mono, 16 bits,
22050 Hz. Rodar da raiz do projeto: python3 tool/sounds/make_sounds.py
Para gerar só alguns estilos: python3 tool/sounds/make_sounds.py elements
O Clássico usa os arquivos de assets/sounds/ e não é gerado por aqui.
"""
import os
import sys
import wave

import numpy as np

SR = 22050
rng = np.random.default_rng(7)


def t(dur):
    return np.arange(int(SR * dur)) / SR


def env(x, attack=0.002, decay=0.08):
    n = len(x)
    tt = np.arange(n) / SR
    a = np.clip(tt / attack, 0, 1)
    return x * a * np.exp(-tt / decay)


def place(total, part, at):
    out = np.zeros(int(SR * total))
    i = int(SR * at)
    n = min(len(part), len(out) - i)
    out[i:i + n] += part[:n]
    return out


def save(path, x, gain=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    fade = min(len(x), int(SR * 0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def lowpass(x, k):
    """Média móvel simples: abafa o som (k amostras)."""
    return np.convolve(x, np.ones(k) / k, mode='same')


# ---------- Madeira: batidas ocas, chocalho no tabuleiro, marimba ----------

def knock(freq=720, dur=0.12, decay=0.035, body=1.0):
    tt = t(dur)
    tone = (np.sin(2 * np.pi * freq * tt) + 0.6 * np.sin(2 * np.pi * freq * 2.3 * tt)
            + 0.3 * np.sin(2 * np.pi * freq * 0.5 * tt) * body)
    click = lowpass(rng.standard_normal(len(tt)), 3) * np.exp(-tt / 0.004)
    return env(tone, 0.001, decay) + 0.5 * click


def marimba(freq, dur=0.45):
    tt = t(dur)
    x = (np.sin(2 * np.pi * freq * tt) * np.exp(-tt / 0.22)
         + 0.35 * np.sin(2 * np.pi * freq * 4 * tt) * np.exp(-tt / 0.05))
    return env(x, 0.002, 1.0)


def wood():
    d = 'assets/sounds/wood/'
    save(d + 'step.wav', knock(760, 0.12, 0.03))
    save(d + 'leave.wav', place(0.2, knock(620, 0.1, 0.03), 0)
         + place(0.2, knock(880, 0.1, 0.03), 0.07))
    thunk = knock(240, 0.3, 0.07, body=2)
    rattle = sum(place(0.36, knock(rng.uniform(900, 1400), 0.05, 0.01) * 0.4, 0.06 + i * 0.035)
                 for i in range(6))
    save(d + 'capture.wav', place(0.36, thunk, 0) + rattle)
    notes = [523.25, 659.25, 783.99, 1046.5]
    save(d + 'finish.wav', sum(place(0.75, marimba(f), i * 0.08) for i, f in enumerate(notes)))
    clicks = sum(place(0.5, knock(rng.uniform(1000, 1800), 0.04, 0.008) * rng.uniform(0.4, 1),
                       0.02 + i * (0.03 + 0.012 * i)) for i in range(10))
    save(d + 'dice.wav', clicks, 0.7)


# ---------- Neon: bipes e zaps de sintetizador ----------

def synth(f0, f1, dur, decay, shape='square', duty=0.5):
    tt = t(dur)
    f = f0 * (f1 / f0) ** (tt / dur)
    phase = 2 * np.pi * np.cumsum(f) / SR
    if shape == 'square':
        x = np.sign(np.sin(phase) + (0.5 - duty))
    elif shape == 'saw':
        x = 2 * ((phase / (2 * np.pi)) % 1) - 1
    else:
        x = np.sin(phase)
    return env(lowpass(x, 4), 0.002, decay)


def neon():
    d = 'assets/sounds/neon/'
    save(d + 'step.wav', synth(1250, 900, 0.09, 0.03) * 0.8 + synth(2500, 1800, 0.09, 0.02, 'sine') * 0.3)
    save(d + 'leave.wav', synth(400, 1600, 0.2, 0.12, 'saw'))
    save(d + 'capture.wav', synth(1800, 120, 0.36, 0.16, 'saw')
         + 0.5 * synth(900, 60, 0.36, 0.1, 'square', 0.25))
    notes = [523.25, 659.25, 783.99, 1046.5, 1318.5]
    arp = sum(place(0.8, synth(f, f, 0.3, 0.12, 'square', 0.3) + 0.4 * synth(f * 2, f * 2, 0.3, 0.06, 'sine'),
                    i * 0.07) for i, f in enumerate(notes))
    save(d + 'finish.wav', arp)
    ticks = sum(place(0.5, synth(f, f * 0.8, 0.03, 0.01), 0.02 + i * (0.03 + 0.012 * i))
                for i, f in enumerate(rng.uniform(1500, 3000, 10)))
    save(d + 'dice.wav', ticks, 0.6)


# ---------- Doce: estalinhos, boing, sininhos ----------

def pop(f0=500, f1=1100, dur=0.1, decay=0.03):
    tt = t(dur)
    f = f0 + (f1 - f0) * (1 - np.exp(-tt / 0.02))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR)
    return env(x, 0.001, decay)


def bell(freq, dur=0.5):
    tt = t(dur)
    x = (np.sin(2 * np.pi * freq * tt) + 0.5 * np.sin(2 * np.pi * freq * 2.76 * tt) * np.exp(-tt / 0.08)
         + 0.25 * np.sin(2 * np.pi * freq * 5.4 * tt) * np.exp(-tt / 0.04))
    return env(x, 0.001, 0.25)


def candy():
    d = 'assets/sounds/candy/'
    save(d + 'step.wav', pop(520, 1150, 0.1, 0.028))
    tt = t(0.3)
    boing = np.sin(2 * np.pi * np.cumsum(300 + 260 * np.sin(2 * np.pi * 9 * tt) * np.exp(-tt / 0.12)
                                          + 500 * tt) / SR)
    save(d + 'leave.wav', env(boing, 0.002, 0.11))
    crunch = lowpass(rng.standard_normal(int(SR * 0.12)), 2) * np.exp(-t(0.12) / 0.03)
    squish = pop(900, 250, 0.3, 0.1)
    save(d + 'capture.wav', place(0.34, squish, 0) + 0.5 * place(0.34, crunch, 0.01)
         + place(0.34, pop(700, 1500, 0.1, 0.03) * 0.6, 0.16))
    notes = [1046.5, 1318.5, 1568.0, 2093.0]
    save(d + 'finish.wav', sum(place(0.8, bell(f), i * 0.075) for i, f in enumerate(notes)))
    taps = sum(place(0.5, pop(f, f * 1.4, 0.04, 0.008) * rng.uniform(0.5, 1), 0.02 + i * (0.03 + 0.012 * i))
               for i, f in enumerate(rng.uniform(1600, 2600, 10)))
    save(d + 'dice.wav', taps, 0.6)


# ---------- Elementos: bloco de pedra, sopro de vento, chamas e água ----------

erng = np.random.default_rng(21)


def breath(dur, f0, f1, decay, k=6):
    """Sopro: ruído filtrado com o brilho subindo de f0 a f1 (vento)."""
    tt = t(dur)
    noise = erng.standard_normal(len(tt))
    out = np.zeros(len(tt))
    # Filtro passa-banda simples variando no tempo (ressonador de 2 polos).
    f = f0 * (f1 / f0) ** (tt / dur)
    y1 = y2 = 0.0
    r = 0.985
    for i in range(len(tt)):
        w = 2 * np.pi * f[i] / SR
        y = noise[i] * (1 - r) + 2 * r * np.cos(w) * y1 - r * r * y2
        y2, y1 = y1, y
        out[i] = y
    return env(lowpass(out, k), 0.03, decay)


def stone(freq=520, dur=0.14, decay=0.03):
    """Batida em pedra lisa: tom curto com parciais inarmônicos."""
    tt = t(dur)
    tone = (np.sin(2 * np.pi * freq * tt) + 0.5 * np.sin(2 * np.pi * freq * 2.71 * tt)
            + 0.25 * np.sin(2 * np.pi * freq * 4.9 * tt))
    click = lowpass(erng.standard_normal(len(tt)), 2) * np.exp(-tt / 0.003)
    return env(tone, 0.001, decay) + 0.35 * click


def chime(freq, dur=0.9, decay=0.35):
    tt = t(dur)
    x = (np.sin(2 * np.pi * freq * tt) + 0.3 * np.sin(2 * np.pi * freq * 3.01 * tt) * np.exp(-tt / 0.1)
         + 0.15 * np.sin(2 * np.pi * freq * 5.2 * tt) * np.exp(-tt / 0.05))
    return env(x, 0.002, decay)


def crackle(dur, rate=60):
    """Estalos de fogueira."""
    tt = t(dur)
    x = np.zeros(len(tt))
    for _ in range(int(rate * dur)):
        i = erng.integers(0, len(tt) - 200)
        x[i:i + 200] += lowpass(erng.standard_normal(200), 2) * np.exp(-np.arange(200) / 25) * erng.uniform(0.3, 1)
    return x


def elements():
    d = 'assets/sounds/elements/'
    # Passo: toque de pedra com um fiozinho de vento.
    save(d + 'step.wav', stone(560, 0.14, 0.035) + 0.25 * place(0.14, breath(0.12, 1500, 2600, 0.04), 0))
    # Sair da base: rajada de vento subindo e um sino.
    gust = breath(0.38, 500, 3200, 0.16)
    save(d + 'leave.wav', gust + 0.5 * place(0.38, chime(1174.7, 0.3, 0.12), 0.12))
    # Captura: estouro de chama (ruído grave), estalos e um baque de pedra.
    tt = t(0.45)
    burst = lowpass(erng.standard_normal(len(tt)), 8) * np.exp(-tt / 0.09)
    thud = np.sin(2 * np.pi * np.cumsum(170 * np.exp(-tt * 5) + 50) / SR) * np.exp(-tt / 0.12)
    save(d + 'capture.wav', 0.9 * burst + thud + 0.5 * crackle(0.45, 40) * np.exp(-tt / 0.2))
    # Chegada: os quatro elementos num arpejo pentatônico, com gongo baixo.
    notes = [587.33, 698.46, 880.0, 1046.5, 1174.7]
    gong = chime(146.8, 1.0, 0.5) * 0.6
    save(d + 'finish.wav', place(1.0, gong, 0) + sum(place(1.0, chime(f, 0.6, 0.25), 0.05 + i * 0.08)
                                                      for i, f in enumerate(notes)))
    # Dado: pedrinhas rolando.
    clicks = sum(place(0.5, stone(erng.uniform(1300, 2200), 0.04, 0.008) * erng.uniform(0.4, 1),
                       0.02 + i * (0.03 + 0.012 * i)) for i in range(10))
    save(d + 'dice.wav', clicks, 0.65)


# ---------- Cães: patinhas, latido curto, brinquedo que apita, ração ----------

drng = np.random.default_rng(33)


def resonate(x, freq, r=0.97):
    """Ressonador de 2 polos (formante) em [freq]."""
    w = 2 * np.pi * freq / SR
    a1, a2 = 2 * r * np.cos(w), -r * r
    y = np.zeros(len(x))
    y1 = y2 = 0.0
    for i in range(len(x)):
        v = x[i] * (1 - r) + a1 * y1 + a2 * y2
        y2, y1 = y1, v
        y[i] = v
    return y


def bark(f0=480, dur=0.16, drop=0.65):
    """Um "au" curto: fonte áspera com o tom caindo, passada por formantes."""
    tt = t(dur)
    f = f0 * (1 - (1 - drop) * tt / dur)
    phase = np.cumsum(f) / SR
    src = 2 * (phase % 1) - 1 + 0.35 * drng.standard_normal(len(tt))
    x = resonate(src, 750) + 0.8 * resonate(src, 1250) + 0.4 * resonate(src, 2600)
    shape = np.clip(tt / 0.012, 0, 1) * np.exp(-np.maximum(tt - 0.04, 0) / 0.05)
    return x * shape


def squeak(dur=0.16, f0=1300, f1=2300):
    """Brinquedo de borracha apertado: apito subindo e descendo."""
    tt = t(dur)
    arc = np.sin(np.pi * tt / dur)
    f = f0 + (f1 - f0) * arc + 40 * np.sin(2 * np.pi * 30 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph)
    return x * np.clip(tt / 0.01, 0, 1) * np.clip((dur - tt) / 0.03, 0, 1)


def dogs():
    d = 'assets/sounds/dogs/'
    # Passo: almofadinha abafada e o tic da unha.
    pad = knock(260, 0.12, 0.025, body=1.5)
    nail = stone(2600, 0.03, 0.006) * 0.35
    save(d + 'step.wav', place(0.12, pad, 0) + place(0.12, nail, 0.008), 0.7)
    # Sair da base: um latido curto e animado.
    save(d + 'leave.wav', place(0.24, bark(520, 0.18), 0.01))
    # Captura: o brinquedo apita duas vezes.
    save(d + 'capture.wav', place(0.42, squeak(0.15, 1250, 2300), 0)
         + place(0.42, squeak(0.2, 1150, 2000), 0.19), 0.6)
    # Chegada: arpejo de xilofone e "au au".
    notes = [587.33, 739.99, 880.0, 1174.7]
    tune = sum(place(1.0, marimba(f, 0.5), i * 0.09) for i, f in enumerate(notes))
    save(d + 'finish.wav', tune + 0.8 * place(1.0, bark(560, 0.15), 0.45)
         + 0.8 * place(1.0, bark(600, 0.15), 0.66))
    # Dado: ração caindo na tigela de metal.
    ring = chime(1870, 0.5, 0.18) * 0.15
    clicks = sum(place(0.5, stone(drng.uniform(1600, 2800), 0.03, 0.006) * drng.uniform(0.3, 1),
                       0.01 + i * (0.02 + 0.0035 * i)) for i in range(12))
    save(d + 'dice.wav', clicks + place(0.5, ring, 0.02), 0.65)


if __name__ == '__main__':
    styles = {'wood': wood, 'neon': neon, 'candy': candy, 'elements': elements, 'dogs': dogs}
    for name in sys.argv[1:] or styles:
        styles[name]()
