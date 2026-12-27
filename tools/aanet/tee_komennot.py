#!/usr/bin/env python3
"""Johtajan puhutut komennot ja asemaanajon repliikit (assets/sounds/komennot/): Chatterbox-puhemalli (MIT, Resemble AI), malliäänenä Normipäivän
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
REF = "poliisi"  # johtaja; muilla asemaanajon puhujilla oma malliääni (ASEMA)
# Asemaanajon repliikit (asemaanajo.gd): malliääni -> repliikit.
ASEMA = {
    "pekka": ["Heitinryhmä, asemaan!"],  # harjoituksen johtaja
    "poliisi": ["Vastin tähän!", "Vien kiinnityspisteen!", "Siinä!", "Kiinnityspiste pystyssä!"],  # heittimen johtaja
    "masa": ["Selvä, tähän!"],  # panostaja
    "joni": ["Vastin paikallaan!"],  # apusuuntaaja
    "sivikki-timo": ["Ota tuki!"],  # suuntaaja
    "esa": ["Putki vastimessa ja tuessa!"],  # lataaja
}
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


def rivit():
    ykkoset = ["yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän"]
    luvut = ["nolla"] + ykkoset + ["kymmenen", "sata", "tuhat"]
    luvut += [y + "toista" for y in ykkoset]
    luvut += [y + "kymmentä" for y in ykkoset[1:]] + [y + "sataa" for y in ykkoset[1:]]
    for s in luvut:
        yield s.capitalize() + ".", LUKU
    kaskyt = ["Tulikomentoja!", "Huomio, tulta!", "Huomio!", "Tulta!", "Isku, ampukaa!", "Isku, am!"]
    kaskyt += [j + " panos!" for j in ["Nollas", "Ensimmäinen", "Toinen", "Kolmas", "Neljäs", "Viides"]]
    for k in ["Kerran", "Kaksi kertaa", "Kolme kertaa", "Neljä kertaa", "Viisi kertaa"]:
        kaskyt += [k + " ampukaa!", k + " lataa!"]
    for kuka in ["Ensimmäinen", "Toinen"]:
        kaskyt += ["%s ampunut %s!" % (kuka, m) for m in ["kerran", "kaksi kertaa", "kolme kertaa", "neljä kertaa", "viisi kertaa", "iskun"]]
    for s in kaskyt:
        yield s, KASKY
    for s in ["Tuli seis, tehtävä päättyi.", "Maali on tuhottu.", "Maali on pelästytetty, jos ei muuta.", "Maalissa! Nyt isku!",
              "Maalissa! Tehoammunta tulee.", "Maali näkyy. Kohta tulee komento, ole valmiina.",
              "Joko? Ei se kranaatti siitä parane, että sitä katellaan.", "Kuuluuko siellä? Toista:"]:
        yield s, PUHE


def kaikki():
    """(teksti, tyyli, malliääni)"""
    for teksti, tyyli in rivit():
        yield teksti, tyyli, REF
    for ref, tekstit in ASEMA.items():
        for s in tekstit:
            yield s, KASKY, ref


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
    for teksti, (ex, cfg), ref in kaikki():
        a = avain(teksti)
        dst = os.path.join(ULOS, a + ".mp3")
        if (vain and a not in vain) or (not vain and os.path.exists(dst)):
            continue
        ehdokkaat = []
        for n in range(OTOT):
            torch.manual_seed(sum(map(ord, a)) + n + int(os.environ.get("SIEMEN", 0)))
            y = m.generate(teksti, language_id="fi", audio_prompt_path=os.path.join(N.REFS, ref + ".flac"), exaggeration=ex, cfg_weight=cfg).squeeze().numpy()
            sf.write(os.path.join(otot, "%s_%d.wav" % (a, n)), y, m.sr)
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
        print("VALMIS %s virhe %.2f %.1f s" % (a, paras["cer"], paras["s"]), flush=True)


if __name__ == "__main__":
    main()
