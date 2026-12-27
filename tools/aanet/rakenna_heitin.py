#!/usr/bin/env python3
"""Heittimen äänet aidoista äänitteistä: krh_lahto_0..2 (81 mm:n L16-heittimen laukaus), sot_kolahdus_0..2 (kranaatti
laatikosta), sot_aisanlyonti_0..2 ja sot_naksu_0..2.

    python3 tools/aanet/rakenna_heitin.py <kansio>

<kansio>: mortar_jgsdf.webm = Wikimedia Commons "L16 81mm mortar fired by JGSDF soldiers during Orient Shield 2012,
-31 Oct. 2012 a.webm" (public domain), br/ = "75 CC0 breaking/falling/hit SFX" ja wm/ = "100 CC0 metal and wood SFX"
(opengameart.org) purettuina. Vaatii ffmpegin.
"""
import array
import glob
import os
import subprocess
import sys
import wave

SR = 22050
ULOS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")


def kirjoita(nimi, polku, alku=0.0, kesto=1.2):
    """Pätkä tiedostosta, lyhyet häivytykset päihin ja huippu 0,89."""
    raaka = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(alku), "-t", str(kesto), "-i", polku, "-vn", "-ac", "1",
                            "-ar", str(SR), "-f", "s16le", "-"], capture_output=True, check=True).stdout
    x = array.array("h", raaka)
    huippu = max(map(abs, x))
    nousu, lasku = int(0.01 * SR), int(0.08 * SR)
    y = array.array("h", [int(v / huippu * 29100 * min(1.0, i / nousu, (len(x) - i) / lasku)) for i, v in enumerate(x)])
    with wave.open(os.path.join(ULOS, nimi), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(y.tobytes())


def main():
    k = sys.argv[1]
    haku = lambda kuvio: sorted(glob.glob(os.path.join(k, kuvio), recursive=True))
    laukaukset = os.path.join(k, "mortar_jgsdf.webm")
    for i, (alku, kesto) in enumerate(((8.34, 0.32), (19.35, 1.4), (41.1, 0.5))):
        kirjoita("krh_lahto_%d.wav" % i, laukaukset, alku, kesto)
    for nimi, tiedostot in (("sot_kolahdus", haku("br/**/*wood_hit*")[:3]), ("sot_aisanlyonti", haku("wm/**/wood_slam_*")[:3]),
                            ("sot_naksu", haku("wm/**/lock_*")[:3] + haku("wm/**/metal_close*")[:1])):
        for i, f in enumerate(tiedostot):
            kirjoita("%s_%d.wav" % (nimi, i), f)


if __name__ == "__main__":
    main()
