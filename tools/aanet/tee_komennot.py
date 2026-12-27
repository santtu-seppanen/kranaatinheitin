#!/usr/bin/env python3
"""Heitinryhmän puhutut tulitoiminnan repliikit (assets/sounds/komennot/): Chatterbox-puhemalli (MIT, Resemble AI), malliäänenä Normipäivän
näytelty poliisin ääni (normipaiva-vaala tools/aanet/nayttelijat/poliisi.flac, tehty sanallisesta kuvauksesta, ei oikea
ihminen). Asennus kuten normipaiva-vaala tools/aanet/puheaani.py:ssä.

    ~/chatterbox/bin/python tools/aanet/tee_komennot.py <otot-kansio> [avain ...]

Valmiit tiedostot ohitetaan (avaimen kanssa tehdään uudelleen). Jokaisesta rivistä tehdään enintään OTOT ottoa, ja
suomen puheentunnistus valitsee selvimmän. Luvut kootaan pelissä lukusanoista (komennot.gd).
"""
import os
import sys

TAALLA = os.path.dirname(os.path.abspath(__file__))
NORMI = os.path.abspath(os.path.join(TAALLA, "..", "..", "..", "normipaiva-vaala", "tools", "aanet"))
sys.path.insert(0, NORMI)
import nayttele as N  # noqa: E402

ULOS = os.path.join(TAALLA, "..", "..", "assets", "sounds", "komennot")
REF = "poliisi"  # johtaja; muilla puhujilla oma malliääni ja alikansio (muut)
KASKY = (0.9, 0.35)  # (exaggeration, cfg_weight): huudettu komento
LUKU = (0.7, 0.45)
PUHE = (0.55, 0.5)
OTOT, RIITTAA = int(os.environ.get("OTOT", 5)), 0.08
# Malli jättää lyhyiden sanojen perään välillä hälyä tai mutinaa: pituuden yläraja sekunteina merkkiä kohden.
RAJA = lambda teksti: 0.8 + len(teksti) / 10.0


def avain(teksti):
    """Sama sääntö kuin komennot.gd avain()."""
    t = teksti.lower().replace("ä", "a").replace("ö", "o")
    return "_".join("".join(c if c.isalpha() else " " for c in t).split())


def lukusanat():
    ykkoset = ["yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän"]
    luvut = ["nolla"] + ykkoset + ["kymmenen", "sata", "tuhat"]
    luvut += [y + "toista" for y in ykkoset]
    luvut += [y + "kymmentä" for y in ykkoset[1:]] + [y + "sataa" for y in ykkoset[1:]]
    return [s.capitalize() + "." for s in luvut]


KERRAT = ["Kerran", "Kaksi kertaa", "Kolme kertaa", "Neljä kertaa", "Viisi kertaa"]
PANOKSET = [j + " panos!" for j in ["Nollas", "Ensimmäinen", "Toinen", "Kolmas", "Neljäs", "Viides"]]
AMMUNTA = [k + v for k in KERRAT for v in [" ampukaa!", " lataa!"]] + ["Isku, ampukaa!"]
PANOKSELLA = ["nollannella", "ensimmäisellä", "toisella", "kolmannella", "neljännellä", "viidennellä"]
LOPUT = ["Tuli seis, tehtävä päättyi.", "Maali on tuhottu.", "Maali on pelästytetty, jos ei muuta.", "Maalissa! Nyt isku!",
         "Tuli seis!", "Hyökkäys torjuttu, loput perääntyvät.", "Vihollinen pääsi läpi esteestä.",
         "Kranaatit loppuivat, este ei pitänyt."]
HAH = ["Häh?", "Ei se mee noin."] + ["Ensin %s." % s for s in
       ["varoitus", "ammus ja panos", "sivuttaissuunta", "koro", "ampumiskomento", "tulta"]]


def johtaja():
    for s in lukusanat():
        yield s, LUKU
    kaskyt = ["Tulikomentoja!", "Huomio, tulta!", "Huomio!", "Tulta!", "Isku, am!"] + PANOKSET + AMMUNTA
    for kuka in ["Ensimmäinen", "Toinen"]:
        kaskyt += ["%s ampunut %s!" % (kuka, m) for m in [k.lower() for k in KERRAT] + ["iskun"]]
    kaskyt += ["Vihollinen %s kohdalla!" % m for m in ["ison männyn", "ison kiven", "ison kelopuun"]]
    for s in kaskyt + ["Metriä.", "Koro.", "Peruslukemilla suuntaa!"]:
        yield s, KASKY
    for s in LOPUT + ["Maalissa! Tehoammunta tulee.", "Ei täsmää! Suunnataan uudestaan.", "Kuuluuko siellä?", "Toista.", "Ootappa, ollaan vielä kesken."]:
        yield s, PUHE


def muut():
    """puhuja (alikansio ja komennot.gd AANET) -> (malliääni, [(teksti, tyyli)])"""
    luvut = [(s, LUKU) for s in lukusanat()]
    k = lambda rivit: [(s, KASKY) for s in rivit]
    p = lambda rivit: [(s, PUHE) for s in rivit]
    lataan = ["Lataan %s %s!" % (m.lower(), n) for m in KERRAT for n in PANOKSELLA]
    lataan += ["Lataan iskun %s!" % n for n in PANOKSELLA]
    return {
        "suuntaaja": ("sivikki-timo", luvut + k(["Tulikomentoja!", "Valmis!", "Koro.", "Peruslukemilla suuntaa!"])
                      + p(HAH + ["Tasaus heitti suuntausta, suunnataan uudelleen."])),
        "lataaja": ("esa", k(lataan) + p(HAH + ["Millä panoksella?", "Panosta ei oo käsketty.", "Ei oo vielä suulla!",
                                                 "Odota joukkueenjohtajan huomio!"])),
        "ammusmies": ("masa", k(PANOKSET)),
        "laskija": ("joni", luvut + k(["Panos.", "Sivu.", "Koro.", "Huomio!", "Tulta!"])),
        "valvoja": ("pekka", k(["Huomio!", "Tulta!", "Este.", "Tuloaika.", "Yhteislaukaus."] + AMMUNTA)
                    + p(LOPUT + ["Maalissa! Tehoammunta tulee.", "Maalissa! Nyt tehoammunta: loput kranaatit maaliin.",
                                 "Jatketaan tehoammuntaa, loput kranaatit maaliin.",
                                 "Kovapanosammunta alkaa, suojatkaa kuulonne!"])),
    }


def kaikki():
    """(alikansio, teksti, tyyli, malliääni)"""
    for teksti, tyyli in johtaja():
        yield "", teksti, tyyli, REF
    yield "", "Heitinryhmä, asemaan!", KASKY, "pekka"  # asemaanajon ainoa puhe (asemaanajo.gd)
    for puhuja, (ref, rivit) in muut().items():
        for teksti, tyyli in rivit:
            yield puhuja, teksti, tyyli, ref


def main():
    import librosa
    import numpy as np
    import soundfile as sf
    import torch
    from chatterbox.mtl_tts import ChatterboxMultilingualTTS
    from transformers import Wav2Vec2ForCTC, Wav2Vec2Processor
    otot, vain = sys.argv[1], sys.argv[2:]
    os.makedirs(otot, exist_ok=True)
    lataa = torch.load  # mallitiedostot on tallennettu CUDA-laitteelta
    torch.load = lambda *x, **k: lataa(*x, **{**k, "map_location": "cpu"})
    m = ChatterboxMultilingualTTS.from_pretrained(device=torch.device("mps"))
    proc, asr = Wav2Vec2Processor.from_pretrained(N.ASR), Wav2Vec2ForCTC.from_pretrained(N.ASR).eval()
    for kansio, teksti, (ex, cfg), ref in kaikki():
        a = avain(teksti)
        os.makedirs(os.path.join(ULOS, kansio), exist_ok=True)
        dst = os.path.join(ULOS, kansio, a + ".mp3")
        if (vain and a not in vain) or (not vain and os.path.exists(dst)):
            continue
        ehdokkaat = []
        for n in range(OTOT):
            torch.manual_seed(sum(map(ord, kansio + a)) + n + int(os.environ.get("SIEMEN", 0)))
            y = m.generate(teksti, language_id="fi", audio_prompt_path=os.path.join(N.REFS, ref + ".flac"), exaggeration=ex, cfg_weight=cfg).squeeze().numpy()
            sf.write(os.path.join(otot, "%s%s_%d.wav" % (kansio, a, n)), y, m.sr)
            with torch.no_grad():
                ids = asr(proc(librosa.resample(y, orig_sr=m.sr, target_sr=16000), sampling_rate=16000,
                               return_tensors="pt").input_values).logits.argmax(-1)
            kuultu = proc.batch_decode(ids)[0]
            s = len(N.rajaa(np.asarray(y, dtype=np.float64), m.sr)) / m.sr
            r = {"cer": N.cer(N.siisti(teksti), N.siisti(kuultu)) + max(0.0, s - RAJA(teksti)), "s": s, "teksti": teksti, "y": np.asarray(y)}
            ehdokkaat.append(r)
            if r["cer"] <= RIITTAA:
                break
        paras = min(ehdokkaat, key=N.pisteet)
        N.vie_mp3(paras["y"], m.sr, dst)
        print("VALMIS %s/%s virhe %.2f %.1f s" % (kansio, a, paras["cer"], paras["s"]), flush=True)


if __name__ == "__main__":
    main()
