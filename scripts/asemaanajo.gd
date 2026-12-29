extends Node
## Asemaanajo pelin alussa: harjoituksen johtaja käskee ryhmän asemaan. Alkuvalikossa poterossa ei ole ketään.
## 1) Heittimen johtaja ja panostaja juoksevat poteroon. Johtaja osoittaa vastimen paikan, ja panostaja asettuu
##    sen kohdalle korkeaan polviasentoon rintama perussuuntaan (-Z) ja väistyy, kun apusuuntaaja tuo vastimen.
##    2) Koordinaattimenetelmässä johtaja lähtee viemään kiinnityspisteseivästä etumaastoon: hän siirtyy
##    seiväs kädessä sivuttain kohdalle ja iskee sen maahan. Suorasuuntauksessa kiinnityspistettä ei ole, ja hän siirtyy
##    paikalleen. 3) Apusuuntaaja tuo vastimen panostajan osoittamaan kohtaan, 4) suuntaaja tuen ja antaa sen
##    apusuuntaajalle, 5) lataaja putken vastimeen ja tukeen. Laatta ja apukeppi tulevat näkyviin vasta tulitehtävän
##    alkaessa (peli: _start_target), suuntain ensimmäisessä suuntauksessa.
##
## Hahmot kulkevat pehmeitä käyriä pitkin: reitin pisteiden välinen vauhti on annettu, ja kävely tai juoksu (juoksu.gd) ja sen
## tahti valitaan todellisesta vauhdista, etteivät jalat liu'u.

const Pose := preload("res://scripts/pose.gd")
const Sormimitta := preload("res://scripts/sormimitta.gd")
const Komennot := preload("res://scripts/komennot.gd")

const KESTO_SUORA := 21.4
const KESTO_KOORD := 27.6
const PUTKI_VIIVE := 1.5  # koordinaattimenetelmässä putki lasketaan vasta seipään iskujen jälkeen, etteivät äänet sotkeennu
const ASKEL := 0.65  # kävelyaskeleen pituus (m)
const TEMPO := 1.25  # koko asemaanajon nopeus: taulukoiden ajat ja vauhdit kerrotaan tällä
const KAVELY := 1.0  # kävelyanimaation oma etenemisnopeus (m/s), mitattu jalan liikkeestä
const JUOKSUUN := 1.9  # tätä nopeammin (m/s) juostaan
const KAANTO := 7.0  # hahmon kääntyminen (1/s)
const SIVUUN := 1.8  # johtaja tulee seipään kanssa ensin näin paljon sivuun (m) ja siirtyy siitä sivuttain kohdalle
const SIIRROT := [[13.2, 15.2, SIVUUN, 0.45], [16.0, 16.9, 0.45, 0.0]]
const SEIVASISKUT := [17.6, 18.3, 19.0]  # seiväs isketään maahan
const SEIVAS_IRTI := 0.3  # kannettaessa seipään kärki on näin korkealla (m)
const SEIVAS_EDESSA := 0.38  # seiväs näin kaukana johtajan edessä (m)
const SEIVAS_SIVULLA := Vector3(-0.34, 0, -0.2)  # juostessa seiväs on vasemmassa kädessä (johtajan avaruus)
const SEIVAS_Z := -0.07  # seipään akseli laatan avaruudessa (peli: _build_laatta)
const APU := "apusuuntaaja"
const PANOSTAJA := "ammusmies"
const KOHTA := Vector3(0, 0, 0.12)  # panostaja polvillaan: vastimen keskikohta on etujalan ja maassa olevan polven välissä
const POLVI := [3.75, 7.1]  # panostaja polvistuu juoksun päättyessä ja nousee väistyäkseen
## Reitit: rooli -> [[lähtöaika, [paikka, [vauhti (m/s), paikka], ...]], ...]. Ennen lähtöä hahmo odottaa poteron takana.
## Johtajan jatko lasketaan menetelmän mukaan (_johtajan_reitit).
const REITIT := {
	"johtaja": [[0.3, [Vector3(-0.55, 0, 6.6), [2.7, Vector3(-0.35, 0, 3.4)], [2.3, Vector3(-0.78, 0, 0.72)]]]],
	PANOSTAJA: [[0.7, [Vector3(0.5, 0, 7.5), [2.8, Vector3(0.3, 0, 3.6)], [2.7, KOHTA]]],
		[7.4, [KOHTA, [1.2, Vector3(0.62, 0, 0.4)], [1.2, Vector3(0.78, 0, 1.05)]]]],
	APU: [[4.9, [Vector3(0.1, 0, 7.2), [2.4, Vector3(0.05, 0, 3.4)], [1.6, Vector3(0.02, 0, 1.7)], [1.2, Vector3(0.0, 0, 0.62)]]],
		[11.5, [Vector3(0.0, 0, 0.62), [1.2, Vector3(0.52, 0, 0.16)], [1.3, Vector3(0.76, 0, -0.5)], [1.2, Vector3(0.48, 0, -1.02)]]],
		[19.5, [Vector3(0.48, 0, -1.02), [1.3, Vector3(-0.05, 0, -1.45)], [1.2, Vector3(-0.46, 0, -0.84)]]]],
	"suuntaaja": [[9.7, [Vector3(-0.6, 0, 7.0), [2.4, Vector3(-0.35, 0, 3.4)], [1.6, Vector3(-0.8, 0, 1.6)], [1.4, Vector3(-1.05, 0, 0.1)],
			[1.2, Vector3(-0.72, 0, -0.85)]]],
		[15.8, [Vector3(-0.72, 0, -0.85), [0.8, Vector3(-0.62, 0, -0.24)]]]],
	"lataaja": [[13.3, [Vector3(0.6, 0, 7.2), [2.4, Vector3(0.2, 0, 3.4)], [1.6, Vector3(0.15, 0, 1.7)], [1.3, Vector3(0.55, 0, 0.25)]]],
		[19.3, [Vector3(0.55, 0, 0.25), [0.8, Vector3(0.66, 0, -0.3)]]]],
}
## Asento pysähdyksissä: rooli -> [[aika, animaatio], ...], ennen ensimmäistä seisoo.
const ASENNOT := {
	"johtaja": [],
	PANOSTAJA: [[9.0, "Crouch_Idle"]],
	APU: [[8.5, "Crouch_Idle"]],
	"suuntaaja": [[13.8, "Crouch_Idle"]],
	"lataaja": [[19.8, "Crouch_Idle"]],
}
## Osa: [kantaja, näkyviin, asetus alkaa, asetus päättyy]
const OSAT := {
	"vastin": [APU, 4.9, 8.8, 9.7],
	"tuki": ["suuntaaja", 9.7, 14.2, 15.2],
	"putki": ["lataaja", 13.3, 17.4, 18.8],
}
const ISKUT := [10.1, 10.8]  # vastimen lyönnit paikalleen
## Osoittaminen vastimen paikkaan: rooli -> [alkaa, päättyy]
const OSOITUS := {"johtaja": [2.9, 5.5]}

var peli: Node
var t := 0.0
var _heitin: Node3D
var _lahto := {}  # osa -> [lopullinen muunnos, lopullinen keskikohta heittimen avaruudessa]
var _tapahtumat: Array = []  # [aika, Callable], aikajärjestyksessä
var _otteet := {}  # rooli -> pitääkö kädet nyt jossakin
var _reitit := {}  # rooli -> [[ajat, pisteet], ...]
var _lepo := {}  # rooli -> oikean käden paikka ennen osoittamista
var _valmis := false
var _laatta: Node3D
var _kiinnityspiste := true  # johtaja vie seipään (ei suorasuuntauksessa)
var _kesto := KESTO_KOORD
var _viive := 0.0  # putken laskun ja sitä seuraavien liikkeiden myöhästys (PUTKI_VIIVE)
var _askel := {}  # rooli -> kuljettu osuus askeleista
var tehtava: RefCounted  # asemaanmeno: pelaajan omat vaiheet (asematehtava.gd), muuten null
var _seisoo := false  # aikajana odottaa pelaajaa


func aloita(game: Node) -> void:
	peli = game
	_heitin = peli.get("_heitin")
	var osat: Dictionary = peli.get("_parts")
	for osa: String in OSAT:
		var n: Node3D = osat[osa]
		_lahto[osa] = [n.transform, _keskikohta(n)]
		n.visible = false
	_laatta = peli.get("_laatta")
	# Asemaanmenossa johtaja suuntaa seipään myös suorasuuntauksessa: se määrää aseman perussuunnan.
	_kiinnityspiste = peli.call("koord") or (tehtava != null and tehtava.rooli == "johtaja")
	_kesto = KESTO_KOORD if _kiinnityspiste else KESTO_SUORA
	_laatta.visible = _kiinnityspiste
	_viive = PUTKI_VIIVE if _kiinnityspiste else 0.0
	(_laatta.get_node("levy") as Node3D).visible = false  # laatta ja apukeppi vasta tulitehtävän alkaessa
	for r: String in REITIT:
		(peli.get("_people")[r] as Node3D).visible = true
		# Valikon taustalla miehistö on jo heittimellä: selkä ja niska käännettyinä ja kädet kranaatissa. Kaikki irti,
		# muuten ne jäisivät juoksuun.
		peli.get("_people")[r].call("clear_overrides")
		_vapauta(r, peli.get("_people")[r])
		var reitti: Array = (REITIT[r] as Array).duplicate(true)
		if r == APU:
			reitti[2][0] += _viive  # pitää tukea, kunnes putki on kiinni
		elif r == "lataaja":
			reitti[1][0] += _viive
		_reitit[r] = reitti.map(_ajoita)
	_reitit.johtaja += _johtajan_reitit().map(_ajoita)
	var kerro := func(teksti: String) -> void: peli.call("_narrate", teksti, 3.0)
	var aani := func(nimi: String, db: float, korkeus: float) -> void: Sfx.play(nimi, db, korkeus)
	Sfx.puhu(Komennot.osat("Heitinryhmä, asemaan!"))  # asemaanajon ainoa puhe; kuplan loppuosaa ei puhuta
	_tapahtumat = [
		[0.3, kerro.bind("Johtaja ja panostaja menevät asemaan.")],
		[3.1, kerro.bind("Johtaja osoittaa vastimen paikan panostajalle.")],
		[4.7, kerro.bind("Panostaja polvistuu vastimen kohdalle rintama perussuuntaan.")],
		[6.6, kerro.bind("Apusuuntaaja tuo vastimen, ja panostaja väistyy.")],
		[9.6, aani.bind("as_maa", -5.0, 1.0)],
		[ISKUT[0], _iske], [ISKUT[1], _iske],
		[11.2, kerro.bind("Suuntaaja tuo tuen.")],
		[15.1, aani.bind("as_tumps", -7.0, 0.85)],
		[15.2, aani.bind("as_salpa", -14.0, 0.85)],
		[15.3, kerro.bind("Apusuuntaaja pitää tukea, lataaja tuo putken.")],
		[18.7 + _viive, aani.bind("as_putki", -6.0, 1.0)],
		[19.0 + _viive, aani.bind("as_salpa", -12.0, 1.15)],
		[18.9 + _viive, kerro.bind("Putki kiinnitetään tukeen.")],
	]
	if _kiinnityspiste:
		_tapahtumat += [
			[13.0, kerro.bind("Johtaja siirtyy seiväs kädessä sivuttain kiinnityspisteen kohdalle.")],
			[SEIVASISKUT[0], _iske_seivas], [SEIVASISKUT[1], _iske_seivas], [SEIVASISKUT[2], _iske_seivas],
		]
	_tapahtumat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_aseta(INF)


## Johtajan jatko vastimen paikan osoittamisesta: etumaastoon seipään kohdalle ja takaisin, tai suoraan paikalleen.
func _johtajan_reitit() -> Array:
	var tasta := Vector3(-0.78, 0, 0.72)
	var paikka := Vector3(-1.5, 0, 1.4)
	if not _kiinnityspiste:
		return [[5.8, [tasta, [0.9, paikka]]]]
	var kohta := _seipaan_takana()
	return [[5.8, [tasta, [1.8, Vector3(-1.5, 0, -1.0)], [3.2, Vector3(-0.9, 0, -5.0)], [3.5, kohta + Vector3(SIVUUN * 0.5, 0, 5.0)],
			[2.6, kohta + Vector3(SIVUUN, 0, 0)]]],
		[19.7, [kohta, [2.4, kohta + Vector3(-0.9, 0, 2.5)], [3.5, Vector3(-1.3, 0, -4.5)], [2.2, Vector3(-1.75, 0, -0.6)], [1.3, paikka]]]]


## Johtajan paikka seivästä iskettäessä: seipään takana kasvot heittimeen.
func _seipaan_takana() -> Vector3:
	var juuri := _laatta.transform * Vector3(0, 0, SEIVAS_Z)
	return juuri + juuri.normalized() * SEIVAS_EDESSA


## Reitti [lähtö, [paikka, [vauhti, paikka], ...]] ajoiksi ja pisteiksi.
func _ajoita(r: Array) -> Array:
	var ajat: Array[float] = [r[0]]
	var pisteet: Array[Vector3] = [r[1][0]]
	var n: int = (r[1] as Array).size()
	for i in range(1, n):
		var p: Vector3 = r[1][i][1]
		var aika: float = pisteet[-1].distance_to(p) / float(r[1][i][0])
		if i == 1 or i == n - 1:
			aika += 0.25  # lähtö ja pysähdys vievät hetken
		ajat.append(ajat[-1] + aika)
		pisteet.append(p)
	return [ajat, pisteet]


## Paikka hetkellä u: Hermite-käyrä pisteiden läpi, vauhti päissä nolla.
func _paikka(r: String, u: float) -> Vector3:
	var paikka: Vector3 = _reitit[r][0][1][0]
	for osuus: Array in _reitit[r]:
		var ajat: Array = osuus[0]
		var ps: Array = osuus[1]
		if u < float(ajat[0]):
			break
		paikka = ps[-1]
		for i in ajat.size() - 1:
			if u < float(ajat[i + 1]):
				var dt: float = ajat[i + 1] - ajat[i]
				var va := Vector3.ZERO if i == 0 else ((ps[i + 1] - ps[i - 1]) / (ajat[i + 1] - ajat[i - 1])) as Vector3
				var vb := Vector3.ZERO if i + 2 >= ajat.size() else ((ps[i + 2] - ps[i]) / (ajat[i + 2] - ajat[i])) as Vector3
				var k: float = (u - ajat[i]) / dt
				var k2 := k * k
				var k3 := k2 * k
				paikka = (ps[i] as Vector3) * (2 * k3 - 3 * k2 + 1) + va * dt * (k3 - 2 * k2 + k) + (ps[i + 1] as Vector3) * (3 * k2 - 2 * k3) + vb * dt * (k3 - k2)
				break
	if r == "johtaja" and _kiinnityspiste and u >= float(_reitit.johtaja[1][0][-1]) and u < float(_reitit.johtaja[2][0][0]):
		paikka = _seipaan_takana() + Vector3(_sivussa(u), 0, 0)
	return paikka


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
	Sfx.play("as_tumps", -8.0)


func _iske_seivas() -> void:
	var n := SEIVASISKUT.filter(func(isku: float) -> bool: return isku <= t).size() - 1  # joka isku matalampi ja vaimeampi
	Sfx.play("as_seivas", -6.0 - 2.0 * n, 1.05 - 0.09 * n)


func _process(delta: float) -> void:
	if _valmis:
		return
	t += delta * TEMPO
	if tehtava != null:
		var raja := minf(tehtava.portti(), _kesto)
		_seisoo = t >= raja
		t = minf(t, raja)
	while not _tapahtumat.is_empty() and t >= float(_tapahtumat[0][0]):
		(_tapahtumat.pop_front()[1] as Callable).call()
	if t >= _kesto and (tehtava == null or tehtava.valmis_kaikki()):
		peli.call("_pystytys_valmis")
		return
	_aseta(delta)


## Hahmot, osat, seiväs ja kamera hetken t mukaisiin paikkoihin. delta = INF: kääntyminen heti.
func _aseta(delta: float) -> void:
	for r: String in REITIT:
		_aseta_hahmo(r, delta)
	_aseta_osat()
	_aseta_johtaja()
	# Alussa etuviistosta läheltä: johtaja osoittaa paikan. Sitten takaa, koordinaattimenetelmässä etumaasto kuvassa.
	var alku := t < 6.2
	peli.set("_cam_mode", "asema")
	peli.set("_cam_eye", Vector3(2.5, 1.9, -2.7) if alku else Vector3(5.5, 5.5, 8.0) if _kiinnityspiste else Vector3(4.0, 3.3, 5.2))
	peli.set("_cam_look", Vector3(-0.1, 0.75, 0.9) if alku else Vector3(0, 0.2, -8.0) if _kiinnityspiste else Vector3(-0.1, 0.45, -0.1))
	peli.set("_cam_fov", 52.0)
	if tehtava != null:
		tehtava.paivita(t)


func kesto() -> float:
	return _kesto


func _aseta_hahmo(r: String, delta: float) -> void:
	var ch: Node3D = peli.get("_people")[r]
	var paikka := _paikka(r, t)
	var vauhti := (_paikka(r, t + 0.05) - _paikka(r, t - 0.05)) / 0.1
	var v := 0.0 if _seisoo else vauhti.length() * TEMPO
	if tehtava != null and tehtava.ohjaa_hahmoa(r):
		if r == APU and tehtava.valmis_kaikki():  # omat vaiheet tehty: pelaajan hahmo kävelee takaisin reitille
			var ennen: Vector3 = tehtava.paikka
			tehtava.paikka = paikka if delta == INF else ennen.move_toward(paikka, tehtava.KAVELY * delta)
			tehtava.vauhti = Vector3.ZERO if delta == INF or delta <= 0.0 else (tehtava.paikka - ennen) / delta
		paikka = tehtava.paikka
		vauhti = tehtava.vauhti
		v = vauhti.length()
	ch.position = paikka
	if delta != INF:
		_askeleet(r, ch, v, delta)
	# Suunta: kulkiessa menosuunta, pysähdyksissä heitin (osoittaessa vastimen paikka), lopuksi oma asento.
	var sivuttain := r == "johtaja" and _kiinnityspiste and t >= float(_reitit.johtaja[1][0][-1]) and t < float(_reitit.johtaja[2][0][0])
	var tavoite := atan2(-vauhti.x, -vauhti.z)
	if v < 0.35 or sivuttain:
		tavoite = atan2(paikka.x, paikka.z) if paikka.z < 4.0 else 0.0
		if r == PANOSTAJA and t < float(_reitit[r][-1][0][0]):
			tavoite = 0.0  # perussuuntaan
		if t >= float((_reitit[r][-1][0] as Array)[-1]) - 0.3:
			tavoite = peli.SPOTS[r][1]
	ch.rotation.y = tavoite if delta == INF else lerp_angle(ch.rotation.y, tavoite, 1.0 - exp(-KAANTO * delta))
	var polvi: bool = r == PANOSTAJA and t >= float(POLVI[0]) and t < float(POLVI[1])
	# Panostaja juoksee paikalleen asti ja polvistuu suoraan juoksusta; muut kävelevät viimeiset askeleet.
	var juoksee := v > (0.7 if r == PANOSTAJA and t < float(POLVI[0]) else JUOKSUUN)
	ch.call("liiku", v if juoksee else 0.0, polvi, delta == INF)
	if juoksee:
		ch.call("play", "Jog_Fwd", 0.2)  # vain sormet (kevyt nyrkki): muun asennon laskee juoksu.gd
	elif polvi:
		ch.call("play", "Idle", 0.2)
	elif v > 0.2:
		ch.call("play", "Walk", 0.2, clampf(v / KAVELY, 0.5, 1.9))
	elif not (r == APU and t >= ISKUT[0] and t < 11.4):  # lyönnit saavat soida rauhassa
		var asento := "Idle"
		for a: Array in [] if tehtava != null and tehtava.ohjaa_hahmoa(r) and not tehtava.valmis_kaikki() else ASENNOT[r]:  # pelaaja seisoo
			if t >= float(a[0]) + (_viive if r == "lataaja" else 0.0):
				asento = a[1]
		ch.call("play", asento, 0.35)


## Askel aina jalan osuessa maahan (juostessa juoksu.gd:n vaiheesta, kävellessä matkasta) ja juostessa joka toisella
## askeleella varusteiden kahina. Kameran etäisyys vaimentaa.
func _askeleet(r: String, ch: Node3D, v: float, delta: float) -> void:
	if v <= 0.2:
		return
	var juoksee := v > JUOKSUUN
	var ennen: float = _askel.get(r, 0.0)
	var nyt := ennen + (2.0 * preload("res://scripts/juoksu.gd").tahti(v) * delta if juoksee else v * delta / ASKEL)
	_askel[r] = nyt
	if floorf(nyt) == floorf(ennen):
		return
	var etaisyys: float = ch.position.distance_to(peli.get("_cam_eye"))
	var db := (-13.0 if juoksee else -19.0) - 0.9 * maxf(etaisyys - 5.0, 0.0)
	Sfx.play("as_askel", db, randf_range(0.9, 1.1))
	if juoksee and int(nyt) % 2 == 0:
		Sfx.play("as_kahina", db - 5.0, randf_range(0.9, 1.15))


## Heittimen osat kantajan käsissä ja paikalleen laskettuina.
func _aseta_osat() -> void:
	var people: Dictionary = peli.get("_people")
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
		var myoha := _viive if osa == "putki" else 0.0
		var k := smoothstep(float(o[2]) + myoha, float(o[3]) + myoha, t)
		n.transform = kannossa.interpolate_with(loppu, k) if k < 1.0 else loppu
		if osa == "vastin":  # lyönnit painavat vastinta
			for isku: float in ISKUT:
				if t >= isku and t < isku + 0.2:
					n.position.y -= 0.025 * sin((t - isku) / 0.2 * PI)


## Kädet kannettavissa osissa ja osoittavat kädet (peli kutsuu joka ruutu asentojen päivityksessä).
func kadet() -> void:
	if _valmis:
		return
	var people: Dictionary = peli.get("_people")
	var nyt := {}  # rooli -> [kämmenten keskikohta, puoliväli akselia pitkin (maailmassa)]
	for osa: String in OSAT:
		var o: Array = OSAT[osa]
		if t < float(o[1]) or t >= float(o[3]) + (_viive if osa == "putki" else 0.0):
			continue
		var n: Node3D = (peli.get("_parts") as Dictionary)[osa]
		var loppu: Transform3D = _lahto[osa][0]
		var keski := _heitin.to_global(n.transform * (loppu.affine_inverse() * (_lahto[osa][1] as Vector3)))
		var ch: Node3D = people[o[0]]
		var puoli: float = {"vastin": 0.27, "tuki": 0.1, "putki": 0.24}[osa]
		nyt[o[0]] = [keski, ch.global_basis.x.normalized() * puoli]
	if t >= float(OSAT.tuki[3]) and t < 19.2 + _viive:  # apusuuntaaja pitää tukea, kunnes putki on kiinni
		var loppu: Transform3D = _lahto.putki[0]
		var kaulus := _heitin.to_global(loppu * Vector3(0, 0.62, 0))
		nyt[APU] = [kaulus, (people[APU] as Node3D).global_basis.x.normalized() * 0.09]
	var seivas_kasissa := _kiinnityspiste and t < 19.5
	if seivas_kasissa:
		var seivas := _laatta.get_node("seivas") as Node3D
		nyt["johtaja"] = [seivas.to_global(Vector3(0, 0.88, SEIVAS_Z)), (people.johtaja as Node3D).global_basis.x.normalized() * 0.05]
	for r: String in REITIT:
		var ch: Node3D = people[r]
		if nyt.has(r):
			var kahdella: bool = r != "johtaja" or _seivas_eteen() > 0.6
			for lr: String in (["_r", "_l"] if kahdella else ["_l"]):  # juostessa seiväs on vain vasemmassa kädessä
				var sivu: Vector3 = nyt[r][1] * (1.0 if lr == "_r" else -1.0)
				peli.call("_hand", ch, lr, (nyt[r][0] as Vector3) + sivu, -sivu.normalized(), 1.0 if lr == "_r" else -1.0,
					-ch.global_basis.z, peli.PALM_GAP, 1.0, Vector3.ZERO, r == "johtaja")  # iskuissa kiinteä ote
			_otteet[r] = true
		elif _otteet.get(r, false) and not OSOITUS.has(r):
			_vapauta(r, ch)
		elif _otteet.get(r, false) and t > float(OSOITUS[r][1]) + 0.5:
			_vapauta(r, ch)
		if OSOITUS.has(r):
			_osoita(r, ch)


## Oikea käsi suorana ja etusormi kohti vastimen paikkaa.
func _osoita(r: String, ch: Node3D) -> void:
	var w := smoothstep(float(OSOITUS[r][0]), float(OSOITUS[r][0]) + 0.5, t) * (1.0 - smoothstep(float(OSOITUS[r][1]), float(OSOITUS[r][1]) + 0.45, t))
	if w <= 0.0:
		if _lepo.get(r + "_osoittaa", false):
			ch.call("clear_ik_chain", "arm_r")
			ch.call("clear_grip", "_r")
			_lepo[r + "_osoittaa"] = false
		_lepo[r] = ch.call("bone_position", "hand_r")
		return
	if not _lepo.get(r + "_osoittaa", false):
		_lepo[r + "_osoittaa"] = true
		Sormimitta.sormet(ch, 1)
	var olka: Vector3 = ch.call("bone_position", "upperarm_r")
	var kohde: Vector3 = ch.to_local(_heitin.to_global(Vector3(0, 0.03, 0)))
	var kasi := kohde - olka
	kasi.y = -0.45 * Vector2(kasi.x, kasi.z).length()  # käsivarsi eteen, ei alas kylkeen; sormi osoittaa paikkaan
	var ranne := olka + kasi.normalized() * 0.52
	var sormi := (kohde - ranne).normalized().lerp(kasi.normalized(), 0.35).normalized()
	ch.call("set_ik", "arm_r", "upperarm_r", "lowerarm_r", "hand_r", (_lepo[r] as Vector3).lerp(ranne, w), olka + Vector3(0.2, -0.6, 0.0))
	ch.call("set_ik_orient", "arm_r", Pose.palm_on(sormi, Vector3.DOWN, false), w)
	_otteet[r] = true


func _vapauta(r: String, ch: Node3D) -> void:
	ch.call("clear_ik")
	for lr in ["_l", "_r"]:
		ch.call("set_open_hand", lr, 0.0)
		ch.call("clear_grip", lr)
		(peli.get("hand_goal") as Dictionary).erase(r + lr)
	_otteet[r] = false


## Johtajan sivupoikkeama kohdasta (m, + oikealle) hetkellä u.
func _sivussa(u: float) -> float:
	var x := SIVUUN
	for p: Array in SIIRROT:
		if u >= float(p[0]):
			x = lerpf(p[2], p[3], smoothstep(float(p[0]), float(p[1]), u))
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


## Seiväs siirtyy juoksun jälkeen vasemmasta kädestä kahden käden otteeseen johtajan eteen (0..1).
func _seivas_eteen() -> float:
	return smoothstep(12.2, 13.0, t)


## Johtajan kiikari, seiväs ja iskujen nojaus.
func _aseta_johtaja() -> void:
	var jo: Node3D = (peli.get("_people") as Dictionary).johtaja
	if jo.has_meta("kiikari"):
		(jo.get_meta("kiikari") as Node3D).visible = t >= _kesto
	jo.rotation.x = 0.0  # iskun nojaus asetetaan lopuksi: seiväs lasketaan pystyasennosta
	if not _kiinnityspiste:
		return
	var seivas: Node3D = _laatta.get_node("seivas")
	if t < SEIVASISKUT[2]:  # johtajan käsissä, kunnes se on isketty maahan
		var kadessa := jo.to_global(SEIVAS_SIVULLA.lerp(Vector3(0, 0, -SEIVAS_EDESSA), _seivas_eteen()))
		seivas.global_position = kadessa - _laatta.global_basis * Vector3(0, 0, SEIVAS_Z) + Vector3(0, _seivas_korkeus(), 0)
	else:
		seivas.position = Vector3.ZERO
	var nojaus := 0.0
	for isku: float in SEIVASISKUT:
		nojaus = maxf(nojaus, smoothstep(isku - 0.12, isku, t) * (1.0 - smoothstep(isku + 0.05, isku + 0.35, t)))
	jo.rotation.x = -0.16 * nojaus


## Loppuasento: osat paikoilleen ja hahmot asemiinsa (myös ohitus).
func valmis() -> void:
	if _valmis:
		return
	if t < _kesto:  # ohitus: kesken jäänyt käsky vaiennetaan
		Sfx.puhu([])
	t = _kesto
	_tapahtumat.clear()
	_aseta(INF)
	(_laatta.get_node("levy") as Node3D).position = Vector3.ZERO
	var people: Dictionary = peli.get("_people")
	for r: String in REITIT:
		_vapauta(r, people[r])
		people[r].call("liiku", 0.0, false, true)
	peli.call("_set_cam", "wide")
	_valmis = true


func kaynnissa() -> bool:
	return not _valmis
