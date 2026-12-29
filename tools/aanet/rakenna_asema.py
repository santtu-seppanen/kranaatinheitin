#!/usr/bin/env python3
"""Asemaanajon äänet (as_*.wav): askeleet, varusteiden kahina ja heittimen osien lasku maahan.

    python3 tools/aanet/rakenna_asema.py <kansio>

<kansio>: askel/ = "Different steps on wood, stone, leaves, gravel and mud" ja wm/ = "100 CC0 metal and wood SFX"
(opengameart.org, CC0) purettuina. Kahina leikataan assets/sounds/cloth.ogg:sta. Matalat tömähdykset syntetisoidaan.
Vaatii ffmpegin.
"""
import array
import glob
import math
import os
import random
import subprocess
import sys
import wave

SR = 22050
ULOS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")


def lue(polku, alipaasto, alku=0.0, kesto=1.0):
    """Äänite monona, korkeat pois, huippu 1."""
    raaka = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(alku), "-t", str(kesto), "-i", polku, "-ac", "1", "-ar",
                            str(SR), "-af", "highpass=f=50,lowpass=f=%d" % alipaasto, "-f", "s16le", "-"],
                           capture_output=True, check=True).stdout
    x = array.array("h", raaka)
    huippu = max(map(abs, x)) or 1
    return [v / huippu for v in x]


def tomahdys(f, vaimennus, kesto=0.35):
    """Matala isku: putoava siniääni."""
    y, vaihe = [], 0.0
    for i in range(int(kesto * SR)):
        t = i / SR
        vaihe += 2 * math.pi * f * (1.0 + math.exp(-t * 40)) / SR
        y.append(math.sin(vaihe) * math.exp(-t * vaimennus))
    return y


def soinnahdus(rng):
    """Ontto putki: kaksi nopeasti vaimenevaa osaääntä ja hieman kohinaa iskuun."""
    y = []
    for i in range(int(0.45 * SR)):
        t = i / SR
        y.append(math.sin(2 * math.pi * 176 * t) * math.exp(-t * 11) + 0.45 * math.sin(2 * math.pi * 437 * t) * math.exp(-t * 18)
                 + rng.uniform(-0.3, 0.3) * math.exp(-t * 90))
    return y


def kirjoita(nimi, *kerrokset):
    """Kerrokset (näytteet, taso) päällekkäin, häivytykset päihin ja huippu 0,89."""
    y = [0.0] * max(len(x) for x, _ in kerrokset)
    for x, taso in kerrokset:
        for i, v in enumerate(x):
            y[i] += v * taso
    huippu = max(map(abs, y))
    nousu, lasku = int(0.004 * SR), int(0.05 * SR)
    z = array.array("h", [int(v / huippu * 29100 * min(1.0, i / nousu, (len(y) - i) / lasku)) for i, v in enumerate(y)])
    with wave.open(os.path.join(ULOS, nimi), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(z.tobytes())


def rapina(rng, kesto=0.16):
    """Pientä rapinaa: harvoja, lyhyitä kohinajyviä (lehtien ja neulasten ritinä), ei matalaa tömähdystä."""
    y = [0.0] * int(kesto * SR)
    for _ in range(22):
        alku = int(rng.betavariate(1.3, 2.6) * (len(y) - 200))
        pituus, taso, edellinen = rng.randint(30, 160), rng.uniform(0.2, 1.0), 0.0
        for i in range(pituus):
            v = rng.uniform(-1.0, 1.0)
            y[alku + i] += (v - edellinen) * 0.5 * taso * math.exp(-4.0 * i / pituus)  # ylipäästö: ohut ritinä
            edellinen = v
    return y


def askeleet():
    for i in range(4):
        kirjoita("as_askel_%d.wav" % i, (rapina(random.Random(20 + i)), 1.0))


def main():
    k = sys.argv[1]
    haku = lambda kuvio: sorted(glob.glob(os.path.join(k, kuvio), recursive=True))[0]
    muta = haku("askel/**/mud02.*")
    sora = haku("askel/**/gravel.*")
    puu = lambda n: haku("wm/**/%s.*" % n)
    askeleet()
    kangas = os.path.join(ULOS, "cloth.ogg")
    for i in range(3):
        kirjoita("as_kahina_%d.wav" % i, (lue(kangas, 3500, 0.02 + 0.2 * i, 0.22), 1.0))
    for i in range(2):  # raskas osa maahan: syvä tömähdys ja hiekan rahina
        kirjoita("as_maa_%d.wav" % i, (tomahdys(58 + 8 * i, 16), 1.0), (lue(sora, 2200 - 300 * i), 0.5))
    for i in range(3):
        kirjoita("as_tumps_%d.wav" % i, (tomahdys(70 + 9 * i, 28, 0.22), 1.0), (lue(muta, 1500 + 200 * i), 0.45))
        kirjoita("as_seivas_%d.wav" % i, (lue(puu("wood_hit_0%d" % (i + 1)), 1600, 0.0, 0.22), 0.6),
                 (lue(muta, 1300), 0.55), (tomahdys(105 - 8 * i, 30, 0.2), 0.7))
    kirjoita("as_putki.wav", (soinnahdus(random.Random(81)), 0.8), (tomahdys(62, 20), 0.6))
    kirjoita("as_salpa.wav", (lue(puu("wood_close_01"), 2600, 0.0, 0.3), 1.0))


if __name__ == "__main__":
    main()
