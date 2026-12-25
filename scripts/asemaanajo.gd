extends Node
## Asemaanajo pelin alussa: harjoituksen johtaja käskee ryhmän asemaan. Alkuvalikossa poterossa ei ole ketään, ja
## ryhmä juoksee sinne vasta nyt. Kaksi asiaa tapahtuu yhtä aikaa. Heittimen johtaja vie pelkän kiinnityspisteseipään
## etumaastoon, siirtyy seiväs kädessä sivuttain oikeaan kohtaan ja iskee sen maahan. Samalla poteroon juoksevat
## vuorollaan 1) apusuuntaaja vastimen kanssa ja lyö sen paikalleen, 2) suuntaaja tuen kanssa, asettaa sen
## ja antaa apusuuntaajalle, 3) lataaja putken kanssa: putki vastimeen ja kiinni tukeen, 4) panostaja kranaattilaatikoiden luo.
## Suorasuuntauksessa kiinnityspistettä ei ole: johtaja juoksee suoraan paikalleen.
## Koordinaattimenetelmässä laatta ja apukeppi tulevat näkyviin vasta, kun tulitehtävä alkaa (peli: _start_target), suuntain ensimmäisessä suuntauksessa.

const B := preload("res://scripts/build.gd")

const KESTO := 16.6
const SIVUUN := 1.8  # johtaja tulee seipään kanssa ensin näin paljon sivuun (m) ja siirtyy siitä sivuttain kohdalle
const SIIRROT := [[5.0, 6.4, SIVUUN, SIVUUN], [6.4, 8.6, SIVUUN, 0.45], [8.6, 10.0, 0.45, 0.45], [10.0, 11.2, 0.45, 0.0]]
const SEIVASISKUT := [12.0, 12.7, 13.4]  # seiväs isketään maahan
const SEIVAS_IRTI := 0.3  # kannettaessa seipään kärki on näin korkealla (m)
const SEIVAS_EDESSA := 0.38  # seiväs näin kaukana johtajan edessä (m)
const SEIVAS_Z := -0.07  # seipään akseli laatan avaruudessa (peli: _build_laatta)
const APU := "apusuuntaaja"
## Reitit: rooli -> [[alku, loppu, mistä, mihin], ...]. Ennen ensimmäistä pätkää hahmo odottaa poteron takana.
const REITIT := {
	"apusuuntaaja": [[0.8, 2.3, Vector3(0.1, 0, 6.4), Vector3(0.0, 0, 3.0)], [2.3, 3.2, Vector3(0.0, 0, 3.0), Vector3(0.0, 0, 0.62)],
		[5.5, 6.0, Vector3(0.0, 0, 0.62), Vector3(0.8, 0, 0.0)], [6.0, 6.6, Vector3(0.8, 0, 0.0), Vector3(0.48, 0, -1.02)],
		[12.2, 13.0, Vector3(0.48, 0, -1.02), Vector3(-0.1, 0, -1.5)],
		[13.0, 13.9, Vector3(-0.1, 0, -1.5), Vector3(-0.46, 0, -0.84)]],
	"ammusmies": [[9.4, 11.0, Vector3(1.0, 0, 6.8), Vector3(0.5, 0, 3.0)], [11.0, 12.1, Vector3(0.5, 0, 3.0), Vector3(0.78, 0, 1.05)]],
	"suuntaaja": [[4.4, 5.8, Vector3(-0.9, 0, 6.6), Vector3(-0.3, 0, 3.0)], [5.8, 7.0, Vector3(-0.3, 0, 3.0), Vector3(-0.72, 0, -0.85)],
		[8.3, 9.0, Vector3(-0.72, 0, -0.85), Vector3(-0.62, 0, -0.24)]],
	"lataaja": [[7.4, 8.9, Vector3(1.0, 0, 6.8), Vector3(0.3, 0, 3.0)], [8.9, 10.2, Vector3(0.3, 0, 3.0), Vector3(0.58, 0, 0.25)],
		[13.0, 13.6, Vector3(0.58, 0, 0.25), Vector3(0.66, 0, -0.3)]],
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
var _kiinnityspiste := true  # johtaja vie seipään (ei suorasuuntauksessa)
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
	_kiinnityspiste = peli.call("koord")
	_laatta.visible = _kiinnityspiste
	(_laatta.get_node("levy") as Node3D).visible = false  # laatta ja apukeppi vasta tulitehtävän alkaessa
	for r: String in REITIT.keys() + ["johtaja"]:
		(peli.get("_people")[r] as Node3D).visible = true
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
	if _kiinnityspiste:
		_tapahtumat += [
			[0.3, sano.bind("johtaja", "", "Johtaja vie kiinnityspisteseipään etumaastoon.")],
			[6.4, sano.bind("johtaja", "", "Johtaja siirtyy seiväs kädessä sivuttain.")],
			[11.3, sano.bind("johtaja", "Siinä!", "")],
			[SEIVASISKUT[0], _iske_seivas], [SEIVASISKUT[1], _iske_seivas], [SEIVASISKUT[2], _iske_seivas],
			[13.9, sano.bind("johtaja", "Kiinnityspiste pystyssä!", "")],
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


func _iske_seivas() -> void:
	Sfx.play("punch_heavy", -6.0, 1.1)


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
	if not nyt.has("johtaja"):
		_vapauta("johtaja", people.johtaja)
	for r: String in kadelliset:
		var ch: Node3D = people[r]
		if nyt.has(r):
			for lr in ["_r", "_l"]:
				var sivu: Vector3 = nyt[r][1] * (1.0 if lr == "_r" else -1.0)
				peli.call("_hand", ch, lr, (nyt[r][0] as Vector3) + sivu, -sivu.normalized(), 1.0 if lr == "_r" else -1.0,
					-ch.global_basis.z, peli.PALM_GAP, 1.0, Vector3.ZERO, r == "johtaja")  # iskuissa kiinteä ote
			_otteet[r] = true
		elif _otteet.get(r, false):
			_vapauta(r, ch)


func _vapauta(r: String, ch: Node3D) -> void:
	ch.call("clear_ik")
	for lr in ["_l", "_r"]:
		ch.call("set_open_hand", lr, 0.0)
		(peli.get("hand_goal") as Dictionary).erase(r + lr)
	_otteet[r] = false


## Johtajan sivupoikkeama kohdasta (m, + oikealle) hetkellä t.
func _sivussa() -> float:
	var x := SIVUUN
	for p: Array in SIIRROT:
		if t >= float(p[0]):
			x = lerpf(p[2], p[3], smoothstep(float(p[0]), float(p[1]), t))
	return x


## Kannetun seipään korkeus maasta: ylhäällä iskuihin asti, ja jokainen isku painaa sen kolmanneksen alemmas.
func _seivas_korkeus() -> float:
	var h := SEIVAS_IRTI
	for isku: float in SEIVASISKUT:
		var k := clampf((t - isku + 0.25) / 0.25, 0.0, 1.0)  # nosto ja lyönti alas
		h -= SEIVAS_IRTI / SEIVASISKUT.size() * k
		if k > 0.0 and k < 1.0:
			h += 0.25 * sin(k * PI)
	return maxf(h, 0.0)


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


## Kiinnityspisteseipään pystytys: johtaja, seiväs ja kamera.
func _aseta_keppi() -> void:
	var jo: Node3D = (peli.get("_people") as Dictionary).johtaja
	var seivas: Node3D = _laatta.get_node("seivas")
	if jo.has_meta("kiikari"):
		(jo.get_meta("kiikari") as Node3D).visible = t >= KESTO or not _kiinnityspiste
	jo.rotation.x = 0.0  # iskun nojaus asetetaan lopuksi: seiväs lasketaan pystyasennosta
	if t >= KESTO:
		seivas.position = Vector3.ZERO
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

	if not _kiinnityspiste:
		_kulje(jo, [[0.8, Vector3(-0.8, 0, 4.6)], [3.0, Vector3(-1.5, 0, 1.4)]], Vector3.ZERO)
		return

	# Johtaja on seipään takana kasvot heittimeen: seiväs on koko ajan hänen edessään, myös kun se isketään maahan.
	var juuri := _laatta.transform * Vector3(0, 0, SEIVAS_Z)
	var kohta := juuri + juuri.normalized() * SEIVAS_EDESSA
	if t < 5.0 or t >= 13.8:
		_kulje(jo, [[0.8, Vector3(-0.8, 0, 4.6)], [5.0, kohta + Vector3(SIVUUN, 0, 0)], [13.8, kohta],
			[14.0, kohta + Vector3(-0.9, 0, 0.5)], [16.4, Vector3(-1.5, 0, 1.4)]], Vector3.ZERO)
	else:  # sivuttain: kasvot heittimeen, jalat ottavat lyhyitä askelia
		jo.position = kohta + Vector3(_sivussa(), 0, 0)
		# Tulosuunnasta (selkä heittimeen) käännytään rauhassa ympäri seiväs edessä.
		jo.rotation.y = atan2(jo.position.x, jo.position.z) + PI * (1.0 - smoothstep(5.0, 5.8, t))
		var liikkuu := absf(_sivussa() - (0.45 if t > 8.6 and t < 10.0 else SIVUUN if t < 6.4 else 0.0)) > 0.02
		if liikkuu:
			jo.call("play", "Jog_Fwd", 0.2, 0.4)
		else:  # kädet pysyvät seipäässä, ja vartalo painuu iskun mukana (kadet, _seivas_korkeus)
			jo.call("play", "Idle", 0.2)

	# Seiväs on johtajan edessä käsissä, kunnes se on isketty maahan.
	if t < SEIVASISKUT[2]:
		var kadessa := jo.to_global(Vector3(0, 0, -SEIVAS_EDESSA))
		seivas.global_position = kadessa - _laatta.global_basis * Vector3(0, 0, SEIVAS_Z) + Vector3(0, _seivas_korkeus(), 0)
	else:
		seivas.position = Vector3.ZERO
	var nojaus := 0.0
	for isku: float in SEIVASISKUT:
		nojaus = maxf(nojaus, smoothstep(isku - 0.12, isku, t) * (1.0 - smoothstep(isku + 0.05, isku + 0.35, t)))
	jo.rotation.x = -0.16 * nojaus


## Johtajan otteet seipäästä: rooli -> [kämmenten keskikohta, puoliväli sivulle (maailmassa)].
func _kepin_otteet() -> Dictionary:
	if t >= 13.8 or not _kiinnityspiste:
		return {}
	var jo: Node3D = (peli.get("_people") as Dictionary).johtaja
	var seivas := _laatta.get_node("seivas") as Node3D
	return {"johtaja": [seivas.to_global(Vector3(0, 0.88, SEIVAS_Z)), jo.global_basis.x.normalized() * 0.05]}


## Loppuasento: osat paikoilleen ja hahmot asemiinsa (myös ohitus).
func valmis() -> void:
	if _valmis:
		return
	t = KESTO
	_tapahtumat.clear()
	_aseta()
	(_laatta.get_node("levy") as Node3D).position = Vector3.ZERO
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT.keys() + ["johtaja"]:
		_vapauta(r, people[r])
	_valmis = true


func kaynnissa() -> bool:
	return not _valmis
