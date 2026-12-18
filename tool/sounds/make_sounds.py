"""Gera os sons temáticos de cada estilo em assets/sounds/<estilo>/.

Sons sintetizados aqui mesmo (sem gravações de terceiros), mono, 16 bits,
22050 Hz. Rodar da raiz do projeto: python3 tool/sounds/make_sounds.py
O Clássico usa os arquivos de assets/sounds/ e não é gerado por aqui.
"""
import os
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


if __name__ == '__main__':
    wood()
    neon()
    candy()
