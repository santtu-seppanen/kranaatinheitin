extends RefCounted
## Karttapohjan piirto: tuliasemien suunnittelu (suunnittelu.gd), käskynanto (kaskynanto.gd) ja jälkipeli (jalkipeli.gd).
## Kohdat ovat maailman (x, z) koordinaatteja (m), ja kartan yläreuna on maaleille päin. peli = kranaatinheitin_game.gd.

const PAPERI := Color(0.77, 0.76, 0.62)
const MUSTE := Color(0.2, 0.22, 0.16)
const PUNAINEN := Color(0.72, 0.12, 0.08)
const YLEIS_X := 700.0  # yleiskartan puolileveys vähintään (m)
const YLEIS_TAKA := 360.0  # yleiskartta ulottuu näin kauas heittimen taakse (m)


## Maailman (x, z) -> ruutu, kun alue piirretään kohtaan ruutu.
static func muunnos(alue: Rect2, ruutu: Rect2) -> Transform2D:
	var m := ruutu.size.x / alue.size.x
	return Transform2D(0.0, Vector2(m, m), 0.0, ruutu.position - alue.position * m)


## Murtoviiva (maailman x, z) kartalle leikattuna.
static func viiva(v: Control, t: Transform2D, ruutu: Rect2, pisteet: Array, vari: Color, leveys: float, katko := 0.0) -> void:
	var reunat := PackedVector2Array([ruutu.position, Vector2(ruutu.end.x, ruutu.position.y), ruutu.end,
		Vector2(ruutu.position.x, ruutu.end.y)])
	var ps := t * PackedVector2Array(pisteet)
	for pala: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(ps, reunat):
		for i in pala.size() - 1:
			if katko > 0.0:
				v.draw_dashed_line(pala[i], pala[i + 1], vari, leveys, katko, false)
			else:
				v.draw_line(pala[i], pala[i + 1], vari, leveys, true)


static func ympyra(v: Control, t: Transform2D, ruutu: Rect2, keski: Vector2, sade: float, vari: Color, leveys: float, katko := 0.0) -> void:
	var ps: Array = []
	for i in 73:
		ps.append(keski + Vector2.from_angle(TAU * i / 72.0) * sade)
	viiva(v, t, ruutu, ps, vari, leveys, katko)


## Maalin keskipiste (x, z).
static func maali(peli, ti: int) -> Vector2:
	var m: Dictionary = peli.TARGETS[ti]
	var d: Vector3 = peli._dir(m.s) * float(m.r)
	return Vector2(d.x, d.z)


## Yleiskartan alue: maalit ja niiden takaa alkavat tiet sekä asemien seutu.
static func yleisalue(peli) -> Rect2:
	var ylin := 0.0
	for ti in peli.TARGETS.size():
		ylin = minf(ylin, maali(peli, ti).y)
	return Rect2(-YLEIS_X, ylin - 200.0, YLEIS_X * 2.0, YLEIS_TAKA - ylin + 200.0)


## Karttapohja: ruudukko, järvet, tiet, maaliosastojen etenemistiet ja asteikko.
static func pohja(v: Control, peli, t: Transform2D, ruutu: Rect2, alue: Rect2, ruudukko: float, asteikko: float, k: float) -> void:
	v.draw_rect(ruutu, PAPERI)
	for i in range(ceili(alue.position.x / ruudukko), floori(alue.end.x / ruudukko) + 1):
		viiva(v, t, ruutu, [Vector2(i * ruudukko, alue.position.y), Vector2(i * ruudukko, alue.end.y)], Color(MUSTE, 0.18), 1.0)
	for i in range(ceili(alue.position.y / ruudukko), floori(alue.end.y / ruudukko) + 1):
		viiva(v, t, ruutu, [Vector2(alue.position.x, i * ruudukko), Vector2(alue.end.x, i * ruudukko)], Color(MUSTE, 0.18), 1.0)
	for j: Vector3 in peli.JARVET:
		ympyra(v, t, ruutu, Vector2(j.x, j.y), j.z, Color(0.24, 0.45, 0.62), 3.0 * k)
	for tie: Array in peli._perustiet():
		viiva(v, t, ruutu, tie, Color(0.45, 0.36, 0.24), 2.5 * k)
	for ti in peli.TARGETS.size():
		var tie: Array = peli.hyokkaystie(ti)
		viiva(v, t, ruutu, tie, PUNAINEN, 2.0 * k, 8.0 * k)
		var loppu: Vector2 = t * (tie[-1] as Vector2)
		if ruutu.has_point(loppu):
			var suunta := (loppu - t * (tie[-4] as Vector2)).normalized()
			var sivu := suunta.orthogonal() * 5.0 * k
			v.draw_colored_polygon(PackedVector2Array([loppu + suunta * 11.0 * k, loppu + sivu, loppu - sivu]), PUNAINEN)
	mittajana(v, t, ruutu, asteikko, k)


static func mittajana(v: Control, t: Transform2D, ruutu: Rect2, asteikko: float, k: float) -> void:
	var m0 := ruutu.position + Vector2(10.0 * k, ruutu.size.y - 10.0 * k)
	v.draw_line(m0, m0 + Vector2(asteikko * t.x.x, 0), MUSTE, 3.0 * k)
	v.draw_string(ThemeDB.fallback_font, m0 + Vector2(0, -7.0 * k), "%d m" % int(asteikko), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), MUSTE)


## Yleiskartta maaleineen ruutuun; leveä kehys näyttää maastoa myös sivuilta. Palauttaa muunnoksen omia merkkejä varten.
static func yleiskartta(v: Control, peli, ruutu: Rect2, k: float) -> Transform2D:
	var alue := yleisalue(peli)
	var leveys := alue.size.y * ruutu.size.x / ruutu.size.y
	alue = Rect2(-leveys * 0.5, alue.position.y, leveys, alue.size.y)
	var t := muunnos(alue, ruutu)
	var vali := 500.0 if alue.size.y > 2000.0 else 200.0
	pohja(v, peli, t, ruutu, alue, vali, vali, k)
	for ti in peli.TARGETS.size():
		var c := t * maali(peli, ti)
		var sade := maxf(30.0 * t.x.x, 6.0 * k)
		v.draw_circle(c, sade, Color(PUNAINEN, 0.35))
		v.draw_arc(c, sade, 0.0, TAU, 32, PUNAINEN, 2.0 * k, true)
		var teksti := "%d: %d m" % [ti + 1, int(peli.TARGETS[ti].r)]
		var puoli := ThemeDB.fallback_font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k)).x * 0.5
		var x := c.x + sade + 4.0 * k + puoli
		if x + puoli > ruutu.end.x:
			x = c.x - sade - 4.0 * k - puoli
		x = clampf(x, ruutu.position.x + puoli + 3.0 * k, ruutu.end.x - puoli - 3.0 * k)
		peli._lentoteksti(Vector2(x, c.y + 5.0 * k), teksti, 14, Color(1.0, 0.85, 0.78), k)
	v.draw_rect(ruutu, MUSTE, false, 2.0 * k)
	return t
