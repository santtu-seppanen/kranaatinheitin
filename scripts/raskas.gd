extends RefCounted
## Raskas heitin (120 KRH 92:n mukaan): mitat, miehistön paikat, vastin, putken osat, kuljetusalusta ja vetoauto.
## Muodot ja mittasuhteet ovat Wikimedia Commonsin valokuvista (docs/grafiikka.md, Raskas heitin). Heittimen suuntaukseen
## liikkuvat osat (kaulus, tuki, ruuvit) tekee peli samalla koodilla kuin kevyen heittimen (_apply_heitin), vain mitat vaihtuvat.
##
## Kuljetusalustan ja auton avaruus: origo akselin kohdalla maassa, +Z = ajosuunta (alustalla vetoaisa autoon päin).

const B := preload("res://scripts/build.gd")

const VIHREA := Color(0.24, 0.3, 0.2)
const PRESSU := Color(0.22, 0.27, 0.19)
const MUSTA := Color(0.085, 0.09, 0.085)
const KUMI := Color(0.055, 0.055, 0.053)
const VALKOINEN := Color(0.88, 0.88, 0.83)

## Heitin omassa avaruudessaan (ks. kranaatinheitin_game.gd PIVOT ja sitä seuraavat kevyen mitat).
const NIVEL := Vector3(0, 0.09, 0)
const PUTKI_L := 1.85
const PUTKI_R := 0.074
const PUTKEN_POHJA := 0.2
const KAULUS := 1.22
const JALKANIVEL := Vector3(0, 0.6, -0.88)
const JALAT := [Vector3(-0.6, 0.0, -1.1), Vector3(0.6, 0.0, -1.1)]
const LAATTA_Y := 1.5  # kiinnityspisteen laatta: suuntain on korkeammalla kuin kevyessä, eikä se saa peittää laatan palloja
const PAKSUUS := 1.4  # tuen putkien ja ruuvien paksuus kevyeen verrattuna
const KRANAATTI := 120.0 / 81.0  # kranaatin koko kevyeen verrattuna
const PITO := 0.25  # suulla pidetyn kranaatin pyrstö on näin syvällä putkessa (m): lataaja ylettyy runkoon
const OTE := 0.32  # lataajan otteen etäisyys pyrstöstä (m)
const TAHTAYSSILMA := Vector3(-0.44, 1.23, 0.1)
const APU_SILMA := Vector3(-1.1, 1.42, -1.8)
const APU_KATSE := Vector3(-0.38, 0.72, -0.72)
const PAIKAT := {
	"suuntaaja": [Vector3(-0.66, 0, -0.2), -0.35],
	"lataaja": [Vector3(0.95, 0, -0.5), 1.35],
	"apusuuntaaja": [Vector3(-0.78, 0, -1.0), -PI / 2.0 - 0.35],
}
const LUOVUTUS := Vector3(0.84, 1.02, 0.4)  # kranaatin rungon keskikohta, kun panostaja antaa sen seisovalle lataajalle
## Linnoitetut maalit (linnoitus.gd) kaukana panosten 2 ja 3 kantamalla; kentät kuten kevyen MAALIT.
const MAALIT := [
	{"id": "tukikohta", "desc": "linnoitettu tukikohta: korsuja, juoksuhautoja ja piikkilankaa", "s": 3110.0, "r": 2100.0, "par": 160.0, "p": 3, "teho": 3},
	{"id": "etuvartio", "desc": "etuvartio: korsu ja konekivääripesäke juoksuhautojen suojassa", "s": 2890.0, "r": 1500.0, "par": 130.0, "p": 2, "teho": 2},
	{"id": "komentokorsu", "desc": "KIIREELLINEN: komentopaikka, neljä korsua syvällä vihollisen puolella", "s": 3030.0, "r": 2700.0, "par": 110.0, "p": 3, "teho": 3},
]
const MAAILMAN_REUNA := 3050.0
const RINNE := 95.0  # rinteen korkeus maailman reunalla (m)
const TASO := 3.2  # tuliasemataso on näin monta kertaa kevyen tasoa laajempi
const MITTAKAAVA := 20000.0  # tuliasemataso millimetripaperilla: 1 mm = 20 m, arkki noin 26 x 20 cm
const MAAMERKKI_MATKA := 620.0  # suorasuuntauksen maamerkki on maalin suunnassa etumaastossa (m)
const TAULUKON_MATKAT := [1000, 1250, 1500, 1750, 2000, 2250, 2500, 2750, 3000]
const TAULUKON_PANOKSET := [2, 3, 4]
## Panosten 0–5 suurin kantama (m). Panokset 0 ja 1 ovat samat kuin kevyellä.
## Suurin kantama on samaa luokkaa kuin esittelykyltissä (0,2–7,5 km); välissä olevat luvut ovat pelin omia.
const KANTAMAT := [750.0, 840.0, 1700.0, 2900.0, 4900.0, 7300.0]
const AANI := 0.82  # laukauksen ja iskemän äänen soittonopeus kevyeen verrattuna
const ISKEMA := 1.35  # räjähdyksen koko, palojälki ja puut kevyeen verrattuna
const KAATO_R := 12.0  # vihollishahmot kaatuvat tällä säteellä iskemästä (m), kevyellä 8

## Kuljetusalusta: pyörän säde, vetosilmukka, työntökahvan korkeus ja etäisyys akselista.
const PYORA_R := 0.37
const RAIDE := 0.76
const SILMUKKA := Vector3(0, 0.74, 2.5)
const KAHVA := Vector2(0.72, 1.95)  # y, z
const KAHVA_X := 0.42
const KALLISTUS := PI / 3.0  # aisan nosto, jolla vastin laskeutuu vaakaan
const AKSELI_Z := 0.604  # alustan akseli, kun vastin on maassa heittimen paikalla (origossa)
## Putken suunta alustalla (heittimen avaruus): pyörien päällä melkein vaakasuorassa kohti autoa.
const KULJETUSKULMA := 1.1  # rad maasta, kohti +Z:aa

const AUTO_AKSELIVALI := 3.95
const AUTO_PYORA_R := 0.6
const VETOKOUKKU := Vector3(0, 0.76, -1.55)
const LAVA_Y := 1.35


## Heittimen asento alustan avaruudessa: käänteinen sille, miten alusta seisoo, kun vastin on maassa ja aisa ylhäällä.
static func kuorma() -> Transform3D:
	return (Transform3D(Basis(), Vector3(0, 0, AKSELI_Z)) * nosto(1.0)).affine_inverse()


## Alustan kallistus akselinsa ympäri: k = 0 kuljetusasento, 1 = aisa ylhäällä ja vastin maassa.
static func nosto(k: float) -> Transform3D:
	var akseli := Vector3(0, PYORA_R, 0)
	return Transform3D(Basis(), akseli) * Transform3D(Basis(Vector3.RIGHT, -KALLISTUS * k), Vector3.ZERO) * Transform3D(Basis(), -akseli)


static func kuljetussuunta() -> Vector3:
	return Vector3(0, sin(KULJETUSKULMA), cos(KULJETUSKULMA))


# --- Heitin -------------------------------------------------------------------------------------------------------

## Vastin: kahdeksankulmainen levy, syvä kartiokuoppa kuulakupille, kantoaukot, alustan korvakkeet ja alapuolen ripalevyt.
## Ripalevyt painuvat maahan, joten ne näkyvät vain kuljetuksessa.
static func vastin(base: Node3D) -> void:
	# Poikkileikkaus ulkoreunan alta kuopan pohjalle: [säde, korkeus, väri]; uloin kehä on kahdeksankulmio.
	var k := VIHREA
	var prof := [[0.5, 0.125, k.darkened(0.3)], [0.53, 0.14, k], [0.53, 0.158, k.lightened(0.08)], [0.5, 0.165, k], [0.3, 0.165, k.lightened(0.05)],
		[0.285, 0.16, k.lightened(0.12)], [0.15, 0.06, k.darkened(0.12)], [0.14, 0.052, k.lightened(0.08)], [0.09, 0.052, k.darkened(0.1)],
		[0.088, 0.085, k.lightened(0.1)], [0.066, 0.085, Color(0.35, 0.2, 0.15)], [0.06, 0.05, MUSTA], [0.0, 0.05, MUSTA]]
	var mi := MeshInstance3D.new()
	mi.mesh = _pyorahdys(prof, 48, func(a: float, r: float) -> float:
		if r < 0.31:
			return r
		var s := wrapf(a, -PI / 8.0, PI / 8.0)  # kulma lähimmän sivun keskeltä
		return lerpf(r, r * cos(PI / 8.0) / cos(s) * 1.04, smoothstep(0.31, 0.48, r)))
	mi.material_override = B.vcol_srgb_mat()
	base.add_child(mi)
	var palat := Node3D.new()
	base.add_child(palat)
	B.mesh(palat, B.cyl(0.33, 0.15, 0.15, 24), Vector3(0, 0.05, 0), k.darkened(0.3))  # kuopan ulkopinta levyn alla
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		var ulos := Vector3(sin(a), 0, cos(a))
		var ripa := B.mesh(palat, B.boxm(Vector3(0.025, 0.2, 0.4)), ulos * 0.31 + Vector3(0, 0.03, 0), k.darkened(0.15))
		ripa.rotation.y = a
		# Kantoaukko: tumma ura levyn reunassa.
		var aukko := B.mesh(palat, B.boxm(Vector3(0.17, 0.004, 0.045)), ulos * 0.452 + Vector3(0, 0.166, 0), Color(0.02, 0.022, 0.018))
		aukko.rotation.y = a
	for sx: float in [-1.0, 1.0]:  # korvakkeet, joista vastin kiinnittyy alustaan
		for dz: float in [-0.05, 0.05]:
			B.mesh(palat, B.boxm(Vector3(0.11, 0.1, 0.014)), Vector3(sx * 0.37, 0.21, 0.13 + dz), k)
		B.mesh(palat, B.cyl(0.014, 0.014, 0.13, 10), Vector3(sx * 0.37, 0.235, 0.13), Color(0.4, 0.34, 0.28), Vector3(90, 0, 0))
	B.mesh(palat, B.boxm(Vector3(0.08, 0.004, 0.05)), Vector3(0.12, 0.167, -0.4), Color(0.62, 0.5, 0.2))  # kilpi
	B.merge(palat)


## Putken umpinaiset osat (kuori ja ontto suu tehdään pelissä): kuula, perä, suun rengas ja valkoiset suuntausviivat.
static func putki(tube: Node3D) -> void:
	var n := Node3D.new()
	tube.add_child(n)
	B.mesh(n, B.sphere(0.058, 18), Vector3.ZERO, Color(0.3, 0.31, 0.32))
	B.mesh(n, B.cyl(0.06, 0.05, 0.09, 20), Vector3(0, 0.075, 0), MUSTA.lightened(0.06))
	B.mesh(n, B.cyl(PUTKI_R + 0.012, 0.066, 0.05, 24), Vector3(0, 0.145, 0), MUSTA)
	B.mesh(n, B.cyl(PUTKI_R + 0.012, PUTKI_R + 0.012, 0.23, 24), Vector3(0, 0.285, 0), MUSTA.lightened(0.04))
	B.mesh(n, B.cyl(PUTKI_R + 0.018, PUTKI_R + 0.018, 0.018, 24), Vector3(0, 0.408, 0), MUSTA.lightened(0.1))
	B.mesh(n, B.cyl(0.012, 0.012, 0.16, 8), Vector3(0, 0.1, 0.03), MUSTA.lightened(0.15), Vector3(0, 0, 90))  # laukaisimen varmistin
	B.mesh(n, B.boxm(Vector3(0.022, 0.05, 0.022)), Vector3(-0.066, 0.1, 0.05), MUSTA.lightened(0.25))  # laukaisin, johon naru kiinnittyy
	# Suuntausviiva suuntaajan puolella (+Z) ja nuolenkärjet kauluksen kummallakin puolella.
	var viiva := PUTKI_R + 0.001
	B.mesh(n, B.boxm(Vector3(0.012, 0.66, 0.003)), Vector3(0, 0.76, viiva), VALKOINEN)
	B.mesh(n, B.boxm(Vector3(0.012, 0.28, 0.003)), Vector3(0, 1.6, viiva), VALKOINEN)
	for s: Array in [[1.13, 0.05], [1.36, 0.05]]:
		B.mesh(n, B.cyl(PUTKI_R + 0.0015, PUTKI_R + 0.0015, s[1], 24), Vector3(0, s[0], 0), VALKOINEN)
	B.merge(n)


## Pyörähdyspinta profiilista [säde, korkeus, väri]; muoto(kulma, säde) -> säde.
static func _pyorahdys(prof: Array, seg: int, muoto: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var p := func(i: int, j: int) -> Vector3:
		var a := TAU * j / seg
		var r: float = muoto.call(a, prof[i][0])
		return Vector3(sin(a) * r, prof[i][1], cos(a) * r)
	for i in prof.size() - 1:
		for j in seg:
			for q: Array in [[i, j], [i, j + 1], [i + 1, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				st.set_color(prof[q[0]][2])
				st.add_vertex(p.call(q[0], q[1]))
	st.generate_normals()
	return st.commit()


# --- Kuljetusalusta ja vetoauto -------------------------------------------------------------------------------------

## Kaksipyöräinen kuljetusalusta. Pyörät ovat omia solmujaan (meta "pyorat"), muu on yksi verkko.
static func alusta() -> Node3D:
	var juuri := Node3D.new()
	var n := Node3D.new()
	juuri.add_child(n)
	var k := VIHREA
	B.tube(n, Vector3(-RAIDE, PYORA_R, 0), Vector3(RAIDE, PYORA_R, 0), 0.045, k.darkened(0.15))
	B.mesh(n, B.boxm(Vector3(0.95, 0.11, 0.14)), Vector3(0, 0.4, 0), k)
	for sx: float in [-1.0, 1.0]:
		# Runkopalkki akselilta aisaan, vastimen kannatinvarsi, sen koukku ja putken tuki.
		_palkki(n, Vector3(sx * 0.33, 0.42, -0.06), Vector3(sx * 0.05, 0.6, 1.35), 0.055, 0.1, k)
		_palkki(n, Vector3(sx * 0.37, 0.38, 0.04), Vector3(sx * 0.37, 0.92, -0.42), 0.04, 0.12, k.lightened(0.03))
		B.tube(n, Vector3(sx * 0.33, 0.66, -0.16), Vector3(sx * 0.3, 1.06, 0.06), 0.02, k)
		B.tube(n, Vector3(sx * 0.3, 1.06, 0.06), Vector3(sx * 0.3, 1.1, 0.0), 0.024, k.darkened(0.2))
		B.tube(n, Vector3(sx * 0.14, 0.5, 0.72), Vector3(sx * 0.11, 0.8, 0.74), 0.022, k)
		B.mesh(n, B.boxm(Vector3(0.1, 0.1, 0.006)), Vector3(sx * 0.5, 0.52, -0.08), Color(0.75, 0.09, 0.05), Vector3(0, 0, 45))  # heijastin
	B.mesh(n, B.boxm(Vector3(0.28, 0.035, 0.09)), Vector3(0, 0.68, 0.73), k.darkened(0.1))  # putken kehto
	_palkki(n, Vector3(0, 0.6, 1.25), Vector3(0, SILMUKKA.y, SILMUKKA.z - 0.1), 0.07, 0.08, k)
	B.mesh(n, B.cyl(0.055, 0.055, 0.03, 16), SILMUKKA, MUSTA.lightened(0.1))
	B.mesh(n, B.cyl(0.03, 0.03, 0.034, 12), SILMUKKA, Color.BLACK)
	B.tube(n, Vector3(-KAHVA_X - 0.2, KAHVA.x, KAHVA.y), Vector3(KAHVA_X + 0.2, KAHVA.x, KAHVA.y), 0.019, k.darkened(0.25))
	B.tube(n, Vector3(0, 0.66, 1.7), Vector3(0, 0.34, 1.95), 0.022, k.darkened(0.2))  # käännetty tukijalka
	B.merge(n)
	var pyorat: Array = []
	for sx: float in [-1.0, 1.0]:
		pyorat.append(_pyora(juuri, Vector3(sx * RAIDE, PYORA_R, 0), PYORA_R, 0.19, sx))
	juuri.set_meta("pyorat", pyorat)
	return juuri


## Vetoauto pressulavalla (Sisu A2045:n mukaan), origo taka-akselin kohdalla maassa. Lavan takaosa on auki: ryhmä hyppää siitä.
static func auto() -> Node3D:
	var juuri := Node3D.new()
	var n := Node3D.new()
	juuri.add_child(n)
	var st := SurfaceTool.new()  # särmiöt yhteen verkkoon verteksiväreillä
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var k := VIHREA
	var lasi := Color(0.1, 0.13, 0.14)
	# Ohjaamo sivuprofiilista (z, y): viisto tuulilasi, pyöränkaari ja nokaton keula.
	var kaari: Array = []
	for i in 9:
		var a := lerpf(0.12, PI - 0.5, i / 8.0)
		kaari.append(Vector2(AUTO_AKSELIVALI + cos(a) * 0.74, AUTO_PYORA_R + sin(a) * 0.74))
	var ala: Array = [Vector2(5.22, 0.72)] + kaari + [Vector2(3.12, 1.05), Vector2(3.12, 1.85), Vector2(5.25, 1.85), Vector2(5.3, 1.3)]
	_sarma(st, ala, -1.18, 1.18, k)
	_sarma(st, [Vector2(3.14, 1.85), Vector2(3.14, 2.78), Vector2(4.72, 2.78), Vector2(5.18, 1.85)], -1.12, 1.12, k)
	_sarma(st, [Vector2(3.1, 2.78), Vector2(3.2, 2.86), Vector2(4.55, 2.86), Vector2(4.78, 2.77)], -1.0, 1.0, k.darkened(0.12))
	for sx: float in [-1.0, 1.0]:
		# Ovi ikkunoineen, astin, lokasuojan reuna, peili ja valot.
		_sarma(st, [Vector2(3.95, 1.9), Vector2(3.95, 2.62), Vector2(4.68, 2.62), Vector2(5.0, 1.9)], sx * 1.115, sx * 1.128, lasi)
		B.mesh(n, B.boxm(Vector3(0.012, 1.45, 0.02)), Vector3(sx * 1.182, 2.0 - 0.18, 3.88), k.darkened(0.45))
		B.mesh(n, B.boxm(Vector3(0.03, 0.03, 0.14)), Vector3(sx * 1.19, 1.72, 4.02), MUSTA)
		B.mesh(n, B.boxm(Vector3(0.3, 0.05, 0.36)), Vector3(sx * 1.0, 0.62, 4.98), MUSTA)
		for i in kaari.size() - 1:
			var p0 := Vector3(sx * 1.2, kaari[i].y, kaari[i].x)
			var p1 := Vector3(sx * 1.2, kaari[i + 1].y, kaari[i + 1].x)
			_palkki(n, p0, p1, 0.1, 0.03, MUSTA.lightened(0.04))
		B.tube(n, Vector3(sx * 1.12, 2.6, 4.8), Vector3(sx * 1.38, 2.5, 4.95), 0.015, MUSTA)
		B.mesh(n, B.boxm(Vector3(0.2, 0.42, 0.09)), Vector3(sx * 1.4, 2.28, 4.96), MUSTA)
		B.mesh(n, B.cyl(0.11, 0.11, 0.05, 16), Vector3(sx * 0.88, 1.02, 5.3), Color(0.78, 0.78, 0.7), Vector3(90, 0, 0))
		B.mesh(n, B.boxm(Vector3(0.14, 0.07, 0.04)), Vector3(sx * 1.07, 1.02, 5.3), Color(0.8, 0.42, 0.08))
		# Runko, lavan laita pystytukineen, pressun kiinnitys, takavalot ja varoituslevy.
		B.mesh(n, B.boxm(Vector3(0.12, 0.26, 6.6)), Vector3(sx * 0.42, 0.92, 1.85), MUSTA.lightened(0.03))
		B.mesh(n, B.boxm(Vector3(0.05, 0.46, 4.5)), Vector3(sx * 1.21, LAVA_Y + 0.17, 0.75), k.lightened(0.02))
		for i in 6:
			B.mesh(n, B.boxm(Vector3(0.035, 0.46, 0.07)), Vector3(sx * 1.243, LAVA_Y + 0.17, -1.44 + i * 0.876), k.darkened(0.18))
		for i in 14:
			B.tube(n, Vector3(sx * 1.245, LAVA_Y + 0.52, -1.3 + i * 0.31), Vector3(sx * 1.25, LAVA_Y + 0.33, -1.22 + i * 0.31), 0.006, VALKOINEN.darkened(0.35))
		B.mesh(n, B.boxm(Vector3(0.28, 1.35, 0.06)), Vector3(sx * 1.05, LAVA_Y + 1.0, -1.47), PRESSU.darkened(0.12))  # sivuun sidottu takapressu
		B.mesh(n, B.boxm(Vector3(0.55, 0.16, 0.02)), Vector3(sx * 0.88, 1.22, -1.565), Color(0.9, 0.78, 0.2))
		for i in 3:
			B.mesh(n, B.boxm(Vector3(0.08, 0.17, 0.022)), Vector3(sx * 0.88 + (i - 1) * 0.18, 1.22, -1.566), Color(0.85, 0.22, 0.05), Vector3(0, 0, 32 * sx))
		B.mesh(n, B.boxm(Vector3(0.3, 0.1, 0.08)), Vector3(sx * 0.95, 0.86, -1.46), Color(0.5, 0.05, 0.04))
		B.mesh(n, B.boxm(Vector3(0.36, 0.5, 0.02)), Vector3(sx * 0.98, 0.55, -0.78), KUMI)  # roiskeläppä
		# Lavan alla: säiliö toisella, varapyörä toisella puolella.
		if sx > 0.0:
			B.mesh(n, B.boxm(Vector3(0.55, 0.52, 1.0)), Vector3(0.9, 0.86, 2.1), k.darkened(0.25))
			B.mesh(n, B.cyl(0.07, 0.07, 0.06, 12), Vector3(1.19, 1.0, 2.4), MUSTA, Vector3(0, 0, 90))
		else:
			B.mesh(n, B.cyl(0.55, 0.55, 0.3, 20), Vector3(-0.9, 0.92, 2.15), KUMI, Vector3(0, 0, 62))
			B.mesh(n, B.cyl(0.3, 0.3, 0.32, 18), Vector3(-0.9, 0.92, 2.15), k.darkened(0.2), Vector3(0, 0, 62))
	# Pressu: kaareva kuori lavan yli ja kaarien kohdalla pienet harjanteet.
	var kuori := func(x: float, y: float) -> Array:
		return [Vector2(-x, 1.72), Vector2(-x, y - 0.28), Vector2(-x + 0.24, y), Vector2(x - 0.24, y), Vector2(x, y - 0.28), Vector2(x, 1.72)]
	var ulko: Array = kuori.call(1.23, 3.2)
	var sisa: Array = kuori.call(1.17, 3.14)
	sisa.reverse()
	_sarma(st, ulko + sisa, -1.5, 2.95, PRESSU, true)
	for i in 5:
		var ylempi: Array = kuori.call(1.245, 3.216)
		var alempi: Array = kuori.call(1.2, 3.17)
		alempi.reverse()
		_sarma(st, ylempi + alempi, -1.42 + i * 1.06, -1.34 + i * 1.06, PRESSU.lightened(0.05), true)
	_sarma(st, kuori.call(1.2, 3.17), 2.9, 2.96, PRESSU.darkened(0.1), true)  # etuseinä
	B.mesh(n, B.boxm(Vector3(2.4, 0.08, 4.5)), Vector3(0, LAVA_Y - 0.04, 0.75), k.darkened(0.3))  # lava
	for sx: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(0.36, 0.05, 4.1)), Vector3(sx * 0.95, LAVA_Y + 0.42, 0.8), Color(0.3, 0.24, 0.15))  # penkki
	B.mesh(n, B.boxm(Vector3(2.4, 0.46, 0.05)), Vector3(0, 1.1, -1.53), k)  # alas käännetty perälauta
	B.mesh(n, B.boxm(Vector3(2.1, 0.08, 0.1)), Vector3(0, 0.84, -1.42), MUSTA)
	B.mesh(n, B.boxm(Vector3(0.24, 0.16, 0.16)), VETOKOUKKU + Vector3(0, 0.02, 0.14), MUSTA.lightened(0.08))
	for z: float in [0.0, AUTO_AKSELIVALI]:
		B.tube(n, Vector3(-0.9, AUTO_PYORA_R, z), Vector3(0.9, AUTO_PYORA_R, z), 0.09, MUSTA)
		B.mesh(n, B.sphere(0.2, 12), Vector3(0, AUTO_PYORA_R, z), MUSTA)
	var tuulilasi := B.mesh(n, B.boxm(Vector3(2.02, 0.74, 0.012)), Vector3(0, 2.3, 4.975), lasi)
	tuulilasi.rotation.x = -atan2(0.46, 0.93)
	B.mesh(n, B.boxm(Vector3(1.5, 0.36, 0.03)), Vector3(0, 1.55, 5.285), k.darkened(0.45))  # säleikkö
	for i in 4:
		B.mesh(n, B.boxm(Vector3(1.46, 0.025, 0.04)), Vector3(0, 1.43 + i * 0.08, 5.29), k.darkened(0.15))
	B.mesh(n, B.boxm(Vector3(2.38, 0.34, 0.22)), Vector3(0, 0.78, 5.3), k.darkened(0.3))  # puskuri
	B.tube(n, Vector3(-0.85, 1.1, 3.0), Vector3(-0.85, 3.05, 3.0), 0.055, MUSTA.lightened(0.05))  # pakoputki ohjaamon takana
	B.merge(n)
	st.generate_normals()
	var kori := MeshInstance3D.new()
	kori.mesh = st.commit()
	kori.material_override = B.vcol_srgb_mat()
	juuri.add_child(kori)
	var pyorat: Array = []
	for z: float in [0.0, AUTO_AKSELIVALI]:
		for sx: float in [-1.0, 1.0]:
			pyorat.append(_pyora(juuri, Vector3(sx * 1.0, AUTO_PYORA_R, z), AUTO_PYORA_R, 0.34, sx))
	juuri.set_meta("pyorat", pyorat)
	return juuri


## Särmiö monikulmiosta: (z, y) venytettynä x-suunnassa a:sta b:hen, tai pitkittain = (x, y) venytettynä z-suunnassa.
static func _sarma(st: SurfaceTool, kulmat: Array, a: float, b: float, vari: Color, pitkittain := false) -> void:
	var poly := PackedVector2Array(kulmat)
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var p := func(q: Vector2, t: float) -> Vector3:
		return Vector3(q.x, q.y, t) if pitkittain else Vector3(t, q.y, q.x)
	var alku := minf(a, b)
	var loppu := maxf(a, b)
	var kolmiot: Array = []
	var ix := Geometry2D.triangulate_polygon(poly)
	for i in range(0, ix.size(), 3):
		var q: Array = [poly[ix[i]], poly[ix[i + 1]], poly[ix[i + 2]]]
		if Geometry2D.is_polygon_clockwise(PackedVector2Array(q)):
			q.reverse()
		kolmiot.append([p.call(q[0], loppu), p.call(q[2], loppu), p.call(q[1], loppu)])
		kolmiot.append([p.call(q[0], alku), p.call(q[1], alku), p.call(q[2], alku)])
	for i in poly.size():
		var q0 := poly[i]
		var q1 := poly[(i + 1) % poly.size()]
		kolmiot.append([p.call(q0, alku), p.call(q0, loppu), p.call(q1, loppu)])
		kolmiot.append([p.call(q0, alku), p.call(q1, loppu), p.call(q1, alku)])
	for c: Array in kolmiot:
		if not pitkittain:  # (z, y, x) on peilikuva: kiertosuunta vaihtuu
			c.reverse()
		for v: Vector3 in c:
			st.set_color(vari)
			st.add_vertex(v)


## Pyörä omana solmunaan (pyörii rotation.x): rengas, vanne, napa, pultit ja kuviopalat.
static func _pyora(juuri: Node3D, paikka: Vector3, r: float, leveys: float, ulos: float) -> Node3D:
	var p := Node3D.new()
	juuri.add_child(p)
	B.mesh(p, B.cyl(r - 0.012, r - 0.012, leveys, 24), Vector3.ZERO, KUMI, Vector3(0, 0, 90))
	B.mesh(p, B.cyl(r * 0.9, r * 0.9, leveys + 0.03, 24), Vector3.ZERO, KUMI.lightened(0.04), Vector3(0, 0, 90))
	B.mesh(p, B.cyl(r * 0.56, r * 0.56, leveys + 0.036, 20), Vector3.ZERO, VIHREA.darkened(0.1), Vector3(0, 0, 90))
	B.mesh(p, B.cyl(r * 0.44, r * 0.44, leveys + 0.04, 20), Vector3.ZERO, VIHREA.darkened(0.45), Vector3(0, 0, 90))
	B.mesh(p, B.cyl(r * 0.2, r * 0.2, leveys + 0.09, 14), Vector3.ZERO, VIHREA.darkened(0.15), Vector3(0, 0, 90))
	for i in 6:
		var a := i * TAU / 6.0
		B.mesh(p, B.cyl(0.014, 0.014, 0.02, 6), Vector3(ulos * (leveys * 0.5 + 0.025), cos(a) * r * 0.32, sin(a) * r * 0.32), Color(0.4, 0.4, 0.37), Vector3(0, 0, 90))
	for i in 22:
		var a := i * TAU / 22.0
		for sx: float in [-1.0, 1.0]:
			B.mesh(p, B.boxm(Vector3(leveys * 0.44, 0.026, r * 0.13)), Vector3(sx * leveys * 0.26, cos(a + sx * 0.07) * (r - 0.012), sin(a + sx * 0.07) * (r - 0.012)),
				KUMI.lightened(0.03), Vector3(rad_to_deg(a + sx * 0.07), 0, 0))
	B.merge(p)
	p.position = paikka  # vasta nyt: puun ulkopuolella merge ei erota juuren siirtymää
	return p


## Suorakaideprofiilinen palkki kahden pisteen välille.
static func _palkki(n: Node3D, a: Vector3, b: Vector3, leveys: float, korkeus: float, vari: Color) -> void:
	var mi := B.mesh(n, B.boxm(Vector3(leveys, korkeus, a.distance_to(b))), (a + b) * 0.5, vari)
	mi.basis = Basis.looking_at(b - a, Vector3.UP)
