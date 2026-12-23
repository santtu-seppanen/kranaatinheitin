extends Node
## Kiikarin testi: `godot --headless ./ -- --kiikaritesti`. Nuolet kääntävät kiikaria mutta eivät pöytäkirjaa, vaikean tason
## lukemat pitävät paikkansa, vihjeen arvoilla osuu maaliin ja usean kranaatin sarja hajautuu.

const G := preload("res://scripts/kranaatinheitin_game.gd")

var main: Node
var vikoja := 0


func _ready() -> void:
	_aja()


func _ok(ehto: bool, t: String) -> void:
	if ehto:
		print("OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _paina(a: String, alas: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = alas
	Input.parse_input_event(e)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _aja() -> void:
	await _odota(1.0)
	var peli: Node = main.get("game")
	peli.set("auto", true)
	peli.set("role", "johtaja")
	peli.set("taso", "vaikea")
	for menetelma: String in ["suora", "koord", "joukkue"]:
		peli.set("menetelma", menetelma)
		for ti in G.TARGETS.size():
			peli.set("target_i", ti)
			peli.call("_start_target")
			_vihje_osuu(peli, ti)
			_lukemat(peli, ti)
	_joukkue(peli)
	_hajonta(peli)
	peli.set("menetelma", "suora")
	await _kaanto(peli)
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)


## Laukaus annetuilla arvoilla; palauttaa iskemän paikan.
func _ammu(peli: Node, arvot: Vector2) -> Vector3:
	peli.set("tube_s", arvot.x)
	peli.set("tube_e", arvot.y)
	peli.set("tilt", 0.0)
	peli.call("_shoot")
	return (peli.get("_series") as Array)[-1][0]


func _vihje_osuu(peli: Node, ti: int) -> void:
	var m: Dictionary = G.TARGETS[ti]
	peli.set("_shots", 1)  # ensimmäisen laukauksen satunnaishajonta pois
	peli.set("_rounds", 1)
	peli.set("ordered_p", int(m.p))
	peli.set("ordered_s", 3000.0)
	peli.set("ordered_e", 500.0)
	var a: Vector2 = peli.call("oikeat_arvot", int(m.p))
	var teksti: String = peli.call("vihje_teksti")
	_ok("(%s)" % G.suunta_text(a.x) in teksti and "%+d" % int(a.x - 3000.0) in teksti and "%+d" % int(a.y - 500.0) in teksti, teksti)
	var ohi := _ammu(peli, a).distance_to(G.ground_at(m.s, m.r))
	_ok(ohi < 5.0, "maali %d: vihjeen arvoilla %.1f m maalista" % [ti + 1, ohi])
	peli.set("val_p", 5)
	_ok("panos 5 ei sovi" in String(peli.call("vihje_teksti")), "väärästä panoksesta vihje")
	peli.set("val_p", int(m.p))


## Iskemä 60 piirua oikealla ja 40 m pitkä (tähystäjästä katsottuna): lukemat näkyvät vasta ristikon ollessa kohdalla.
func _lukemat(peli: Node, ti: int) -> void:
	var m: Dictionary = G.TARGETS[ti]
	var silma: Vector3 = peli.call("_kiikari_silma")
	var d := G.ground_at(m.s, m.r) - silma
	d.y = 0.0
	var at := silma + d.normalized().rotated(Vector3.UP, -60.0 * G.MIL) * (d.length() + 40.0)
	peli.set("_series", [[at, at, true, true, G.OMA_RYHMA]])
	peli.set("_kiikari_sivu", 0.0)
	var l: Dictionary = peli.call("kiikari_lukemat")
	_ok(absf(l.maali - d.length()) <= 2.5 and l.iskema < 0.0 and l.sivu == 0.0, "ristikko maalissa: %s" % l)
	peli.set("_kiikari_sivu", 60.0)
	l = peli.call("kiikari_lukemat")
	_ok(l.maali < 0.0 and absf(l.iskema - d.length() - 40.0) <= 2.5 and l.sivu == -60.0, "ristikko iskemässä: %s" % l)


## Joukkue: muut ryhmät ampuvat käsketyillä arvoilla (oman heittimen suuntausvirhe ei vaikuta niihin), iskemät ovat ryhmien
## paikkojen verran sivussa ja TJ:n korjaus lasketaan keskipisteestä. Aseman kuvakulmissa ryhmien paikat eivät näy.
func _joukkue(peli: Node) -> void:
	var m: Dictionary = G.TARGETS[0]
	peli.set("menetelma", "joukkue")
	peli.set("target_i", 0)
	peli.call("_start_target")
	peli.set("_tuuli", Vector3.ZERO)
	peli.set("_rounds", 1)
	peli.set("_teho", false)
	peli.set("ordered_p", int(m.p))
	peli.set("ordered_s", float(m.s))
	peli.set("ordered_e", G.e_for(m.r, m.p))
	peli.set("phase", "ammunta")
	(peli.get("_series") as Array).clear()
	var tp := G.ground_at(m.s, m.r)
	for nro: int in G.MUUT_RYHMAT:
		peli.call("_ryhma_ampuu", nro)
		var sr: Array = (peli.get("_series") as Array)[-1]
		var ero: Vector3 = sr[0] - tp - G.MUUT_RYHMAT[nro][0]
		_ok(Vector2(ero.x, ero.z).length() < 0.5 and sr[4] == nro, "ryhmä %d ampuu käsketyillä arvoilla (ero %.2f m)" % [nro, Vector2(ero.x, ero.z).length()])
	var oma := _ammu(peli, Vector2(float(m.s) + 20.0, G.e_for(m.r, m.p)))
	_ok(absf(oma.distance_to(tp) - 20.0 * G.MIL * float(m.r)) < 1.0, "oman ryhmän suuntausvirhe vain omassa iskemässä")
	_ok((peli.call("_sarjan_keskipiste") as Vector3).distance_to(tp) < 6.0 and int(peli.call("_sarjan_iskemat")) == 3, "sarjan keskipiste maalissa")
	# Iskemät ja kortit kuvassa, ryhmien paikat asemakuvien ulkopuolella (16:9).
	var cam: Camera3D = peli.get("_cam")
	for kuva: String in ["wide", "johtaja", "maali"]:
		peli.call("_set_cam", kuva)
		cam.fov = peli.get("_cam_fov")
		cam.look_at_from_position(peli.get("_cam_eye"), peli.get("_cam_look"))
		var paikat: Array = G.MUUT_RYHMAT.values().map(func(q: Array) -> Vector3: return q[0])
		if kuva == "maali":
			paikat = (peli.get("_series") as Array).map(func(sr: Array) -> Vector3: return sr[0])
		for p: Vector3 in paikat:
			_ok(_kuvassa(cam, p) == (kuva == "maali"), "%s: %s %s" % [kuva, p.snapped(Vector3.ONE), "iskemä kuvassa" if kuva == "maali" else "ryhmä ei näy"])
	for n: int in [2, 3]:
		var a: Rect2 = peli.call("_kortti_rect", Vector2(1280, 720), 1.0, 0, n)
		var b: Rect2 = peli.call("_kortti_rect", Vector2(1280, 720), 1.0, n - 1, n)
		_ok(a.position.x >= 0.0 and b.end.x <= 1280.0, "%d korttia mahtuu ruudulle" % n)
	peli.set("_flying", [])
	peli.set("_seq", [])


func _kuvassa(cam: Camera3D, p: Vector3) -> bool:
	var q := cam.global_transform.affine_inverse() * p
	var ty := tan(deg_to_rad(cam.fov) * 0.5)
	return q.z < 0.0 and absf(q.x / q.z) < ty * 16.0 / 9.0 and absf(q.y / q.z) < ty


func _hajonta(peli: Node) -> void:
	var m: Dictionary = G.TARGETS[0]
	peli.set("target_i", 0)
	peli.set("_tuuli", Vector3.ZERO)
	peli.set("_teho", false)
	for n: int in [1, 5]:
		peli.set("_rounds", n)
		peli.set("_shots", 1)
		var osumat: Array = []
		for i in 5:
			osumat.append(_ammu(peli, Vector2(m.s, G.e_for(m.r, m.p))))
		var lahin := INF
		var kauin := 0.0
		for i in 5:
			kauin = maxf(kauin, (osumat[i] as Vector3).distance_to(G.ground_at(m.s, m.r)))
			for j in i:
				lahin = minf(lahin, (osumat[i] as Vector3).distance_to(osumat[j]))
		if n == 1:
			_ok(kauin < 0.5, "yksittäinen laukaus osuu tarkasti (%.1f m)" % kauin)
		else:
			_ok(lahin > 0.01 and kauin > 1.0 and kauin < 17.0, "sarja hajautuu (enintään %.1f m)" % kauin)


func _kaanto(peli: Node) -> void:
	peli.set("target_i", 0)
	peli.call("_start_target")
	peli.set("phase", "kasky")
	peli.set("_annettu", false)
	peli.set("_kentta", 1)
	peli.set("auto", false)
	_paina("jump", true)
	await _odota(0.2)
	var cam: Camera3D = peli.get("_cam")
	var ennen := cam.global_basis
	_paina("right", true)
	await _odota(0.6)
	_paina("right", false)
	await _odota(0.1)
	var sivu: float = peli.get("_kiikari_sivu")
	var kulma := (-cam.global_basis.z).dot(ennen.x)
	_ok(sivu > 5.0 and absf(kulma - sin(sivu * G.MIL)) < 0.002, "→ kääntää kiikaria oikealle (%.0f piirua)" % sivu)
	_ok(int(peli.get("_kentta")) == 1, "pöytäkirjan solu ei vaihdu kiikarissa")
	_paina("hint", true)
	await _odota(0.1)
	_paina("hint", false)
	_ok(peli.get("_vihje"), "H näyttää vihjeen")
	_paina("sprint", true)
	_paina("left", true)
	await _odota(4.0)
	_paina("left", false)
	_paina("sprint", false)
	_ok(float(peli.get("_kiikari_sivu")) == -G.KIIKARI_RAJA, "kääntö pysähtyy rajaan")
	_paina("jump", false)
	await _odota(0.2)
	_ok(not peli.get("_vihje") and not peli.get("_kiikari_hold"), "kiikarin lasku piilottaa vihjeen")
	peli.set("auto", true)
