#!/usr/bin/env python3
"""Kranaatinheittimen äänet syntetisoituna (vain Pythonin vakiokirjasto), CC0.

    python3 tools/aanet/syntetisoi_krh.py

Kirjoittaa assets/sounds/-kansioon:
- krh_valuu_0..2.wav: kranaatti valuu putkeen ("suuih"): laskeva kahina ja metallin hankaus, ennen lähtöä.
- krh_lahto_0..2.wav: kranaatin lähtö putkesta: matala paineisku ("tump"), lyhyt paukahdus, putken metallinen
  soinnahdus ja metsän kaiku.
- krh_rajahdys_0..2.wav: räjähdys läheltä: terävä pamaus, syvä jyrähdys ja pitkä vyöryvä kaiku.
- krh_kaukaa_0..2.wav: räjähdys kaukaa (heittimen luota kuultuna): pehmeä, matala jyrähdys ilman korkeita taajuuksia.

Sotilaalliset käyttöliittymä- ja tunnelmaäänet:
- sot_naksu_0..2.wav: metallinen napsahdus (valinta, Enter).
- sot_tikki_0..2.wav: kassakaapin rullan naksu (lukemien selaus pöytäkirjassa).
- sot_sarky_0..2.wav: kumea rusahdus, kun ajoneuvon ikkuna hajoaa.
- sot_ryske_0..2.wav: puun ja romun ryske iskemässä (katkeava puu, pirstoutuva maali, sirpaleet panssariin).
- sot_kolahdus_0..1.wav: kranaatti kolahtaa käteen / laatikkoon.
- sot_pilli.wav: sotilaan pilli (rike, huuti).
- sot_radio_0..1.wav: radion rasahdus ja kohina (tulenjohdon ilmoitus).
- sot_virveli.wav: virvelirummun pärinä, bassorumpu ja symbaali (mitali, hyvä tulos).
- sot_tappio.wav: kolme raskasta, vaimeaa rummunlyöntiä (huono tulos).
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


def kaistapaasto(x, f_ala, f_yla):
    return alipaasto(ylipaasto(x, f_ala), f_yla)


def valuu(rng):
    """Kranaatti liukuu putkeen: kahina, jonka sävel laskee ja voimistuu, ja hiljainen metallinen vinkaisu."""
    kesto = 0.42
    n = int(kesto * SR)
    x = hiljaisuus(kesto + 0.05)
    # Kahina paloina: jokaisella palalla oma kaista, kaista laskee 3,2 kHz -> 700 Hz.
    pala = int(0.02 * SR)
    kh = kohina(n + pala, rng)
    for i0 in range(0, n, pala // 2):
        t = i0 / n
        fc = 3200 * (1 - t) + 700 * t
        osa = kaistapaasto(kh[i0:i0 + pala], fc * 0.6, fc * 1.3)
        taso = (0.25 + 0.75 * t ** 1.5)
        ikkuna = [math.sin(math.pi * j / pala) for j in range(len(osa))]
        lisaa(x, [v * w * taso for v, w in zip(osa, ikkuna)], i0 / SR, 1.0)
    # Hankauksen vinkaisu: laskeva sini hiljaa.
    vinkaisu = pyyhkaisy(n, rng.uniform(1900, 2200), rng.uniform(900, 1100), 0.2, 0.3)
    lisaa(x, [v * min(1.0, i / (0.05 * SR)) for i, v in enumerate(vinkaisu)], 0.0, 0.06)
    return x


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


def naksu(rng):
    """Kaksi metallista naksahdusta peräkkäin kuin varmistimen tai lukon napsahdus."""
    x = hiljaisuus(0.12)
    for alku, taso in ((0.0, 1.0), (rng.uniform(0.025, 0.035), 0.6)):
        n = int(0.01 * SR)
        lisaa(x, [v * e for v, e in zip(ylipaasto(kohina(n, rng), 2500), verho(n, 0.0003, 0.0015))], alku, taso)
        lisaa(x, pyyhkaisy(int(0.05 * SR), rng.uniform(2900, 3400), rng.uniform(2700, 3000), 1.0, 0.012), alku, 0.25 * taso)
    return x


def tikki(rng):
    """Kassakaapin rulla: salpa putoaa hampaaseen (kuiva naksu) ja pieni jälkinapsahdus; ei jää soimaan."""
    x = hiljaisuus(0.1)
    n = int(0.02 * SR)
    for alku, taso in ((0.0, 1.0), (rng.uniform(0.009, 0.012), 0.35)):
        lisaa(x, [v * e for v, e in zip(kaistapaasto(kohina(n, rng), 1200, 3800), verho(n, 0.0002, 0.0009))], alku, taso)
        f = rng.uniform(1700, 1900)
        lisaa(x, pyyhkaisy(n, f, f, 1.0, 0.0025), alku, 0.35 * taso)
    f = rng.uniform(420, 480)  # kaapin oven kumea runko
    lisaa(x, pyyhkaisy(int(0.04 * SR), f, f, 1.0, 0.007), 0.0, 0.3)
    return x


def sarky(rng):
    """Ikkuna hajoaa kumeasti: tömähdys ja rusahtavia murusia, ei helinää."""
    x = hiljaisuus(0.45)
    n = int(0.15 * SR)
    lisaa(x, pyyhkaisy(n, 170, 70, 0.03, 0.05), 0.0, 0.8)
    r = int(0.025 * SR)
    for i in range(28):
        alku = 0.0 if i == 0 else rng.random() ** 2 * 0.3
        murska = kaistapaasto(kaistapaasto(kohina(r, rng), 250, 1400), 250, 1400)
        lisaa(x, [v * e for v, e in zip(murska, verho(r, 0.0005, 0.005))], alku, rng.uniform(1.0, 2.5) * math.exp(-alku / 0.12))
    return x


def ryske(rng):
    """Iskemän pirstomat puut ja esineet: tömähdys ja harveneva rasahtelu. Pelkkää kohinaa, joten mikään ei soi."""
    x = hiljaisuus(0.5)
    n = int(0.12 * SR)
    lisaa(x, [v * e for v, e in zip(alipaasto(alipaasto(kohina(n, rng), 300), 300), verho(n, 0.002, 0.04))], 0.0, 6.0)
    r = int(0.02 * SR)
    for i in range(22):
        alku = 0.0 if i == 0 else rng.random() ** 1.6 * 0.35
        sale = kaistapaasto(kohina(r, rng), 350, rng.uniform(1500, 2800))
        lisaa(x, [v * e for v, e in zip(sale, verho(r, 0.0003, rng.uniform(0.002, 0.006)))], alku,
              rng.uniform(0.7, 1.6) * math.exp(-alku / 0.14))
    return x


def kolahdus(rng):
    """Raskas metallinen kolahdus: matala sointi ja tylppä isku."""
    n = int(0.35 * SR)
    x = hiljaisuus(0.35)
    lisaa(x, [v * e for v, e in zip(alipaasto(kohina(n, rng), 1200), verho(n, 0.001, 0.02))], 0.0, 1.0)
    for f, taso in ((rng.uniform(210, 240), 0.5), (rng.uniform(560, 620), 0.25), (rng.uniform(1300, 1450), 0.1)):
        lisaa(x, pyyhkaisy(n, f, f, 1.0, 0.07), 0.0, taso)
    return x


def pilli(rng):
    """Sotilaan pilli: kirkas vihellys, jossa herne pärisee (taajuusmodulaatio ~30 Hz)."""
    kesto = 0.75
    n = int(kesto * SR)
    out, vaihe = [], 0.0
    for i in range(n):
        t = i / SR
        f = 2900 + 160 * math.sin(2 * math.pi * 31 * t)
        vaihe += 2 * math.pi * f / SR
        verh = min(1.0, t / 0.02) * min(1.0, (kesto - t) / 0.06)
        out.append((math.sin(vaihe) + 0.25 * math.sin(2 * vaihe)) * verh)
    sihina = [v * 0.12 for v in kaistapaasto(kohina(n, rng), 2000, 6000)]
    return [a + b for a, b in zip(out, sihina)]


def radio(rng):
    """Radion avaus: rasahdus, kaistarajattu kohina ja loppunaksu."""
    kesto = 0.45
    n = int(kesto * SR)
    x = hiljaisuus(kesto)
    k = kaistapaasto(kohina(n, rng), 400, 3000)
    for i in range(n):
        t = i / SR
        x[i] += k[i] * (0.5 + 0.5 * (rng.random() < 0.85)) * min(1.0, t / 0.01) * min(1.0, (kesto - t) / 0.05) * 0.6
    for alku in (0.0, kesto - 0.03):
        m = int(0.008 * SR)
        lisaa(x, [v * e for v, e in zip(kohina(m, rng), verho(m, 0.0002, 0.002))], alku, 1.0)
    return x


def rumpuisku(rng, f0, f1, vaim, kohinaa, kohinan_fc):
    n = int((vaim * 6) * SR)
    x = pyyhkaisy(n, f0, f1, 0.03, vaim)
    lisaa(x, [v * e for v, e in zip(kaistapaasto(kohina(n, rng), 200, kohinan_fc), verho(n, 0.0005, vaim * 0.6))], 0.0, kohinaa)
    return x


def virveli(rng):
    """Virvelin pärinä, joka voimistuu, ja loppuun bassorumpu ja symbaali."""
    kesto = 2.6
    x = hiljaisuus(kesto)
    t, vali = 0.0, 0.045
    while t < 1.5:
        taso = 0.25 + 0.6 * (t / 1.5) ** 1.5
        lisaa(x, rumpuisku(rng, 330, 190, 0.03, 1.4, 6000), t, taso * rng.uniform(0.85, 1.0))
        t += vali * rng.uniform(0.9, 1.1)
    lisaa(x, rumpuisku(rng, 120, 50, 0.18, 0.4, 900), 1.55, 1.6)  # bassorumpu
    lisaa(x, rumpuisku(rng, 330, 190, 0.05, 1.5, 6000), 1.55, 1.0)
    n = int(1.0 * SR)
    lisaa(x, [v * e for v, e in zip(ylipaasto(kohina(n, rng), 4000), verho(n, 0.002, 0.35))], 1.55, 0.7)  # symbaali
    return x


def tappio(rng):
    """Kolme raskasta, vaimeaa rummunlyöntiä hitaasti (kuin hautajaismarssin alku)."""
    x = hiljaisuus(2.6)
    for i, taso in enumerate((1.0, 0.85, 1.1)):
        lisaa(x, rumpuisku(rng, 95, 45, 0.22, 0.5, 700), i * 0.75, taso)
    return alipaasto(x, 1500)


def main():
    for i in range(3):
        rng = random.Random(1000 + i)
        kirjoita("krh_lahto_%d.wav" % i, lahto(rng))
        rng = random.Random(4000 + i)
        kirjoita("krh_valuu_%d.wav" % i, valuu(rng))
        rng = random.Random(2000 + i)
        kirjoita("krh_rajahdys_%d.wav" % i, rajahdys(rng))
        rng = random.Random(3000 + i)
        kirjoita("krh_kaukaa_%d.wav" % i, kaukaa(rng))


def sotilasaanet():
    for i in range(3):
        kirjoita("sot_naksu_%d.wav" % i, naksu(random.Random(5000 + i)))
    for i in range(3):
        kirjoita("sot_tikki_%d.wav" % i, tikki(random.Random(5600 + i)))
        kirjoita("sot_sarky_%d.wav" % i, sarky(random.Random(5700 + i)))
        kirjoita("sot_ryske_%d.wav" % i, ryske(random.Random(5800 + i)))
    for i in range(2):
        kirjoita("sot_kolahdus_%d.wav" % i, kolahdus(random.Random(5100 + i)))
        kirjoita("sot_radio_%d.wav" % i, radio(random.Random(5200 + i)))
    kirjoita("sot_pilli.wav", pilli(random.Random(5300)))
    kirjoita("sot_virveli.wav", virveli(random.Random(5400)))
    kirjoita("sot_tappio.wav", tappio(random.Random(5500)))


if __name__ == "__main__":
    main()
    sotilasaanet()
