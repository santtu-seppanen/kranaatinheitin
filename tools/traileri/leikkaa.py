#!/usr/bin/env python3
"""Trailerin leikkaus: kuvaaja.gd:n otokset ja MERKKI-rivit aikajanaksi, grafiikat ja musiikki päälle (ffmpeg).

    leikkaa.py aikajana <työkansio>          # laskee aikajanan (aikajana.json) otosten merkeistä
    leikkaa.py koosta <työkansio> <ulos.mp4> # leikkaa, lisää grafiikat ja miksaa äänet
"""
import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

FPS = 30
VARIT = ["-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv"]
# (otos, merkki, siirto merkistä s, kesto s, äänen taso[, nopeutus])
LEIKKEET = [
    ("maisema", "lento", 0.3, 6.6, 0.0),
    # 01 asemaanmeno
    ("asema", "juoksu", 0.5, 2.6, 1.0),
    ("asema", "vastin", 0.1, 1.9, 1.0),
    ("asema", "tuki", 0.5, 2.2, 1.0),
    ("asema", "putki", 0.0, 3.0, 1.0),
    ("asema", "seivas", 0.0, 1.8, 1.0),
    ("asema", "valmis", 1.6, 2.2, 0.8),
    # 02 laskenta
    ("laskenta", "laskija", 0.3, 2.7, 0.8),
    ("laskenta", "taso", 0.6, 5.6, 1.0),
    ("saa", "saasanoma", 1.4, 3.2, 1.0),
    ("laskenta", "korjausnelio", 0.4, 4.6, 1.0),
    # 03 johtaminen
    ("johto", "kirja", 0.6, 3.2, 1.0),
    ("johto", "1_johtaja", 0.0, 7.2, 1.0, 1.33),
    # 04 suuntaus
    ("johto", "1_suuntaaja", 0.0, 1.5, 1.0),
    ("suuntaus", "rummut", 0.1, 2.4, 1.0),
    ("suuntaus", "suuntaa", 0.2, 3.1, 1.0),
    ("suuntaus", "kuplat", 0.3, 3.1, 1.0),
    # 05 tulikomennot: kerran ampukaa
    ("johto", "1_valuu", -1.5, 2.8, 1.0),
    ("johto", "kiikari_iskemä", -0.9, 2.9, 1.0),
    ("johto", "korjaus", 0.6, 2.9, 1.0),
    # neljä kertaa ampukaa
    ("johto", "2_laukaus", -1.3, 1.9, 1.0),
    ("johto", "2_sarja", 0.6, 2.4, 1.0),
    ("johto", "teho_iskemä", -2.6, 7.6, 1.0),
    # isku
    ("isku", "ryhmittyy", 0.4, 2.3, 0.6),
    ("isku", "lataus", 0.6, 3.3, 1.0),
    ("isku", "sarja", 0.6, 2.4, 1.0),
    ("isku", "taivas", 4.2, 2.7, 1.0),
    ("isku", "iskemat1", 0.0, 5.6, 1.0),
    ("isku", "iskemat2", 0.0, 3.6, 1.0),
    # sulku
    ("sulku", "hyokkays", 0.1, 2.0, 0.6),
    ("sulku", "hyokkays2", 1.0, 3.0, 0.6),
    ("sulku", "sulku_iskemat", 0.0, 7.4, 1.0),
    ("maisema", "sankari", 0.2, 7.6, 0.0),
]
# (laji, leike, siirto leikkeen alusta, kesto, tekstit)
TEKSTIT = [
    ("alku", 0, 1.2, 4.9, {"otsikko": "KEVYT KRANAATINHEITIN", "ala": "Koulutussimulaatio MPK:n kurssille"}),
    ("luku", 1, 0.2, 3.9, {"nro": "01", "otsikko": "ASEMAANMENO", "ala": "Vastin, tuki ja putki paikalleen, kiinnityspiste eteen"}),
    ("luku", 7, 0.1, 2.5, {"nro": "02", "otsikko": "LASKENTA", "ala": "Tulenjohdon koordinaateista ampuma-arvoiksi"}),
    ("selite", 8, 0.3, 5.1, {"otsikko": "Neula maaliin, sivu ja koro mittarilta"}),
    ("selite", 9, 0.2, 2.9, {"otsikko": "Sääsanoma METB3: tuuli, lämpötila ja tiheys"}),
    ("selite", 10, 0.2, 4.2, {"otsikko": "Korjaus tulenjohdon suunnasta korjausneliöllä"}),
    ("luku", 11, 0.1, 3.0, {"nro": "03", "otsikko": "JOHTAMINEN", "ala": "Tulikomentopöytäkirja, selkeä komento ja toisto"}),
    ("luku", 13, 0.0, 2.2, {"nro": "04", "otsikko": "SUUNTAUS", "ala": "Arvot suuntaimeen, puoliväliin ja kuplat keskelle"}),
    ("luku", 17, 0.1, 2.6, {"nro": "05", "otsikko": "TULIKOMENNOT", "ala": "Eri komento, eri vaikutus kohteessa"}),
    ("komento", 18, 0.0, 2.8, {"otsikko": "KERRAN AMPUKAA!", "ala": "Haarukointi: tähystä iskemä ja korjaa"}),
    ("komento", 20, 0.0, 4.2, {"otsikko": "NELJÄ KERTAA AMPUKAA!", "ala": "Tehoammunta: sarja maaliin"}),
    ("komento", 24, 0.0, 5.5, {"otsikko": "ISKU, AMPUKAA!", "ala": "Kolme heitintä, 27 kranaattia niin nopeasti kuin pystytään"}),
    ("komento", 29, 0.1, 5.4, {"otsikko": "ESTE!", "ala": "Tuli etenevän vihollisen eteen, ajoissa"}),
    ("lopetus", 32, 0.4, 7.2, {}),
]

# Puhutut käskyt (puhe.py): (leike, siirto leikkeen alusta, rooli, teksti). "@tukom" ja "@maali" luetaan otoksen merkeistä.
PUHE = [
    (0, 5.3, "valvoja", "Heitinryhmä, asemaan!"),
    (2, 0.9, "ammusmies", "Vastin paikallaan!"),
    (3, 1.2, "suuntaaja", "Ota tuki!"),
    (4, 1.8, "lataaja", "Putki vastimessa ja tuessa!"),
    (5, 0.7, "johtaja", "Kiinnityspiste pystyssä!"),
    (8, 0.3, "tj", "@maali"),
    (10, 0.3, "tj", "@tukom"),
    (17, 0.15, "johtaja", "Huomio, tulta!"),
    (18, 1.4, "johtaja", "Lyhyt! Oikealle 15, jatka 70!"),
    (20, 0.0, "johtaja", "Neljä kertaa ampukaa!"),
    (21, 0.0, "lataaja", "Lataan neljä kertaa ensimmäisellä!"),
    (23, 0.6, "johtaja", "Tulikomentoja!"),
    (24, 0.0, "johtaja", "Isku! Ampukaa!"),
    (24, 1.6, "lataaja", "Lataan iskun ensimmäisellä!"),
    (25, 0.6, "johtaja", "Huomio, tulta!"),
    (29, 0.1, "johtaja", "Este! Kolme kertaa ampukaa!"),
    (30, 0.6, "johtaja", "Huomio, tulta!"),
    (31, 5.4, "johtaja", "Tuli seis! Tehtävä päättyi."),
]
PUHE_OTOKSESTA = [12, 16]  # näissä leikkeissä repliikit ja ajat tulevat pelistä


def merkit(tyo, otos):
    m = {}
    for rivi in (tyo / f"{otos}.log").read_text(errors="replace").splitlines():
        if rivi.startswith("MERKKI|"):
            _, t, nimi = rivi.split("|", 2)
            m.setdefault(nimi, float(t))
    return m


def repliikit(tyo, leikkeet):
    """Puhe aikajanalla: käsin sijoitetut ja otosten omat (MERKKI|aika|puhe|rooli|teksti)."""
    ulos = []
    for i, siirto, rooli, teksti in PUHE:
        l = leikkeet[i]
        if teksti.startswith("@"):
            avain = teksti[1:] + "|"
            teksti = next(n[len(avain):] for n in merkit(tyo, l["otos"]) if n.startswith(avain))
            if avain == "maali|":  # 35W NM 3517 1948: numerot yksitellen
                teksti = "Maali. " + ", ".join(" ".join(x) for x in teksti.split()[-2:])
            else:  # TUKOM V50 J60
                for a, b in (("O", "oikealle "), ("V", "vasempaan "), ("J", "jatka "), ("L", "lyhennä ")):
                    teksti = re.sub(rf"\b{a}(?=\d)", b, teksti)
                teksti = teksti.replace(" jatka", ", jatka").replace(" lyhennä", ", lyhennä")
        ulos.append({"t": l["alku"] + siirto, "rooli": rooli, "teksti": teksti})
    for i in PUHE_OTOKSESTA:
        l = leikkeet[i]
        for rivi in (tyo / f"{l['otos']}.log").read_text(errors="replace").splitlines():
            osat = rivi.split("|")
            if osat[0] == "MERKKI" and osat[2] == "puhe" and osat[3] != "valvoja" and l["a"] - 0.05 <= float(osat[1]) < l["a"] + l["n"] / FPS * l["nopeus"] - 0.3:
                ulos.append({"t": l["alku"] + (float(osat[1]) - l["a"]) / l["nopeus"], "rooli": osat[3], "teksti": osat[4].replace("VALMIS", "Heitin valmis")})  # pelkkä "valmis" jää synteesissä epäselväksi
    return ulos


def aikajana(tyo):
    kaikki = {o: merkit(tyo, o) for o in {l[0] for l in LEIKKEET}}
    t, leikkeet = 0.0, []
    for otos, merkki, siirto, kesto, taso, *loput in LEIKKEET:
        nopeus = loput[0] if loput else 1.0
        n = round(kesto * FPS)
        a = kaikki[otos][merkki] + siirto
        if a + kesto * nopeus > kaikki[otos]["loppu"] + 0.25:
            print(f"VAROITUS: {otos}/{merkki} loppuu kesken ({a + kesto:.1f} > {kaikki[otos]['loppu']:.1f})")
        leikkeet.append({"otos": otos, "merkki": merkki, "a": round(a * FPS) / FPS, "n": n, "taso": taso, "nopeus": nopeus, "alku": t})
        t += n / FPS
    tekstit = [{"laji": l, "alku": leikkeet[i]["alku"] + s, "loppu": leikkeet[i]["alku"] + s + k, **x} for l, i, s, k, x in TEKSTIT]
    j = {"kesto": t, "leikkeet": leikkeet, "tekstit": tekstit, "puhe": repliikit(tyo, leikkeet)}
    (tyo / "aikajana.json").write_text(json.dumps(j, ensure_ascii=False, indent=1))
    print(f"kesto {t:.1f} s")


def aja(*k):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *map(str, k)], check=True)


def koosta(tyo, ulos):
    j = json.loads((tyo / "aikajana.json").read_text())
    osat = tyo / "osat"
    osat.mkdir(exist_ok=True)

    def leike(i):
        l = j["leikkeet"][i]
        d = l["n"] / FPS
        # Varjot hieman auki ja lämpöä: metsän siimeksessä kasvot jäävät muuten tummiksi.
        aja("-ss", f"{l['a']:.4f}", "-t", f"{d * l['nopeus'] + 0.2:.4f}", "-i", tyo / f"{l['otos']}.avi", "-frames:v", l["n"], "-t", f"{d:.4f}",
            "-vf", f"setpts=PTS/{l['nopeus']},fps={FPS},scale=1920:1080:in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,eq=gamma=1.10:contrast=1.04:saturation=1.04",
            "-af", f"atempo={l['nopeus']},volume={l['taso']},apad=whole_dur={d:.4f},afade=t=in:d=0.03,afade=t=out:st={d - 0.06:.4f}:d=0.06",
            "-c:v", "libx264", "-crf", 14, "-preset", "veryfast", *VARIT, "-c:a", "pcm_s16le", "-ar", 48000, "-ac", 2,
            osat / f"{i:02d}.mkv")

    with ThreadPoolExecutor(4) as p:
        list(p.map(leike, range(len(j["leikkeet"]))))
    (osat / "lista.txt").write_text("".join(f"file '{i:02d}.mkv'\n" for i in range(len(j["leikkeet"]))))
    k = j["kesto"]
    aja("-f", "concat", "-safe", 0, "-i", osat / "lista.txt", "-framerate", FPS, "-i", tyo / "grafiikat" / "%05d.png",
        "-i", tyo / "musiikki.wav", "-i", tyo / "puhe.wav", "-filter_complex",
        # Godotin ruudut ovat alfalla esikerrottuja; overlayn oma premultiplied-tila tummentaa kuvan 16 sävyä.
        "[1:v]format=gbrap,unpremultiply=inplace=1,scale=out_color_matrix=bt709:out_range=tv,format=yuva420p[g];"
        "[0:v][g]overlay=format=yuv420,fade=t=in:d=0.8,format=yuv420p[v];"
        # Puhe on aina päällimmäisenä: se väistättää musiikin ja vähän tehosteita, tehosteet väistättävät musiikkia.
        "[3:a]volume=1.0,asplit=3[p][pa][pb];[0:a]volume=1.35[e0];"
        "[e0][pa]sidechaincompress=threshold=0.03:ratio=3:attack=5:release=250,asplit[e][ea];"
        "[2:a]volume=0.62[m0];[m0][pb]sidechaincompress=threshold=0.025:ratio=4:attack=10:release=320[m1];"
        "[m1][ea]sidechaincompress=threshold=0.12:ratio=2.5:attack=5:release=380[m];"
        f"[p][e][m]amix=inputs=3:normalize=0,acompressor=threshold=0.4:ratio=2:attack=20:release=200,"
        f"loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,alimiter=limit=0.8:level=0,afade=t=out:st={k - 1.2}:d=1.2[ulos]",
        "-map", "[v]", "-map", "[ulos]", "-t", f"{k:.3f}", "-c:v", "libx264", "-crf", 22, "-preset", "medium", "-maxrate", "9M", "-bufsize", "18M", *VARIT,
        "-c:a", "aac", "-b:a", "192k", "-ar", 48000, "-movflags", "+faststart", ulos)


if __name__ == "__main__":
    tyo = Path(sys.argv[2])
    aikajana(tyo) if sys.argv[1] == "aikajana" else koosta(tyo, sys.argv[3])
