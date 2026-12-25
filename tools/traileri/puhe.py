#!/usr/bin/env python3
"""Trailerin käskyt puhesynteesillä: puhe.py aikajana.json fi_FI-harri-medium.onnx puhe.wav

Piperin suomenkielinen miesääni (harri, CC0). Puhe tehdään nopeana ja lasketaan matalammaksi näytteenottoa hidastamalla,
sitten se puristetaan ja säröytetään käskyääneksi ja viedään metsän kaikuun. Tulenjohto kuuluu radiosta.
"""
import json
import re
import sys
import wave

import numpy as np
from piper_tts import PiperVoice, SynthesisConfig

SR = 48000
# rooli: (korkeus, nopeus: lopullinen kesto normaalista, taso, panorointi)
ROOLIT = {
    "johtaja": (0.87, 0.86, 1.0, -0.12),
    "valvoja": (0.83, 0.88, 1.0, 0.15),
    "suuntaaja": (0.95, 0.84, 0.6, 0.25),
    "lataaja": (0.90, 0.84, 0.64, 0.35),
    "ammusmies": (0.98, 0.84, 0.56, 0.5),
    "tj": (0.92, 0.84, 0.85, 0.0),
}
YKKOSET = ["nolla", "yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän"]


def luku(n):
    if n < 10:
        return YKKOSET[n]
    if n == 10:
        return "kymmenen"
    if n < 20:
        return YKKOSET[n - 10] + "toista"
    if n < 100:
        return YKKOSET[n // 10] + "kymmentä" + (YKKOSET[n % 10] if n % 10 else "")
    return ("sata" if n < 200 else YKKOSET[n // 100] + "sataa") + (luku(n % 100) if n % 100 else "")


def sanoiksi(t):
    """Luvut kuten pelissä: sivu "31-25" = kolmekymmentäyksi, kaksi viisi; muut luvut kokonaisina."""
    t = re.sub(r"(\d\d)-(\d)(\d)", lambda m: f"{luku(int(m[1]))} {YKKOSET[int(m[2])]} {YKKOSET[int(m[3])]}", t)
    t = re.sub(r"\d+", lambda m: luku(int(m[0])), t)
    return t[0].upper() + t[1:].lower()


def suodin(x, kayra):
    """Taajuusvaste [(Hz, dB), ...] FFT:llä."""
    n = len(x) + SR // 4
    f = np.fft.rfftfreq(n, 1 / SR)
    db = np.interp(np.log10(np.maximum(f, 1)), np.log10([k[0] for k in kayra]), [k[1] for k in kayra])
    return np.fft.irfft(np.fft.rfft(x, n) * 10 ** (db / 20), n)[: len(x)]


def puristin(x, kynnys, suhde):
    ikkuna = int(0.012 * SR)
    verho = np.sqrt(np.convolve(x ** 2, np.ones(ikkuna) / ikkuna, "same")) + 1e-6
    return x * np.where(verho > kynnys, (kynnys / verho) ** (1 - 1 / suhde), 1.0)


def kasky(aani, teksti, rooli):
    korkeus, kesto, _, _ = ROOLIT[rooli]
    if len(teksti) < 16 and rooli != "tj":  # yksi lyhyt sana puuroutuu nopeana
        kesto *= 1.18
    osat = [np.asarray(c.audio_float_array) for c in aani.synthesize(
        teksti, SynthesisConfig(length_scale=kesto * korkeus, noise_scale=0.5, noise_w_scale=0.1))]
    x = np.concatenate(osat)
    paikat = np.flatnonzero(np.abs(x) > 0.008)
    x = x[max(0, paikat[0] - 1300): paikat[-1] + 2200]  # alun t ja k mukaan: ne ovat hiljaisia
    # Hitaampi toisto laskee sekä sävelkorkeutta että äänen kokoa.
    x = np.interp(np.arange(0, len(x), aani.config.sample_rate * korkeus / SR), np.arange(len(x)), x)
    x /= np.sqrt(np.mean(x ** 2)) + 1e-9
    if rooli == "tj":
        x = suodin(x, [(200, -40), (420, 0), (1500, 4), (2800, 0), (3600, -40)])
        x = np.tanh(puristin(x, 0.5, 6) * 2.2)
        x += np.random.default_rng(1).normal(size=len(x)) * 0.025
    else:
        # Selkeä pääääni ja sen rinnalla puristettu, säröinen kerros: voimaa ilman, että konsonantit puuroutuvat.
        selkea = np.tanh(puristin(suodin(x, [(60, -30), (95, 4), (170, 5), (400, -1), (1200, 1), (2600, 6), (5000, 6), (9000, 3)]), 0.8, 3) * 0.9)
        kova = np.tanh(puristin(suodin(x, [(60, -30), (95, 6), (200, 6), (700, 2), (2000, 2), (3500, -8)]), 0.3, 8) * 3.0)
        x = selkea + 0.28 * kova
    x /= np.sqrt(np.mean(x ** 2)) + 1e-9
    n = int(0.008 * SR)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def main():
    j = json.load(open(sys.argv[1]))
    aani = PiperVoice.load(sys.argv[2])
    n = int((j["kesto"] + 2) * SR)
    ulos = np.zeros((n, 2))
    kaiku = np.zeros(n)
    viime = {}
    for r in sorted(j["puhe"], key=lambda r: r["t"]):
        teksti = sanoiksi(r["teksti"])
        x = kasky(aani, teksti, r["rooli"])
        _, _, taso, pan = ROOLIT[r["rooli"]]
        t = max(r["t"], viime.get(r["rooli"], 0) + 0.05)  # sama mies ei puhu itsensä päälle
        viime[r["rooli"]] = t + len(x) / SR
        i = int(t * SR)
        x = x[: n - i] * taso * 0.13
        ulos[i:i + len(x), 0] += x * np.sqrt((1 - pan) / 2) * 1.414
        ulos[i:i + len(x), 1] += x * np.sqrt((1 + pan) / 2) * 1.414
        if r["rooli"] != "tj":
            kaiku[i:i + len(x)] += x
        print(f"{t:6.2f}-{t + len(x) / SR:6.2f} {r['rooli']:9s} {teksti}")
    # Metsän kaiku: muutama selvä heijastus ja lyhyt häntä.
    g = np.random.default_rng(2)
    for puoli in (0, 1):
        ir = np.zeros(int(1.3 * SR))
        t = np.arange(len(ir)) / SR
        ir += g.normal(size=len(ir)) * np.exp(-t * 5.5) * 0.012 * (t > 0.03)
        for viive, a in ((0.047, 0.16), (0.083, 0.12), (0.21, 0.13), (0.37, 0.08)):
            ir[int((viive + 0.006 * puoli) * SR)] += a
        m = n + len(ir)
        h = np.fft.irfft(np.fft.rfft(suodin(kaiku, [(150, -12), (400, 0), (3000, 0), (6000, -15)]), m) * np.fft.rfft(ir, m), m)[:n]
        ulos[:, puoli] += h
    ulos = np.tanh(ulos * 1.3) / 1.3
    with wave.open(sys.argv[3], "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(ulos, -1, 1) * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main()
