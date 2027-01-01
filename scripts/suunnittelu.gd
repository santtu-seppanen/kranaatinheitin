extends RefCounted
## Raskaan komppanian tuliasemien suunnittelu kartalla (koordinaattimenetelmä, ennen asemaanajoa). Kartalla näkyvät
## maalialueet ja maaliosastojen mahdolliset etenemistiet. 1. joukkue (pelaajan oma) on paikallaan, ja pelaaja sijoittaa
## 2. ja 3. joukkueen. Paikka on joukkueen keskikohta maailman (x, z) koordinaateissa (m), kartan yläreuna maaleille päin.

const VALI_MAX := 300.0  # joukkueiden väli enintään (m)
const VALI_MIN := 70.0  # pelin oma raja: asemat eivät mene päällekkäin
const ASKEL := 10.0  # nuolen painallus (m); Shift viisinkertaisena
const ALUE := Rect2(-480, -850, 960, 1200)  # kartalla näkyvä alue
const VARIT := [Color(1.0, 0.95, 0.8), Color(1.0, 0.72, 0.35), Color(0.55, 0.85, 1.0)]  # kuten Komppania.VARIT
const EDESSA_VIRHE := "Joukkue ei saa olla 1. joukkuetta edempänä maaleihin päin."

var peli  # kranaatinheitin_game.gd
var paikat := {1: Vector2.ZERO, 2: Vector2(-93, 28), 3: Vector2(93, 28)}
var valittu := 2
var valmis := false
var rooli := ""  # rooli, joka valitaan suunnittelun jälkeen
var virhe := ""
var _veto := false
var _kartta := Rect2()  # kartta ruudulla
var _ppm := 1.0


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


func ruudulle(p: Vector2) -> Vector2:
	return _kartta.position + (p - ALUE.position) * _ppm


func kartalle(q: Vector2) -> Vector2:
	return (q - _kartta.position) / _ppm + ALUE.position


# --- Piirto ------------------------------------------------------------------------------------------------------

## Murtoviiva (maailman x, z) kartalle leikattuna.
func _viiva(v: Control, pisteet: Array, vari: Color, leveys: float, katko := 0.0) -> void:
	var ps := PackedVector2Array()
	for p: Vector2 in pisteet:
		ps.append(ruudulle(p))
	var reunat := PackedVector2Array([_kartta.position, Vector2(_kartta.end.x, _kartta.position.y), _kartta.end,
		Vector2(_kartta.position.x, _kartta.end.y)])
	for pala: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(ps, reunat):
		for i in pala.size() - 1:
			if katko > 0.0:
				v.draw_dashed_line(pala[i], pala[i + 1], vari, leveys, katko, false)
			else:
				v.draw_line(pala[i], pala[i + 1], vari, leveys, true)


func _ympyra(v: Control, keski: Vector2, sade: float, vari: Color, leveys: float, katko := 0.0) -> void:
	var ps: Array = []
	for i in 73:
		ps.append(keski + Vector2.from_angle(TAU * i / 72.0) * sade)
	_viiva(v, ps, vari, leveys, katko)


func piirra(v: Control, s: Vector2, k: float) -> void:
	v.draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.05, 0.03, 0.85))
	# Puhelimella nuoliristi ja pienet napit ovat vasemmalla, joten kartta alkaa niiden oikealta puolelta. Kapealla
	# ruudulla kartta pienenee, jotta tekstipalstalle jää tilaa.
	var vasen := (260.0 if peli.kosketus else 24.0) * k
	_ppm = minf((s.y - 96.0 * k) / ALUE.size.y, (s.x - vasen - 360.0 * k) / ALUE.size.x)
	_kartta = Rect2(Vector2(vasen, 20.0 * k), ALUE.size * _ppm)
	v.draw_rect(_kartta, Color(0.77, 0.76, 0.62))
	var muste := Color(0.2, 0.22, 0.16)
	for i in range(-4, 5):  # 100 m:n ruudukko
		_viiva(v, [Vector2(i * 100, ALUE.position.y), Vector2(i * 100, ALUE.end.y)], Color(muste, 0.18), 1.0)
	for i in range(-8, 4):
		_viiva(v, [Vector2(ALUE.position.x, i * 100), Vector2(ALUE.end.x, i * 100)], Color(muste, 0.18), 1.0)
	for j: Vector3 in peli.JARVET:
		_ympyra(v, Vector2(j.x, j.y), j.z, Color(0.24, 0.45, 0.62), 3.0 * k)
	for tie: Array in peli.TIET:
		_viiva(v, tie, Color(0.45, 0.36, 0.24), 3.0 * k)
	var punainen := Color(0.72, 0.12, 0.08)
	for ti in peli.TARGETS.size():
		var tie: Array = peli.hyokkaystie(ti)
		_viiva(v, tie, punainen, 2.0 * k, 9.0 * k)
		var loppu: Vector2 = ruudulle(tie[-1])
		var suunta := (loppu - ruudulle(tie[-4])).normalized()
		var sivu := suunta.orthogonal() * 6.0 * k
		v.draw_colored_polygon(PackedVector2Array([loppu + suunta * 13.0 * k, loppu + sivu, loppu - sivu]), punainen)
	for ti in peli.TARGETS.size():
		var m: Dictionary = peli.TARGETS[ti]
		var d: Vector3 = peli._dir(m.s) * float(m.r)
		var c := ruudulle(Vector2(d.x, d.z))
		v.draw_circle(c, 30.0 * _ppm, Color(punainen, 0.28))
		v.draw_arc(c, 30.0 * _ppm, 0.0, TAU, 32, punainen, 2.0 * k, true)
		peli._lentoteksti(c + Vector2(30.0 * _ppm + 62.0 * k, 5.0 * k), "MAALI %d: %d m" % [ti + 1, int(m.r)], 14,
			Color(1.0, 0.85, 0.78), k)

	# Sallittu etäisyys: valitun joukkueen pitää olla molempien muiden ympyröiden sisällä.
	for o: int in paikat:
		if o != valittu:
			_ympyra(v, paikat[o], VALI_MAX, VARIT[o - 1].darkened(0.45), 2.0 * k, 6.0 * k)
	_viiva(v, [Vector2(ALUE.position.x, 0), Vector2(ALUE.end.x, 0)], Color(muste, 0.6), 1.5 * k, 4.0 * k)
	for pari: Array in [[1, 2], [1, 3], [2, 3]]:
		_viiva(v, [paikat[pari[0]], paikat[pari[1]]], Color(muste, 0.45), 1.0 * k)
	for j: int in paikat:
		var q := ruudulle(paikat[j])
		v.draw_circle(q, 14.0 * k, Color(0.07, 0.08, 0.05, 0.92))
		v.draw_arc(q, 14.0 * k, 0.0, TAU, 32, VARIT[j - 1], (2.0 if j != valittu else 4.0) * k, true)
		if j == valittu:
			v.draw_arc(q, 21.0 * k, 0.0, TAU, 32, Color.WHITE, 2.0 * k, true)
		peli._lentoteksti(q + Vector2(0, 6) * k, str(j), 18, VARIT[j - 1], k)
	var m0 := _kartta.position + Vector2(16.0 * k, _kartta.size.y - 16.0 * k)
	v.draw_line(m0, m0 + Vector2(200.0 * _ppm, 0), muste, 3.0 * k)
	v.draw_string(ThemeDB.fallback_font, m0 + Vector2(0, -7.0 * k), "200 m", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), muste)
	v.draw_rect(_kartta, muste, false, 2.0 * k)
	_paneeli(v, s, k)


func _paneeli(v: Control, s: Vector2, k: float) -> void:
	var x := _kartta.end.x + 24.0 * k
	var w := minf(420.0 * k, s.x - x - 16.0 * k)
	var font := ThemeDB.fallback_font
	var y := _kartta.position.y + 24.0 * k
	var rivit := [["TULIASEMIEN SUUNNITTELU", 22, Color(1.0, 0.9, 0.55)],
		["Sijoita %d. joukkue." % valittu, 20, VARIT[valittu - 1]],
		["1. joukkue on omasi (heitin 2), eikä sitä siirretä.", 16, Color(0.93, 0.92, 0.86)]]
	for pari: Array in [[1, 2], [1, 3], [2, 3]]:
		rivit.append(["Väli %d–%d: %d m" % [pari[0], pari[1], roundi(paikat[pari[0]].distance_to(paikat[pari[1]]))], 18, Color.WHITE])
	rivit.append(["Väli enintään %d m ja vähintään %d m (katkoympyrät). Joukkue ei saa olla 1. joukkueen edessä." % [
		int(VALI_MAX), int(VALI_MIN)], 15, Color(0.75, 0.77, 0.68)])
	rivit.append(["Punainen ympyrä on maalialue. Punainen katkoviiva näyttää, mitä tietä maaliosasto voi edetä kohti asemaa.", 15,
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
