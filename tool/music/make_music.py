"""Compõe a música de fundo em loop de cada estilo em WAV.

Tudo sintetizado aqui (sem samples de terceiros). Cada faixa tem um número
inteiro de compassos e as caudas das notas que passam do fim voltam para o
começo, então o loop emenda sem clique. Rodar da raiz do projeto:
python3 tool/music/make_music.py [pasta de saída] [estilos...]
Ex.: python3 tool/music/make_music.py build/music elements

Os WAV não vão para o jogo: depois, rode tool/music/compress_music.py.
"""
import os
import sys
import wave

import numpy as np

SR = 22050
rng = np.random.default_rng(3)

NOTE = {'C': 0, 'C#': 1, 'Db': 1, 'D': 2, 'D#': 3, 'Eb': 3, 'E': 4, 'F': 5,
        'F#': 6, 'Gb': 6, 'G': 7, 'G#': 8, 'Ab': 8, 'A': 9, 'A#': 10, 'Bb': 10, 'B': 11}


def hz(name):
    """'A4' -> 440."""
    n, o = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[n] + 12 * (o - 4) - 9) / 12)


def tt(dur):
    return np.arange(int(SR * dur)) / SR


def adsr(n, a=0.005, d=0.1, s=0.6, r=0.1, hold=None):
    t = np.arange(n) / SR
    hold = hold if hold is not None else n / SR - r
    e = np.where(t < a, t / a, s + (1 - s) * np.exp(-(t - a) / d))
    rel = np.clip((t - hold) / r, 0, 1)
    return e * (1 - rel)


def lp(x, k):
    return np.convolve(x, np.ones(k) / k, mode='same') if k > 1 else x


# ---------- instrumentos ----------

def pluck(f, dur, bright=0.5):
    t = tt(dur + 0.6)
    x = sum((bright ** (h - 1)) * np.sin(2 * np.pi * f * h * t) * np.exp(-t * (2 + 3 * h)) for h in range(1, 6))
    return x * np.clip(t / 0.003, 0, 1)


def piano(f, dur):
    t = tt(dur + 0.8)
    x = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 3)
         + 0.15 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-t * 5))
    return x * np.exp(-t * 1.6) * np.clip(t / 0.004, 0, 1)


def marimba(f, dur):
    t = tt(dur + 0.5)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 5) + 0.3 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t * 25)
    return x * np.clip(t / 0.002, 0, 1)


def kalimba(f, dur):
    t = tt(dur + 0.7)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 3) + 0.25 * np.sin(2 * np.pi * 5.9 * f * t) * np.exp(-t * 18)
    return x * np.clip(t / 0.002, 0, 1)


def glock(f, dur):
    t = tt(dur + 0.6)
    x = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t * 8)
         + 0.2 * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-t * 14))
    return x * np.exp(-t * 3.5) * np.clip(t / 0.001, 0, 1)


def saw(f, dur, k=6, detune=0.004):
    t = tt(dur)
    x = 0
    for d in (-detune, 0, detune):
        x = x + 2 * ((f * (1 + d) * t) % 1) - 1
    return lp(x / 3, k)


def square(f, dur, duty=0.5, k=3):
    t = tt(dur)
    return lp(np.where((f * t) % 1 < duty, 1.0, -1.0), k)


def sine_bass(f, dur):
    t = tt(dur)
    return (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(4 * np.pi * f * t)) * adsr(len(t), 0.005, 0.15, 0.7, 0.05)


def pad(freqs, dur):
    t = tt(dur)
    x = sum(saw(f, dur, k=24, detune=0.006) for f in freqs) / len(freqs)
    return x * adsr(len(t), 0.25, 0.4, 0.8, 0.3)


def kick(dur=0.25):
    t = tt(dur)
    f = 50 + 90 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 12)


def hat(dur=0.05):
    t = tt(dur)
    return lp(np.diff(rng.standard_normal(len(t) + 1)), 2) * np.exp(-t * 90) * 0.5


def snare(dur=0.18):
    t = tt(dur)
    return (lp(rng.standard_normal(len(t)), 2) * 0.7 + np.sin(2 * np.pi * 190 * t)) * np.exp(-t * 22)


def woodblock(f=900, dur=0.08):
    t = tt(dur)
    return np.sin(2 * np.pi * f * t) * np.exp(-t * 60)


def shaker(dur=0.06):
    t = tt(dur)
    return lp(rng.standard_normal(len(t)), 2) * np.sin(np.pi * np.clip(t / dur, 0, 1)) * 0.4


def flute(f, dur):
    """Flauta suave: senoide com vibrato que entra devagar e um sopro."""
    t = tt(dur)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.4, 0, 1)
    phase = 2 * np.pi * np.cumsum(f * vib) / SR
    x = np.sin(phase) + 0.18 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    air = lp(rng.standard_normal(len(t)), 6) * 0.05
    return (x + air) * adsr(len(t), 0.08, 0.3, 0.75, 0.25)


def taiko(f=70, dur=0.6):
    """Tambor grande e grave, com pele."""
    t = tt(dur)
    fr = f + 40 * np.exp(-t * 25)
    body = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 6)
    skin = lp(rng.standard_normal(len(t)), 10) * np.exp(-t * 30) * 0.4
    return body + skin


def rim(dur=0.06):
    t = tt(dur)
    return (np.sin(2 * np.pi * 1700 * t) * 0.5 + lp(rng.standard_normal(len(t)), 2) * 0.5) * np.exp(-t * 70)


# ---------- montagem ----------

class Track:
    def __init__(self, bpm, bars, beats=4):
        self.beat = 60 / bpm
        self.n = int(round(SR * self.beat * beats * bars))
        self.buf = np.zeros(self.n)

    def at(self, beat, sound, gain=1.0):
        """Coloca [sound] no tempo [beat]; o que passa do fim volta ao início."""
        i = int(round(beat * self.beat * SR)) % self.n
        s = sound * gain
        while len(s):
            m = min(len(s), self.n - i)
            self.buf[i:i + m] += s[:m]
            s = s[m:]
            i = 0


def chord_notes(root, kind, octave):
    steps = {'M': [0, 4, 7], 'm': [0, 3, 7], 'M7': [0, 4, 7, 11], 'm7': [0, 3, 7, 10], '7': [0, 4, 7, 10]}[kind]
    base = hz(root + str(octave))
    return [base * 2 ** (s / 12) for s in steps]


def save(path, x, rms=0.11):
    """Mesmo volume médio em todas as faixas, com um limitador suave."""
    x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * rms
    x = np.tanh(x * 1.2) / 1.2
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


# ---------- faixas ----------

def classic():
    """Alegre e leve: piano e violão dedilhado, C maior."""
    tr = Track(104, 16)
    prog = [('C', 'M'), ('A', 'm'), ('F', 'M'), ('G', 'M')] * 2 + [('F', 'M'), ('G', 'M'), ('E', 'm'), ('A', 'm'),
                                                                    ('D', 'm'), ('G', 'M'), ('C', 'M'), ('G', 'M')]
    melody = ['E5', 'G5', 'A5', 'G5', 'E5', 'D5', 'C5', 'D5', 'E5', 'C5', 'A4', 'C5', 'D5', 'B4', 'G4', 'B4']
    for bar, (root, kind) in enumerate(prog):
        b0 = bar * 4
        notes = chord_notes(root, kind, 3)
        pattern = [0, 1, 2, 1, 0, 2, 1, 2]
        for i, p in enumerate(pattern):
            tr.at(b0 + i * 0.5, pluck(notes[p] * 2, 0.4, 0.45), 0.22)
        tr.at(b0, sine_bass(notes[0] / 2, 1.8), 0.35)
        tr.at(b0 + 2, sine_bass(notes[0] / 2 * 1.5, 1.8), 0.3)
        if bar % 8 < 6:
            for k in range(2):
                m = melody[(bar * 2 + k) % len(melody)]
                tr.at(b0 + k * 2, piano(hz(m), 1.6), 0.3)
                tr.at(b0 + k * 2 + 1.5, piano(hz(m) * 2 ** (-2 / 12), 0.4), 0.15)
        for i in range(4):
            tr.at(b0 + i + 0.5, shaker(), 0.12)
    return tr.buf


def wood():
    """Folk acústico: marimba, kalimba e percussão de madeira, G maior."""
    tr = Track(92, 16)
    prog = [('G', 'M'), ('E', 'm'), ('C', 'M'), ('D', 'M')] * 3 + [('C', 'M'), ('D', 'M'), ('G', 'M'), ('D', 'M')]
    kal = ['B4', 'D5', 'G5', 'D5', 'A4', 'B4', 'G4', 'E4', 'C5', 'E5', 'G5', 'E5', 'D5', 'F#5', 'A5', 'F#5']
    for bar, (root, kind) in enumerate(prog):
        b0 = bar * 4
        notes = chord_notes(root, kind, 3)
        for i, p in enumerate([0, 2, 1, 2, 0, 2, 1, 2]):
            tr.at(b0 + i * 0.5, marimba(notes[p] * 2, 0.3), 0.25)
        tr.at(b0, marimba(notes[0] / 2, 1.0), 0.45)
        tr.at(b0 + 2.5, marimba(notes[0] / 2 * 1.5, 0.8), 0.3)
        if bar >= 4:
            for k in range(4):
                if (bar + k) % 3 != 2:
                    tr.at(b0 + k + (0.5 if k % 2 else 0), kalimba(hz(kal[(bar * 4 + k) % len(kal)]), 0.6), 0.22)
        for i in range(8):
            tr.at(b0 + i * 0.5, woodblock(1200 if i % 2 else 800), 0.12 if i % 2 else 0.18)
        tr.at(b0 + 1, woodblock(500, 0.12), 0.2)
        tr.at(b0 + 3, woodblock(500, 0.12), 0.2)
    return tr.buf


def neon():
    """Synthwave: baixo arpejado, pad, bateria eletrônica, A menor."""
    tr = Track(112, 16)
    prog = [('A', 'm'), ('F', 'M'), ('C', 'M'), ('G', 'M')] * 4
    lead = ['E5', 'D5', 'C5', 'B4', 'C5', 'A4', 'G4', 'B4']
    for bar, (root, kind) in enumerate(prog):
        b0 = bar * 4
        notes = chord_notes(root, kind, 2)
        for i in range(16):
            f = notes[0] if i % 2 == 0 else notes[0] * 2
            s = saw(f, 0.2, k=18) * adsr(int(SR * 0.2), 0.003, 0.06, 0.3, 0.05)
            tr.at(b0 + i * 0.25, s, 0.28)
        tr.at(b0, lp(pad([n * 4 for n in notes], 4.2), 6), 0.18)
        for i in range(4):
            tr.at(b0 + i, kick(), 0.6)
            tr.at(b0 + i + 0.5, hat(), 0.18)
        tr.at(b0 + 1, snare(), 0.35)
        tr.at(b0 + 3, snare(), 0.35)
        if bar >= 8:
            for k in range(2):
                f = hz(lead[(bar * 2 + k) % len(lead)])
                s = square(f, 1.6, 0.3, k=8) * adsr(int(SR * 1.6), 0.01, 0.3, 0.5, 0.2)
                tr.at(b0 + k * 2, s, 0.14)
        else:
            for i in range(8):
                f = notes[(i * 2) % 3] * 8
                s = square(f, 0.12, 0.25, k=6) * adsr(int(SR * 0.12), 0.002, 0.04, 0.2, 0.03)
                tr.at(b0 + i * 0.5 + 0.25, s, 0.08)
    return tr.buf


def candy():
    """Doce e saltitante: glockenspiel, baixo pulando e palmas, F maior."""
    tr = Track(120, 16)
    prog = [('F', 'M'), ('D', 'm'), ('Bb', 'M'), ('C', 'M')] * 3 + [('G', 'm'), ('C', 'M'), ('F', 'M'), ('C', 'M')]
    mel = ['C6', 'A5', 'F5', 'A5', 'D6', 'A5', 'F5', 'D5', 'D6', 'Bb5', 'F5', 'Bb5', 'E5', 'G5', 'C6', 'G5']
    for bar, (root, kind) in enumerate(prog):
        b0 = bar * 4
        notes = chord_notes(root, kind, 2)
        for i, (beat, f) in enumerate([(0, notes[0]), (1, notes[0] * 2), (2, notes[2]), (3, notes[0] * 2)]):
            s = sine_bass(f, 0.4) * np.exp(-tt(0.4) * 4)
            tr.at(b0 + beat, s, 0.45)
            tr.at(b0 + beat + 0.5, sine_bass(f * 2, 0.15) * np.exp(-tt(0.15) * 10), 0.15)
        for k in range(4):
            tr.at(b0 + k, glock(hz(mel[(bar * 4 + k) % len(mel)]), 0.5), 0.3)
            if bar % 2:
                tr.at(b0 + k + 0.5, glock(hz(mel[(bar * 4 + k + 2) % len(mel)]), 0.3), 0.14)
        for c in chord_notes(root, kind, 4):
            tr.at(b0, pluck(c, 0.3, 0.3), 0.08)
            tr.at(b0 + 2, pluck(c, 0.3, 0.3), 0.08)
        tr.at(b0 + 1, snare(0.1) * 0.6 + shaker(0.1), 0.2)
        tr.at(b0 + 3, snare(0.1) * 0.6 + shaker(0.1), 0.2)
        for i in range(8):
            tr.at(b0 + i * 0.5, hat(0.03), 0.08)
    return tr.buf


def elements():
    """Aventura serena: dedilhado pentatônico, flauta, pad e tambores graves,
    D menor (pentatônica). Melodia própria."""
    tr = Track(96, 16)
    prog = [('D', 'm'), ('Bb', 'M'), ('F', 'M'), ('C', 'M')] * 2 + [('G', 'm'), ('D', 'm'), ('Bb', 'M'), ('A', 'm'),
                                                                  ('G', 'm'), ('Bb', 'M'), ('C', 'M'), ('A', 'm')]
    # Frases de dois tempos cada (nota longa + resposta curta).
    mel = [('A4', 'C5'), ('D5', 'C5'), ('F5', 'E5'), ('D5', 'A4'),
           ('G4', 'A4'), ('C5', 'D5'), ('E5', 'G5'), ('E5', 'D5'),
           ('D5', 'F5'), ('G5', 'F5'), ('D5', 'C5'), ('A4', 'G4'),
           ('G4', 'Bb4'), ('D5', 'F5'), ('E5', 'C5'), ('E5', 'A4')]
    for bar, (root, kind) in enumerate(prog):
        b0 = bar * 4
        notes = chord_notes(root, kind, 3)
        for i, p in enumerate([0, 1, 2, 1, 2, 1, 0, 2]):
            tr.at(b0 + i * 0.5, kalimba(notes[p] * 2, 0.4), 0.16 if i % 2 else 0.2)
        tr.at(b0, lp(pad([n * 2 for n in notes], 4.2), 8), 0.12)
        tr.at(b0, sine_bass(notes[0] / 2, 1.9), 0.32)
        tr.at(b0 + 2, sine_bass(notes[0] / 2, 1.4), 0.24)
        tr.at(b0, taiko(), 0.5)
        tr.at(b0 + 2.5, taiko(85, 0.4), 0.3)
        if bar % 4 == 3:
            tr.at(b0 + 3.5, taiko(95, 0.3), 0.28)
            tr.at(b0 + 3.75, taiko(95, 0.3), 0.22)
        for i in range(4):
            tr.at(b0 + i + 0.5, rim(), 0.08)
        if 4 <= bar < 14:
            for k in range(2):
                a, b = mel[(bar * 2 + k) % len(mel)]
                tr.at(b0 + k * 2, flute(hz(a), 1.35), 0.2)
                tr.at(b0 + k * 2 + 1.5, flute(hz(b), 0.5), 0.14)
    return tr.buf


def dogs():
    """Passeio no parque: ukulele saltitante, assobio, baixo pulando,
    bloquinho e chocalho, G maior com balanço. Melodia própria."""
    tr = Track(112, 16)
    prog = [('G', 'M'), ('E', 'm'), ('C', 'M'), ('D', 'M')] * 2 + [('C', 'M'), ('G', 'M'), ('A', 'm'), ('D', 'M'),
                                                                  ('C', 'M'), ('D', 'M'), ('G', 'M'), ('D', 'M')]
    mel = ['D5', 'B4', 'G4', 'B4', 'E5', 'D5', 'B4', 'G4', 'C5', 'E5', 'G5', 'E5', 'F#5', 'D5', 'A4', 'D5',
           'E5', 'C5', 'G4', 'C5', 'D5', 'B4', 'G4', 'D5', 'C5', 'A4', 'E4', 'A4', 'A4', 'C5', 'F#5', 'D5']
    swing = 0.58
    for bar, (root, kind) in enumerate(prog):
        b0 = bar * 4
        notes = chord_notes(root, kind, 4)
        # Ukulele: batida curta em cada tempo e no contratempo com balanço.
        for k in range(4):
            for off, g in [(0, 0.11), (swing, 0.07)]:
                for j, c in enumerate(notes):
                    tr.at(b0 + k + off + j * 0.012, pluck(c, 0.25, 0.6), g)
        bass = chord_notes(root, kind, 2)
        for beat, f in [(0, bass[0]), (1, bass[2]), (2, bass[0]), (3, bass[2])]:
            tr.at(b0 + beat, sine_bass(f, 0.35) * np.exp(-tt(0.35) * 5), 0.4)
        tr.at(b0 + 1, woodblock(1100), 0.12)
        tr.at(b0 + 3, woodblock(1100), 0.12)
        tr.at(b0 + 3 + swing, woodblock(1400), 0.07)
        for i in range(4):
            tr.at(b0 + i + swing, shaker(0.06), 0.06)
        if 4 <= bar < 14:
            for k in range(2):
                n = mel[(bar * 2 + k) % len(mel)]
                tr.at(b0 + k * 2, flute(hz(n) * 2, 0.9), 0.13)
                tr.at(b0 + k * 2 + 1 + swing, flute(hz(n) * 2 * 2 ** (2 / 12), 0.3), 0.08)
        else:
            for k in range(4):
                tr.at(b0 + k, glock(hz(mel[(bar * 4 + k) % len(mel)]), 0.4), 0.12)
    return tr.buf


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'build/music'
    only = sys.argv[2:]
    for name, fn in [('classic', classic), ('wood', wood), ('neon', neon), ('candy', candy),
                     ('elements', elements), ('dogs', dogs)]:
        if only and name not in only:
            continue
        save(f'{out}/{name}.wav', fn())
        print(name)
