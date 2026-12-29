#!/usr/bin/env python3
"""Heitinryhmän puhe (assets/sounds/komennot/): puhemalli VoxCPM2 (Apache 2.0, OpenBMB). Jokaisella puhujalla on oma sotilasääni,
joka on tehty sanallisesta kuvauksesta (PUHUJAT, ei jäljittele oikeaa ihmistä) ja tallennettu malliääneksi
tools/aanet/puhujat/. Puhetapa annetaan ohjeena: käskyt huudetaan nopeasti ja terävästi.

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
ULOS = os.path.join(TAALLA, "..", "..", "assets", "sounds", "komennot")
MALLIT = os.path.join(TAALLA, "puhujat")
OTOT = int(os.environ.get("OTOT", 5))
PARANNA = float(os.environ.get("PARANNA", 0))
TASO = 0.115  # puheen tehollisarvo (noin -19 dB)

KASKY = "shouting a short military fire command across a field, fast, sharp and commanding, crisp consonants"
KESKEN = "calling out the first half of a military fire command, fast, loud and clear, voice stays up, unfinished"
ILMOITUS = "loud brisk military report to the squad leader, fast and clear, energetic"
PUHE = "speaking firmly and briskly to a military squad outdoors, clear articulation"
TEMPO = {KASKY: 14.0, KESKEN: 15.0, ILMOITUS: 14.0, PUHE: 14.0}  # tavoite merkkeinä sekunnissa

# puhuja -> (kuvaus, malliäänen lause)
PUHUJAT = {
    "johtaja": ("A Finnish army sergeant in his thirties, strong resonant baritone command voice, crisp, loud, energetic, very clear articulation",
                "Ryhmä, huomio! Asemaan mars! Tuli aukeaa minun käskystäni. Selvä, toimikaa!"),
    "suuntaaja": ("A Finnish army conscript, twenty years old, clear bright firm tenor voice, alert, brisk, loud and precise",
                  "Heitin suunnattu! Sivu kunnossa, koro kunnossa. Valmiina ampumaan!"),
    "apusuuntaaja": ("A Finnish army conscript, nineteen years old, slightly husky mid-range young male voice, quick, dry, loud and confident",
                     "Kuplat keskellä! Tuki pitävästi maassa. Kaikki kunnossa täällä!"),
    "lataaja": ("A Finnish army conscript in his twenties, deep powerful chesty voice, energetic, loud, fast and clear",
                "Kranaatti valmiina! Panos tarkastettu. Lataan heti käskystä!"),
    "laskija": ("A Finnish army corporal in his twenties, calm clear medium baritone, precise, brisk, loud enough to carry outdoors",
                "Arvot laskettu! Panos yksi, sivu kolmekymmentä nolla nolla. Tarkistettu!"),
    "valvoja": ("A Finnish army lieutenant in his forties, authoritative deep commanding voice, loud, brisk, very clear articulation",
                "Kovapanosammunta alkaa. Turvallisuus ennen kaikkea. Ryhmä, asemaan!"),
}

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


# Hyvin lyhyt huuto onnistuu parhaiten lauseen lopussa: sanotaan koko lause, ja otetaan tauon jälkeinen osa.
KEHYS = {"Tulta!": "Huomio, tulta!", "Este!": "Huomio, este!", "Isku, am!": "Huomio, isku am!", "Onko?": "Suuntaaja kysyy, onko?"}

KERRAT = ["Kerran", "Kaksi kertaa", "Kolme kertaa", "Neljä kertaa", "Viisi kertaa"]
AMMUNTA = [k + v for k in KERRAT for v in [" ampukaa!", " lataa!"]] + ["Isku, ampukaa!"]
LOPUT = ["Tuli seis, tehtävä päättyi.", "Maali on tuhottu.", "Maali on pelästytetty, jos ei muuta.", "Maalissa! Nyt isku!",
         "Tuli seis!", "Hyökkäys torjuttu, loput perääntyvät.", "Vihollinen pääsi läpi esteestä.",
         "Kranaatit loppuivat, este ei pitänyt."]
HAH = ["Ei se mee noin."] + ["Ensin %s." % s for s in ["varoitus", "ampumiskomento", "tulta"]]


def luvut():
    """Sivu 23-00–37-99 ja koro sekä etäisyys 100–999: (avain, teksti, ohje)."""
    for s in range(23, 38):
        yield "sivu_%d" % s, luku(s).capitalize() + ",", KESKEN
    for p in range(100):
        yield "pari_%02d" % p, "%s %s!" % (ONES[p // 10].capitalize(), ONES[p % 10]), KASKY
    for h in range(1, 10):
        yield "sadat_%d" % h, luku(h * 100).capitalize() + ",", KESKEN
        yield "tasan_%d" % h, luku(h * 100).capitalize() + "!", KASKY
    for n in range(1, 100):
        yield "luku_%d" % n, luku(n).capitalize() + "!", KASKY


def laskijan_arvot():
    """Laskijan ilmoitus heittimenjohtajalle: "Panos yksi, sivu kolmekymmentäyksi kaksi kuusi, koro viisisataakolme." """
    for p in range(6):
        yield "panos_%d" % p, "Panos %s," % ONES[p], KESKEN
    for s in range(23, 38):
        yield "sivu_%d" % s, "Sivu %s," % luku(s), KESKEN
    for p in range(100):
        yield "pari_%02d" % p, "%s %s," % (ONES[p // 10].capitalize(), ONES[p % 10]), KESKEN
    for h in range(2, 8):
        yield "koro_%d" % h, "Koro %s," % luku(h * 100), KESKEN
        yield "koro_tasan_%d" % h, "Koro %s." % luku(h * 100), ILMOITUS
    for n in range(1, 100):
        yield "luku_%d" % n, luku(n).capitalize() + ".", ILMOITUS


def rivit():
    """(puhuja, avain, teksti, ohje); tärkeimmät ensin."""
    def r(puhuja, tekstit, ohje):
        return [(puhuja, avain(t), t, ohje) for t in tekstit]
    lataan = ["Lataan %s!" % m.lower() for m in KERRAT] + ["Lataan iskun!"]
    ampunut = ["%s ampunut %s!" % (kuka, m) for kuka in ["Ensimmäinen", "Toinen"] for m in [k.lower() for k in KERRAT] + ["iskun"]]
    yield from r("johtaja", ["Tulikomentoja!", "Huomio!", "Tulta!", "Huomio, tulta!", "Isku, am!"] + AMMUNTA
                 + ["%s panos!" % p for p in ["Nollas", "Ensimmäinen", "Toinen", "Kolmas", "Neljäs", "Viides"]], KASKY)
    yield "johtaja", "peruslukemilla_suuntaa_koro", "Peruslukemilla suuntaa, kolmekymmentä nolla nolla, koro viisisataa!", KASKY
    yield from r("suuntaaja", ["Tulikomentoja!", "Valmis!", "Jalat oikealle!", "Jalat vasemmalle!", "Peruslukemilla suuntaa!"], KASKY)
    yield "suuntaaja", "onko", "Onko?", ILMOITUS
    yield "apusuuntaaja", "on", "On!", ILMOITUS
    yield "apusuuntaaja", "on_2", "On on!", ILMOITUS
    yield from r("lataaja", lataan, ILMOITUS)
    for a, t, o in luvut():
        yield "johtaja", a, t, o
    yield from r("johtaja", ampunut, ILMOITUS)
    yield from r("johtaja", ["Vihollinen %s kohdalla!" % m for m in ["ison männyn", "ison kiven", "ison kelopuun"]] + ["Metriä!"], KASKY)
    yield from r("johtaja", LOPUT + ["Maalissa! Tehoammunta tulee.", "Ei täsmää! Suunnataan uudestaan.", "Kuuluuko siellä?",
                                     "Ootappa, ollaan vielä kesken."], PUHE)
    yield from r("suuntaaja", HAH + ["Tasaus heitti suuntausta, suunnataan uudelleen.", "Oota, suuntaan vielä."], PUHE)
    yield from r("lataaja", HAH + ["Ei oo vielä suulla!", "Odota joukkueenjohtajan huomio!"], PUHE)
    yield from r("laskija", ["Huomio!", "Tulta!"], KASKY)
    for a, t, o in laskijan_arvot():
        yield "laskija", a, t, o
    yield from r("valvoja", ["Heitinryhmä, asemaan!", "Huomio!", "Tulta!", "Este!", "Tuloaika!", "Yhteislaukaus!"] + AMMUNTA, KASKY)
    yield from r("valvoja", LOPUT + ["Maalissa! Tehoammunta tulee.", "Maalissa! Nyt tehoammunta: loput kranaatit maaliin.",
                                     "Jatketaan tehoammuntaa, loput kranaatit maaliin.",
                                     "Kovapanosammunta alkaa, suojatkaa kuulonne!"], PUHE)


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
                    palat.append(y[max(0, alku - 2) * n:(i - hiljaa + 5) * n])
                alku = None
    return palat or [y]


def viimeistele(y, sr, teksti, ohje, dst, N, np, sf):
    """Tiukka rajaus, komentotempo, kompressointi ja sama taso kaikille. Ogg Vorbis: alkuun ei jää mp3:n hiljaisuutta."""
    y = N.rajaa(np.asarray(y, dtype=np.float64), sr, 0.005, 0.03)
    tempo = min(1.25, max(1.0, len(y) / sr / max(0.3, len(N.siisti(teksti)) / TEMPO[ohje])))
    suodin = ("atempo=%.3f,highpass=f=110,equalizer=f=2900:t=q:w=1:g=3,"
              "acompressor=threshold=-22dB:ratio=3:attack=4:release=70:makeup=4dB") % tempo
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
                kaikki = k.puhu(ohje, KEHYS[teksti], siemen + n, ref)
                osa, kuultu = huudot(kaikki, k.sr, np, 16)[-1], k.kuule(kaikki)  # k ja t katkaisevat äänen jo 0,1 s
                s = len(osa) / k.sr
                virhe = N.cer(N.siisti(KEHYS[teksti]), N.siisti(kuultu)) + (0.0 if 0.05 * len(teksti) + 0.05 < s < 0.35 + 0.09 * len(teksti) else 1.0)
                ehdokkaat.append((virhe, osa, kuultu, s))
                if virhe <= riittaa:
                    break
                continue
            lyhyt = len(N.siisti(teksti)) <= 9
            kaikki = k.puhu(ohje, " ".join([teksti] * 3) if lyhyt else teksti, siemen + n, ref)
            for y in huudot(kaikki, k.sr, np) if lyhyt else [kaikki]:  # lyhyt huuto sanotaan kolmesti: selvin poimitaan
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

    for puhuja, (kuvaus, lause) in PUHUJAT.items():
        ref = os.path.join(MALLIT, puhuja + ".flac")
        if not os.path.exists(ref):
            v, y, kuultu, s, n = paras(lause, kuvaus, 7000 + sum(map(ord, puhuja)), None, 0.02, 12.0)
            sf.write(ref, N.rajaa(np.asarray(y, dtype=np.float64), k.sr), k.sr)
            print("MALLI %s virhe %.2f %.1f s | %s" % (puhuja, v, s, kuultu), flush=True)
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
        kesto = viimeistele(y, k.sr, teksti, ohje, dst, N, np, sf)
        print("VALMIS %s virhe %.2f otot %d %.2f s -> %.2f s | %s | %s" % (nimi, v, n, s, kesto, teksti, kuultu), flush=True)


if __name__ == "__main__":
    main()
