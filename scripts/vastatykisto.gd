extends RefCounted
## Vihollisen vastatykistö (raskas komppania, koordinaattimenetelmä). Kun samasta asemasta on ammuttu AIKA sekuntia
## ensimmäisestä laukauksesta, vihollinen vastaa tulella 1. joukkueen (pelaajan) asemaan: joukkueet, joiden keskikohta on
## enintään SADE metrin päässä siitä, kärsivät ja menettävät heittimen. Isku tulee aina sarjan iskemien jälkeen, ei kesken
## komennon tai ammunnan. Sen jälkeen komppania siirtyy vaihtoasemaan (sama asemaanajo kuin alussa; maasto ja koordinaatit
## ovat pelissä samat kuin edellisessä asemassa), kello alkaa alusta ja tulitehtävä jatkuu. Luvut ovat pelin omia.

const AsemaanajoRaskas := preload("res://scripts/asemaanajo_raskas.gd")
const Komennot := preload("res://scripts/komennot.gd")
const Rajahdys := preload("res://scripts/rajahdys.gd")

const AIKA := 300.0  # ampumista samasta asemasta ennen vastatulta (s)
const VAROITUS := 0.75  # harjoituksen johtaja varoittaa, kun tämä osuus ajasta on kulunut
const SADE := 150.0  # vastatulen vaikutusalue 1. joukkueen asemasta (m)
const SAKKO := 5.0  # pisteet jokaista kärsinyttä joukkuetta kohti
## joukkue -> heittimet, jotka menetetään osuma kerrallaan. Joukkueen keskimmäinen (myös pelaajan 2) säilyy.
const MENETYKSET := {1: [1, 3], 2: [4, 6], 3: [7, 9]}
const KRANAATIT_JOUKKUE := 6  # iskemät kunkin kärsivän joukkueen asemaan
const KRANAATIT_ALUE := 10  # ja hajalleen muualle vaikutusalueelle
const VALI_HEITTIMEEN := 9.0  # säilyvään heittimeen vähintään näin kaukana (m)

var peli  # kranaatinheitin_game.gd
var raja := AIKA  # testit lyhentävät
var alku := -1.0  # ensimmäisen laukauksen hetki nykyisestä asemasta (peli._t), -1 = ei ammuttu
var iskut: Array = []  # toteutuneet vastatulet: kärsineiden joukkueiden numerot
var tuhotut: Array = []  # menetettyjen heittimien numerot
var siirtymassa := false  # vaihtoasemaan ajo käynnissä
var _varoitettu := false
var _jatko := Callable()  # tulitehtävän jatko siirtymisen jälkeen
var _juuri: Node3D  # vastatulen jäljet: poistetaan, kun asema vaihtuu


func _init(p) -> void:
	peli = p


func kaytossa() -> bool:
	return peli.raskas and peli.koord()


func kulunut() -> float:
	return 0.0 if alku < 0.0 else peli._t - alku


func laukaus() -> void:
	if kaytossa() and alku < 0.0:
		alku = peli._t


## Joka ruutu: varoitus, kun asemassa on oltu pitkään.
func askel() -> void:
	if _varoitettu or alku < 0.0 or kulunut() < raja * VAROITUS or not peli.phase in ["kasky", "suuntaus", "havainto"]:
		return
	_varoitettu = true
	peli._say("valvoja", "Vastatulen uhka! Nopeasti!", 3.5)


## Joukkueet, joita vastatuli koskisi, kun joukkueiden keskikohdat ovat paikat (joukkue -> (x, z)).
static func osuvat(paikat: Dictionary) -> Array:
	return [1, 2, 3].filter(func(j: int) -> bool: return (paikat[j] as Vector2).distance_to(paikat[1]) <= SADE)


func sakko() -> float:
	return SAKKO * iskut.reduce(func(n: int, js: Array) -> int: return n + js.size(), 0)


## Tilanneruudun rivi.
func tila() -> String:
	var s := int(kulunut())
	return "Asemassa ammuttu %d.%02d / %d.%02d" % [s / 60, s % 60, int(raja) / 60, int(raja) % 60] if kulunut() < raja \
		else "Vastatuli tulossa!"


func vari() -> Color:
	return Color(1.0, 0.45, 0.25) if kulunut() >= raja * VAROITUS else Color(0.95, 0.93, 0.85)


## Sarjan jälkeen: jos asemassa on oltu liian kauan, vastatuli ja siirtyminen ennen jatkoa.
func tarkista(jatko: Callable) -> void:
	if not kaytossa() or alku < 0.0 or kulunut() < raja:
		jatko.call()
		return
	_jatko = jatko
	_iske()


func _iske() -> void:
	var osuma := osuvat(peli._suunnittelu.paikat)
	var menetetyt: Array = []
	for j: int in osuma:
		for nro: int in MENETYKSET[j]:
			if not nro in tuhotut:
				menetetyt.append(nro)
				break
	iskut.append(osuma)
	peli.phase = "vasta"
	peli._bubbles.clear()
	peli._say("valvoja", "VASTATULTA! SUOJAAN!", 4.0)
	peli._narrate("VASTATYKISTÖ: asemasta ammuttiin liian kauan, ja vihollinen vastaa tulella.", 6.0)
	peli._set_cam("komppania")
	_juuri = Node3D.new()
	peli._stage.add_child(_juuri)
	var komppania: Node3D = peli._komppania
	# Ensin menetettäviin heittimiin, sitten muut iskemät joukkueiden ympärille ja hajalleen vaikutusalueelle.
	var t := 1.2
	for nro: int in menetetyt:
		tuhotut.append(nro)
		var p: Vector3 = komppania.asema(nro) + Vector3(2.0, 0, -1.5)
		peli._after(t, _kranaatti.bind(p))
		peli._after(t + 0.05, komppania.tuhoa.bind(nro))
		t += 0.5
	var kohdat: Array[Vector3] = []
	for j: int in osuma:
		var k: Vector3 = komppania.keskikohta(j)
		for i in KRANAATIT_JOUKKUE:
			kohdat.append(_kohta(k, 12.0, 45.0))
	for i in KRANAATIT_ALUE:
		kohdat.append(_kohta(komppania.keskikohta(1), 40.0, SADE))
	for p in kohdat:
		peli._after(peli.rng.randf_range(1.0, 6.0), _kranaatti.bind(p))
	var nimet := _luettelo(osuma.map(func(j: int) -> String: return "%d." % j))
	var heittimet := _luettelo(menetetyt.map(func(n: int) -> String: return str(n)))
	peli._after(6.5, func() -> void:
		peli._narrate("Vastatuli osui %s joukkueeseen%s. Komppania siirtyy vaihtoasemaan." % [nimet,
			"" if menetetyt.is_empty() else ": %s %s menetetty" % ["heitin" if menetetyt.size() == 1 else "heittimet", heittimet]], 6.0))
	peli._after(10.0, _siirry)


static func _luettelo(osat: Array) -> String:
	if osat.size() < 2:
		return "".join(osat)
	return "%s ja %s" % [", ".join(osat.slice(0, -1)), osat[-1]]


## Satunnainen kohta renkaalta keskipisteen ympäriltä, ei säilyvän heittimen viereen.
func _kohta(keski: Vector3, sisa: float, ulko: float) -> Vector3:
	var komppania: Node3D = peli._komppania
	var p := Vector3.ZERO
	for yritys in 20:
		var d: Vector2 = Vector2.from_angle(peli.rng.randf() * TAU) * peli.rng.randf_range(sisa, ulko)
		p = Vector3(keski.x + d.x, 0, keski.z + d.y)
		p.y = peli._h(p.x, p.z)
		var vapaa := true
		for nro: int in komppania.paikat:
			if not nro in tuhotut and Vector2(p.x, p.z).distance_to(komppania.paikat[nro]) < VALI_HEITTIMEEN:
				vapaa = false
		if vapaa:
			break
	return p


func _kranaatti(p: Vector3) -> void:
	peli._explosion(p, true, _juuri)
	var d: float = p.length()
	peli._shake = maxf(peli._shake, 1.0 if d < 60.0 else 0.5)
	Sfx.play("krh_rajahdys" if d < 80.0 else "krh_kaukaa", -3.0 if not peli._wear_muffs else -8.0, peli.rng.randf_range(0.75, 0.95))


func _siirry() -> void:
	siirtymassa = true
	alku = -1.0
	_varoitettu = false
	_juuri.queue_free()
	peli._puffs_pois()
	peli._komppania.lopeta()
	peli.phase = "pystytys"
	peli._say("valvoja", Komennot.ASEMAAN, 4.0)
	peli._asema.queue_free()
	peli._asema = AsemaanajoRaskas.new()
	peli._asema.vaihtoasema = true
	peli.add_child(peli._asema)
	peli._asema.aloita(peli)


## Asemaanajo vaihtoasemaan päättyi tai ohitettiin: tulitehtävä jatkuu.
func perilla() -> void:
	siirtymassa = false
	var jatko := _jatko
	_jatko = Callable()
	jatko.call()
