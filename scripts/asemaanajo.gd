extends Node
## Asemaanajo pelin alussa: harjoituksen johtaja käskee ryhmän asemaan tyhjään poteroon. Kaksi asiaa tapahtuu yhtä
## aikaa. Heittimen johtaja vie suuntakepin (laatta kiinni siinä) etumaastoon ja asettaa sen käsisuuntakehän avulla
## oikealle paikalle: katsoo kehällä kepin takaa heittimelle, siirtää keppiä ja katsoo uudestaan. Samalla poteroon
## juoksevat vuorollaan 1) apusuuntaaja (panostaja) vastimen kanssa ja lyö sen paikalleen, 2) suuntaaja tuen kanssa,
## asettaa sen ja antaa apusuuntaajalle, 3) lataaja putken kanssa: putki vastimeen ja kiinni tukeen.
## Suuntain ja apukeppi tulevat näkyviin vasta ensimmäisessä suuntauksessa (peli: _nayta_suuntain).
##
## Kaikki lasketaan ajan funktiona (_aseta), joten ohitus on vain hyppy loppuun (valmis). Paikat ovat heittimen
## avaruudessa: -Z = maali, poteron kulkuaukko +Z.

const B := preload("res://scripts/build.gd")

const KESTO := 16.6
const SIVUUN := 1.8  # keppi pystytetään ensin näin paljon sivuun (m), josta johtaja siirtää sen kohdalleen
const TAHTAYS := [Vector2(6.4, 8.4), Vector2(11.0, 12.0), Vector2(13.7, 14.5)]  # käsisuuntakehä silmillä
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
}
## Osa: [kantaja, näkyviin, asetus alkaa, asetus päättyy]
const OSAT := {
	"vastin": [APU, 0.8, 3.3, 3.9],
	"tuki": ["suuntaaja", 4.4, 7.0, 7.9],
	"putki": ["lataaja", 7.4, 10.3, 11.5],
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
	_laatta.visible = true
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
	]
	_tapahtumat += [
		[0.3, sano.bind("johtaja", "", "Johtaja vie suuntakepin etumaastoon.")],
		[6.5, sano.bind("johtaja", "", "Johtaja katsoo käsisuuntakehällä.")],
		[7.4, sano.bind("johtaja", "Liikaa oikealla!", "")],
		[11.4, sano.bind("johtaja", "Vielä vähän!", "")],
		[13.9, sano.bind("johtaja", "Hyvä, siinä!", "")],
		[10.3, aani.bind("sot_kolahdus", -6.0, 1.2)],
		[13.2, aani.bind("sot_naksu", -6.0, 0.8)],
	]
	_tapahtumat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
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
	if t >= KESTO:
		peli.call("_pystytys_valmis")
		return
	_aseta()


## Hahmot ja osat hetken t mukaisiin paikkoihin.
func _aseta() -> void:
	_aseta_heitin(t)
	_aseta_keppi()


func _aseta_heitin(u: float) -> void:
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT:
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
			ch.call("play", "Crouch_Idle" if u > float(reitti[1][1]) else "Idle", 0.2)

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
	var u := t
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
		var puoli: float = {"vastin": 0.27, "tuki": 0.1, "putki": 0.24}[osa]
		nyt[o[0]] = [keski, ch.global_basis.x.normalized() * puoli]
	if u >= float(OSAT.tuki[3]) and u < 12.0:  # apusuuntaaja pitää tukea, kunnes putki on kiinni
		var tube: Node3D = (peli.get("_parts") as Dictionary)["putki"]
		var loppu: Transform3D = _lahto.putki[0]
		var kaulus := _heitin.to_global(loppu * Vector3(0, 0.62, 0))
		nyt[APU] = [kaulus, (people[APU] as Node3D).global_basis.x.normalized() * 0.09] if tube != null else []
	nyt.merge(_kepin_otteet(), true)
	var kadelliset: Array = REITIT.keys() + ["johtaja"]
	if not nyt.has("johtaja") and not johtaja_tahtaa():
		_vapauta("johtaja", people.johtaja)
	for r: String in kadelliset:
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


## Johtajan kädet ovat silmillä (käsisuuntakehä; peli asettelee ne).
func johtaja_tahtaa() -> bool:
	for v: Vector2 in TAHTAYS:
		if t >= v.x and t < v.y:
			return true
	return false


## Käsisuuntakehä: matala kompassikotelo, asteikkokehä ja tähtäin.
func _tee_keha() -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.cyl(0.055, 0.055, 0.03, 16), Vector3.ZERO, Color(0.2, 0.22, 0.14))
	B.mesh(n, B.cyl(0.047, 0.047, 0.006, 16), Vector3(0, 0.018, 0), Color(0.75, 0.72, 0.6))
	B.mesh(n, B.boxm(Vector3(0.006, 0.035, 0.006)), Vector3(0, 0.035, -0.045), Color(0.08, 0.08, 0.08))
	B.mesh(n, B.boxm(Vector3(0.003, 0.004, 0.07)), Vector3(0, 0.022, 0), Color(0.7, 0.1, 0.08))
	B.merge(n)
	return n


## Kepin sivupoikkeama (m, + oikealle): johtaja siirtää sitä kahdesti tähtäysten välissä.
func _sivussa() -> float:
	if t < 12.5:
		return lerpf(SIVUUN, 0.45, smoothstep(9.3, 10.3, t))
	return lerpf(0.45, 0.0, smoothstep(12.5, 13.1, t))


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


## Suuntakepin pystytys: johtaja, keppi ja laatta, käsisuuntakehä ja kamera.
func _aseta_keppi() -> void:
	var jo: Node3D = (peli.get("_people") as Dictionary).johtaja
	var levy: Node3D = _laatta.get_node("levy")
	var seivas: Node3D = _laatta.get_node("seivas")
	var bino: Node3D = jo.get_meta("kiikari") if jo.has_meta("kiikari") else null
	_keha.visible = johtaja_tahtaa()
	if bino != null:
		bino.visible = t >= KESTO
		_keha.position = bino.position
	var maali := _laatta.position
	var sivu := Vector3(_sivussa(), 0, 0)
	if t >= KESTO:
		seivas.position = Vector3.ZERO
		levy.position = Vector3.ZERO
		jo.position = Vector3(-1.5, 0, 1.4)
		jo.rotation.y = atan2(-1.5, 1.4)
		jo.call("play", "Idle", 0.2)
		if _edesta:
			_edesta = false
			peli.call("_set_cam", "wide")
		return
	_edesta = true
	peli.set("_cam_mode", "asema")
	peli.set("_cam_eye", Vector3(5.5, 5.5, 8.0))
	peli.set("_cam_look", Vector3(0, 0.2, -8.0))
	peli.set("_cam_fov", 52.0)

	var kepilla := maali + Vector3(-0.55, 0, 0.1)  # johtaja kepin vieressä (+ sivupoikkeama)
	var takana := maali + maali.normalized() * 1.6  # tähtäyspaikka: kepin takaa heittimelle päin
	_kulje(jo, [[0.8, Vector3(-0.8, 0, 4.6)], [5.0, kepilla + Vector3(SIVUUN, 0, 0)], [5.6, kepilla + Vector3(SIVUUN, 0, 0)],
		[6.4, takana], [8.4, takana], [9.3, kepilla + Vector3(SIVUUN, 0, 0)], [10.3, kepilla + Vector3(0.45, 0, 0)],
		[11.0, takana], [12.0, takana], [12.5, kepilla + Vector3(0.45, 0, 0)], [13.1, kepilla], [13.7, takana],
		[14.5, takana], [16.4, Vector3(-1.5, 0, 1.4)]], Vector3.ZERO)

	# Keppi ja laatta: johtajan sylissä perille asti, sitten maassa.
	var paikka := _heitin.to_global(maali + sivu)
	var syli := jo.to_global(Vector3(0, 0.02, -0.35))
	for n: Node3D in [seivas, levy]:
		n.global_position = syli.lerp(paikka, smoothstep(5.0, 5.5, t))


## Johtajan otteet kepistä: rooli -> [kämmenten keskikohta, puoliväli sivulle (maailmassa)].
func _kepin_otteet() -> Dictionary:
	var jo: Node3D = (peli.get("_people") as Dictionary).johtaja
	var oikea := jo.global_basis.x.normalized()
	if t < 5.5:  # kantaa laattaa reunoista
		return {"johtaja": [(_laatta.get_node("levy") as Node3D).global_position + Vector3(0, 1.0, 0), oikea * 0.3]}
	if (t >= 9.3 and t < 10.3) or (t >= 12.5 and t < 13.1):  # siirtää keppiä
		return {"johtaja": [(_laatta.get_node("seivas") as Node3D).global_position + Vector3(0, 0.9, 0), oikea * 0.05]}
	return {}


## Loppuasento: osat paikoilleen ja hahmot asemiinsa (myös ohitus).
func valmis() -> void:
	if _valmis:
		return
	t = KESTO
	_tapahtumat.clear()
	_aseta()
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT.keys() + ["johtaja"]:
		_vapauta(r, people[r])
	_valmis = true


func kaynnissa() -> bool:
	return not _valmis
