#!/usr/bin/env python3
"""Kuorma-auton dieselmoottori saumattomana silmukkana (as_moottori.wav), kokonaan syntetisoitu (CC0).

    python3 tools/aanet/syntetisoi_moottori.py

Kuusi sylinteriä sytyttää vuorotellen hieman eri voimalla, joten ääneen tulee kampiakselin puolikaskierroksen murina.
Jokainen isku on lyhyt paineisku, jonka perässä on nakutusta. Kaikki suodatus tehdään FFT:llä kehämäisesti, jolloin
silmukan loppu jatkuu alkuun ilman naksahdusta. Peli muuttaa kierroksia soittonopeudella. Vaatii numpyn.
"""
import os
import wave

import numpy as np

SR = 22050
KIERROKSIA = 24  # nelitahtisia työkiertoja silmukassa (kaksi kampiakselin kierrosta kukin)
KIERTO = 0.1  # s: 1200 r/min
ULOS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds", "as_moottori.wav")


def suodata(x, ala, yla):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (f / yla) ** 4) * (1 - np.exp(-(f / ala) ** 2)), len(x))


def main():
    rng = np.random.default_rng(2045)
    n = int(round(KIERROKSIA * KIERTO * SR))
    isku, nakutus = np.zeros(n), np.zeros(n)
    t = np.arange(int(0.05 * SR)) / SR
    voimat = [1.0, 0.82, 0.95, 0.74, 0.9, 0.85]
    for k in range(KIERROKSIA * 6):
        alku = int(round(k * KIERTO / 6 * SR + rng.normal(0, 6)))
        voima = voimat[k % 6] * rng.uniform(0.9, 1.1)
        paikat = (alku + np.arange(len(t))) % n
        isku[paikat] += voima * np.exp(-t * 130) * np.sin(2 * np.pi * 62 * t)
        nakutus[paikat] += voima * np.exp(-t * 260) * rng.uniform(-1, 1, len(t))
    kohina = suodata(rng.normal(0, 1, n), 60, 500)
    osat = [(suodata(isku, 30, 420), 1.0), (suodata(nakutus, 350, 1900), 0.2), (kohina, 0.16)]
    y = sum(taso * x / np.sqrt(np.mean(x ** 2)) for x, taso in osat)
    y = np.tanh(y / np.max(np.abs(y)) * 1.6)
    y = (y / np.max(np.abs(y)) * 0.85 * 32767).astype("<i2")
    with wave.open(ULOS, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(y.tobytes())


if __name__ == "__main__":
    main()
