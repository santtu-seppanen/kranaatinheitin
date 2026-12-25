#!/usr/bin/env python3
"""Trailerin orkesterimusiikki: musiikki.py aikajana.json orkesteri.sf3 musiikki.wav

Oma sävellys (CC0), soittimina MuseScore General -näytteet (MIT). Osat alkavat aikajanan leikkauksista: jokaisen osan
tahdin pituus venyy hieman niin, että osaan mahtuu tasan kokonaisia tahteja ja iskut osuvat leikkauksiin.
"""
import json
import sys
import types
import wave

import numpy as np

sys.modules.setdefault("pyaudio", types.ModuleType("pyaudio"))  # vain suoraan toistoon, ei tarvita
import tinysoundfont  # noqa: E402

SR = 48000
g = np.random.default_rng(7)
j = json.load(open(sys.argv[1]))
K = j["kesto"]
A = [l["alku"] for l in j["leikkeet"]] + [K]
TAHTI = 2.0  # s, 120 iskua minuutissa

# kanava: (pankki, ohjelma, taso 0-127, panorointi 0-127)
SOITTIMET = {
    "viulu": (0, 48, 104, 44), "pitka": (0, 49, 100, 58), "tremolo": (0, 44, 104, 50), "pizz": (0, 45, 110, 74),
    "sello": (0, 42, 116, 80), "basso": (0, 43, 124, 86), "torvi": (0, 60, 120, 40), "trumpetti": (0, 56, 100, 72),
    "pasuuna": (0, 57, 118, 84), "tuuba": (0, 58, 118, 78), "kuoro": (0, 52, 112, 64), "patarummut": (0, 47, 124, 56),
    "taiko": (0, 116, 127, 66), "isku": (0, 55, 88, 64), "vaski": (0, 61, 104, 60),
}
KANAVA = {n: i if i < 9 else i + 1 for i, n in enumerate(SOITTIMET)}
LYOMAT = 9
tapahtumat = []  # (näyte, järjestys, kanava, nuotti, voima)


def soita(s, nuotti, t, kesto, voima):
    if t < 0 or t >= K:
        return
    k = LYOMAT if s == "lyomat" else KANAVA[s]
    t += g.uniform(0, 0.007)
    v = int(np.clip(voima + g.integers(-5, 6), 1, 127))
    tapahtumat.append((int(t * SR), 1, k, nuotti, v))
    tapahtumat.append((int((t + kesto) * SR), 0, k, nuotti, 0))


#       basso, sointu, ostinaton sävelet
SOINNUT = {
    "Dm": (38, (50, 57, 62, 65), (62, 65, 69)), "Bb": (34, (50, 58, 62, 65), (62, 65, 70)), "F": (41, (53, 57, 60, 65), (60, 65, 69)),
    "C": (36, (52, 55, 60, 64), (60, 64, 67)), "Gm": (43, (50, 55, 58, 62), (62, 67, 70)), "A": (33, (49, 57, 61, 64), (61, 64, 69)),
}
KULKU = ["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "A"]
# Teema: tahdeittain (isku, kesto iskuina, nuotti)
TEEMA = [[(0, 1.5, 62), (1.5, .5, 65), (2, 2, 69)], [(0, 1.5, 70), (1.5, .5, 69), (2, 1, 67), (3, 1, 65)],
         [(0, 3, 69), (3, 1, 72)], [(0, 2, 67), (2, 2, 64)],
         [(0, 1.5, 62), (1.5, .5, 65), (2, 2, 74)], [(0, 1.5, 74), (1.5, .5, 72), (2, 2, 70)],
         [(0, 1.5, 70), (1.5, .5, 69), (2, 2, 67)], [(0, 2, 69), (2, 2, 73)]]


def pitka_sointu(s, nuotit, t, kesto, voima):
    for n in nuotit:
        soita(s, n, t, kesto, voima)


def nousu(t, kesto, voima):
    """Patarummun ja lautasen nousu hetkeen t."""
    n = int(kesto * 14)
    for i in range(n):
        u = i / n
        soita("patarummut", 38, t - kesto + kesto * u, 0.12, 30 + (voima - 30) * u ** 1.5)
    for i in range(int(kesto * 8)):
        u = i / (kesto * 8)
        soita("lyomat", 59, t - kesto + kesto * u, 0.5, 15 + (voima - 45) * u ** 2)


def isku(t, voima=120):
    for s, n in (("taiko", 38), ("taiko", 45), ("patarummut", 38), ("patarummut", 45), ("lyomat", 57), ("lyomat", 49), ("lyomat", 35)):
        soita(s, n, t, 2.5, voima)
    pitka_sointu("pasuuna", (38, 45, 50), t, 1.1, voima)
    pitka_sointu("tuuba", (26, 38), t, 1.3, voima)
    pitka_sointu("isku", (38, 50), t, 0.8, voima - 25)


def osa(a, b, taso, alku=0, teema=None):
    """Kokonaisia tahteja väliin a-b. taso 0-5 = kuinka moni soitinryhmä on mukana."""
    m = max(1, round((b - a) / TAHTI))
    T = (b - a) / m
    q, s16 = T / 4, T / 16
    v = 70 + taso * 9
    v = min(v, 112)
    for i in range(m):
        t = a + i * T
        nimi = KULKU[(alku + i) % 8]
        juuri, sointu, kuvio = SOINNUT[nimi]
        pitka_sointu("pitka", [n + (0 if taso < 3 else 12) for n in sointu[1:]], t, T, v - 22)
        pitka_sointu("basso", (juuri,), t, T * 0.95, v)
        if taso == 0:
            pitka_sointu("tremolo", (sointu[1] + 12, sointu[3] + 12), t, T, 40)
            continue
        # Kaksi kuudestoistasosaryhmää: matala jousiosti­nato ajaa eteenpäin, viulut vastaavat ylhäällä.
        for x in range(16):
            aksentti = x % 8 in (0, 3, 6)
            soita("sello", juuri + 12 if x % 4 else juuri + (12 if juuri < 36 else 0), t + x * s16, s16 * 0.85, v + (22 if aksentti else -8))
            if taso >= 2:
                soita("viulu", kuvio[(0, 1, 2, 1)[x % 4]] + (12 if taso >= 4 else 0), t + x * s16, s16 * 0.8, v + (14 if aksentti else -14))
            elif x % 2 == 0:
                soita("pizz", kuvio[(0, 2, 1, 2)[x // 2 % 4]], t + x * s16, s16 * 1.5, v - 4)
        soita("patarummut", 38 if juuri in (38, 34, 43) else 45, t, 1.0, v + 12)
        if taso >= 2:
            for x in (0, 3, 6, 10, 12):
                soita("taiko", 38 if x in (0, 10) else 43, t + x * s16, 0.5, v + (10 if x == 0 else -8))
            pitka_sointu("torvi", (sointu[0], sointu[1]), t, T * 0.95, v - 6)
        if taso >= 3:
            for x in (0, 3, 6, 8, 11, 14):
                pitka_sointu("pasuuna", (juuri, juuri + 12) if juuri < 41 else (juuri - 12, juuri), t + x * s16, s16 * 1.3, v + 4)
                soita("tuuba", juuri - 12 if juuri > 36 else juuri, t + x * s16, s16 * 1.3, v + 4)
            for x in range(16):  # sotilasrumpu
                if x % 4 != 1:
                    soita("lyomat", 38, t + x * s16, 0.1, v - (4 if x in (4, 12) else 38))
            soita("lyomat", 35, t, 0.5, v + 8)
            soita("lyomat", 35, t + 10 * s16, 0.5, v)
        if taso >= 4:
            pitka_sointu("kuoro", [n + 12 for n in sointu], t, T, v)
            pitka_sointu("vaski", sointu[1:], t, q * 0.8, v)
            for x in (0, 2, 3, 6, 8, 10, 11, 14):
                soita("taiko", 31 if x % 8 == 0 else 40, t + x * s16, 0.5, v + 4)
            if i % 2 == 0:
                soita("lyomat", 49, t, 2.0, v)
        if teema is not None and teema <= i:
            for alkuisku, pituus, n in TEEMA[(alku + i) % 8]:
                for s, siirto, ero in (("torvi", 0, 14), ("trumpetti", 12, -2)) if taso >= 3 else (("torvi", 0, 6),):
                    soita(s, n + siirto, t + alkuisku * q, pituus * q * 0.95, v + ero)
    return m


# --- Osat (leikkeiden numerot: leikkaa.py LEIKKEET) ---------------------------------------------------------------
osa(0.0, A[1], 0)
for i, n in enumerate((50, 57, 62)):  # torven kutsu nimiön alla
    soita("torvi", n, 1.3 + i * 0.75, 0.8 if i < 2 else 2.6, 72 + i * 10)
osa(A[1], A[7], 2, 0, 2)
osa(A[7], A[11], 1, 0)
osa(A[11], A[13], 2, 4)
osa(A[13], A[17], 1, 2)
osa(A[17], A[20], 2, 0)
osa(A[20], A[23], 3, 0, 0)
osa(A[23], A[24], 1, 6)
osa(A[24], A[26], 4, 0, 0)
osa(A[26], A[27], 0, 6)  # kranaatit ilmassa: orkesteri pidättää henkeä
osa(A[27], A[29], 5, 0, 0)
osa(A[29], A[31], 3, 4)
osa(A[31], A[32], 5, 4, 0)
for i, voima in ((1, 104), (7, 84), (11, 92), (17, 112), (20, 112), (24, 122), (27, 127), (29, 108), (31, 127), (32, 127)):
    isku(A[i], voima)
for i, kesto, voima in ((1, 1.6, 100), (17, 1.4, 95), (24, 1.8, 112), (27, 2.4, 124), (31, 2.0, 120), (32, 1.5, 124)):
    nousu(A[i], kesto, voima)
# Loppu: suuri duurisointu ja hiipuva jousimatto.
L = A[32]
for s, nuotit, voima in (("pasuuna", (38, 45, 50, 54), 118), ("tuuba", (26, 38), 118), ("torvi", (57, 62, 66), 120), ("trumpetti", (69, 74, 78), 104),
                         ("kuoro", (62, 66, 69, 74), 118), ("viulu", (74, 78, 81), 100), ("basso", (26, 38), 118), ("tremolo", (62, 69, 74), 100)):
    pitka_sointu(s, nuotit, L, 4.6, voima)
pitka_sointu("pitka", (50, 57, 62, 66, 69), L, K - L - 0.6, 92)
for s in ("patarummut", "taiko"):
    soita(s, 38, L + 4.6, 2.5, 110)

# --- Soitto ------------------------------------------------------------------------------------------------------
syna = tinysoundfont.Synth(samplerate=SR, gain=-6)
f = syna.sfload(sys.argv[2])
for nimi, (pankki, ohjelma, taso, pan) in SOITTIMET.items():
    syna.program_select(KANAVA[nimi], f, pankki, ohjelma)
    syna.control_change(KANAVA[nimi], 7, taso)
    syna.control_change(KANAVA[nimi], 10, pan)
syna.program_select(LYOMAT, f, 128, 48)
syna.control_change(LYOMAT, 7, 112)
tapahtumat.sort()
N = int((K + 1) * SR)
palat, nyt = [], 0
for t, laji, kanava, nuotti, voima in tapahtumat + [(N, 0, None, 0, 0)]:
    if min(t, N) > nyt:
        palat.append(np.frombuffer(syna.generate(min(t, N) - nyt), dtype=np.float32).reshape(-1, 2).copy())
        nyt = min(t, N)
    if kanava is None or t >= N:
        break
    if laji:
        syna.noteon(kanava, nuotti, voima)
    else:
        syna.noteoff(kanava, nuotti)
x = np.concatenate(palat).astype(float)

# Konserttisalin kaiku: hiipuva kohina, jonka korkeat taajuudet vaimenevat nopeammin.
t = np.arange(int(2.6 * SR)) / SR
m = len(x) + len(t)
marka = np.zeros_like(x)
for p in (0, 1):
    kohina = g.normal(size=len(t))
    tumma = np.convolve(kohina, np.ones(14) / 14, "same") * 3
    ir = (tumma * np.exp(-t * 2.6) + kohina * np.exp(-t * 6) * 0.5) * np.minimum(1, t / 0.02)
    ir /= np.sqrt(np.sum(ir ** 2))
    marka[:, p] = np.fft.irfft(np.fft.rfft(x[:, p], m) * np.fft.rfft(ir, m), m)[: len(x)]
x = x + 0.34 * marka
f_ = np.fft.rfftfreq(len(x), 1 / SR)  # matalat jykevämmiksi, alin jyrinä pois
kayra = 10 ** (np.interp(np.log10(np.maximum(f_, 1)), np.log10([25, 45, 110, 300, 2500, 8000]), [-24, 3, 3.5, 0, 1, 2]) / 20)
x = np.fft.irfft(np.fft.rfft(x, axis=0) * kayra[:, None], len(x), axis=0)
x /= np.percentile(np.abs(x), 99.7)
x = np.tanh(x * 0.8) * 0.85
with wave.open(sys.argv[3], "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((x * 32767).astype("<i2").tobytes())
