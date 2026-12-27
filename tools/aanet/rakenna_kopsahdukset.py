#!/usr/bin/env python3
"""Kopsahdukset CC0-äänityksistä: raskas metalli ja puu toisiaan vasten sekä tynnyrin kumea kumahdus.

Ajo: python3 -I tools/aanet/rakenna_kopsahdukset.py <kansio>    (tarvitsee ffmpegin)
Kansiossa on puretut https://opengameart.org/content/100-cc0-metal-and-wood-sfx (wm/) ja
https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx (br/).
"""
import array
import math
import os
import subprocess
import sys
import wave

SR = 44100
ULOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sounds")


def lue(kansio, nimi, korkeus=1.0, alipaasto=8000):
    """Äänite alkuiskusta alkaen; korkeus < 1 tekee kappaleesta isomman ja raskaamman."""
    suodin = "aresample=%d,asetrate=%d,aresample=%d,lowpass=f=%d,highpass=f=40" % (SR, int(SR * korkeus), SR, alipaasto)
    raaka = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(kansio, nimi + ".ogg"), "-ac", "1",
                            "-af", suodin, "-f", "s16le", "-"], capture_output=True, check=True).stdout
    x = [v / 32768.0 for v in array.array("h", raaka)]
    huippu = max(map(abs, x))
    alku = next(i for i, v in enumerate(x) if abs(v) > huippu * 0.1)
    return [v / huippu for v in x[max(0, alku - 40):]]


def runko(taajuudet, kesto=0.6):
    """Onton peltitynnyrin runkosointi: matalat, nopeasti vaimenevat ominaisvärähtelyt."""
    x = [0.0] * int(kesto * SR)
    for f, taso, vaimeneminen in taajuudet:
        for i in range(len(x)):
            t = i / SR
            x[i] += taso * min(1.0, t / 0.003) * math.exp(-t / vaimeneminen) * math.sin(2 * math.pi * f * t)
    return x


def sekoita(*osat):
    """Osat (ääni, alku sekunteina, taso) päällekkäin, huippu 0,89 ja loppu häivytettynä."""
    n = max(int(a * SR) + len(x) for x, a, _ in osat)
    y = [0.0] * n
    for x, a, taso in osat:
        for i, v in enumerate(x):
            y[int(a * SR) + i] += v * taso
    huippu = max(map(abs, y))
    loppu = int(0.05 * SR)
    return [v / huippu * 0.89 * min(1.0, (n - i) / loppu) for i, v in enumerate(y)]


def kirjoita(nimi, x):
    with wave.open(os.path.join(ULOS, nimi), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(array.array("h", [int(v * 32767) for v in x]).tobytes())
    print(nimi, "%.2f s" % (len(x) / SR))


def main():
    k = sys.argv[1]
    # Raskas metalli puuta vasten (kranaatti laatikosta, vastin, putki).
    for i, (metalli, puu) in enumerate((("wm/metal_slam_01", "br/bfh1_wood_hit_02"), ("br/bfh1_metal_hit_05", "br/bfh1_wood_hit_01"))):
        kirjoita("sot_kolahdus_%d.wav" % i, sekoita((lue(k, metalli, 0.7, 2200), 0.0, 0.7), (lue(k, puu, 0.85), 0.0, 1.0)))
    # Lyhyet kolkkeet (jalkojen siirto, suuntausruuvit).
    for i, (puu, metalli) in enumerate((("br/bfh1_wood_hit_01", "wm/metal_slam_01"), ("wm/wood_hit_08", "br/bfh1_metal_hit_05"),
                                        ("br/bfh1_wood_hit_03", "br/bfh1_metal_hit_02"))):
        kirjoita("rattle_%d.wav" % i, sekoita((lue(k, puu), 0.0, 1.0), (lue(k, metalli, 0.75, 1600), 0.004, 0.4)))
    # Tynnyrin kumahdukset (sirpaleet panssariin, pirstoutuvat kappaleet).
    for i, (isku, s) in enumerate((("wm/metal_slam_01", 1.0), ("br/bfh1_hit_07", 1.12), ("br/bfh1_hit_02", 0.9))):
        kirjoita("rattle_hard_%d.wav" % i, sekoita((lue(k, isku, 0.65, 1500), 0.0, 0.8), (lue(k, "br/bfh1_wood_hit_02", 0.8), 0.0, 0.4),
                 (runko([(92 * s, 1.0, 0.16), (171 * s, 0.6, 0.11), (263 * s, 0.35, 0.08), (418 * s, 0.15, 0.05)]), 0.0, 0.45)))
    # Katkeava puu.
    for i, nimi in enumerate(("br/bfh1_wood_breaking_01", "br/bfh1_wood_breaking_02")):
        kirjoita("puu_%d.wav" % i, sekoita((lue(k, nimi, 0.7, 5000), 0.0, 1.0)))


if __name__ == "__main__":
    main()
