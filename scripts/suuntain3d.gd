extends SubViewport
## Suuntaajan suuntain 3D:nä: rummut ja kuplat ovat kiinni samassa laitteessa. Sivurumpu pyörii pystyakselin ympäri
## (luvut kasvavat oikealle, ←→) ja kororumpu vaaka-akselin ympäri (luvut kasvavat alas, ↑↓). Kierros on 100 piirua,
## sadat näkyvät erillisessä ikkunassa. Oma maailma ja kamera; piirretään vain, kun peli pyytää (paivita).

const B := preload("res://scripts/build.gd")

const ASTE := TAU / 100.0  # rummun kierto piirua kohti
const R := 0.5  # rumpujen säde
const RUNKO := Color(0.22, 0.26, 0.15)
const TUMMA := Color(0.07, 0.08, 0.07)
const ASTEIKKO := Color(0.9, 0.9, 0.84)
const KULTA := Color(1.0, 0.82, 0.25)
const PUNAINEN := Color(0.85, 0.12, 0.08)
const KUPLA_VARA := 0.24  # kuplan liike putkessa keskeltä reunaan
const KATSE := Vector3(0.02, 0.06, 0.0)  # kameran katsepiste ja suunta siitä kameraan
const SUUNTA := Vector3(0.02, 0.16, 1.0)
const ALA := Vector2(2.95, 3.25)  # näkyviin mahtuva leveys ja korkeus katsepisteen tasossa
const APU_ALA := Vector2(2.7, 1.9)  # apusuuntaajalla pelkät kuplat ja kammet
## Kuplien ja niiden nimien paikat [suuntaimessa, apusuuntaajalla kampien yllä]: [korokupla, sivukupla].
const KUPLAT := [[Vector3(-0.92, -0.3, 0.42), Vector3(-0.65, 0.25, 0.0)], [Vector3(-0.3, -0.62, 0.42), Vector3(0.65, 0.05, 0.0)]]
const NIMET := [[Vector3(0, 0.49, 0), Vector3(0, 0.52, 0)], [Vector3(0, -0.2, 0), Vector3(0, 0.22, 0)]]
const KAMMET := [Vector3(-0.8, -1.16, 0.3), Vector3(-0.65, -0.5, 0.0), Vector3(0.65, -0.5, 0.0)]

var _kamera: Camera3D
var _rummut: Array[Node3D] = []  # [sivu, koro]
var _merkit: Array[Node3D] = []  # käskyn lukema rummussa
var _sadat: Array[Label3D] = []
var _lukemat: Array[Label3D] = []
var _laite: Node3D  # suuntaimen runko ja rummut: vain suuntaajalla
var _kuplarungot: Array[Node3D] = []
var _kuplat: Array[MeshInstance3D] = []  # [korokupla, sivukupla]
var _kuplatekstit: Array[Label3D] = []
var _rumputekstit: Array[Label3D] = []
var _kammet: Array[Node3D] = []  # [suuntakampi (suuntaaja), korkokampi, sivukampi (apusuuntaaja)]
var _kampitekstit: Array[Label3D] = []

func _init() -> void:
	own_world_3d = true
	transparent_bg = true  # pelin tumman rajauksen päälle
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	var ymparisto := WorldEnvironment.new()
	ymparisto.environment = Environment.new()
	ymparisto.environment.background_mode = Environment.BG_CLEAR_COLOR
	ymparisto.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ymparisto.environment.ambient_light_color = Color(0.75, 0.78, 0.8)
	ymparisto.environment.ambient_light_energy = 0.55
	add_child(ymparisto)
	var valo := DirectionalLight3D.new()
	valo.rotation_degrees = Vector3(-40, -30, 0)
	add_child(valo)
	_kamera = Camera3D.new()
	_kamera.fov = 40.0
	add_child(_kamera)
	_laite = Node3D.new()
	add_child(_laite)
	_rakenna_runko()
	_rakenna_rumpu(false, Vector3(0, 0.28, 0.12))
	_rakenna_rumpu(true, Vector3(1.0, -0.22, 0.12))
	_rakenna_kupla(true, KUPLAT[0][0])
	_rakenna_kupla(false, KUPLAT[1][0])
	_rakenna_kampi("SUUNTAKAMPI ←→", KAMMET[0])
	_rakenna_kampi("KORKOKAMPI ↑↓", KAMMET[1])
	_rakenna_kampi("SIVUKAMPI ←→", KAMMET[2])


## Liikkumattomat osat yhdeksi verkoksi.
func _rakenna_runko() -> void:
	var n := Node3D.new()
	_laite.add_child(n)
	B.mesh(n, B.boxm(Vector3(1.9, 0.72, 0.5)), Vector3(-0.3, -0.42, 0.02), RUNKO)
	B.mesh(n, B.cyl(0.34, 0.4, 0.3, 24), Vector3(0, -0.06, 0.12), TUMMA)
	B.mesh(n, B.cyl(0.24, 0.24, 0.45, 24), Vector3(0, 0.75, 0.0), RUNKO)  # okulaarin varsi
	B.mesh(n, B.cyl(0.2, 0.2, 0.7, 24), Vector3(0, 1.05, 0.12), RUNKO, Vector3(70, 0, 0))
	B.mesh(n, B.cyl(0.27, 0.22, 0.22, 24), Vector3(0, 1.17, 0.48), TUMMA, Vector3(70, 0, 0))
	B.mesh(n, B.cyl(0.13, 0.13, 0.5, 16), Vector3(0.55, -0.22, 0.12), TUMMA, Vector3(0, 0, 90))  # kororummun akseli
	B.mesh(n, B.cyl(0.07, 0.07, 1.1, 12), Vector3(-0.3, -1.25, 0.0), TUMMA)  # jalka heittimeen
	for x: float in [-1.14, 0.54]:
		for y: float in [-0.14, -0.7]:
			B.mesh(n, B.cyl(0.04, 0.04, 0.03, 8), Vector3(x, y, 0.28), TUMMA, Vector3(90, 0, 0))
	B.merge(n)
	_teksti(n, "SUUNTAIN", Vector3(0.28, -0.4, 0.275), 40, ASTEIKKO)


func _rakenna_rumpu(koro: bool, paikka: Vector3) -> void:
	var kiinteä := Node3D.new()
	kiinteä.position = paikka
	_laite.add_child(kiinteä)
	var rumpu := Node3D.new()
	kiinteä.add_child(rumpu)
	_rummut.append(rumpu)
	var akseli := Vector3(0, 0, 90) if koro else Vector3.ZERO
	var leveys := 0.5 if koro else 0.34
	B.mesh(rumpu, B.cyl(R - 0.01, R - 0.01, leveys, 48), Vector3.ZERO, TUMMA, akseli)
	var reuna := Vector3(leveys * 0.5 + 0.09, 0, 0) if koro else Vector3(0, -leveys * 0.5 - 0.04, 0)
	B.mesh(rumpu, B.cyl(R * 0.82, R * 0.82, 0.18 if koro else 0.08, 20), reuna, RUNKO, akseli)
	for m in 100:
		var pituus := 0.1 if m % 10 == 0 else (0.075 if m % 5 == 0 else 0.045)
		var viiva := Node3D.new()
		rumpu.add_child(viiva)
		if koro:
			viiva.rotation.x = m * ASTE
			B.mesh(viiva, B.boxm(Vector3(pituus, 0.007, 0.004)), Vector3(-leveys * 0.5 + pituus * 0.5, 0, R), ASTEIKKO)
		else:
			viiva.rotation.y = m * ASTE
			B.mesh(viiva, B.boxm(Vector3(0.007, pituus, 0.004)), Vector3(0, leveys * 0.5 - pituus * 0.5, R), ASTEIKKO)
	B.merge(rumpu)
	for m in range(0, 100, 10):
		var varsi := Node3D.new()
		rumpu.add_child(varsi)
		if koro:
			varsi.rotation.x = m * ASTE
		else:
			varsi.rotation.y = m * ASTE
		_teksti(varsi, "%02d" % m, Vector3(0.07 if koro else 0.0, 0.0 if koro else -0.03, R + 0.006), 64, ASTEIKKO)
	var merkki := Node3D.new()
	rumpu.add_child(merkki)
	_merkit.append(merkki)
	B.mesh(merkki, B.boxm(Vector3(0.06, 0.02, 0.012) if koro else Vector3(0.02, 0.06, 0.012)),
		Vector3(-leveys * 0.5 - 0.02, 0, R) if koro else Vector3(0, leveys * 0.5 + 0.02, R), KULTA)
	# Kiinteä lukemaviiva rummun edessä.
	if koro:
		B.mesh(kiinteä, B.boxm(Vector3(0.12, 0.012, 0.012)), Vector3(-leveys * 0.5 - 0.02, 0, R + 0.02), PUNAINEN)
	else:
		B.mesh(kiinteä, B.boxm(Vector3(0.012, 0.12, 0.012)), Vector3(0, leveys * 0.5 + 0.02, R + 0.02), PUNAINEN)
	var alla := Vector3(0.02, -R - 0.17, R * 0.7) if koro else Vector3(0, -0.3, R + 0.08)
	var ikkuna := alla + Vector3(-0.3 if koro else -0.44, 0, 0)
	B.mesh(kiinteä, B.boxm(Vector3(0.2, 0.16, 0.02)), ikkuna - Vector3(0, 0, 0.015), ASTEIKKO)
	_sadat.append(_teksti(kiinteä, "", ikkuna, 72, TUMMA, 0))
	_lukemat.append(_teksti(kiinteä, "", alla, 80, ASTEIKKO))
	_rumputekstit.append(_teksti(kiinteä, "", alla + Vector3(0, -0.15, 0), 44, KULTA))


func _rakenna_kupla(pysty: bool, paikka: Vector3) -> void:
	var n := Node3D.new()
	n.position = paikka
	if pysty:
		n.rotation_degrees.z = -90.0  # paikallinen +X osoittaa alas
	add_child(n)
	_kuplarungot.append(n)
	B.mesh(n, B.boxm(Vector3(0.82, 0.22, 0.14)), Vector3(0, 0, -0.08), TUMMA)
	B.mesh(n, B.boxm(Vector3(0.72, 0.14, 0.02)), Vector3(0, 0, 0.0), Color(0.6, 0.78, 0.28))
	for x: float in [-0.11, 0.11]:
		B.mesh(n, B.boxm(Vector3(0.012, 0.14, 0.012)), Vector3(x, 0, 0.045), PUNAINEN)
	var kupla := B.mesh(n, B.capsule(0.052, 0.2), Vector3(0, 0, 0.02), ASTEIKKO, Vector3(0, 0, 90))
	kupla.scale.z = 0.4
	_kuplat.append(kupla)
	_kuplatekstit.append(_teksti(self, "KOROKUPLA" if pysty else "SIVUKUPLA", paikka + NIMET[0 if pysty else 1][0], 32, ASTEIKKO))


## Käsipyörä: kehä, puolat ja nuppi. Kääntyy z-akselin ympäri.
func _rakenna_kampi(nimi: String, paikka: Vector3) -> void:
	var n := Node3D.new()
	n.position = paikka
	add_child(n)
	var pyora := Node3D.new()
	n.add_child(pyora)
	_kammet.append(n)
	var keha := TorusMesh.new()
	keha.inner_radius = 0.17
	keha.outer_radius = 0.23
	B.mesh(pyora, keha, Vector3.ZERO, RUNKO, Vector3(90, 0, 0))
	for kulma: float in [0.0, 60.0, 120.0]:
		B.mesh(pyora, B.boxm(Vector3(0.36, 0.035, 0.035)), Vector3.ZERO, TUMMA, Vector3(0, 0, kulma))
	B.mesh(pyora, B.cyl(0.05, 0.05, 0.14, 12), Vector3(0.2, 0, 0.06), ASTEIKKO, Vector3(90, 0, 0))
	B.merge(pyora)
	_kampitekstit.append(_teksti(n, nimi, Vector3(0, -0.32, 0), 40, ASTEIKKO))


func _teksti(vanhempi: Node, teksti: String, paikka: Vector3, koko: int, vari: Color, reunus := 8) -> Label3D:
	var l := Label3D.new()
	l.text = teksti
	l.position = paikka
	l.font_size = koko
	l.pixel_size = 0.0018
	l.modulate = vari
	l.outline_size = reunus
	l.double_sided = false
	vanhempi.add_child(l)
	return l


## Rummut, käsky, kuplat ja kammet ajan tasalle ja yksi ruutu piirtoon. Kuplat -1..1 (0 = keskellä). aktiivinen =
## [sivu, koro]: käännettävän rummun lukema on kullanvärinen. Suuntaajalla näkyy koko suuntain ja suuntakampi,
## apusuuntaajalla vain kuplat sekä korko- ja sivukampi. kammet = [suunta, korko, sivu] (rad), kampi_vuorossa =
## pelaajan kampi on nyt käytössä.
func paivita(koko: Vector2i, sivu: float, koro: float, kasky_sivu: float, kasky_koro: float,
		korokupla: float, sivukupla: float, aktiivinen: Array,
		apu: bool, kammet: Array, kampi_vuorossa: bool) -> void:
	size = koko
	var arvot := [sivu, koro]
	var kaskyt := [kasky_sivu, kasky_koro]
	for i in 2:
		var v: float = arvot[i]
		var kulma := -fposmod(v, 100.0) * ASTE
		if i == 0:
			_rummut[i].rotation.y = kulma
			_merkit[i].rotation.y = fposmod(kaskyt[i], 100.0) * ASTE
		else:
			_rummut[i].rotation.x = kulma
			_merkit[i].rotation.x = fposmod(kaskyt[i], 100.0) * ASTE
		_merkit[i].visible = absf(kaskyt[i] - v) <= 30.0  # kauempana merkki näyttäisi väärän sadan
		var n := int(roundf(v))
		_sadat[i].text = str(n / 100)
		_lukemat[i].text = "%d-%02d" % [n / 100, n % 100] if i == 0 else str(n)
		_lukemat[i].modulate = KULTA if aktiivinen[i] else ASTEIKKO
	_rumputekstit[0].text = "SIVU" if apu else "SIVU  ←→"
	_rumputekstit[1].text = "KORO" if apu else "KORO  ↑↓"
	_laite.visible = not apu
	var m := 1 if apu else 0
	for i in 2:
		_kuplarungot[i].position = KUPLAT[i][m]
		_kuplatekstit[i].position = KUPLAT[i][m] + NIMET[i][m]
	for i in 3:
		_kammet[i].visible = apu == (i > 0)
		(_kammet[i].get_child(0) as Node3D).rotation.z = -float(kammet[i])
		_kampitekstit[i].modulate = KULTA if kampi_vuorossa else ASTEIKKO
	var k := [korokupla, sivukupla]
	for i in 2:
		var x := clampf(k[i], -1.0, 1.0)
		_kuplat[i].position.x = x * KUPLA_VARA
		_kuplat[i].material_override = B.mat(Color(0.3, 1.0, 0.4) if absf(x) < 0.2 else Color(0.96, 0.98, 0.88))
	var ala := APU_ALA if apu else ALA
	var katse := Vector3.ZERO if apu else KATSE
	var korkeus := maxf(ala.y, ala.x * koko.y / maxf(koko.x, 1))
	var etaisyys := korkeus * 0.5 / tan(deg_to_rad(_kamera.fov) * 0.5)
	_kamera.look_at_from_position(katse + SUUNTA.normalized() * etaisyys, katse)
	render_target_update_mode = SubViewport.UPDATE_ONCE
