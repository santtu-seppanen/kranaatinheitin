"""Pelin omat maasto-, puu-, kangas- ja taivastekstuurit proseduraalisesti (assets/maasto/).

Ajo: python3 tools/tekstuurit/tee_tekstuurit.py   (numpy, opencv-python, cairocffi)
Kuviot ovat toistuvia (maa, kuori, kangas, pilvien vaakasuunta) ja aina samat (kiinteä siemen).
"""
import math
import os

import cairocffi as cairo
import cv2
import numpy as np

ULOS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "maasto")
R = np.random.default_rng(81)


def kohina(w, h, beta=2.0, alin=1, ylin=1e9, siemen=0):
    """Toistuva 1/f^beta-kohina, 0..1."""
    r = np.random.default_rng(siemen)
    f = np.fft.rfft2(r.standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None] * h
    fx = np.fft.rfftfreq(w)[None, :] * w
    d = np.sqrt(fx * fx + fy * fy)
    d[0, 0] = 1
    m = d ** (-beta / 2) * (d >= alin) * (d <= ylin)
    n = np.fft.irfft2(f * m, s=(h, w))
    lo, hi = np.percentile(n, [1, 99])
    return np.clip((n - lo) / (hi - lo), 0, 1).astype(np.float32)


def normaali(korkeus, voima):
    dx = (np.roll(korkeus, -1, 1) - np.roll(korkeus, 1, 1)) * voima
    dy = (np.roll(korkeus, -1, 0) - np.roll(korkeus, 1, 0)) * voima
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def tallenna(nimi, kuva):
    k = (np.clip(kuva, 0, 1) * 255 + 0.5).astype(np.uint8)
    if k.ndim == 3:
        k = k[..., [2, 1, 0] + ([3] if k.shape[2] == 4 else [])]
    cv2.imwrite(os.path.join(ULOS, nimi), k, [cv2.IMWRITE_WEBP_QUALITY, 90])
    print(nimi, k.shape)


class Piirto:
    """Cairo-pinta RGBA:na; toistuva=True piirtää reunojen yli."""

    def __init__(self, w, h, toistuva=False):
        self.s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        self.c = cairo.Context(self.s)
        self.c.set_line_cap(cairo.LINE_CAP_ROUND)
        self.w, self.h, self.t = w, h, toistuva

    def viiva(self, x0, y0, x1, y1, lev, vari, a=1.0):
        siirrot = [(0, 0)]
        if self.t:
            siirrot = [(i * self.w, j * self.h) for i in (-1, 0, 1) for j in (-1, 0, 1)
                       if -40 < x0 + i * self.w < self.w + 40 and -40 < y0 + j * self.h < self.h + 40]
        for dx, dy in siirrot:
            self.c.set_source_rgba(*vari, a)
            self.c.set_line_width(lev)
            self.c.move_to(x0 + dx, y0 + dy)
            self.c.line_to(x1 + dx, y1 + dy)
            self.c.stroke()

    def lehti(self, x, y, kulma, pit, lev, vari, a=1.0):
        c = self.c
        c.save()
        c.translate(x, y)
        c.rotate(kulma)
        c.move_to(0, 0)
        c.curve_to(pit * 0.3, -lev, pit * 0.7, -lev, pit, 0)
        c.curve_to(pit * 0.7, lev, pit * 0.3, lev, 0, 0)
        c.set_source_rgba(*vari, a)
        c.fill()
        c.restore()

    def rgba(self):
        b = np.frombuffer(bytes(self.s.get_data()), np.uint8).reshape(self.h, self.w, 4).astype(np.float32) / 255
        a = b[..., 3:4]
        rgb = b[..., 2::-1] / np.maximum(a, 1e-3)
        return np.dstack([np.where(a > 0.003, rgb, 0), a])


def tayta_reunat(k):
    """Läpinäkyvän alueen väri lähimmistä lehdistä: mipmapien reunoihin ei tule tummaa kehää."""
    a = k[..., 3:4]
    vari, paino = k[..., :3] * a, a.copy()
    tulos = k[..., :3].copy()
    tyhja = a[..., 0] < 0.05
    for s in (5, 17, 61, 201):
        v, p = cv2.GaussianBlur(vari, (0, 0), s / 3), cv2.GaussianBlur(paino, (0, 0), s / 3)
        if p.ndim == 2:
            p = p[..., None]
        ok = tyhja & (p[..., 0] > 1e-3)
        tulos[ok] = (v / np.maximum(p, 1e-6))[ok]
        tyhja &= ~ok
    return np.dstack([tulos, a])


def sekoita(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


# --- Maa -------------------------------------------------------------------------------------------------------
def maa():
    n = 1024
    # Neulaskarike: tuhansia neulasia, oksanpätkiä ja lehtiä tumman mullan päällä.
    p = Piirto(n, n, True)
    pohja = kohina(n, n, 1.6, 2, siemen=1)
    for kerros in range(3):
        for _ in range(9000):
            x, y = R.random(2) * n
            k = R.random() * math.tau
            l = R.uniform(7, 18)
            s = R.random()
            v = sekoita((0.30, 0.20, 0.12), (0.62, 0.45, 0.28), s)
            if R.random() < 0.12:
                v = (0.40, 0.42, 0.22)
            t = 0.45 + 0.55 * (kerros + R.random()) / 3
            p.viiva(x, y, x + math.cos(k) * l, y + math.sin(k) * l, R.uniform(1.0, 1.9), tuple(q * t for q in v), 0.9)
    for _ in range(130):
        x, y = R.random(2) * n
        k = R.random() * math.tau
        l = R.uniform(25, 90)
        v = sekoita((0.28, 0.21, 0.16), (0.52, 0.47, 0.40), R.random())
        p.viiva(x, y, x + math.cos(k) * l, y + math.sin(k) * l, R.uniform(2.5, 6), v)
        p.viiva(x, y - 1, x + math.cos(k) * l, y + math.sin(k) * l - 1, 1.2, tuple(min(1, q * 1.4) for q in v), 0.7)
    k = p.rgba()
    multa = np.dstack([0.16 + 0.12 * pohja, 0.11 + 0.08 * pohja, 0.07 + 0.05 * pohja])
    karike = multa * (1 - k[..., 3:]) + k[..., :3] * k[..., 3:]
    karike *= (0.7 + 0.6 * kohina(n, n, 2.2, 1, 40, siemen=2))[..., None]
    kork = cv2.GaussianBlur(karike.mean(2), (0, 0), 0.8) + 0.25 * kohina(n, n, 2.4, 2, 60, siemen=3)
    # Sammal ja varvut: pieniä haarovia versoja mättäinä.
    p = Piirto(n, n, True)
    mattaat = kohina(n, n, 2.6, 3, 40, siemen=4)
    pist = [(R.random() * n, R.random() * n) for _ in range(15000)]
    pist.sort(key=lambda q: mattaat[int(q[1]) % n, int(q[0]) % n])
    for x, y in pist:
        m = mattaat[int(y) % n, int(x) % n]
        k0 = R.random() * math.tau
        v = sekoita((0.17, 0.24, 0.08), (0.52, 0.58, 0.24), min(1, m * 0.8 + R.random() * 0.35))
        for d in (-0.7, 0, 0.7):
            l = R.uniform(4, 10)
            p.viiva(x, y, x + math.cos(k0 + d) * l, y + math.sin(k0 + d) * l, 1.7, v, 0.95)
    k = p.rgba()
    pohja2 = np.dstack([0.10 + 0.06 * mattaat, 0.13 + 0.09 * mattaat, 0.05 + 0.03 * mattaat])
    sammal = pohja2 * (1 - k[..., 3:]) + k[..., :3] * k[..., 3:]
    kork2 = mattaat * 0.8 + cv2.GaussianBlur(sammal.mean(2), (0, 0), 0.8)
    # Alfassa korkeus: laikkujen raja kulkee neulasten ja mättäiden mukaan (maasto.gdshader).
    # Puolitetaan 512 pikseliin: suurten kuvien purku oli kolmannes maaston latausajasta.
    puoleen = lambda k: cv2.resize(k.astype(np.float32), (n // 2, n // 2), interpolation=cv2.INTER_AREA)
    tallenna("karike.webp", puoleen(np.dstack([karike, cv2.normalize(kork, None, 0.02, 1, cv2.NORM_MINMAX)])))
    tallenna("sammal.webp", puoleen(np.dstack([sammal, cv2.normalize(kork2, None, 0.02, 1, cv2.NORM_MINMAX)])))
    # Kaksi normaalikarttaa samaan kuvaan: RG karike, BA sammal.
    a, b = normaali(kork, 3.2), normaali(kork2, 3.0)
    tallenna("maa_normaali.webp", puoleen(np.dstack([a[..., 0], a[..., 1], b[..., 0], np.maximum(b[..., 1], 0.01)])))


# --- Puut ------------------------------------------------------------------------------------------------------
KUUSI = [(0.07, 0.11, 0.05), (0.17, 0.24, 0.11), (0.29, 0.36, 0.18)]


def havu(p, x0, y0, kulma, pit, neula, valo, lev=1.5, tiheys=1.6):
    """Yksi verso: ruskea varsi ja neulaset kahteen suuntaan."""
    x1, y1 = x0 + math.cos(kulma) * pit, y0 + math.sin(kulma) * pit
    p.viiva(x0, y0, x1, y1, lev * 1.3, (0.22, 0.16, 0.10))
    n = int(pit * tiheys)
    for i in range(n):
        t = i / max(1, n)
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        for s in (-1, 1):
            k = kulma + s * R.uniform(0.55, 1.05)
            l = neula * R.uniform(0.7, 1.15) * (1 - 0.35 * t)
            v = sekoita(KUUSI[0], KUUSI[2], min(1, max(0, valo + R.uniform(-0.3, 0.35))))
            p.viiva(x, y, x + math.cos(k) * l, y + math.sin(k) * l, lev, v)


def kuusenoksa():
    """Kuusen oksa ylhäältä: tyvi alhaalla keskellä, kärki ylhäällä. Vasemmassa alakulmassa valkoinen ruutu karahkoille."""
    n = 512
    p = Piirto(n, n)
    p.viiva(n / 2, n, n / 2, 40, 5, (0.24, 0.18, 0.12))
    for y in range(n - 30, 40, -17):
        t = (n - y) / n
        pit = (math.sin(min(1, t * 1.5) * math.pi * 0.5) * (1 - t) ** 0.55) * n * 0.50 + 14
        for s in (-1, 1):
            k = -math.pi / 2 + s * R.uniform(0.75, 1.0)
            l = pit * R.uniform(0.75, 1.05)
            x0, y0 = n / 2, y + R.uniform(-6, 6)
            for j in range(int(l / 26)):
                f = (j + 0.6) * 26 / l
                xx, yy = x0 + math.cos(k) * l * f, y0 + math.sin(k) * l * f
                for s2 in (-1, 1):
                    havu(p, xx, yy, k + s2 * R.uniform(0.5, 0.8), l * 0.33 * (1 - f) + 12, 10, 0.25 + 0.3 * f)
            havu(p, x0, y0, k, l, 11, 0.55)
    havu(p, n / 2, 130, -math.pi / 2, 100, 11, 0.7)
    k = tayta_reunat(p.rgba())
    k[-40:, :40] = 1.0
    tallenna("kuusenoksa.webp", k)


def puu_kuusi():
    """Koko kuusi sivulta (kauko- ja taimikuuset)."""
    w, h = 512, 1024
    p = Piirto(w, h)
    p.viiva(w / 2, h, w / 2, 30, 9, (0.25, 0.20, 0.15))
    oksat = []
    for i in range(170):
        t = (i / 170) ** 0.85  # 0 = latva
        y = 26 + t * (h - 110)
        pit = (10 + (w * 0.47) * t ** 0.8) * R.uniform(0.65, 1.05)
        oksat.append((R.random(), y, pit, t))
    oksat.sort()
    for syv, y, pit, t in oksat:
        s = R.choice([-1, 1])
        suunta = R.uniform(0.25, 1.0) if syv > 0.55 else 1.0
        l = pit * suunta
        lasku = 0.18 + 0.42 * t
        x, yy, k = w / 2, y, (0 if s > 0 else math.pi)
        osia = max(2, int(l / 14))
        for j in range(osia):
            f = j / osia
            kul = k + s * (lasku * (1.0 - 0.9 * f) - 0.12)
            nx, ny = x + math.cos(kul) * l / osia, yy + abs(math.sin(lasku)) * l / osia * (1.1 - 0.9 * f)
            p.viiva(x, yy, nx, ny, 2.2, (0.20, 0.15, 0.10))
            valo = 0.12 + 0.45 * syv + 0.22 * f
            for _ in range(5):  # riippuvat sivuversot
                havu(p, x + R.uniform(-5, 5), yy, math.pi / 2 + R.uniform(-0.9, 0.9), R.uniform(8, 20) * (1.05 - 0.5 * f), 4.5, valo, 1.5, 0.8)
            havu(p, x, yy, math.atan2(ny - yy, nx - x), l / osia, 6, valo + 0.15, 1.4, 1.0)
            x, yy = nx, ny
    tallenna("puu_kuusi.webp", tayta_reunat(p.rgba()))


def latvus(nimi, vari0, vari1, lehti, pit, oksia, runko, reika):
    """Männyn tai koivun latvus sivulta: oksat keskeltä ulos ja lehvistö ryppäinä."""
    n = 512
    p = Piirto(n, n)
    rypaat = []
    for i in range(oksia):
        k = R.uniform(-math.pi * 1.12, math.pi * 0.12)
        l = R.uniform(0.25, 0.92) * n * 0.45
        x0, y0 = n / 2 + R.uniform(-8, 8), n * R.uniform(0.35, 0.92)
        x1, y1 = n / 2 + math.cos(k) * l * 0.98, n * 0.55 + math.sin(k) * l * (0.95 if math.sin(k) < 0 else 0.8)
        rypaat.append((R.random(), x0, y0, x1, y1))
    p.viiva(n / 2, n, n / 2 + 6, n * 0.25, 9, runko)
    for _, x0, y0, x1, y1 in rypaat:
        p.viiva(x0, max(y0, y1), x1, y1, 3.0, runko)
    rypaat.sort()
    for syv, x0, y0, x1, y1 in rypaat:
        s = R.uniform(24, 52)
        for _ in range(int(s * s * reika)):
            a, d = R.random() * math.tau, math.sqrt(R.random()) * s
            x, y = x1 + math.cos(a) * d * 1.25, y1 + math.sin(a) * d * 0.62
            valo = 0.45 * syv + 0.45 * (0.5 - math.sin(a) * d / s * 0.5) + R.uniform(-0.12, 0.2)
            v = sekoita(vari0, vari1, min(1, max(0, valo)))
            if lehti:
                p.lehti(x, y, R.random() * math.tau, R.uniform(0.7, 1.2) * pit, pit * 0.36, v)
            else:
                k = R.random() * math.tau
                for d2 in np.linspace(-1.1, 1.1, 5):
                    p.viiva(x, y, x + math.cos(k + d2) * pit, y + math.sin(k + d2) * pit, 1.4, v)
    tallenna(nimi, tayta_reunat(p.rgba()))


def kuori():
    w, h = 256, 512
    pit = cv2.resize(kohina(w, h // 4, 1.5, 3, siemen=11), (w, h), interpolation=cv2.INTER_CUBIC)
    hieno = kohina(w, h, 1.2, 6, siemen=12)
    kork = np.clip(np.abs(pit - 0.5) * 3.2, 0, 1) * 0.75 + hieno * 0.35
    v = (0.42 + 0.75 * kork)[..., None] * np.array([1.0, 0.95, 0.9])
    tallenna("kuori.webp", v * 0.75)
    tallenna("kuori_normaali.webp", normaali(cv2.GaussianBlur(kork, (0, 0), 0.8), 3.5))


def kivi():
    n = 512
    k = kohina(n, n, 1.7, 2, siemen=41)
    h = kohina(n, n, 0.6, 20, siemen=42)
    v = 0.42 + 0.30 * k + 0.22 * (h - 0.5)
    jakala = np.clip((kohina(n, n, 2.2, 4, siemen=43) - 0.62) * 6, 0, 1)[..., None] * 0.6
    c = v[..., None] * np.array([1.0, 0.98, 0.94]) * (1 - jakala) + jakala * np.array([0.55, 0.58, 0.45])
    tallenna("kivi.webp", c)
    tallenna("kivi_normaali.webp", normaali(k + h * 0.25, 5.0))


def kasvit():
    """Aluskasvillisuus: neljä ruutua (heinä, mustikka/puolukka, kanerva, saniainen ja kuiva heinä) 1024 x 256."""
    n = 256
    ruudut = []
    p = Piirto(n, n)
    for _ in range(95):
        x = n / 2 + R.normal(0, 26)
        k = -math.pi / 2 + (x - n / 2) / n * 2.4 + R.normal(0, 0.14)
        l = R.uniform(0.45, 0.95) * n * 0.9
        v = sekoita((0.22, 0.26, 0.10), (0.62, 0.56, 0.32), R.random())
        x0, y0 = x, n
        for j in range(9):
            kk = k + (k + math.pi / 2) * j * 0.11
            x1, y1 = x0 + math.cos(kk) * l / 9, y0 + math.sin(kk) * l / 9
            p.viiva(x0, y0, x1, y1, 3.0 * (1 - j / 10), tuple(q * (0.55 + 0.05 * j) for q in v))
            x0, y0 = x1, y1
    ruudut.append(p.rgba())
    p = Piirto(n, n)
    for _ in range(46):
        x, k, l = n / 2 + R.normal(0, 46), -math.pi / 2 + R.normal(0, 0.35), R.uniform(0.3, 0.68) * n
        x1, y1 = x + math.cos(k) * l, n + math.sin(k) * l
        p.viiva(x, n, x1, y1, 1.8, (0.28, 0.20, 0.12))
        for t in np.arange(0.25, 1.02, 0.07):
            v = sekoita((0.12, 0.20, 0.06), (0.42, 0.50, 0.18), min(1, t * 0.7 + R.random() * 0.4))
            if R.random() < 0.05:
                v = (0.52, 0.22, 0.10)
            p.lehti(x + (x1 - x) * t, n + (y1 - n) * t, k + R.choice([-1, 1]) * R.uniform(0.5, 1.2), R.uniform(11, 18), 4.2, v)
    ruudut.append(p.rgba())
    p = Piirto(n, n)
    for _ in range(80):
        x, k, l = n / 2 + R.normal(0, 42), -math.pi / 2 + R.normal(0, 0.4), R.uniform(0.3, 0.72) * n
        x1, y1 = x + math.cos(k) * l, n + math.sin(k) * l
        p.viiva(x, n, x1, y1, 1.6, (0.27, 0.19, 0.13))
        for t in np.arange(0.2, 1.0, 0.03):
            v = sekoita((0.17, 0.20, 0.09), (0.38, 0.36, 0.18), R.random())
            if t > 0.6 and R.random() < 0.55:
                v = sekoita((0.42, 0.26, 0.28), (0.60, 0.42, 0.42), R.random())
            for s in (-1, 1):
                a = k + s * 0.8
                xx, yy = x + (x1 - x) * t, n + (y1 - n) * t
                p.viiva(xx, yy, xx + math.cos(a) * 5, yy + math.sin(a) * 5, 2.0, v)
    ruudut.append(p.rgba())
    p = Piirto(n, n)
    for _ in range(9):
        k, l = -math.pi / 2 + R.uniform(-1.0, 1.0), R.uniform(0.55, 0.92) * n
        x0, y0 = n / 2 + R.normal(0, 8), float(n)
        v0 = R.random()
        for j in range(26):
            kk = k + (k + math.pi / 2) * j * 0.035
            x1, y1 = x0 + math.cos(kk) * l / 26, y0 + math.sin(kk) * l / 26
            p.viiva(x0, y0, x1, y1, 1.8, (0.30, 0.30, 0.14))
            if j > 4:
                pl = 26 * math.sin(math.pi * (j - 3) / 24) + 3
                v = sekoita((0.16, 0.24, 0.07), (0.48, 0.52, 0.20), min(1, v0 * 0.6 + R.random() * 0.4))
                for s in (-1, 1):
                    p.lehti(x1, y1, kk + s * 1.15, pl, 2.8, v)
            x0, y0 = x1, y1
    ruudut.append(p.rgba())
    tallenna("kasvit.webp", tayta_reunat(np.hstack(ruudut)))


# --- Kangas, taivas ----------------------------------------------------------------------------------------------
def kangas():
    """Kankaan normaalikartta: rypyt ja kudos."""
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    v = kohina(n, n, 2.8, 2, 14, siemen=21)
    # Rypyt ovat harjuja: vääntyneen kohinan nollakohdat.
    r = 1 - np.abs(kohina(n, n, 2.4, 3, 12, siemen=22) * 2 - 1)
    r2 = 1 - np.abs(kohina(n, n, 2.0, 6, 26, siemen=23) * 2 - 1)
    kudos = (np.sin((x + y) * math.tau * 128 / n) * 0.5 + 0.5)
    kork = v * 10 + r ** 3 * 9 + r2 ** 4 * 3.5 + kudos * 0.25
    tallenna("kangas_normaali.webp", normaali(cv2.GaussianBlur(kork, (0, 0), 0.7), 0.75))


def pilvet():
    """Pilvipeite tasavälisenä projektiona (sky_cover): ohut yläpilvi ja kumpupilvien rivistöt horisonttia kohti."""
    w, h = 2048, 1024
    lat = (0.5 - (np.arange(h) + 0.5) / h) * math.pi
    lon = (np.arange(w) + 0.5) / w * math.tau
    n1 = kohina(1024, 1024, 2.9, 2, siemen=31)
    n2 = kohina(1024, 1024, 3.1, 1, siemen=32)
    la, lo = np.meshgrid(lat, lon, indexing="ij")
    k = 1.0 / np.maximum(np.sin(np.maximum(la, 0.02)), 0.05)  # taso pilvien korkeudella
    u, v = np.cos(la) * np.cos(lo) * k, np.cos(la) * np.sin(lo) * k

    def nayte(n, s):
        return cv2.remap(n, ((u * s * 1024) % 1024).astype(np.float32), ((v * s * 1024) % 1024).astype(np.float32),
                         cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
    kumpu = np.clip((nayte(n1, 0.055) - 0.50) * 3.2, 0, 1)
    varjo = np.clip((nayte(n1, 0.0565) - 0.55) * 3.0, 0, 1)
    ohut = np.clip((nayte(n2, 0.03) - 0.35) * 1.1, 0, 1) * 0.35
    a = np.clip(kumpu + ohut, 0, 1) * np.clip((np.sin(np.maximum(la, 0)) - 0.055) * 8, 0, 1)
    vari = 0.93 - 0.34 * varjo * kumpu
    tallenna("pilvet.webp", np.dstack([vari * 0.98, vari * 0.99, vari, a * 0.92]))


if __name__ == "__main__":
    os.makedirs(ULOS, exist_ok=True)
    maa()
    kuusenoksa()
    puu_kuusi()
    latvus("puu_manty.webp", (0.09, 0.14, 0.07), (0.34, 0.42, 0.22), False, 9, 30, (0.46, 0.28, 0.16), 0.20)
    latvus("puu_koivu.webp", (0.14, 0.18, 0.06), (0.50, 0.56, 0.24), True, 9, 46, (0.62, 0.60, 0.55), 0.17)
    kuori()
    kivi()
    kasvit()
    kangas()
    pilvet()
