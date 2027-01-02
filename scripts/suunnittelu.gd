extends RefCounted
## Raskaan komppanian tuliasemien suunnittelu kartalla (koordinaattimenetelmä, ennen asemaanajoa). Yleiskartalla näkyvät
## maalialueet ja maaliosastojen mahdolliset etenemistiet, ja sijoituskartalla heitinasemien alue. 1. joukkue (pelaajan oma)
## on paikallaan, ja pelaaja sijoittaa 2. ja 3. joukkueen. Paikka on joukkueen keskikohta maailman (x, z) koordinaateissa
## (m), karttojen yläreuna maaleille päin.

const VALI_MAX := 300.0  # joukkueiden väli enintään (m)
const VALI_MIN := 70.0  # pelin oma raja: asemat eivät mene päällekkäin
const ASKEL := 10.0  # nuolen painallus (m); Shift viisinkertaisena
const ALUE := Rect2(-360, -240, 720, 600)  # sijoituskartalla näkyvä alue
const Kartta := preload("res://scripts/kartta.gd")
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

func _merkki(v: Control, q: Vector2, j: int, sade: float, k: float) -> void:
	v.draw_circle(q, sade, Color(0.07, 0.08, 0.05, 0.92))
	v.draw_arc(q, sade, 0.0, TAU, 32, VARIT[j - 1], (2.0 if j != valittu else 4.0) * k, true)


## Maalit, maaliosastojen tiet ja asemien seutu (sijoituskartan rajaus viivalla).
func _piirra_yleis(v: Control, k: float) -> void:
	var t := Kartta.yleiskartta(v, peli, _yleis, k)
	v.draw_rect(Rect2(t * ALUE.position, ALUE.size * t.x.x), Color(0.1, 0.1, 0.08, 0.8), false, 1.5 * k)
	for j: int in paikat:
		_merkki(v, t * (paikat[j] as Vector2), j, 5.0 * k, k * 0.6)


## Heitinasemien alue: tähän 2. ja 3. joukkue sijoitetaan.
func _piirra_sijoitus(v: Control, k: float) -> void:
	var t := Kartta.muunnos(ALUE, _kartta)
	Kartta.pohja(v, peli, t, _kartta, ALUE, 100.0, 100.0, k)
	var muste := Color(0.2, 0.22, 0.16)
	# Sallittu etäisyys: valitun joukkueen pitää olla molempien muiden ympyröiden sisällä.
	for o: int in paikat:
		if o != valittu:
			Kartta.ympyra(v, t, _kartta, paikat[o], VALI_MAX, VARIT[o - 1].darkened(0.45), 2.0 * k, 6.0 * k)
	Kartta.viiva(v, t, _kartta, [Vector2(ALUE.position.x, 0), Vector2(ALUE.end.x, 0)], Color(muste, 0.6), 1.5 * k, 4.0 * k)
	for pari: Array in [[1, 2], [1, 3], [2, 3]]:
		Kartta.viiva(v, t, _kartta, [paikat[pari[0]], paikat[pari[1]]], Color(muste, 0.45), 1.0 * k)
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
	var yleis := Kartta.yleisalue(peli)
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
