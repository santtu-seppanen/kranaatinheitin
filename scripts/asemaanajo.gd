extends Node
## Asemaanajo pelin alussa: harjoituksen johtaja käskee ryhmän asemaan ja tyhjään poteroon juoksevat vuorollaan
## 1) apusuuntaaja (panostaja) vastimen kanssa ja lyö sen paikalleen, 2) suuntaaja tuen kanssa, asettaa sen ja antaa
## apusuuntaajalle, 3) lataaja putken kanssa: putki vastimeen ja kiinni tukeen, 4) suuntaaja kiinnittää suuntaimen.
##
## Kaikki lasketaan ajan funktiona (_aseta), joten ohitus on vain hyppy loppuun (valmis). Paikat ovat heittimen
## avaruudessa: -Z = maali, poteron kulkuaukko +Z.

const KESTO := 15.2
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
const LAATTA_AIKA := 13.4
const ISKUT := [4.2, 4.9]  # vastimen lyönnit paikalleen

var peli: Node
var t := 0.0
var _heitin: Node3D
var _lahto := {}  # osa -> [lopullinen muunnos, lopullinen keskikohta heittimen avaruudessa]
var _tapahtumat: Array = []  # [aika, Callable], aikajärjestyksessä
var _otteet := {}  # rooli -> pitääkö kädet nyt jossakin
var _valmis := false


func aloita(game: Node) -> void:
	peli = game
	_heitin = peli.get("_heitin")
	var osat: Dictionary = peli.get("_parts")
	for osa: String in OSAT:
		var n: Node3D = osat[osa]
		_lahto[osa] = [n.transform, _keskikohta(n)]
		n.visible = false
	(osat["laatta"] as Node3D).visible = false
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
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT:
		var ch: Node3D = people[r]
		var reitti: Array = REITIT[r]
		var paikka: Vector3 = reitti[0][2]
		var suunta := Vector3(0, 0, -1)
		var liikkuu := false
		for p: Array in reitti:
			if t < float(p[0]):
				break
			var k := clampf((t - float(p[0])) / (float(p[1]) - float(p[0])), 0.0, 1.0)
			paikka = (p[2] as Vector3).lerp(p[3], k)
			suunta = (p[3] as Vector3) - (p[2] as Vector3)
			liikkuu = k < 1.0
		ch.position = paikka
		if not liikkuu:  # perillä kasvot heittimeen
			suunta = -paikka if paikka.z < 4.0 else Vector3(0, 0, -1)
		ch.rotation.y = atan2(-suunta.x, -suunta.z)
		if liikkuu:
			ch.call("play", "Jog_Fwd", 0.15, 0.85)
		elif not (r == APU and t >= ISKUT[0] and t < 5.4):  # lyönnit saavat soida rauhassa
			ch.call("play", "Crouch_Idle" if r != "johtaja" and t > float(reitti[1][1]) else "Idle", 0.2)

	var osat: Dictionary = peli.get("_parts")
	for osa: String in OSAT:
		var o: Array = OSAT[osa]
		var n: Node3D = osat[osa]
		n.visible = t >= float(o[1])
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
		var k := smoothstep(float(o[2]), float(o[3]), t)
		n.transform = kannossa.interpolate_with(loppu, k) if k < 1.0 else loppu
		if osa == "vastin":  # lyönnit painavat vastinta
			for isku: float in ISKUT:
				if t >= isku and t < isku + 0.2:
					n.position.y -= 0.025 * sin((t - isku) / 0.2 * PI)
	(osat["laatta"] as Node3D).visible = t >= LAATTA_AIKA


## Kädet kannettavissa osissa (peli kutsuu joka ruutu asentojen päivityksessä).
func kadet() -> void:
	if _valmis:
		return
	var people: Dictionary = peli.get("_people")
	var nyt := {}  # rooli -> [kämmenten keskikohta, puoliväli akselia pitkin (maailmassa)]
	for osa: String in OSAT:
		var o: Array = OSAT[osa]
		if t < float(o[1]) or t >= float(o[3]):
			continue
		var n: Node3D = (peli.get("_parts") as Dictionary)[osa]
		var loppu: Transform3D = _lahto[osa][0]
		var keski := _heitin.to_global(n.transform * (loppu.affine_inverse() * (_lahto[osa][1] as Vector3)))
		var ch: Node3D = people[o[0]]
		var puoli: float = {"vastin": 0.27, "tuki": 0.1, "putki": 0.24, "suuntain": 0.06}[osa]
		nyt[o[0]] = [keski, ch.global_basis.x.normalized() * puoli]
	if t >= float(OSAT.tuki[3]) and t < 12.0:  # apusuuntaaja pitää tukea, kunnes putki on kiinni
		var tube: Node3D = (peli.get("_parts") as Dictionary)["putki"]
		var loppu: Transform3D = _lahto.putki[0]
		var kaulus := _heitin.to_global(loppu * Vector3(0, 0.62, 0))
		nyt[APU] = [kaulus, (people[APU] as Node3D).global_basis.x.normalized() * 0.09] if tube != null else []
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


## Loppuasento: osat paikoilleen ja hahmot asemiinsa (myös ohitus).
func valmis() -> void:
	if _valmis:
		return
	t = KESTO
	_tapahtumat.clear()
	_aseta()
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT:
		_vapauta(r, people[r])
	_valmis = true


func kaynnissa() -> bool:
	return not _valmis
