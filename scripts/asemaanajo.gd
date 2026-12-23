extends Node
## Asemaanajo pelin alussa: harjoituksen johtaja käskee ryhmän asemaan. Aivan ensimmäiseksi heittimen johtaja vie
## kiinnityspisteseipään etumaastoon lataajan kanssa, palaa heittimen paikalle ja ohjaa seipään oikeaan suuntaan
## käsisuuntakehällä; lataaja kiinnittää laatan ja vie apukepin puoliväliin. Sitten tyhjään poteroon juoksevat vuorollaan
## 1) apusuuntaaja (panostaja) vastimen kanssa ja lyö sen paikalleen, 2) suuntaaja tuen kanssa, asettaa sen ja antaa
## apusuuntaajalle, 3) lataaja putken kanssa: putki vastimeen ja kiinni tukeen, 4) suuntaaja kiinnittää suuntaimen.
##
## Kaikki lasketaan ajan funktiona (_aseta), joten ohitus on vain hyppy loppuun (valmis). Paikat ovat heittimen
## avaruudessa: -Z = maali, poteron kulkuaukko +Z.

const B := preload("res://scripts/build.gd")

const ALKU := 17.0  # kiinnityspisteen pystytys; muut ajat (REITIT, OSAT) alkavat tämän jälkeen
const KESTO := 15.2
const SIVUUN := 1.8  # seiväs viedään ensin näin paljon sivuun (m), josta johtaja ohjaa sen kohdalleen
const TAHTAYS := Vector2(9.8, 15.4)  # johtajalla käsisuuntakehä silmillä
const APU := "ammusmies"
## Reitit: rooli -> [[alku, loppu, mistä, mihin], ...]. Ennen ensimmäistä pätkää hahmo odottaa poteron takana.
const REITIT := {
	"ammusmies": [[0.8, 2.3, Vector3(0.1, 0, 6.4), Vector3(0.0, 0, 3.0)], [2.3, 3.2, Vector3(0.0, 0, 3.0), Vector3(0.0, 0, 0.62)],
		[5.5, 6.0, Vector3(0.0, 0, 0.62), Vector3(0.8, 0, 0.0)], [6.0, 6.6, Vector3(0.8, 0, 0.0), Vector3(0.48, 0, -1.02)],
		[13.4, 14.2, Vector3(0.48, 0, -1.02), Vector3(1.1, 0, -0.2)], [14.2, 14.9, Vector3(1.1, 0, -0.2), Vector3(1.05, 0, 0.75)]],
	"suuntaaja": [[4.4, 5.8, Vector3(-0.9, 0, 6.6), Vector3(-0.3, 0, 3.0)], [5.8, 7.0, Vector3(-0.3, 0, 3.0), Vector3(-0.72, 0, -0.85)],
		[8.3, 9.0, Vector3(-0.72, 0, -0.85), Vector3(-0.62, 0, -0.24)]],
	"lataaja": [[7.4, 8.9, Vector3(1.0, 0, 6.8), Vector3(0.3, 0, 3.0)], [8.9, 10.2, Vector3(0.3, 0, 3.0), Vector3(0.58, 0, 0.25)],
		[13.0, 13.6, Vector3(0.58, 0, 0.25), Vector3(0.6, 0, -0.6)]],
	"johtaja": [[13.4, 14.9, Vector3(-1.7, 0, 5.6), Vector3(-1.5, 0, 1.4)]],  # poteroon vasta, kun heitin on pystyssä
}
## Osa: [kantaja, näkyviin, asetus alkaa, asetus päättyy]
const OSAT := {
	"vastin": [APU, 0.8, 3.3, 3.9],
	"tuki": ["suuntaaja", 4.4, 7.0, 7.9],
	"putki": ["lataaja", 7.4, 10.3, 11.5],
	"suuntain": ["suuntaaja", 11.9, 12.3, 13.1],
}
const ISKUT := [4.2, 4.9]  # vastimen lyönnit paikalleen

var peli: Node
var t := 0.0
var _heitin: Node3D
var _lahto := {}  # osa -> [lopullinen muunnos, lopullinen keskikohta heittimen avaruudessa]
var _tapahtumat: Array = []  # [aika, Callable], aikajärjestyksessä
var _otteet := {}  # rooli -> pitääkö kädet nyt jossakin
var _valmis := false
var _laatta: Node3D
var _keppi: Node3D
var _paikat := {}  # "seivas", "levy", "keppi" -> lopullinen paikka (heittimen avaruus)
var _keha: Node3D  # johtajan käsisuuntakehä
var _edesta := false  # kamera näyttää etumaaston


func aloita(game: Node) -> void:
	peli = game
	_heitin = peli.get("_heitin")
	var osat: Dictionary = peli.get("_parts")
	for osa: String in OSAT:
		var n: Node3D = osat[osa]
		_lahto[osa] = [n.transform, _keskikohta(n)]
		n.visible = false
	_laatta = peli.get("_laatta")
	_keppi = peli.get("_keppi")
	_paikat = {"seivas": _laatta.position, "levy": _laatta.position, "keppi": _keppi.position}
	_keha = _tee_keha()
	(peli.get("_people").johtaja as Node3D).add_child(_keha)
	var sano := func(r: String, teksti: String, kerronta: String) -> void:
		if teksti != "":
			peli.call("_say", r, teksti, 2.4)
		if kerronta != "":
			peli.call("_narrate", kerronta, 3.0)
	var aani := func(nimi: String, db: float, korkeus: float) -> void: Sfx.play(nimi, db, korkeus)
	_tapahtumat = [
		[0.8, sano.bind(APU, "", "Apusuuntaaja tuo vastimen.")],
		[3.4, aani.bind("sot_kolahdus", -6.0, 0.8)],
		[ISKUT[0], _iske], [ISKUT[1], _iske],
		[5.2, sano.bind(APU, "Vastin paikallaan!", "")],
		[5.3, sano.bind(APU, "", "Suuntaaja tuo tuen.")],
		[7.9, aani.bind("rattle", -6.0, 1.0)],
		[8.1, sano.bind("suuntaaja", "Ota tuki!", "Apusuuntaaja pitää tukea.")],
		[9.1, sano.bind(APU, "", "Lataaja tuo putken.")],
		[11.3, aani.bind("sot_kolahdus", -4.0, 0.65)],
		[11.6, aani.bind("rattle", -6.0, 1.5)],
		[11.7, sano.bind("lataaja", "Putki vastimessa ja tuessa!", "Putki kiinnitetään tukeen.")],
		[12.1, sano.bind("suuntaaja", "", "Suuntaaja kiinnittää suuntaimen.")],
		[13.1, aani.bind("sot_naksu", -4.0, 0.9)],
		[13.6, sano.bind("suuntaaja", "Suuntain kiinni!", "")],
	]
	for tap: Array in _tapahtumat:
		tap[0] = float(tap[0]) + ALKU
	_tapahtumat = [
		[0.6, sano.bind("johtaja", "", "Johtaja vie kiinnityspisteseipään etumaastoon.")],
		[9.6, sano.bind("johtaja", "", "Johtaja suuntaa seipään käsisuuntakehällä.")],
		[10.6, sano.bind("johtaja", "Vasemmalle!", "")],
		[12.4, sano.bind("johtaja", "Vielä vähän!", "")],
		[14.0, sano.bind("johtaja", "Hyvä, siihen!", "")],
		[14.1, aani.bind("sot_kolahdus", -6.0, 1.2)],
		[14.4, sano.bind("lataaja", "", "Laatta kiinnitetään seipääseen.")],
		[15.2, aani.bind("sot_naksu", -6.0, 0.8)],
		[15.4, sano.bind("lataaja", "", "Apukeppi viedään puoleenväliin.")],
	] + _tapahtumat
	_aseta()


## Heittimen osan keskikohta sen lopullisella paikalla (heittimen avaruudessa).
func _keskikohta(n: Node3D) -> Vector3:
	var inv := _heitin.global_transform.affine_inverse()
	var laatikko := AABB()
	var eka := true
	for node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var ab := inv * mi.global_transform * mi.get_aabb()
		laatikko = ab if eka else laatikko.merge(ab)
		eka = false
	return laatikko.get_center()


func _iske() -> void:
	var apu: Node3D = peli.get("_people")[APU]
	apu.call("restart", "Interact", 0.1, 1.6)
	Sfx.play("punch_heavy", -6.0, 0.7)


func _process(delta: float) -> void:
	if _valmis:
		return
	t += delta
	while not _tapahtumat.is_empty() and t >= float(_tapahtumat[0][0]):
		(_tapahtumat.pop_front()[1] as Callable).call()
	if t >= ALKU + KESTO:
		peli.call("_pystytys_valmis")
		return
	_aseta()


## Hahmot ja osat hetken t mukaisiin paikkoihin.
func _aseta() -> void:
	_aseta_heitin(t - ALKU)
	_aseta_alku()


func _aseta_heitin(u: float) -> void:
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT:
		if u < 0.0 and r in ["johtaja", "lataaja"]:
			continue  # kiinnityspisteen pystytys (_aseta_alku)
		var ch: Node3D = people[r]
		var reitti: Array = REITIT[r]
		var paikka: Vector3 = reitti[0][2]
		var suunta := Vector3(0, 0, -1)
		var liikkuu := false
		for p: Array in reitti:
			if u < float(p[0]):
				break
			var k := clampf((u - float(p[0])) / (float(p[1]) - float(p[0])), 0.0, 1.0)
			paikka = (p[2] as Vector3).lerp(p[3], k)
			suunta = (p[3] as Vector3) - (p[2] as Vector3)
			liikkuu = k < 1.0
		ch.position = paikka
		if not liikkuu:  # perillä kasvot heittimeen
			suunta = -paikka if paikka.z < 4.0 else Vector3(0, 0, -1)
		ch.rotation.y = atan2(-suunta.x, -suunta.z)
		if liikkuu:
			ch.call("play", "Jog_Fwd", 0.15, 0.85)
		elif not (r == APU and u >= ISKUT[0] and u < 5.4):  # lyönnit saavat soida rauhassa
			ch.call("play", "Crouch_Idle" if r != "johtaja" and u > float(reitti[1][1]) else "Idle", 0.2)

	var osat: Dictionary = peli.get("_parts")
	for osa: String in OSAT:
		var o: Array = OSAT[osa]
		var n: Node3D = osat[osa]
		n.visible = u >= float(o[1])
		var loppu: Transform3D = _lahto[osa][0]
		var keski: Vector3 = _lahto[osa][1]
		var ch: Node3D = people[o[0]]
		var rinta := _heitin.to_local(ch.to_global(Vector3(0, 1.02, -0.34)))
		var kierto := Basis()
		if osa == "putki":  # putki kannetaan vaakatasossa rinnan edessä
			var akseli := loppu.basis.y.normalized()
			var oikea := (_heitin.global_basis.inverse() * ch.global_basis.x).normalized()
			kierto = Basis(Quaternion(akseli, oikea))
		var kannossa := Transform3D(kierto * loppu.basis, rinta - kierto * (keski - loppu.origin))
		var k := smoothstep(float(o[2]), float(o[3]), u)
		n.transform = kannossa.interpolate_with(loppu, k) if k < 1.0 else loppu
		if osa == "vastin":  # lyönnit painavat vastinta
			for isku: float in ISKUT:
				if u >= isku and u < isku + 0.2:
					n.position.y -= 0.025 * sin((u - isku) / 0.2 * PI)


## Kädet kannettavissa osissa (peli kutsuu joka ruutu asentojen päivityksessä).
func kadet() -> void:
	if _valmis:
		return
	var u := t - ALKU
	var people: Dictionary = peli.get("_people")
	var nyt := {}  # rooli -> [kämmenten keskikohta, puoliväli akselia pitkin (maailmassa)]
	for osa: String in OSAT:
		var o: Array = OSAT[osa]
		if u < float(o[1]) or u >= float(o[3]):
			continue
		var n: Node3D = (peli.get("_parts") as Dictionary)[osa]
		var loppu: Transform3D = _lahto[osa][0]
		var keski := _heitin.to_global(n.transform * (loppu.affine_inverse() * (_lahto[osa][1] as Vector3)))
		var ch: Node3D = people[o[0]]
		var puoli: float = {"vastin": 0.27, "tuki": 0.1, "putki": 0.24, "suuntain": 0.06}[osa]
		nyt[o[0]] = [keski, ch.global_basis.x.normalized() * puoli]
	if u >= float(OSAT.tuki[3]) and u < 12.0:  # apusuuntaaja pitää tukea, kunnes putki on kiinni
		var tube: Node3D = (peli.get("_parts") as Dictionary)["putki"]
		var loppu: Transform3D = _lahto.putki[0]
		var kaulus := _heitin.to_global(loppu * Vector3(0, 0.62, 0))
		nyt[APU] = [kaulus, (people[APU] as Node3D).global_basis.x.normalized() * 0.09] if tube != null else []
	nyt.merge(_alun_otteet(), true)
	if t < ALKU and not nyt.has("johtaja") and not johtaja_tahtaa():
		_vapauta("johtaja", people.johtaja)
	for r: String in REITIT:
		var ch: Node3D = people[r]
		if nyt.has(r):
			for lr in ["_r", "_l"]:
				var sivu: Vector3 = nyt[r][1] * (1.0 if lr == "_r" else -1.0)
				peli.call("_hand", ch, lr, (nyt[r][0] as Vector3) + sivu, -sivu.normalized(), 1.0 if lr == "_r" else -1.0,
					-ch.global_basis.z)
			_otteet[r] = true
		elif _otteet.get(r, false):
			_vapauta(r, ch)


func _vapauta(r: String, ch: Node3D) -> void:
	ch.call("clear_ik")
	for lr in ["_l", "_r"]:
		ch.call("set_open_hand", lr, 0.0)
		(peli.get("hand_goal") as Dictionary).erase(r + lr)
	_otteet[r] = false


## Johtajan kädet ovat silmillä (kiikari tai käsisuuntakehä; peli asettelee ne).
func johtaja_tahtaa() -> bool:
	return t >= ALKU or (t >= TAHTAYS.x and t < TAHTAYS.y)


## Käsisuuntakehä: matala kompassikotelo, asteikkokehä ja tähtäin.
func _tee_keha() -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.cyl(0.055, 0.055, 0.03, 16), Vector3.ZERO, Color(0.2, 0.22, 0.14))
	B.mesh(n, B.cyl(0.047, 0.047, 0.006, 16), Vector3(0, 0.018, 0), Color(0.75, 0.72, 0.6))
	B.mesh(n, B.boxm(Vector3(0.006, 0.035, 0.006)), Vector3(0, 0.035, -0.045), Color(0.08, 0.08, 0.08))
	B.mesh(n, B.boxm(Vector3(0.003, 0.004, 0.07)), Vector3(0, 0.022, 0), Color(0.7, 0.1, 0.08))
	B.merge(n)
	return n


## Seipään sivupoikkeama (m, + oikealle) ohjauksen edetessä.
func _sivussa() -> float:
	if t < 11.0:
		return SIVUUN
	if t < 12.8:
		return lerpf(SIVUUN, 0.5, smoothstep(11.0, 12.2, t))
	return lerpf(0.5, 0.0, smoothstep(12.8, 13.8, t))


## Hahmon paikka reitiltä [[aika, paikka], ...] ja liikkuminen: palauttaa true, kun hahmo juoksee.
func _kulje(ch: Node3D, reitti: Array, katse: Vector3) -> bool:
	var paikka: Vector3 = reitti[0][1]
	var suunta := Vector3.ZERO
	for i in range(1, reitti.size()):
		if t <= float(reitti[i - 1][0]):
			break
		var k := clampf((t - float(reitti[i - 1][0])) / (float(reitti[i][0]) - float(reitti[i - 1][0])), 0.0, 1.0)
		paikka = (reitti[i - 1][1] as Vector3).lerp(reitti[i][1], k)
		suunta = (reitti[i][1] as Vector3) - (reitti[i - 1][1] as Vector3) if k < 1.0 else Vector3.ZERO
	var liikkuu := suunta.length() > 0.8
	ch.position = paikka
	var s := suunta if liikkuu else katse - paikka
	ch.rotation.y = atan2(-s.x, -s.z)
	ch.call("play", "Jog_Fwd" if liikkuu else "Idle", 0.15, 0.95 if liikkuu else 1.0)
	return liikkuu


## Kiinnityspisteen pystytys (t < ALKU): johtaja, lataaja, seiväs, laatta, apukeppi, käsisuuntakehä ja kamera.
func _aseta_alku() -> void:
	var people: Dictionary = peli.get("_people")
	var jo: Node3D = people.johtaja
	var lt: Node3D = people.lataaja
	var levy: Node3D = _laatta.get_node("levy")
	var seivas: Node3D = _laatta.get_node("seivas")
	var bino: Node3D = jo.get_meta("kiikari") if jo.has_meta("kiikari") else null
	var tahtaa := t >= TAHTAYS.x and t < TAHTAYS.y
	_keha.visible = tahtaa
	if bino != null:
		bino.visible = t >= ALKU
		_keha.position = bino.position
	var maali: Vector3 = _paikat.seivas
	var sivu := Vector3(_sivussa(), 0, 0)
	if t >= ALKU:
		seivas.position = Vector3.ZERO
		levy.position = Vector3.ZERO
		_keppi.position = _paikat.keppi
		seivas.visible = true
		levy.visible = true
		_keppi.visible = true
		if _edesta:
			_edesta = false
			peli.call("_set_cam", "wide")
		return
	_edesta = true
	peli.set("_cam_mode", "asema")
	peli.set("_cam_eye", Vector3(5.5, 5.5, 8.0))
	peli.set("_cam_look", Vector3(0, 0.2, -8.0))
	peli.set("_cam_fov", 52.0)

	var vieressa := maali + Vector3(-0.6, 0, 0.3)
	_kulje(jo, [[0.8, Vector3(-0.8, 0, 4.6)], [5.4, vieressa + sivu], [6.2, vieressa + sivu], [9.6, Vector3(0, 0, 0.25)],
		[15.4, Vector3(0, 0, 0.25)], [16.8, Vector3(-1.7, 0, 5.6)]], maali + sivu)
	var pitaa := maali + Vector3(0.55, 0, 0.05) + sivu  # lataaja pitää seivästä
	var puolivali: Vector3 = _paikat.keppi
	_kulje(lt, [[0.8, Vector3(0.6, 0, 5.2)], [5.8, pitaa], [15.4, maali + Vector3(0.55, 0, 0.05)],
		[16.0, puolivali + Vector3(0.45, 0, 0.3)], [16.4, puolivali + Vector3(0.45, 0, 0.3)], [ALKU, Vector3(1.0, 0, 6.8)]],
		Vector3.ZERO)
	if t >= 5.8 and t < 14.2:  # seivästä siirretään johtajan ohjeiden mukaan
		lt.position = pitaa

	# Seiväs: johtajan kädessä perille asti, sitten lataajan pitämänä maassa.
	var juuri := _laatta.position
	if t < 5.6:
		seivas.global_position = _heitin.to_global(_heitin.to_local(jo.to_global(Vector3(0.2, 0.3, -0.3))))
	else:
		seivas.global_position = _heitin.to_global(juuri + sivu)
	seivas.visible = true
	# Laatta: lataajan sylissä, kiinnitetään, kun seiväs on kohdallaan.
	var sylissa := lt.to_global(Vector3(0, 0.02, -0.35))
	levy.global_position = sylissa.lerp(_heitin.to_global(juuri), smoothstep(14.2, 15.2, t))
	# Apukeppi: lataajan mukana puoliväliin.
	if t < 16.0:
		_keppi.global_position = lt.to_global(Vector3(0.3, 0.2, -0.15))
	else:
		_keppi.position = _paikat.keppi


## Alun otteet: rooli -> [kämmenten keskikohta, puoliväli sivulle (maailmassa)].
func _alun_otteet() -> Dictionary:
	var nyt := {}
	if t >= ALKU:
		return nyt
	var people: Dictionary = peli.get("_people")
	var jo: Node3D = people.johtaja
	var lt: Node3D = people.lataaja
	var seivas: Node3D = _laatta.get_node("seivas")
	var oik := func(ch: Node3D) -> Vector3: return ch.global_basis.x.normalized()
	if t < 5.6:
		nyt["johtaja"] = [seivas.global_position + Vector3(0, 0.75, 0), oik.call(jo) * 0.05]
	if t < 5.6 or (t >= 14.2 and t < 15.2):
		var levy: Node3D = _laatta.get_node("levy")
		nyt["lataaja"] = [levy.global_position + Vector3(0, 1.0, 0), oik.call(lt) * 0.3]
	elif t < 14.2:
		nyt["lataaja"] = [seivas.global_position + Vector3(0, 0.9, 0), oik.call(lt) * 0.05]
	elif t < 16.0:
		nyt["lataaja"] = [_keppi.global_position + Vector3(0, 0.8, 0), oik.call(lt) * 0.04]
	return nyt


## Loppuasento: osat paikoilleen ja hahmot asemiinsa (myös ohitus).
func valmis() -> void:
	if _valmis:
		return
	t = ALKU + KESTO
	_tapahtumat.clear()
	_aseta()
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT:
		_vapauta(r, people[r])
	_valmis = true


func kaynnissa() -> bool:
	return not _valmis
