#!/usr/bin/env python3
"""sot_ryske_0..2.wav (iskemän pirstomat puut ja esineet) aidoista CC0-äänitteistä: katkeava ja rasahtava puu.

    python3 tools/aanet/rakenna_ryske.py <kansio>

<kansio>: br/ = "75 CC0 breaking/falling/hit SFX" ja wm/ = "100 CC0 metal and wood SFX" (opengameart.org) purettuina.
Vaatii ffmpegin.
"""
import array
import glob
import os
import subprocess
import sys
import wave

SR = 22050
ULOS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")
LAHTEET = ("br/**/*wood_breaking_01.*", "br/**/*wood_breaking_02.*", "wm/**/wood_cracking_01.*")


def lue(polku):
    raaka = subprocess.run(["ffmpeg", "-v", "error", "-i", polku, "-ac", "1", "-ar", str(SR), "-f", "s16le", "-"],
                           capture_output=True, check=True).stdout
    return array.array("h", raaka)


def main():
    for i, kuvio in enumerate(LAHTEET):
        x = lue(sorted(glob.glob(os.path.join(sys.argv[1], kuvio), recursive=True))[0])
        huippu = max(map(abs, x))
        alku = next(k for k, v in enumerate(x) if abs(v) > huippu * 0.08)
        x = x[max(0, alku - 40):alku + int(0.9 * SR)]
        loppu = int(0.12 * SR)
        y = array.array("h", [int(v / huippu * 29000 * min(1.0, (len(x) - k) / loppu)) for k, v in enumerate(x)])
        with wave.open(os.path.join(ULOS, "sot_ryske_%d.wav" % i), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(y.tobytes())


if __name__ == "__main__":
    main()
