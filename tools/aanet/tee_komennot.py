#!/usr/bin/env python3
"""Heitinryhmän puhe (assets/sounds/komennot/): puhemalli VoxCPM2 (Apache 2.0, OpenBMB). Ääntäminen tulee suomalaisesta
malliäänestä: Piperin fi_FI-harri (aineisto CC0) sanoo mallilauseen, ja jokainen puhuja saa siitä oman korkeutensa ja äänen
kokonsa (PUHUJAT, tools/aanet/puhujat/). Puhetapa on rauhallinen, jämäkkä ja nopea: ei huutoa, joten huutomerkit luetaan
pisteinä.

    ~/voxcpm/bin/python tools/aanet/tee_komennot.py <otot-kansio> [puhuja/avain ...]

PARANNA=0.17 tekee uudelleen vain rivit, joiden virhe (otot-kansion laatu.json) on sitä suurempi, ja vaihtaa äänitteen
vain, jos uusi otto on selvempi (SIEMEN vaihtaa ottoja).

Asennus ja apufunktiot: normipaiva-vaala tools/aanet/nayttele.py. Valmiit tiedostot ohitetaan (nimettynä tehdään
uudelleen). Jokaisesta rivistä tehdään enintään OTOT ottoa, ja suomen puheentunnistus valitsee selvimmän. Hiljaisuudet
leikataan pois ja hidas otto kiristetään komentotempoon, jotta osista koottu luku kuulostaa yhdeltä käskyltä.
"""
import json
import os
import subprocess
import sys

TAALLA = os.path.dirname(os.path.abspath(__file__))
NORMI = os.environ.get("NORMI", os.path.expanduser("~/workspace/normipaiva-vaala/tools/aanet"))
ULOS = os.environ.get("ULOS") or os.path.join(TAALLA, "..", "..", "assets", "sounds", "komennot")
MALLIT = os.path.join(TAALLA, "puhujat")
OTOT = int(os.environ.get("OTOT", 5))
PARANNA = float(os.environ.get("PARANNA", 0))
TASO = 0.115  # puheen tehollisarvo (noin -19 dB)

PERUS = "calm, firm and brisk, normal speaking volume, no shouting, native Finnish pronunciation, first syllable stress"
KASKY = PERUS + ", short military command, falling intonation"
KESKEN = PERUS + ", first part of a longer command, unfinished"
ILMOITUS = PERUS + ", matter-of-fact report"
PUHE = PERUS + ", clear instruction to a squad"
TEMPO = {KASKY: 16.5, KESKEN: 17.0, ILMOITUS: 16.5, PUHE: 16.0}  # tavoite merkkeinä sekunnissa

# puhuja -> malliäänen korkeus Harriin nähden (samalla äänen koko: pienempi = isompi mies)
PUHUJAT = {"johtaja": 1.0, "suuntaaja": 1.10, "apusuuntaaja": 1.05, "lataaja": 0.92, "laskija": 1.14, "valvoja": 0.95,
           "tulenjohto": 1.07}
RADIO = "highpass=f=380,highpass=f=380,lowpass=f=3300,lowpass=f=3300,"  # tulenjohto puhuu radiolla
MALLILAUSE = ("Ryhmä valmiina. Aloitetaan harjoitus ja toimitaan rauhallisesti. "
              "Kaikki tarkistavat varusteensa ennen lähtöä.")
HARRI = os.environ.get("HARRI", "fi_FI-harri-medium.onnx")  # huggingface.co/rhasspy/piper-voices
PIPER = os.environ.get("PIPER", "python3")  # python, jossa on piper-tts

ONES = ["nolla", "yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän"]


def avain(teksti):
    """Sama sääntö kuin komennot.gd avain()."""
    t = teksti.lower().replace("ä", "a").replace("ö", "o")
    return "_".join("".join(c if c.isalpha() else " " for c in t).split())


def luku(n):
    """Lukusana 1–999."""
    h, t = n // 100, n % 100
    s = "" if h == 0 else "sata" if h == 1 else ONES[h] + "sataa"
    if t == 10:
        s += "kymmenen"
    elif 10 < t < 20:
        s += ONES[t - 10] + "toista"
    elif t >= 20:
        s += ONES[t // 10] + "kymmentä" + (ONES[t % 10] if t % 10 else "")
    elif t:
        s += ONES[t]
    return s


# Hyvin lyhyt sana onnistuu parhaiten lauseen lopussa: sanotaan koko lause, ja otetaan tauon jälkeinen osa.
KEHYS = {"Tulta!": "Huomio, tulta!", "Toinen,": "Seuraava panos, toinen.", "Jatka,": "Korjaus on, jatka.",
         "Lyhennä,": "Korjaus on, lyhennä.", "Vasemmalle,": "Korjaus on, vasemmalle."}

PANOKSET = ["Nollas", "Ensimmäinen", "Toinen", "Kolmas", "Neljäs", "Viides"]
KERRAT = ["Kerran", "Kaksi kertaa", "Kolme kertaa", "Neljä kertaa", "Viisi kertaa"]
AMMUNTA = [k + v for k in KERRAT for v in [" ampukaa!", " lataa!"]] + ["Isku, ampukaa!", "Este, ampukaa!", "Peite, ampukaa!", "Ryöppy, ampukaa!"]



def rivit():
    """Heittimenjohtajan komento-osat, harjoituksen johtajan käskyt, laskijan ampuma-arvot ja tulenjohdon ilmoitukset:
    (puhuja, avain, teksti, ohje). Muut repliikit näkyvät vain puhekuplina."""
    yield "valvoja", avain("Heitinryhmä, asemaan!"), "Heitinryhmä, asemaan!", KASKY
    yield "valvoja", avain("Kovapanosammunta alkaa, suojatkaa kuulonne!"), "Kovapanosammunta alkaa, suojatkaa kuulonne!", PUHE
    for t in ["Tulikomentoja!", "Lataa!", "Huomio!", "Tulta!"] + ["%s!" % p for p in PANOKSET] + AMMUNTA:
        yield "johtaja", avain(t), t, KASKY
    for s in range(23, 38):  # sivu 23-00–37-99
        yield "johtaja", "sivu_%d" % s, luku(s).capitalize() + ",", KESKEN
    for h in range(2, 8):  # koro 200–750
        yield "johtaja", "sadat_%d" % h, luku(h * 100).capitalize() + ",", KESKEN
        yield "johtaja", "tasan_%d" % h, luku(h * 100).capitalize() + "!", KASKY
    for n in range(1, 100):  # koron loppuosa ja perussuunta (luku_1, luku_2)
        yield "johtaja", "luku_%d" % n, luku(n).capitalize() + "!", KASKY
    for p in range(100):  # sivun loppuosa numeroina
        yield "johtaja", "pari_%02d" % p, "%s %s!" % (ONES[p // 10].capitalize(), ONES[p % 10]), KASKY
    for t in ["Tulo,", "Yhteislaukaus,"]:
        yield "valvoja", avain(t), t, KESKEN
    for t in AMMUNTA:
        yield "valvoja", avain(t), t, KASKY
    for p in range(60):  # tuloajan kellonaika
        yield "valvoja", "pari_%02d" % p, "%s %s," % (ONES[p // 10].capitalize(), ONES[p % 10]), KESKEN
    yield from tulenjohto()
    yield from laskijan_arvot()


def tulenjohto():
    """Maalin koordinaatit numero kerrallaan ja NATO-aakkosin (suomalaisittain äännettynä) ja korjaus täysinä kymmeninä."""
    for a, t in [("vasemmalle", "Vasemmalle,"), ("oikealle", "Oikealle,"), ("jatka", "Jatka,"), ("lyhenna", "Lyhennä,"),
                 ("whiskey", "Viski,"), ("november_mike", "November maik,"), ("tuhat", "Tuhat,")]:
        yield "tulenjohto", a, t, KESKEN
    for t in ["Tulikomentoja!"] + [a for a in AMMUNTA if "lataa" not in a]:  # arvot eivät muutu
        yield "tulenjohto", avain(t), t, KASKY
    for n in range(10, 100, 10):
        yield "tulenjohto", "luku_%d" % n, luku(n).capitalize() + ".", ILMOITUS
    for h in range(1, 10):
        yield "tulenjohto", "sadat_%d" % h, luku(h * 100).capitalize() + ",", KESKEN
        yield "tulenjohto", "tasan_%d" % h, luku(h * 100).capitalize() + ".", ILMOITUS
    for p in range(100):
        yield "tulenjohto", "pari_%02d" % p, "%s %s," % (ONES[p // 10].capitalize(), ONES[p % 10]), KESKEN


def laskijan_arvot():
    """Ampuma-arvot heittimenjohtajalle: "Ensimmäinen – kaksi – kolmekymmentäyksi yksi nolla – viisisataakaksikymmentä"."""
    yield "laskija", "tulikomentoja", "Tulikomentoja!", KASKY  # arvot eivät muutu
    for t in PANOKSET:
        yield "laskija", avain(t), t + ",", KESKEN
    for s in range(23, 38):
        yield "laskija", "sivu_%d" % s, luku(s).capitalize() + ",", KESKEN
    for h in range(2, 8):
        yield "laskija", "sadat_%d" % h, luku(h * 100).capitalize() + ",", KESKEN
        yield "laskija", "tasan_%d" % h, luku(h * 100).capitalize() + ".", ILMOITUS
    for n in range(1, 100):  # luku_1 ja luku_2 ovat myös perussuunta
        yield "laskija", "luku_%d" % n, luku(n).capitalize() + ".", ILMOITUS
    for p in range(100):
        yield "laskija", "pari_%02d" % p, "%s %s," % (ONES[p // 10].capitalize(), ONES[p % 10]), KESKEN


def huudot(y, sr, np, tauko=9):
    """Peräkkäiset huudot erilleen taukojen kohdalta (tauko sadasosasekunteina)."""
    n = int(0.01 * sr)
    r = np.array([np.sqrt(np.mean(y[i:i + n] ** 2)) for i in range(0, len(y) - n, n)])
    aani = r > 0.06 * r.max()
    palat, alku, hiljaa = [], None, 0
    for i, a in enumerate(list(aani) + [False] * (tauko + 1)):
        if a:
            alku, hiljaa = i if alku is None else alku, 0
        elif alku is not None:
            hiljaa += 1
            if hiljaa >= tauko:
                if i - hiljaa - alku >= 12:
                    # viimeinen huuto loppuun asti: hiljainen loppu-k jäisi muuten pois (hiljaisuus rajataan myöhemmin)
                    palat.append(y[max(0, alku - 2) * n:len(y) if i >= len(aani) else (i - hiljaa + 5) * n])
                alku = None
    return palat or [y]


def malliaani(korkeus, dst):
    """Mallilause Harrin äänellä, korkeus ja äänen koko siirrettynä, kesto ennallaan. Johtajan malliääni on siirtämätön
    Harri, joten muut puhujat tehdään siitä ilman Piperiä."""
    raaka = os.path.join(MALLIT, "johtaja.flac")
    tee = not os.path.exists(raaka)
    if tee:
        raaka = dst + ".raaka.wav"
        subprocess.run([PIPER, "-m", "piper_tts", "-m", HARRI, "-f", raaka, "--length-scale", "0.9", "--noise-scale", "0.5",
                        "--noise-w-scale", "0.333", "--", MALLILAUSE], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raaka, "-af", "aresample=48000,asetrate=%d,aresample=48000,atempo=%.4f"
                    % (round(48000 * korkeus), 1.0 / korkeus), dst], check=True)
    if tee:
        os.remove(raaka)


def viimeistele(y, sr, teksti, ohje, dst, N, np, sf, tehoste=""):
    """Tiukka rajaus, komentotempo, kompressointi ja sama taso kaikille. Ogg Vorbis: alkuun ei jää mp3:n hiljaisuutta."""
    y = N.rajaa(np.asarray(y, dtype=np.float64), sr, 0.005, 0.03)
    tempo = min(1.25, max(1.0, len(y) / sr / max(0.3, len(N.siisti(teksti)) / TEMPO[ohje])))
    suodin = (tehoste + "atempo=%.3f,highpass=f=110,equalizer=f=2900:t=q:w=1:g=1.5,"
              "acompressor=threshold=-22dB:ratio=2:attack=8:release=90:makeup=2dB") % tempo
    d = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(sr), "-ac", "1", "-i", "-", "-af", suodin,
                        "-ar", "44100", "-f", "f32le", "-"], input=y.astype(np.float32).tobytes(), capture_output=True, check=True).stdout
    z = np.frombuffer(d, dtype=np.float32).astype(np.float64)
    puhe = np.abs(z) > 0.05 * np.abs(z).max()
    z = z * TASO / np.sqrt(np.mean(z[puhe] ** 2))
    yli = np.abs(z) > 0.6
    z[yli] = np.sign(z[yli]) * (0.6 + 0.28 * np.tanh((np.abs(z[yli]) - 0.6) / 0.28))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    sf.write(dst, z.astype(np.float32), 44100, format="OGG", subtype="VORBIS")
    return len(z) / 44100


def main():
    sys.path.insert(0, NORMI)
    import nayttele as N
    import numpy as np
    import soundfile as sf
    otot, vain = sys.argv[1], sys.argv[2:]
    os.makedirs(otot, exist_ok=True)
    os.makedirs(MALLIT, exist_ok=True)
    k = N.Kone()

    def paras(teksti, ohje, siemen, ref, riittaa, tempo):
        ehdokkaat = []
        for n in range(OTOT):
            if teksti in KEHYS:
                kaikki = k.puhu(ohje, KEHYS[teksti].replace("!", "."), siemen + n, ref)
                osa, kuultu = huudot(kaikki, k.sr, np, 16)[-1], k.kuule(kaikki)  # k ja t katkaisevat äänen jo 0,1 s
                s = len(N.rajaa(np.asarray(osa, dtype=np.float64), k.sr, 0.005, 0.03)) / k.sr
                virhe = N.cer(N.siisti(KEHYS[teksti]), N.siisti(kuultu)) + (0.0 if 0.05 * len(teksti) + 0.05 < s < 0.35 + 0.09 * len(teksti) else 1.0)
                ehdokkaat.append((virhe, osa, kuultu, s))
                if virhe <= riittaa:
                    break
                continue
            lyhyt = len(N.siisti(teksti)) <= 9
            kaikki = k.puhu(ohje, (" ".join([teksti] * 3) if lyhyt else teksti).replace("!", "."), siemen + n, ref)
            for y in huudot(kaikki, k.sr, np) if lyhyt else [kaikki]:  # lyhyt sana sanotaan kolmesti: selvin poimitaan
                s = len(N.rajaa(np.asarray(y, dtype=np.float64), k.sr, 0.005, 0.03)) / k.sr
                tahti = len(N.siisti(teksti)) / s
                hiljaa = np.zeros(int(0.3 * k.sr), dtype=np.float32)  # tunnistus tarvitsee hiljaisuutta sanan ympärille
                kuultu = k.kuule(np.concatenate([hiljaa, np.asarray(y, dtype=np.float32), hiljaa]))
                virhe = N.cer(N.siisti(teksti), N.siisti(kuultu))
                # liian hidas tai epäilyttävän nopea otto häviää yhtä selvälle
                sakko = 0.15 * max(0.0, tempo * 0.6 / tahti - 1.0) + 0.3 * max(0.0, tahti / 24.0 - 1.0)
                ehdokkaat.append((virhe + sakko, y, kuultu, s))
            if min(e[0] for e in ehdokkaat) <= riittaa:
                break
        return min(ehdokkaat, key=lambda e: e[0]) + (len(ehdokkaat),)

    for puhuja, korkeus in PUHUJAT.items():
        if not any(r[0] == puhuja for r in rivit()):
            continue
        ref = os.path.join(MALLIT, puhuja + ".flac")
        if not os.path.exists(ref):
            malliaani(korkeus, ref)
    laatutiedosto = os.path.join(otot, "laatu.json")
    laatu = json.load(open(laatutiedosto)) if os.path.exists(laatutiedosto) else {}
    for puhuja, a, teksti, ohje in rivit():
        nimi = puhuja + "/" + a
        dst = os.path.join(ULOS, "" if puhuja == "johtaja" else puhuja, a + ".ogg")
        if PARANNA > 0:
            if laatu.get(nimi, 0.0) <= PARANNA:
                continue
        elif (vain and nimi not in vain) or (not vain and os.path.exists(dst)):
            continue
        siemen = sum((i + 1) * ord(c) for i, c in enumerate(nimi)) + int(os.environ.get("SIEMEN", 0))
        v, y, kuultu, s, n = paras(teksti, ohje, siemen, os.path.join(MALLIT, puhuja + ".flac"), 0.06, TEMPO[ohje])
        if PARANNA > 0 and v >= laatu.get(nimi, 9.0):
            print("ENNALLAAN %s %.2f, uusi %.2f | %s" % (nimi, laatu[nimi], v, kuultu), flush=True)
            continue
        laatu[nimi] = round(v, 3)
        json.dump(laatu, open(laatutiedosto, "w"), indent=0, sort_keys=True)
        sf.write(os.path.join(otot, nimi.replace("/", "_") + ".wav"), y, k.sr)
        kesto = viimeistele(y, k.sr, teksti, ohje, dst, N, np, sf, RADIO if puhuja == "tulenjohto" else "")
        print("VALMIS %s virhe %.2f otot %d %.2f s -> %.2f s | %s | %s" % (nimi, v, n, s, kesto, teksti, kuultu), flush=True)


if __name__ == "__main__":
    main()
