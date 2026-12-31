extends RefCounted
## Heittimen suuntain (KRH SNT): vaakarunko, sivun asteikkokehä ja mikrometrilevy, korkoasteikko ja alaviisto korkonuppi,
## yläpäässä kollimaattori (musta laatikko ja uritettu pyörä).  Mitat metreinä, origo rungon keskellä, +Z suuntaajaan päin.

const B := preload("res://scripts/build.gd")

const RUNKO := Color(0.28, 0.295, 0.21)
const MAALI := preload("res://shaders/suuntaimen_maali.gdshader")
const MESSINKI := Color(0.5, 0.42, 0.27)
const MUSTA := Color(0.045, 0.047, 0.045)
const KROMI := Color(0.62, 0.63, 0.62)
const LEVY := Color(0.74, 0.75, 0.73)
const PUNAINEN := Color(0.75, 0.08, 0.06)
const IKKUNA := Vector3(-0.022, 0.112, 0.034)  # kollimaattorin ikkunan keskikohta
const IKKUNA_KOKO := Vector2(0.052, 0.026)
const KEHA_R := 0.037
const NUPIN_SUUNTA := Vector3(0.42, -0.72, 0.55)


## Yhden aineen palat yhdeksi verkoksi, jolla on aineen oma pinta (väri tulee verteksistä).
static var _aineet := {}


static func _aine(nimi: String) -> Material:
	if not _aineet.has(nimi):
		if nimi == "maali":
			var v := ShaderMaterial.new()
			v.shader = MAALI
			_aineet[nimi] = v
		else:
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.metallic = 0.55 if nimi == "metalli" else 0.0
			m.roughness = 0.36 if nimi == "metalli" else 0.5
			_aineet[nimi] = m
	return _aineet[nimi]


static func _yhdista(n: Node3D, aine: String) -> void:
	B.merge(n)
	(n.get_child(n.get_child_count() - 1) as MeshInstance3D).material_override = _aine(aine)


static func tee() -> Node3D:
	var juuri := Node3D.new()
	var k := Node3D.new()  # liikkumattomat osat aineittain: maalattu runko, mustat osat ja paljas metalli
	var musta := Node3D.new()
	var metalli := Node3D.new()
	for n: Node3D in [k, musta, metalli]:
		juuri.add_child(n)
	# Kahdeksankulmainen runko, alakisko ja vasemman pään uritettu nuppi vipuineen.
	for i in 4:
		B.mesh(k, B.boxm(Vector3(0.112, 0.066, 0.066 * tan(PI / 8.0))), Vector3.ZERO, RUNKO, Vector3(45.0 * i, 0, 0))
	_lierio(metalli, 0.0375, 0.005, Vector3(-0.0545, 0, 0), Vector3.RIGHT, MESSINKI)
	_lierio(metalli, 0.0355, 0.004, Vector3(-0.059, 0, 0), Vector3.RIGHT, MESSINKI.darkened(0.35))
	var kisko := CapsuleMesh.new()
	kisko.radius = 0.0145
	kisko.height = 0.128
	kisko.radial_segments = 28
	kisko.rings = 8
	B.mesh(k, kisko, Vector3(-0.004, -0.044, 0.019), RUNKO, Vector3(0, 0, 90))
	B.mesh(k, B.boxm(Vector3(0.112, 0.013, 0.036)), Vector3(-0.004, -0.0365, 0.002), RUNKO)
	for x: float in [-0.037, 0.043]:  # soikeat syvennykset kiskon päällä
		B.mesh(musta, B.capsule(0.0042, 0.024), Vector3(x, -0.0312, 0.017), MUSTA, Vector3(0, 0, 90))
	_uritettu(musta, 0.029, 0.026, Vector3(-0.074, 0, 0), Vector3.RIGHT)
	_lierio(metalli, 0.0235, 0.002, Vector3(-0.088, 0, 0), Vector3.RIGHT, KROMI)
	B.tube(musta, Vector3(-0.07, 0.031, 0.004), Vector3(-0.104, 0.046, 0.012), 0.0045, MUSTA)
	B.tube(musta, Vector3(-0.05, 0.035, 0), Vector3(-0.07, 0.031, 0.004), 0.006, MUSTA)
	_ruuvi(metalli, Vector3(-0.064, 0.036, 0.0085), 0.0042, 20.0)
	_teksti(juuri, "KRH SNT", Vector3(-0.0385, 0.0075, 0.0336), 12, LEVY)
	_teksti(juuri, "№ 004", Vector3(-0.0385, -0.0035, 0.0336), 12, LEVY)
	# Kiinnitys poikkiputkeen: maalattu laippa kiiltävin reunoin, lukitusvipu ja musta putki oikealle.
	_lierio(k, 0.044, 0.016, Vector3(0.072, 0, 0), Vector3.RIGHT, RUNKO)
	_lierio(metalli, 0.0446, 0.002, Vector3(0.0635, 0, 0), Vector3.RIGHT, KROMI)
	_lierio(metalli, 0.0446, 0.002, Vector3(0.0805, 0, 0), Vector3.RIGHT, KROMI)
	_lierio(metalli, 0.039, 0.013, Vector3(0.088, 0, 0), Vector3.RIGHT, KROMI.darkened(0.25))
	_lierio(musta, 0.028, 0.09, Vector3(0.138, 0, 0), Vector3.RIGHT, MUSTA)
	B.tube(musta, Vector3(0.076, 0.046, 0.016), Vector3(0.092, 0.004, 0.05), 0.0065, MUSTA)
	B.tube(musta, Vector3(0.092, 0.004, 0.05), Vector3(0.11, -0.012, 0.052), 0.005, MUSTA)
	_ruuvi(metalli, Vector3(0.0785, 0.041, 0.0245), 0.0045, -35.0)
	# Korkoasteikko: levy rungon oikeassa päässä, numerot sadoittain.
	B.mesh(metalli, B.boxm(Vector3(0.021, 0.064, 0.008)), Vector3(0.05, 0.002, 0.032), LEVY)
	B.mesh(metalli, B.boxm(Vector3(0.0235, 0.0665, 0.0065)), Vector3(0.05, 0.002, 0.032), KROMI.darkened(0.35))
	for i in 15:
		var y := -0.027 + i * 0.0041
		B.mesh(metalli, B.boxm(Vector3(0.006, 0.0005, 0.001)), Vector3(0.043, y, 0.0365), MUSTA)
		_teksti(juuri, str(i), Vector3(0.054, y, 0.0366), 8, MUSTA)
	var viisari := Node3D.new()
	juuri.add_child(viisari)
	B.mesh(viisari, B.boxm(Vector3(0.009, 0.0014, 0.0015)), Vector3(0.039, 0, 0.037), PUNAINEN)
	# Sivun asteikkokehä (kokonaiset sadat) ja sen lukuviiva.
	var keha := Node3D.new()
	juuri.add_child(keha)
	B.mesh(keha, B.cyl(KEHA_R, KEHA_R, 0.015, 60), Vector3.ZERO, LEVY)
	B.mesh(keha, B.cyl(KEHA_R - 0.002, KEHA_R, 0.002, 60), Vector3(0, 0.0085, 0), KROMI)
	for i in 60:
		var a := i * TAU / 60.0
		var viiva := B.mesh(keha, B.boxm(Vector3(0.0006, 0.004, 0.0006)), Vector3(sin(a), 0, cos(a)) * (KEHA_R + 0.0002) + Vector3(0, 0.005, 0), MUSTA)
		viiva.rotation.y = a
		if i % 2 == 0:
			var l := _teksti(keha, str(i), Vector3(sin(a), 0, cos(a)) * (KEHA_R + 0.0006) + Vector3(0, -0.0015, 0), 14,
				PUNAINEN if i == 30 else MUSTA)
			l.rotation.y = a
	_yhdista(keha, "metalli")  # ennen siirtoa: verkko lasketaan solmun omassa avaruudessa
	keha.position = Vector3(0, 0.041, 0)
	_lierio(k, KEHA_R + 0.0015, 0.004, Vector3(0, 0.0318, 0), Vector3.UP, RUNKO)
	B.mesh(musta, B.boxm(Vector3(0.0022, 0.012, 0.0015)), Vector3(0, 0.051, KEHA_R + 0.0015), PUNAINEN)
	# Sivun mikrometrilevy edessä: kymmenet ja ykköset.
	var mikro := Node3D.new()
	juuri.add_child(mikro)
	B.mesh(mikro, B.cyl(0.0263, 0.027, 0.012, 60), Vector3.ZERO, LEVY, Vector3(90, 0, 0))
	for i in 100:
		var a := i * TAU / 100.0
		var viiva := B.mesh(mikro, B.boxm(Vector3(0.00045, 0.0045 if i % 10 == 0 else 0.0034 if i % 5 == 0 else 0.0022, 0.0006)),
			Vector3(sin(a), cos(a), 0) * (0.0258 - (0.00225 if i % 10 == 0 else 0.0017 if i % 5 == 0 else 0.0011)) + Vector3(0, 0, 0.0062), MUSTA)
		viiva.rotation.z = -a
		if i % 10 == 0:
			var l := _teksti(mikro, str(i), Vector3(sin(a) * 0.0178, cos(a) * 0.0178, 0.0064), 15, PUNAINEN if i == 0 else MUSTA)
			l.rotation.z = -a
	B.mesh(mikro, B.cyl(0.0108, 0.0115, 0.006, 32), Vector3(0, 0, 0.008), KROMI, Vector3(90, 0, 0))  # napa ja sen kaksi tapinreikää
	B.mesh(mikro, B.cyl(0.0092, 0.0092, 0.0066, 32), Vector3(0, 0, 0.008), RUNKO.darkened(0.45), Vector3(90, 0, 0))
	for sx: float in [-1.0, 1.0]:
		B.mesh(mikro, B.cyl(0.0021, 0.0021, 0.0072, 14), Vector3(sx * 0.0052, sx * 0.002, 0.008), KROMI, Vector3(90, 0, 0))
		B.mesh(mikro, B.cyl(0.0014, 0.0014, 0.0076, 14), Vector3(sx * 0.0052, sx * 0.002, 0.008), MUSTA, Vector3(90, 0, 0))
	_yhdista(mikro, "metalli")  # ennen siirtoa: verkko lasketaan solmun omassa avaruudessa
	mikro.position = Vector3(0.006, -0.003, 0.047)
	# Pisaranmuotoinen osoitinlevy kiekon takana: kärki ja punainen kolmio lukukohdassa, reunassa paljas metalli.
	_pisara(metalli, 0.0322, 0.0398, 0.012, 0.0365, KROMI)
	_pisara(k, 0.0312, 0.0382, 0.012, 0.0375, RUNKO)
	var kolmio := PrismMesh.new()
	kolmio.size = Vector3(0.008, 0.0075, 0.002)
	B.mesh(musta, kolmio, Vector3(0.006, 0.0285, 0.0432), PUNAINEN)
	# Kollimaattori: varsi, pyöreä pesä, uritettu pyörä oikealla ja musta laatikko vasemmalle.
	B.mesh(k, B.cyl(0.015, 0.022, 0.05, 20), Vector3(0.012, 0.072, -0.004), RUNKO)
	_lierio(k, 0.031, 0.034, Vector3(0.024, 0.112, -0.004), Vector3.RIGHT, RUNKO)
	_lierio(metalli, 0.0318, 0.0025, Vector3(0.0405, 0.112, -0.004), Vector3.RIGHT, KROMI)
	_lierio(metalli, 0.022, 0.003, Vector3(0.0635, 0.112, -0.004), Vector3.RIGHT, KROMI.darkened(0.2))
	_uritettu(musta, 0.032, 0.022, Vector3(0.052, 0.112, -0.004), Vector3.RIGHT)
	var w := IKKUNA_KOKO.x * 0.5
	var h := IKKUNA_KOKO.y * 0.5
	for sy: float in [-1.0, 1.0]:
		B.mesh(musta, B.boxm(Vector3(IKKUNA_KOKO.x + 0.012, 0.007, 0.038)), IKKUNA + Vector3(0, sy * (h + 0.0035), -0.019), MUSTA)
		B.mesh(musta, B.boxm(Vector3(0.006, IKKUNA_KOKO.y + 0.002, 0.038)), IKKUNA + Vector3(sy * (w + 0.003), 0, -0.019), MUSTA)
	B.mesh(musta, B.boxm(Vector3(IKKUNA_KOKO.x, IKKUNA_KOKO.y, 0.004)), IKKUNA + Vector3(0, 0, -0.03), Color(0.02, 0.024, 0.02))
	B.mesh(metalli, B.boxm(Vector3(0.004, 0.02, 0.004)), IKKUNA + Vector3(-w - 0.008, 0.012, -0.012), KROMI)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			_ruuvi(metalli, IKKUNA + Vector3(sx * (w + 0.0032), sy * (h + 0.0036), 0.0002), 0.0016, 40.0 * sx * sy)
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
	_yhdista(rumpu, "metalli")
	_yhdista(k, "maali")
	_yhdista(musta, "musta")
	_yhdista(metalli, "metalli")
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
	var m := B.mesh(p, B.cyl(sade, sade, pituus, 48), paikka, vari)
	m.basis = Basis(Quaternion(Vector3.UP, akseli))


## Uraruuvin kanta suuntaajaan päin.
static func _ruuvi(p: Node3D, paikka: Vector3, sade: float, kulma: float) -> void:
	B.mesh(p, B.cyl(sade * 0.85, sade, sade * 0.7, 20), paikka, KROMI, Vector3(90, 0, 0))
	B.mesh(p, B.boxm(Vector3(sade * 1.6, sade * 0.3, 0.001)), paikka + Vector3(0, 0, sade * 0.35), MUSTA, Vector3(0, 0, kulma))


## Pisara: ympyrä (sade), josta sivut lähtevät tangentteina kärkeen (karki, etäisyys keskeltä ylös).
static func _pisara(p: Node3D, sade: float, karki: float, paksuus: float, z: float, vari: Color) -> void:
	var keski := Vector3(0.006, -0.003, z)
	B.mesh(p, B.cyl(sade, sade, paksuus, 60), keski, vari, Vector3(90, 0, 0))
	var y := sade * sade / karki  # tangenttipisteet
	var kiila := PrismMesh.new()
	kiila.size = Vector3(2.0 * sade * sqrt(1.0 - y / karki), karki - y, paksuus)
	B.mesh(p, kiila, keski + Vector3(0, (y + karki) * 0.5, 0), vari)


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
