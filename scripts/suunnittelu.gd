extends RefCounted
## Raskaan komppanian tuliasemien suunnittelu kartalla (koordinaattimenetelmä, ennen asemaanajoa). Yleiskartalla näkyvät
## maalialueet ja maaliosastojen mahdolliset etenemistiet, ja sijoituskartalla heitinasemien alue. 1. joukkue (pelaajan oma)
## on paikallaan, ja pelaaja sijoittaa 2. ja 3. joukkueen. Paikka on joukkueen keskikohta maailman (x, z) koordinaateissa
## (m), karttojen yläreuna maaleille päin. Punainen ympyrä 1. joukkueen ympärillä on vihollisen vastatulen vaikutusalue
## (vastatykisto.gd): välit ratkaisevat, montako joukkuetta kärsii.

const Vastatykisto := preload("res://scripts/vastatykisto.gd")

const VALI_MAX := 300.0  # joukkueiden väli enintään (m)
const VALI_MIN := 70.0  # pelin oma raja: asemat eivät mene päällekkäin
const ASKEL := 10.0  # nuolen painallus (m); Shift viisinkertaisena
const ALUE := Rect2(-360, -240, 720, 600)  # sijoituskartalla näkyvä alue
const YLEIS_X := 700.0  # yleiskartan puolileveys (m)
const VARIT := [Color(1.0, 0.95, 0.8), Color(1.0, 0.72, 0.35), Color(0.55, 0.85, 1.0)]  # kuten Komppania.VARIT
const EDESSA_VIRHE := "Joukkue ei saa olla 1. joukkuetta edempänä maaleihin päin."

var peli  # kranaatinheitin_game.gd
var paikat := {1: Vector2.ZERO, 2: Vector2(-93, 28), 3: Vector2(93, 28)}
var valittu := 2
var valmis := false
var rooli := ""  # rooli, joka valitaan suunnittelun jälkeen
var virhe := ""
var _veto := false
var _kartta := Rect2()  # sijoituskartta ruudulla
var _ppm := 1.0
var _yleis := Rect2()  # yleiskartta ruudulla


func _init(p) -> void:
	peli = p


## Miksi joukkue j ei voi olla kohdassa p; "" = voi.
func este(j: int, p: Vector2) -> String:
	if p.y < 0.0:
		return EDESSA_VIRHE
	if not ALUE.has_point(p):
		return "Paikka on kartan ulkopuolella."
	for o: int in paikat:
		if o == j:
			continue
		var d := p.distance_to(paikat[o])
		if d > VALI_MAX:
			return "Väli %d. joukkueeseen olisi %d m, enintään %d m." % [o, ceili(d), int(VALI_MAX)]
		if d < VALI_MIN:
			return "Liian lähellä %d. joukkuetta: väli vähintään %d m." % [o, int(VALI_MIN)]
	return ""


## Siirtää valitun joukkueen kohtaan p, jos rajat sallivat.
func siirra(p: Vector2) -> void:
	p = p.round()
	virhe = ""
	if p.y < 0.0:
		virhe = EDESSA_VIRHE
		p.y = 0.0
	var e := este(valittu, p)
	if e != "":
		virhe = e
		return
	paikat[valittu] = p


func vahvista() -> void:
	virhe = ""
	Sfx.play("sot_naksu", -8.0)
	if valittu == 2:
		valittu = 3
		return
	valmis = true
	peli.phase = "rooli"
	peli.choose(rooli)


func palaa() -> void:
	virhe = ""
	if valittu == 3:
		valittu = 2
		return
	peli.phase = "rooli"
	peli._sel = maxi(0, peli._roolit().find(rooli))


func syote(delta: float) -> void:
	var d := Vector2(int(peli._painettu("right", delta)) - int(peli._painettu("left", delta)),
		int(peli._painettu("back", delta)) - int(peli._painettu("forward", delta)))
	if d != Vector2.ZERO:
		siirra(paikat[valittu] + d * (ASKEL * 5.0 if Input.is_action_pressed("sprint") else ASKEL))
	if Input.is_action_just_pressed("interact"):
		vahvista()


## Hiiri ja kosketus: toisen joukkueen merkin painallus valitsee sen, muu painallus tai veto kartalla siirtää valittua.
func hiiri(ev: InputEvent) -> void:
	var paikka := Vector2.ZERO
	var nappi := ev as InputEventMouseButton
	if nappi != null and nappi.button_index == MOUSE_BUTTON_LEFT:
		_veto = false
		if not nappi.pressed or peli._t - peli._kortti_t < 0.4 or not _kartta.has_point(nappi.position):
			return
		for n: Node in peli.get_tree().get_nodes_in_group("kosketus"):
			if String(n.call("_osuma", nappi.position)) != "":
				return
		paikka = nappi.position
		_veto = true
		# Toisen joukkueen merkki valitsee sen. Osuma-alue ei ulotu VALI_MIN:iä kauemmas, joten pienelläkään kartalla se
		# ei estä sijoittamasta valittua joukkuetta sallittuun paikkaan viereen.
		var muu := 5 - valittu
		if ruudulle(paikat[muu]).distance_to(paikka) < minf(20.0 * peli._size().y / 720.0, VALI_MIN * _ppm):
			valittu = muu
			virhe = ""
			return
	elif ev is InputEventMouseMotion and _veto and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		paikka = (ev as InputEventMouseMotion).position
	else:
		return
	siirra(kartalle(paikka))


## Sijoituskartan kohta ruudulla ja takaisin.
func ruudulle(p: Vector2) -> Vector2:
	return _kartta.position + (p - ALUE.position) * _ppm


func kartalle(q: Vector2) -> Vector2:
	return (q - _kartta.position) / _ppm + ALUE.position


# --- Piirto ------------------------------------------------------------------------------------------------------

## Maailman (x, z) -> ruutu, kun alue piirretään kohtaan ruutu.
static func _muunnos(alue: Rect2, ruutu: Rect2) -> Transform2D:
	var m := ruutu.size.x / alue.size.x
	return Transform2D(0.0, Vector2(m, m), 0.0, ruutu.position - alue.position * m)


## Murtoviiva (maailman x, z) kartalle leikattuna.
func _viiva(v: Control, t: Transform2D, ruutu: Rect2, pisteet: Array, vari: Color, leveys: float, katko := 0.0) -> void:
	var reunat := PackedVector2Array([ruutu.position, Vector2(ruutu.end.x, ruutu.position.y), ruutu.end,
		Vector2(ruutu.position.x, ruutu.end.y)])
	var ps := t * PackedVector2Array(pisteet)
	for pala: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(ps, reunat):
		for i in pala.size() - 1:
			if katko > 0.0:
				v.draw_dashed_line(pala[i], pala[i + 1], vari, leveys, katko, false)
			else:
				v.draw_line(pala[i], pala[i + 1], vari, leveys, true)


func _ympyra(v: Control, t: Transform2D, ruutu: Rect2, keski: Vector2, sade: float, vari: Color, leveys: float, katko := 0.0) -> void:
	var ps: Array = []
	for i in 73:
		ps.append(keski + Vector2.from_angle(TAU * i / 72.0) * sade)
	_viiva(v, t, ruutu, ps, vari, leveys, katko)


## Yleiskartan alue: maalit ja niiden takaa alkavat tiet sekä asemien seutu.
func yleisalue() -> Rect2:
	var ylin := 0.0
	for m: Dictionary in peli.TARGETS:
		ylin = minf(ylin, peli._dir(m.s).z * float(m.r))
	return Rect2(-YLEIS_X, ylin - 200.0, YLEIS_X * 2.0, ALUE.end.y - ylin + 200.0)


## Karttapohja: ruudukko, järvet, tiet, maaliosastojen etenemistiet ja asteikko.
func _pohja(v: Control, t: Transform2D, ruutu: Rect2, alue: Rect2, ruudukko: float, asteikko: float, k: float) -> void:
	v.draw_rect(ruutu, Color(0.77, 0.76, 0.62))
	var muste := Color(0.2, 0.22, 0.16)
	for i in range(ceili(alue.position.x / ruudukko), floori(alue.end.x / ruudukko) + 1):
		_viiva(v, t, ruutu, [Vector2(i * ruudukko, alue.position.y), Vector2(i * ruudukko, alue.end.y)], Color(muste, 0.18), 1.0)
	for i in range(ceili(alue.position.y / ruudukko), floori(alue.end.y / ruudukko) + 1):
		_viiva(v, t, ruutu, [Vector2(alue.position.x, i * ruudukko), Vector2(alue.end.x, i * ruudukko)], Color(muste, 0.18), 1.0)
	for j: Vector3 in peli.JARVET:
		_ympyra(v, t, ruutu, Vector2(j.x, j.y), j.z, Color(0.24, 0.45, 0.62), 3.0 * k)
	for tie: Array in peli._perustiet():
		_viiva(v, t, ruutu, tie, Color(0.45, 0.36, 0.24), 2.5 * k)
	var punainen := Color(0.72, 0.12, 0.08)
	for ti in peli.TARGETS.size():
		var tie: Array = peli.hyokkaystie(ti)
		_viiva(v, t, ruutu, tie, punainen, 2.0 * k, 8.0 * k)
		var loppu: Vector2 = t * (tie[-1] as Vector2)
		if ruutu.has_point(loppu):
			var suunta := (loppu - t * (tie[-4] as Vector2)).normalized()
			var sivu := suunta.orthogonal() * 5.0 * k
			v.draw_colored_polygon(PackedVector2Array([loppu + suunta * 11.0 * k, loppu + sivu, loppu - sivu]), punainen)
	var m0 := ruutu.position + Vector2(10.0 * k, ruutu.size.y - 10.0 * k)
	v.draw_line(m0, m0 + Vector2(asteikko * t.x.x, 0), muste, 3.0 * k)
	v.draw_string(ThemeDB.fallback_font, m0 + Vector2(0, -7.0 * k), "%d m" % int(asteikko), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), muste)


func _merkki(v: Control, q: Vector2, j: int, sade: float, k: float) -> void:
	v.draw_circle(q, sade, Color(0.07, 0.08, 0.05, 0.92))
	v.draw_arc(q, sade, 0.0, TAU, 32, VARIT[j - 1], (2.0 if j != valittu else 4.0) * k, true)


## Maalit, maaliosastojen tiet ja asemien seutu (sijoituskartan rajaus katkoviivalla).
func _piirra_yleis(v: Control, k: float) -> void:
	var alue := yleisalue()
	var leveys := alue.size.y * _yleis.size.x / _yleis.size.y  # leveä kehys näyttää maastoa myös sivuilta
	alue = Rect2(-leveys * 0.5, alue.position.y, leveys, alue.size.y)
	var t := _muunnos(alue, _yleis)
	_pohja(v, t, _yleis, alue, 500.0, 500.0, k)
	var punainen := Color(0.72, 0.12, 0.08)
	for ti in peli.TARGETS.size():
		var m: Dictionary = peli.TARGETS[ti]
		var d: Vector3 = peli._dir(m.s) * float(m.r)
		var c: Vector2 = t * Vector2(d.x, d.z)
		var sade := maxf(30.0 * t.x.x, 6.0 * k)
		v.draw_circle(c, sade, Color(punainen, 0.35))
		v.draw_arc(c, sade, 0.0, TAU, 32, punainen, 2.0 * k, true)
		var teksti := "%d: %d m" % [ti + 1, int(m.r)]
		var puoli := ThemeDB.fallback_font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k)).x * 0.5
		var x := c.x + sade + 4.0 * k + puoli
		if x + puoli > _yleis.end.x:
			x = c.x - sade - 4.0 * k - puoli
		x = clampf(x, _yleis.position.x + puoli + 3.0 * k, _yleis.end.x - puoli - 3.0 * k)
		peli._lentoteksti(Vector2(x, c.y + 5.0 * k), teksti, 14, Color(1.0, 0.85, 0.78), k)
	var r := Rect2(t * ALUE.position, ALUE.size * t.x.x)
	v.draw_rect(r, Color(0.1, 0.1, 0.08, 0.8), false, 1.5 * k)
	for j: int in paikat:
		_merkki(v, t * (paikat[j] as Vector2), j, 5.0 * k, k * 0.6)
	v.draw_rect(_yleis, Color(0.2, 0.22, 0.16), false, 2.0 * k)


## Heitinasemien alue: tähän 2. ja 3. joukkue sijoitetaan.
func _piirra_sijoitus(v: Control, k: float) -> void:
	var t := _muunnos(ALUE, _kartta)
	_pohja(v, t, _kartta, ALUE, 100.0, 100.0, k)
	var muste := Color(0.2, 0.22, 0.16)
	# Sallittu etäisyys: valitun joukkueen pitää olla molempien muiden ympyröiden sisällä.
	for o: int in paikat:
		if o != valittu:
			_ympyra(v, t, _kartta, paikat[o], VALI_MAX, VARIT[o - 1].darkened(0.45), 2.0 * k, 6.0 * k)
	_viiva(v, t, _kartta, [Vector2(ALUE.position.x, 0), Vector2(ALUE.end.x, 0)], Color(muste, 0.6), 1.5 * k, 4.0 * k)
	for pari: Array in [[1, 2], [1, 3], [2, 3]]:
		_viiva(v, t, _kartta, [paikat[pari[0]], paikat[pari[1]]], Color(muste, 0.45), 1.0 * k)
	var uhka := Color(0.72, 0.12, 0.08)
	_ympyra(v, t, _kartta, paikat[1], Vastatykisto.SADE, uhka, 2.5 * k)
	peli._lentoteksti(ruudulle(paikat[1] + Vector2(0, Vastatykisto.SADE)) + Vector2(0, -7) * k, "VASTATULI", 13, Color(1.0, 0.7, 0.6), k)
	for j: int in paikat:
		var q := ruudulle(paikat[j])
		_merkki(v, q, j, 14.0 * k, k)
		if j == valittu:
			v.draw_arc(q, 21.0 * k, 0.0, TAU, 32, Color.WHITE, 2.0 * k, true)
		peli._lentoteksti(q + Vector2(0, 6) * k, str(j), 18, VARIT[j - 1], k)
	v.draw_rect(_kartta, muste, false, 2.0 * k)


## Karttojen paikat ruudulla: yleiskartta sijoituskartan vieressä tai päällä sen mukaan, kummin sijoituskartta saa isomman.
## Puhelimella nuoliristi ja pienet napit ovat vasemmalla, joten kartat alkavat niiden oikealta puolelta.
func _asettele(s: Vector2, k: float) -> void:
	var vasen := (260.0 if peli.kosketus else 24.0) * k
	var ala := Rect2(vasen, 20.0 * k, s.x - vasen - 360.0 * k, s.y - 96.0 * k)
	var yleis := yleisalue()
	var suhde := yleis.size.x / yleis.size.y
	var vali := 12.0 * k
	var viereen := Vector2(minf(ala.size.y * suhde, ala.size.x * 0.35), 0)
	viereen.y = viereen.x / suhde
	var ppm_v := minf((ala.size.x - viereen.x - vali) / ALUE.size.x, ala.size.y / ALUE.size.y)
	var paalle := Vector2(minf(ala.size.y * 0.5 * suhde, ala.size.x), 0)
	paalle.y = paalle.x / suhde
	var ppm_p := minf(ala.size.x / ALUE.size.x, (ala.size.y - paalle.y - vali) / ALUE.size.y)
	if ppm_v >= ppm_p:
		_ppm = ppm_v
		_yleis = Rect2(ala.position, viereen)
		_kartta = Rect2(ala.position + Vector2(viereen.x + vali, 0), ALUE.size * _ppm)
	else:
		_ppm = ppm_p
		_kartta = Rect2(ala.position + Vector2(0, paalle.y + vali), ALUE.size * _ppm)
		_yleis = Rect2(ala.position, Vector2(_kartta.size.x, paalle.y))


func piirra(v: Control, s: Vector2, k: float) -> void:
	v.draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.05, 0.03, 0.85))
	_asettele(s, k)
	_piirra_yleis(v, k)
	_piirra_sijoitus(v, k)
	_paneeli(v, s, k)


func _paneeli(v: Control, s: Vector2, k: float) -> void:
	var x := maxf(_kartta.end.x, _yleis.end.x) + 24.0 * k
	var w := minf(420.0 * k, s.x - x - 16.0 * k)
	var font := ThemeDB.fallback_font
	var y := _yleis.position.y + 24.0 * k
	var rivit := [["TULIASEMIEN SUUNNITTELU", 22, Color(1.0, 0.9, 0.55)],
		["Sijoita %d. joukkue." % valittu, 20, VARIT[valittu - 1]],
		["1. joukkue on omasi (heitin 2), eikä sitä siirretä.", 16, Color(0.93, 0.92, 0.86)]]
	for pari: Array in [[1, 2], [1, 3], [2, 3]]:
		rivit.append(["Väli %d–%d: %d m" % [pari[0], pari[1], roundi(paikat[pari[0]].distance_to(paikat[pari[1]]))], 18, Color.WHITE])
	rivit.append(["Väli enintään %d m ja vähintään %d m (katkoympyrät). Joukkue ei saa olla 1. joukkueen edessä." % [
		int(VALI_MAX), int(VALI_MIN)], 15, Color(0.75, 0.77, 0.68)])
	var osuu := Vastatykisto.osuvat(paikat).size()
	rivit.append(["Jos samasta asemasta ammutaan yli %d min, vihollinen vastaa tulella 1. joukkueen asemaan (punainen ympyrä, %d m)." % [
		int(Vastatykisto.AIKA / 60.0), int(Vastatykisto.SADE)], 15, Color(0.93, 0.6, 0.52)])
	rivit.append(["Vastatulesta kärsisi nyt %d %s." % [osuu, "joukkue" if osuu == 1 else "joukkuetta"], 18,
		Color(0.65, 0.9, 0.55) if osuu == 1 else Color(1.0, 0.6, 0.3)])
	rivit.append(["Yleiskartalla punaiset ympyrät ovat maalit ja katkoviivat tiet, joita maaliosastot voivat edetä kohti asemia.", 15,
		Color(0.93, 0.6, 0.52)])
	rivit.append(["Enter: %s" % ("seuraava joukkue" if valittu == 2 else "valmis, asemaan"), 17, Color(1.0, 0.9, 0.55)])
	if virhe != "":
		rivit.append([virhe, 16, Color(1.0, 0.6, 0.3)])
	for rivi: Array in rivit:
		var koko := int(float(rivi[1]) * k)
		for teksti: String in peli._wrap_lines(rivi[0], w, koko):
			v.draw_string(font, Vector2(x, y), teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, koko, rivi[2])
			y += koko * 1.35
		y += 10.0 * k
