#!/usr/bin/env python3
"""Kranaatinheittimen äänet syntetisoituna (vain Pythonin vakiokirjasto), CC0.

    python3 tools/aanet/syntetisoi_krh.py

Kirjoittaa assets/sounds/-kansioon:
- krh_lahto_0..2.wav: kranaatin lähtö putkesta: matala paineisku ("tump"), lyhyt paukahdus, putken metallinen
  soinnahdus ja metsän kaiku.
- krh_rajahdys_0..2.wav: räjähdys läheltä: terävä pamaus, syvä jyrähdys ja pitkä vyöryvä kaiku.
- krh_kaukaa_0..2.wav: räjähdys kaukaa (heittimen luota kuultuna): pehmeä, matala jyrähdys ilman korkeita taajuuksia.
"""
import math
import os
import random
import struct
import wave

SR = 22050  # riittää jyrähdyksille ja pitää tiedostot pieninä
ULOS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")


def hiljaisuus(sek):
    return [0.0] * int(sek * SR)


def lisaa(kohde, lahde, alku=0.0, taso=1.0):
    i0 = int(alku * SR)
    for i, v in enumerate(lahde):
        if i0 + i < len(kohde):
            kohde[i0 + i] += v * taso


def alipaasto(x, fc):
    """Yksinapainen alipäästö (fc Hz)."""
    a = 1.0 - math.exp(-2.0 * math.pi * fc / SR)
    y, out = 0.0, []
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def ylipaasto(x, fc):
    lp = alipaasto(x, fc)
    return [v - l for v, l in zip(x, lp)]


def kohina(n, rng):
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def verho(n, isku, vaimeneminen):
    """Nopea nousu (isku s) ja eksponentiaalinen vaimeneminen (aikavakio s)."""
    out = []
    for i in range(n):
        t = i / SR
        nousu = min(1.0, t / isku) if isku > 0 else 1.0
        out.append(nousu * math.exp(-t / vaimeneminen))
    return out


def pyyhkaisy(n, f0, f1, aika, vaim):
    """Siniaalto, jonka taajuus laskee f0 -> f1 (aikavakio aika), vaimenee aikavakiolla vaim."""
    out, vaihe = [], 0.0
    for i in range(n):
        t = i / SR
        f = f1 + (f0 - f1) * math.exp(-t / aika)
        vaihe += 2.0 * math.pi * f / SR
        out.append(math.sin(vaihe) * math.exp(-t / vaim))
    return out


def kaiku(x, viiveet, rng):
    """Metsän kaiku: viivästetyt, alipäästetyt ja vaimennetut kopiot (viive s, taso, rajataajuus)."""
    out = list(x) + hiljaisuus(max(v for v, _, _ in viiveet) + 0.2)
    for viive, taso, fc in viiveet:
        lisaa(out, alipaasto(x, fc), viive, taso * rng.uniform(0.85, 1.1))
    return out


def normalisoi(x, huippu=0.89):
    m = max(abs(v) for v in x) or 1.0
    return [v * huippu / m for v in x]


def hivuta_loppu(x, sek=0.08):
    n = int(sek * SR)
    for i in range(n):
        x[-1 - i] *= i / n
    return x


def leikkaa_hiljaisuus(x, raja=0.003):
    """Loppuhiljaisuus pois (kaiun viiveille varattu tila)."""
    n = len(x)
    while n > SR // 2 and abs(x[n - 1]) < raja:
        n -= 1
    return x[:n]


def kirjoita(nimi, x):
    x = hivuta_loppu(leikkaa_hiljaisuus(normalisoi(x)))
    polku = os.path.join(ULOS, nimi)
    with wave.open(polku, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767)) for v in x))
    print(polku, "%.2f s" % (len(x) / SR))


def lahto(rng):
    n = int(1.4 * SR)
    x = hiljaisuus(1.4)
    # Paineisku: matala "tump", taajuus putoaa nopeasti.
    lisaa(x, pyyhkaisy(n, rng.uniform(150, 180), rng.uniform(48, 58), 0.03, 0.11), 0.0, 1.0)
    # Paukahdus: lyhyt, kirkas kohinapurske.
    pr = int(0.03 * SR)
    lisaa(x, [v * e for v, e in zip(ylipaasto(kohina(pr, rng), 600), verho(pr, 0.0005, 0.006))], 0.0, 0.9)
    # Putken soinnahdus: kaksi vaimenevaa metallista ääntä hiljaa.
    for f, taso in ((rng.uniform(300, 340), 0.10), (rng.uniform(820, 900), 0.05)):
        lisaa(x, pyyhkaisy(n, f, f, 1.0, 0.25), 0.004, taso)
    # Kaasun purkautuminen: alipäästetty kohina, joka vaimenee.
    lisaa(x, [v * e for v, e in zip(alipaasto(kohina(n, rng), 400), verho(n, 0.004, 0.12))], 0.0, 1.6)
    return kaiku(x, [(0.32, 0.22, 500), (0.61, 0.12, 350), (0.95, 0.06, 250)], rng)


def rajahdys(rng):
    kesto = 3.0
    n = int(kesto * SR)
    x = hiljaisuus(kesto)
    # Pamaus: kirkas kohinapurske.
    pr = int(0.06 * SR)
    lisaa(x, [v * e for v, e in zip(ylipaasto(kohina(pr, rng), 300), verho(pr, 0.0008, 0.012))], 0.0, 1.0)
    # Syvä jyrähdys.
    lisaa(x, pyyhkaisy(n, rng.uniform(90, 110), rng.uniform(32, 40), 0.08, 0.45), 0.0, 1.1)
    # Vyöryvä rummutus: alipäästetty kohina, hidas vaimeneminen ja hieman aaltoileva.
    rumm = alipaasto(alipaasto(kohina(n, rng), 260), 260)
    aalto = [1.0 + 0.35 * math.sin(2 * math.pi * 3.1 * i / SR + rng.uniform(0, 6)) for i in range(n)]
    lisaa(x, [v * e * a for v, e, a in zip(rumm, verho(n, 0.01, 0.55), aalto)], 0.0, 5.0)
    # Maan ja sirpaleiden ropina: muutama lyhyt naksahdus.
    for _ in range(rng.randint(5, 9)):
        r = int(0.012 * SR)
        lisaa(x, [v * e for v, e in zip(ylipaasto(kohina(r, rng), 1500), verho(r, 0.0005, 0.003))],
              rng.uniform(0.25, 1.1), rng.uniform(0.05, 0.14))
    return kaiku(x, [(0.45, 0.30, 400), (0.9, 0.18, 300), (1.5, 0.10, 220)], rng)


def kaukaa(rng):
    # Kaukainen räjähdys: korkeat taajuudet vaimenevat ilmassa ja metsässä, jäljelle jää matala jyrähdys.
    x = rajahdys(rng)
    x = alipaasto(alipaasto(x, 330), 330)
    return kaiku(x, [(0.7, 0.25, 220), (1.4, 0.12, 180)], rng)


def main():
    for i in range(3):
        rng = random.Random(1000 + i)
        kirjoita("krh_lahto_%d.wav" % i, lahto(rng))
        rng = random.Random(2000 + i)
        kirjoita("krh_rajahdys_%d.wav" % i, rajahdys(rng))
        rng = random.Random(3000 + i)
        kirjoita("krh_kaukaa_%d.wav" % i, kaukaa(rng))


if __name__ == "__main__":
    main()
