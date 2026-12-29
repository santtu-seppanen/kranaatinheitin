extends RefCounted
## Heittimen suuntain (KRH SNT): vaakarunko, sivun asteikkokehä ja mikrometrilevy, korkoasteikko ja alaviisto korkonuppi,
## yläpäässä kollimaattori (musta laatikko ja uritettu pyörä).  Mitat metreinä, origo rungon keskellä, +Z suuntaajaan päin.

const B := preload("res://scripts/build.gd")

const RUNKO := Color(0.31, 0.33, 0.2)
const MUSTA := Color(0.045, 0.047, 0.045)
const KROMI := Color(0.62, 0.63, 0.62)
const LEVY := Color(0.82, 0.83, 0.8)
const PUNAINEN := Color(0.75, 0.08, 0.06)
const IKKUNA := Vector3(-0.022, 0.112, 0.034)  # kollimaattorin ikkunan keskikohta
const IKKUNA_KOKO := Vector2(0.052, 0.026)
const KEHA_R := 0.037
const NUPIN_SUUNTA := Vector3(0.42, -0.72, 0.55)


static func tee() -> Node3D:
	var juuri := Node3D.new()
	var k := Node3D.new()  # liikkumattomat osat
	juuri.add_child(k)
	# Runko, alakahva ja vasemman pään uritettu nuppi vipuineen.
	_lierio(k, 0.033, 0.11, Vector3.ZERO, Vector3.RIGHT, RUNKO)
	_lierio(k, 0.036, 0.008, Vector3(-0.055, 0, 0), Vector3.RIGHT, Color(0.55, 0.45, 0.22))
	B.mesh(k, B.capsule(0.013, 0.135), Vector3(-0.004, -0.041, 0.006), RUNKO.darkened(0.12), Vector3(0, 0, 90))
	B.mesh(k, B.boxm(Vector3(0.1, 0.02, 0.03)), Vector3(-0.004, -0.031, 0.004), RUNKO.darkened(0.12))
	_uritettu(k, 0.029, 0.026, Vector3(-0.073, 0, 0), Vector3.RIGHT)
	B.tube(k, Vector3(-0.07, 0.031, 0.004), Vector3(-0.104, 0.046, 0.012), 0.0045, MUSTA)
	B.tube(k, Vector3(-0.05, 0.033, 0), Vector3(-0.07, 0.031, 0.004), 0.006, MUSTA)
	_teksti(juuri, "KRH SNT\nNo 004", Vector3(-0.0375, 0.012, 0.0335), 9, LEVY)
	# Kiinnitys poikkiputkeen: kromirengas, lukitusvipu ja musta putki oikealle.
	_lierio(k, 0.044, 0.018, Vector3(0.072, 0, 0), Vector3.RIGHT, KROMI)
	_lierio(k, 0.039, 0.014, Vector3(0.087, 0, 0), Vector3.RIGHT, KROMI.darkened(0.25))
	_lierio(k, 0.028, 0.09, Vector3(0.138, 0, 0), Vector3.RIGHT, MUSTA)
	B.tube(k, Vector3(0.076, 0.046, 0.016), Vector3(0.092, 0.004, 0.05), 0.0065, MUSTA)
	B.tube(k, Vector3(0.092, 0.004, 0.05), Vector3(0.11, -0.012, 0.052), 0.005, MUSTA)
	# Korkoasteikko: levy rungon oikeassa päässä, numerot sadoittain.
	B.mesh(k, B.boxm(Vector3(0.021, 0.064, 0.008)), Vector3(0.05, 0.002, 0.032), LEVY)
	for i in 15:
		var y := -0.027 + i * 0.0041
		B.mesh(k, B.boxm(Vector3(0.006, 0.0005, 0.001)), Vector3(0.043, y, 0.0365), MUSTA)
		_teksti(juuri, str(i), Vector3(0.054, y, 0.0366), 8, MUSTA)
	var viisari := Node3D.new()
	juuri.add_child(viisari)
	B.mesh(viisari, B.boxm(Vector3(0.009, 0.0014, 0.0015)), Vector3(0.039, 0, 0.037), PUNAINEN)
	# Sivun asteikkokehä (kokonaiset sadat) ja sen lukuviiva.
	var keha := Node3D.new()
	juuri.add_child(keha)
	B.mesh(keha, B.cyl(KEHA_R, KEHA_R, 0.015, 40), Vector3.ZERO, LEVY)
	for i in 60:
		var a := i * TAU / 60.0
		var viiva := B.mesh(keha, B.boxm(Vector3(0.0006, 0.004, 0.0006)), Vector3(sin(a), 0, cos(a)) * (KEHA_R + 0.0002) + Vector3(0, 0.005, 0), MUSTA)
		viiva.rotation.y = a
		if i % 2 == 0:
			var l := _teksti(keha, str(i), Vector3(sin(a), 0, cos(a)) * (KEHA_R + 0.0006) + Vector3(0, -0.0015, 0), 14,
				PUNAINEN if i == 30 else MUSTA)
			l.rotation.y = a
	B.merge(keha)  # ennen siirtoa: verkko lasketaan solmun omassa avaruudessa
	keha.position = Vector3(0, 0.041, 0)
	B.mesh(k, B.boxm(Vector3(0.0022, 0.012, 0.0015)), Vector3(0, 0.051, KEHA_R + 0.0015), PUNAINEN)
	# Sivun mikrometrilevy edessä: kymmenet ja ykköset.
	var mikro := Node3D.new()
	juuri.add_child(mikro)
	B.mesh(mikro, B.cyl(0.027, 0.027, 0.012, 36), Vector3.ZERO, LEVY, Vector3(90, 0, 0))
	for i in 50:
		var a := i * TAU / 50.0
		var viiva := B.mesh(mikro, B.boxm(Vector3(0.0005, 0.0045 if i % 5 == 0 else 0.0025, 0.0006)),
			Vector3(sin(a) * 0.0245, cos(a) * 0.0245, 0.0062), MUSTA)
		viiva.rotation.z = -a
		if i % 5 == 0:
			var l := _teksti(mikro, str(i * 2), Vector3(sin(a) * 0.0175, cos(a) * 0.0175, 0.0064), 15, MUSTA)
			l.rotation.z = -a
	B.mesh(mikro, B.cyl(0.009, 0.01, 0.011, 20), Vector3(0, 0, 0.01), MUSTA, Vector3(90, 0, 0))
	B.merge(mikro)  # ennen siirtoa: verkko lasketaan solmun omassa avaruudessa
	mikro.position = Vector3(0.006, -0.003, 0.047)
	B.mesh(k, B.cyl(0.033, 0.033, 0.014, 32), Vector3(0.006, -0.003, 0.036), RUNKO, Vector3(90, 0, 0))
	B.mesh(k, B.boxm(Vector3(0.004, 0.009, 0.002)), Vector3(0.006, 0.028, 0.052), PUNAINEN)
	# Kollimaattori: varsi, pyöreä pesä, uritettu pyörä oikealla ja musta laatikko vasemmalle.
	B.mesh(k, B.cyl(0.015, 0.022, 0.05, 20), Vector3(0.012, 0.072, -0.004), RUNKO)
	_lierio(k, 0.031, 0.034, Vector3(0.024, 0.112, -0.004), Vector3.RIGHT, RUNKO)
	_uritettu(k, 0.032, 0.022, Vector3(0.052, 0.112, -0.004), Vector3.RIGHT)
	var w := IKKUNA_KOKO.x * 0.5
	var h := IKKUNA_KOKO.y * 0.5
	for sy: float in [-1.0, 1.0]:
		B.mesh(k, B.boxm(Vector3(IKKUNA_KOKO.x + 0.012, 0.007, 0.038)), IKKUNA + Vector3(0, sy * (h + 0.0035), -0.019), MUSTA)
		B.mesh(k, B.boxm(Vector3(0.006, IKKUNA_KOKO.y + 0.002, 0.038)), IKKUNA + Vector3(sy * (w + 0.003), 0, -0.019), MUSTA)
	B.mesh(k, B.boxm(Vector3(IKKUNA_KOKO.x, IKKUNA_KOKO.y, 0.004)), IKKUNA + Vector3(0, 0, -0.03), Color(0.02, 0.024, 0.02))
	B.mesh(k, B.boxm(Vector3(0.004, 0.02, 0.004)), IKKUNA + Vector3(-w - 0.008, 0.012, -0.012), KROMI)
	# Korkonuppi: varsi ja uritettu rumpu alaviistoon eteen, asteikko rummun tyvessä.
	var s := NUPIN_SUUNTA.normalized()
	var tyvi := Vector3(0.026, -0.03, 0.012)
	B.tube(k, tyvi, tyvi + s * 0.04, 0.016, RUNKO.darkened(0.25))
	var nuppi := Node3D.new()
	nuppi.transform = Transform3D(Basis(Quaternion(Vector3.UP, s)), tyvi + s * 0.05)
	juuri.add_child(nuppi)
	var rumpu := Node3D.new()
	nuppi.add_child(rumpu)
	B.mesh(rumpu, B.cyl(0.0215, 0.0215, 0.016, 32), Vector3.ZERO, LEVY)
	for i in 10:
		var a := i * TAU / 10.0
		var l := _teksti(rumpu, str(i * 10), Vector3(sin(a) * 0.022, 0, cos(a) * 0.022), 10, MUSTA)
		l.rotation = Vector3(0, a, 0)
	_uritettu(rumpu, 0.028, 0.03, Vector3(0, 0.023, 0), Vector3.UP)
	B.mesh(rumpu, B.cyl(0.019, 0.019, 0.006, 24), Vector3(0, 0.041, 0), KROMI)
	B.mesh(rumpu, B.cyl(0.014, 0.014, 0.0062, 24), Vector3(0, 0.0412, 0), MUSTA)
	B.merge(rumpu)
	B.merge(k)
	juuri.set_meta("keha", keha)
	juuri.set_meta("mikro", mikro)
	juuri.set_meta("viisari", viisari)
	juuri.set_meta("rumpu", rumpu)
	return juuri


## Asteikot lukemaan: sivu ja koro piiruina.
static func aseta(n: Node3D, sivu: float, koro: float) -> void:
	(n.get_meta("keha") as Node3D).rotation.y = -sivu / 6000.0 * TAU
	(n.get_meta("mikro") as Node3D).rotation.z = fposmod(sivu, 100.0) / 100.0 * TAU
	(n.get_meta("viisari") as Node3D).position.y = -0.027 + clampf(koro / 100.0, 0.0, 14.0) * 0.0041
	(n.get_meta("rumpu") as Node3D).rotation.y = -fposmod(koro, 100.0) / 100.0 * TAU


static func _lierio(p: Node3D, sade: float, pituus: float, paikka: Vector3, akseli: Vector3, vari: Color) -> void:
	var m := B.mesh(p, B.cyl(sade, sade, pituus, 32), paikka, vari)
	m.basis = Basis(Quaternion(Vector3.UP, akseli))


## Musta uritettu säätöpyörä akselin suuntaan.
static func _uritettu(p: Node3D, sade: float, pituus: float, paikka: Vector3, akseli: Vector3) -> void:
	_lierio(p, sade - 0.0016, pituus, paikka, akseli, MUSTA)
	var q := Basis(Quaternion(Vector3.UP, akseli))
	for i in 36:
		var a := i * TAU / 36.0
		var ura := B.mesh(p, B.boxm(Vector3(0.0024, pituus - 0.003, 0.0024)), paikka + q * (Vector3(sin(a), 0, cos(a)) * (sade - 0.0012)), MUSTA.lightened(0.14))
		ura.basis = q * Basis(Vector3.UP, a)


static func _teksti(p: Node3D, teksti: String, paikka: Vector3, koko: int, vari: Color) -> Label3D:
	var l := Label3D.new()
	l.text = teksti
	l.position = paikka
	l.font_size = koko * 4
	l.pixel_size = 0.00011
	l.modulate = vari
	l.outline_size = 0
	l.double_sided = false
	p.add_child(l)
	return l
