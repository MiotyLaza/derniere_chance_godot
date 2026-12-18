"""Génère les effets sonores et les ambiances musicales (originaux, synthétisés) dans assets/sfx/.
Usage : py tools/gen_sfx.py
"""
import os, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sfx')
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.1):
    e = np.ones(n)
    na, nr = max(1, int(SR * a)), max(1, int(SR * r))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr)
    return e


def sine(f, d, vol=1.0):
    x = t(d)
    return np.sin(2 * np.pi * f * x) * vol


def bell(f, d=0.8, vol=1.0):
    x = t(d)
    s = np.sin(2 * np.pi * f * x) + 0.5 * np.sin(2 * np.pi * f * 2.76 * x) + 0.25 * np.sin(2 * np.pi * f * 5.4 * x)
    return s * np.exp(-x * (5 / d)) * vol * 0.5


def lowpass(x, k):
    out = np.zeros_like(x)
    a = 0.0
    for i, v in enumerate(x):
        a += (v - a) * k
        out[i] = a
    return out


def save(name, x, vol=0.8):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1
    x = x / m * vol
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    print('ok', name, round(len(x) / SR, 2), 's')


def seq(*parts):
    return np.concatenate(parts)


def mix(*parts):
    n = max(len(p) for p in parts)
    o = np.zeros(n)
    for p in parts:
        o[:len(p)] += p
    return o


def delay(parts_start):
    """parts_start : liste (début_en_s, signal)."""
    n = max(int(SR * s) + len(p) for s, p in parts_start)
    o = np.zeros(n)
    for s, p in parts_start:
        i = int(SR * s)
        o[i:i + len(p)] += p
    return o


def main():
    # --- Effets ---
    x = sine(900, 0.04) * env(int(SR * 0.04), 0.002, 0.03)
    save('clic', x)
    save('bouton', mix(sine(520, 0.07) * env(int(SR * .07), .002, .05), sine(780, 0.07) * env(int(SR * .07), .002, .05) * .6))
    save('carillon', delay([(0.0, bell(659, 1.0)), (0.13, bell(784, 1.0)), (0.26, bell(988, 1.0)), (0.4, bell(1319, 1.6))]))
    nn = int(SR * 1.1)
    xx = t(1.1)
    grave = np.sin(2 * np.pi * (140 - 70 * xx) * xx) * np.exp(-xx * 2.2) + 0.5 * np.sin(2 * np.pi * 55 * xx) * np.exp(-xx * 1.6)
    save('grave', grave)
    # souffle de porte
    d = 0.9
    n = rng.normal(0, 1, int(SR * d))
    s = lowpass(n, 0.08)
    s = s * np.sin(np.linspace(0, np.pi, len(s))) ** 1.5
    save('porte', s)
    save('tintement', delay([(0, bell(1568, 0.7)), (0.09, bell(2093, 0.9))]))
    # verre qui tinte
    save('verre', mix(bell(2349, 0.7), bell(3520, 0.5) * .6))
    # éclaboussure
    n = rng.normal(0, 1, int(SR * 0.45)) * np.exp(-t(0.45) * 9)
    save('eclaboussure', lowpass(n, 0.45))
    # clapotis : petites bulles
    pieces = []
    for i in range(10):
        f0 = rng.uniform(500, 1200)
        d = 0.09
        xx = t(d)
        pieces.append((i * 0.07 + rng.uniform(0, .03), np.sin(2 * np.pi * (f0 + 2500 * xx) * xx) * np.exp(-xx * 30) * .6))
    save('clapotis', delay(pieces))
    save('piece', delay([(0, bell(1760, .25)), (0.07, bell(2349, .35))]))
    save('lancer', lowpass(rng.normal(0, 1, int(SR * .25)), 0.3) * env(int(SR * .25), .08, .12))
    save('rate', seq(sine(220, .12) * env(int(SR * .12), .002, .08), sine(165, .2) * env(int(SR * .2), .002, .15)))
    save('tic', sine(1500, 0.025) * env(int(SR * .025), .001, .02))
    save('cristal', delay([(i * 0.06, bell(1318 * 1.3 ** (i % 4), .5)) for i in range(5)]))
    # voix lointaine : accord vibrato + écho
    xx = t(1.6)
    v = sum(np.sin(2 * np.pi * (f + 3 * np.sin(2 * np.pi * 5 * xx)) * xx) for f in (220, 277, 330)) * np.sin(np.linspace(0, np.pi, len(xx))) ** 2
    save('voix', lowpass(v, 0.12) + 0.0)
    # saut / chute
    xx = t(.9)
    save('chute', np.sin(2 * np.pi * (900 - 800 * xx) * xx) * np.exp(-xx * 2))
    save('succes', delay([(0, bell(523, 1.2)), (0.12, bell(659, 1.2)), (0.24, bell(784, 1.2)), (0.36, bell(1047, 2.0))]))
    save('klaxon', mix(sine(440, .5), sine(554, .5)) * env(int(SR * .5), .01, .1))

    # --- Ambiances (boucles ~16 s) ---
    def pad(freqs, d, vol=1.0, trem=0.2):
        xx = t(d)
        s = sum(np.sin(2 * np.pi * f * xx + i) + 0.4 * np.sin(2 * np.pi * f * 2 * xx) for i, f in enumerate(freqs))
        s *= (0.75 + 0.25 * np.sin(2 * np.pi * trem * xx))
        return s * vol

    def loop(name, chords, notes, bpm=60, seconds=16.0):
        out = np.zeros(int(SR * seconds))
        per = seconds / len(chords)
        for i, ch in enumerate(chords):
            seg = pad(ch, per + 1.0, 0.3)
            seg = seg * np.minimum(1, np.minimum(t(per + 1.0) * 1.2, (per + 1.0 - t(per + 1.0)) * 1.2))
            s0 = int(SR * per * i)
            out[s0:s0 + len(seg)] += seg[:len(out) - s0]
        # arpège / mélodie lente
        step = 60.0 / bpm
        for i, f in enumerate(notes):
            s0 = int(SR * step * i)
            if s0 >= len(out):
                break
            b = bell(f, 1.6, 0.35)
            out[s0:s0 + len(b)] += b[:len(out) - s0]
        # fondu de boucle
        n = int(SR * 0.5)
        head = out[:n].copy()
        out[:n] = head
        save(name, out, 0.55)

    A = lambda f: f
    loop('ambiance_salle', [[261, 329, 392], [220, 329, 440], [196, 294, 392], [261, 329, 392]],
         [523, 784, 659, 1047, 784, 659, 523, 392] * 2, 60)
    loop('ambiance_taverne', [[130, 196, 261], [110, 165, 261], [98, 147, 196], [130, 196, 261]],
         [392, 349, 330, 294, 330, 349, 392, 440, 392, 349, 330, 262, 330, 349, 294, 262], 90)
    loop('ambiance_salon', [[146, 220, 293], [130, 196, 261], [123, 185, 246], [146, 220, 293]],
         [587, 880, 698, 1047, 880, 698, 587, 440] * 2, 55)
    loop('ambiance_couloir', [[110, 165, 207], [98, 147, 185], [92, 138, 185], [110, 165, 207]],
         [440, 0.001, 415, 0.001, 370, 0.001, 330, 0.001] * 2, 45)
    loop('ambiance_fin', [[261, 392, 523], [220, 329, 440], [174, 261, 349], [196, 294, 392]],
         [523, 659, 784, 1047, 784, 659, 784, 1047] * 2, 70)
    loop('ambiance_titre', [[110, 165, 220], [98, 147, 196], [87, 130, 174], [98, 147, 196]],
         [440, 523, 494, 392, 440, 330, 392, 294] * 2, 50)


if __name__ == '__main__':
    main()
