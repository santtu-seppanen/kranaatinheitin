extends RefCounted
## Maalialueiden ja heitinaseman korpikuusikko: neulaskarikkeen ruskea maa, sammalmättäät ja vanhat juoksuhaudat, paljaat rungot kuivine
## oksineen ja risut. Kaikki koordinaatit ovat maalin omia: origo ryhmän keskellä, +Z kohti heitintä.
##
## Mättäät ja hautojen vallit ovat pelkkää kohokuviota maaston (_h) päällä, joten poteron ja ajoneuvon kohdalla maa pysyy
## tasaisena eikä hahmojen, maalien tai iskemien korkeus muutu.

const B := preload("res://scripts/build.gd")

const SADE := 46.0  # maalialueen maastoverkon säde (m)
const RUUTU := 0.5  # verkon ruutu (m): juoksuhaudan pohja ja vallit erottuvat
const NOSTO := 0.08  # verkko näin paljon karkean maaston yläpuolella (m)
## Juoksuhaudat: murtoviivat (x, z).
const HAUDAT := [
	[Vector2(-34, -17), Vector2(-24, -21), Vector2(-15, -18), Vector2(-5, -23), Vector2(6, -20), Vector2(15, -24), Vector2(27, -21), Vector2(36, -26)],
	[Vector2(-38, 9), Vector2(-29, 15), Vector2(-22, 13), Vector2(-15, 20), Vector2(-17, 31)],
	[Vector2(30, 4), Vector2(26, 13), Vector2(31, 21), Vector2(27, 33)],
]
## Vihollisen juoksuhaudat maalialueella (maalin koordinaatit): siksak-etuhauta, takahauta ja niitä yhdistävät haudat.
## Haudan pohja on maan tasossa ja vallit sen kummallakin puolella; hahmot liikkuvat vain näitä viivoja pitkin.
const MAALIN_HAUDAT := [
	[Vector2(-12, 1), Vector2(-7, 2.9), Vector2(-4, 1), Vector2(-2, 2), Vector2(0, 3), Vector2(2, 1.75), Vector2(4, 0.5), Vector2(7, 2.4), Vector2(12, 1)],
	[Vector2(-9, -5), Vector2(-4, -4), Vector2(-2, -5.25), Vector2(0, -6.5), Vector2(4, -4.5), Vector2(9, -6)],
	[Vector2(-4, 1), Vector2(-2.5, -1.5), Vector2(-4, -4)],
	[Vector2(4, 0.5), Vector2(5.5, -2), Vector2(4, -4.5)],
]
const SAMMAL := Color(0.21, 0.25, 0.11)
const SAMMAL_VAALEA := Color(0.34, 0.38, 0.23)
const KARIKE := Color(0.20, 0.13, 0.09)
const KARIKE_VAALEA := Color(0.31, 0.22, 0.15)
const REUNA := Color(0.27, 0.27, 0.16)  # metsänpohjan häivytys ympäröivään maastoon
const MAAVALLI := Color(0.46, 0.36, 0.22)
const MULTA := Color(0.14, 0.09, 0.06)


static func _kohina(taajuus: float, siemen: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = siemen
	n.frequency = taajuus
	return n


static var _mattaat: FastNoiseLite = _kohina(0.13, 71)
static var _laikut: FastNoiseLite = _kohina(0.09, 12)
static var _rae: FastNoiseLite = _kohina(1.1, 5)


static func _haudan_etaisyys(p: Vector2) -> float:
	var d := INF
	for hauta: Array in HAUDAT:
		for i in hauta.size() - 1:
			d = minf(d, Geometry2D.get_closest_point_to_segment(p, hauta[i], hauta[i + 1]).distance_to(p))
	return d


## Etäisyys vihollisen lähimpään juoksuhautaan (maalin koordinaatit).
static func maalin_etaisyys(p: Vector2) -> float:
	var d := INF
	for hauta: Array in MAALIN_HAUDAT:
		for i in hauta.size() - 1:
			d = minf(d, Geometry2D.get_closest_point_to_segment(p, hauta[i], hauta[i + 1]).distance_to(p))
	return d


## Haudan pätkät [alku, loppu], joilla piste p on: risteyksessä useita.
static func haudan_patkat(p: Vector2) -> Array:
	var out: Array = []
	var lahin: Array = []
	var paras := INF
	for hauta: Array in MAALIN_HAUDAT:
		for i in hauta.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(p, hauta[i], hauta[i + 1]).distance_to(p)
			if d < 0.25:
				out.append([hauta[i], hauta[i + 1]])
			if d < paras:
				paras = d
				lahin = [hauta[i], hauta[i + 1]]
	return out if not out.is_empty() else [lahin]


## Satunnainen kohta haudoista: jokainen metri yhtä todennäköinen.
static func haudan_kohta(r: RandomNumberGenerator) -> Vector2:
	var patkat: Array = []
	var pituus := 0.0
	for hauta: Array in MAALIN_HAUDAT:
		for i in hauta.size() - 1:
			patkat.append([hauta[i], hauta[i + 1]])
			pituus += (hauta[i] as Vector2).distance_to(hauta[i + 1])
	var matka := r.randf() * pituus
	for pk: Array in patkat:
		var l := (pk[0] as Vector2).distance_to(pk[1])
		if matka <= l:
			return (pk[0] as Vector2).lerp(pk[1], matka / l)
		matka -= l
	return patkat[0][0]


## Tulenjohtajan katselinja: TJ on noin 300 m ryhmän sivulla (kummalla vain), korkeintaan 80 m heittimen puolella.
static func tj_linjalla(p: Vector2) -> bool:
	var kulma := absf(atan2(p.x, p.y))  # 0 = heittimen suunta
	return kulma > 1.18 and kulma < 1.68


## Kohokuvion paino: nolla poterossa ja sen vallilla, ajoneuvojen kohdalla ja verkon reunalla.
static func _paino(p: Vector2) -> float:
	var w := smoothstep(11.5, 15.5, p.length()) * (1.0 - smoothstep(SADE - 9.0, SADE - 1.0, p.length()))
	var sivu := Vector2(maxf(absf(absf(p.x) - 16.0) - 8.0, 0.0), maxf(absf(p.y + 5.0) - 10.0, 0.0))
	return w * smoothstep(0.0, 3.0, sivu.length())


## Mättäiden ja hautavallien korkeus maaston päällä (m). Etupuolella matalampi, ettei maali jää piiloon.
static func kohouma(p: Vector2) -> float:
	# Vihollisen haudat: tasaharjaiset vallit haudan kummallakin puolella, välissä tasainen maa, jotta haudat erottuvat.
	var m := maalin_etaisyys(p)
	var haudat := smoothstep(0.5, 0.85, m) * (1.0 - smoothstep(1.25, 1.7, m)) * 0.9
	var paino := _paino(p)
	if paino <= 0.0:
		return haudat
	var h := maxf(0.0, _mattaat.get_noise_2d(p.x, p.y) + 0.05) * 1.5
	var d := _haudan_etaisyys(p)
	var valli := smoothstep(0.5, 1.2, d) * (1.0 - smoothstep(1.4, 3.0, d))
	h = h * smoothstep(0.6, 2.2, d) + valli * 0.75
	return maxf(haudat, h * paino * (0.45 if p.y > 10.0 else 1.0) * (0.3 if tj_linjalla(p) else 1.0))


## Heitinaseman kohokuvio (p maailmassa, -Z = maali): tasaista aseman ympärillä, ruodussa ja laskijan luona sekä
## edessä, jossa ovat suuntalaatan ja apukepin näkölinja.
static func _paino_asema(p: Vector2) -> float:
	var w := smoothstep(12.0, 17.0, p.length()) * (1.0 - smoothstep(SADE - 9.0, SADE - 1.0, p.length()))
	return w * smoothstep(0.75, 1.1, absf(atan2(p.x, -p.y)))


static func kohouma_asema(p: Vector2) -> float:
	var paino := _paino_asema(p)
	if paino <= 0.0:
		return 0.0
	var d := _haudan_etaisyys(p)
	var valli := smoothstep(0.5, 1.2, d) * (1.0 - smoothstep(1.4, 3.0, d))
	return (maxf(0.0, _mattaat.get_noise_2d(p.x, p.y) + 0.05) * 1.5 * smoothstep(0.6, 2.2, d) + valli * 0.75) * paino


static func _vari(p: Vector2, nousu: float, paino: float, asema: bool) -> Color:
	var laikku := _laikut.get_noise_2d(p.x, p.y)
	var rae := _rae.get_noise_2d(p.x, p.y)
	var col := KARIKE.lerp(KARIKE_VAALEA, clampf(0.5 + rae * 1.2, 0.0, 1.0))
	var sammal := SAMMAL.lerp(SAMMAL_VAALEA, clampf(0.5 + _laikut.get_noise_2d(p.y * 2.3, p.x * 2.3) * 1.4 + rae * 0.5, 0.0, 1.0))
	col = col.lerp(sammal, clampf(smoothstep(-0.05, 0.25, laikku + rae * 0.18) + smoothstep(0.15, 0.6, nousu), 0.0, 1.0))
	var d := _haudan_etaisyys(p)
	col = col.lerp(MULTA, (1.0 - smoothstep(0.5, 1.3, d)) * paino)
	if asema:  # poterossa tallattu karike
		col = col.lerp(KARIKE_VAALEA.darkened(0.08), (1.0 - smoothstep(5.0, 9.0, p.length() + laikku * 4.0)) * 0.7)
	else:  # juoksuhaudan pohja ja vallit ovat paljasta multaa
		var m := maalin_etaisyys(p)
		col = col.lerp(MAAVALLI.lightened(rae * 0.12), 1.0 - smoothstep(1.4, 2.0, m + rae * 0.2))  # kaivettu maa valleilla
		col = col.lerp(MULTA.darkened(0.35), 1.0 - smoothstep(0.5, 0.75, m))  # haudan varjoisa pohja
	col = col.darkened(clampf(-rae * 0.35, 0.0, 0.22))
	return col.lerp(REUNA, smoothstep(SADE - 12.0, SADE - 1.0, p.length()))


## Maaston väri pisteessä p (maalin tai aseman koordinaatit); nousu nostaa sammaleen osuutta kuten mättäillä.
static func vari(p: Vector2, nousu: float, asema: bool) -> Color:
	return _vari(p, nousu, _paino_asema(p) if asema else _paino(p), asema)


## Maalialueen maa yhtenä verkkona juuren koordinaateissa. korkeus: maaston korkeus maailman pisteessä (x, z).
static func maa(juuri: Node3D, korkeus: Callable, asema := false, kumpareet: Array = []) -> MeshInstance3D:
	var n := int(SADE * 2.0 / RUUTU) + 1
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	var ys := PackedFloat32Array()
	verts.resize(n * n)
	cols.resize(n * n)
	norms.resize(n * n)
	ys.resize(n * n)
	for j in n:
		for i in n:
			var p := Vector2(-SADE + i * RUUTU, -SADE + j * RUUTU)
			var w := juuri.to_global(Vector3(p.x, 0, p.y))
			var nousu := kohouma_asema(p) if asema else kohouma(p)
			# Asemalla hahmot seisovat maan tasossa: verkko aivan sen pinnassa, kauempana tavalliseen tapaan ylempänä.
			var nosto := lerpf(0.012, NOSTO, smoothstep(22.0, 34.0, p.length())) if asema else NOSTO
			for m: Vector4 in kumpareet:  # kumpareiden juurella karkea maasto kulkee käyrän yläpuolella
				nosto = maxf(nosto, lerpf(NOSTO * 1.6, 0.012, smoothstep(m.w - 0.5, m.w + 2.5, p.distance_to(Vector2(m.x, m.y)))))
			var k := j * n + i
			ys[k] = float(korkeus.call(w.x, w.z)) + nousu + nosto - juuri.global_position.y
			verts[k] = Vector3(p.x, ys[k], p.y)
			cols[k] = _vari(p, nousu, _paino_asema(p) if asema else _paino(p), asema)
	for j in n:
		for i in n:
			var dx := (ys[j * n + mini(i + 1, n - 1)] - ys[j * n + maxi(i - 1, 0)]) / (2.0 * RUUTU)
			var dz := (ys[mini(j + 1, n - 1) * n + i] - ys[maxi(j - 1, 0) * n + i]) / (2.0 * RUUTU)
			norms[j * n + i] = Vector3(-dx, 1.0, -dz).normalized()
	var idx := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var k := j * n + i
			# Pyöreä rajaus: kulmat jäävät pois.
			if Vector2(verts[k].x + RUUTU * 0.5, verts[k].z + RUUTU * 0.5).length() > SADE:
				continue
			idx.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = B.vcol_srgb_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("draped", true)
	juuri.add_child(mi)
	return mi


## Kuusen runko, korkeus 1 (skaalataan puun pituudeksi): harmaanruskea, tyvessä sammalta ja kyljissä jäkälää.
static func runko(siemen: int) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = siemen
	var sivuja := 8
	var renkaita := 9
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for j in renkaita:
		var t := float(j) / (renkaita - 1)
		var sade := lerpf(0.17, 0.05, t) + 0.07 * maxf(0.0, 1.0 - t * 16.0)
		for i in sivuja + 1:
			var a := TAU * i / sivuja
			var nn := Vector3(cos(a), 0, sin(a))
			verts.append(nn * sade + Vector3(0, t - 0.5, 0))
			norms.append(nn)
			var col := Color(0.24, 0.20, 0.17).lerp(Color(0.34, 0.31, 0.27), r.randf())
			if r.randf() < 0.22:
				col = col.lerp(Color(0.45, 0.52, 0.40), r.randf_range(0.4, 0.9))  # jäkälä
			if t < 0.07:
				col = col.lerp(SAMMAL, 0.75)
			cols.append(col)
	for j in renkaita - 1:
		for i in sivuja:
			var k := j * (sivuja + 1) + i
			idx.append_array([k, k + 1, k + sivuja + 2, k, k + sivuja + 2, k + sivuja + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Kuusen oksisto, korkeus 1 (sama asento kuin rungolla): alhaalla kuivia karahkoja, ylhäällä harvaa riippuvaa havua.
## Yksikkömitat: x ja z metreinä puun koolla 1, y osuutena pituudesta (oksien kaltevuus on sovitettu 13 m:n puuhun).
static func oksisto(siemen: int) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = siemen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kolmio := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var nn := (c - a).cross(b - a).normalized()
		if nn.y < 0.0:
			nn = -nn
		for v: Vector3 in [a, b, c]:
			st.set_color(col)
			st.set_normal(nn)
			st.add_vertex(v)
	for i in 46:  # kuivat oksat
		var y := r.randf_range(0.07, 0.62) - 0.5
		var a := r.randf() * TAU
		var suunta := Vector3(cos(a), 0, sin(a))
		var pit := r.randf_range(0.35, 1.3)
		var tyvi := suunta * 0.08 + Vector3(0, y, 0)
		var karki := tyvi + suunta * pit + Vector3(0, -r.randf_range(0.0, 0.035), 0)
		var sivulle := Vector3(-suunta.z, 0, suunta.x) * 0.018
		var col := Color(0.30, 0.27, 0.23).lerp(Color(0.44, 0.45, 0.38), r.randf() * r.randf())
		kolmio.call(tyvi - sivulle, tyvi + sivulle, karki, col)
		kolmio.call(tyvi - Vector3(0, 0.0025, 0), tyvi + Vector3(0, 0.0025, 0), karki, col)
	for i in 170:  # havuoksat: tasainen, kärjestään riippuva liuska
		var t := r.randf_range(0.42, 1.0)
		var y := t - 0.5
		var a := r.randf() * TAU
		var suunta := Vector3(cos(a), 0, sin(a))
		var sivu := Vector3(-suunta.z, 0, suunta.x)
		var pit := lerpf(2.4, 0.3, smoothstep(0.42, 1.0, t)) * r.randf_range(0.6, 1.1)
		var tyvi := Vector3(0, y, 0)
		var keski := tyvi + suunta * pit * 0.55 + Vector3(0, -0.012, 0)
		var karki := tyvi + suunta * pit + Vector3(0, -0.035 * r.randf_range(0.5, 1.4), 0)
		var col := Color(0.16, 0.22, 0.12).lerp(Color(0.30, 0.36, 0.21), r.randf())
		kolmio.call(tyvi, keski + sivu * pit * 0.19, karki, col)
		kolmio.call(tyvi, karki, keski - sivu * pit * 0.19, col)
	return st.commit()


## Kuivaa risua ja käpyoksaa maassa.
static func risu() -> Mesh:
	var n := Node3D.new()
	var r := RandomNumberGenerator.new()
	r.seed = 318
	for k in 9:
		var a := Vector3(r.randf_range(-0.7, 0.7), r.randf_range(0.03, 0.14), r.randf_range(-0.7, 0.7))
		var kulma := r.randf() * TAU
		var b := a + Vector3(cos(kulma), r.randf_range(-0.05, 0.16), sin(kulma)) * r.randf_range(0.4, 1.0)
		B.tube(n, a, b, r.randf_range(0.008, 0.022), Color(0.24, 0.18, 0.13).lerp(Color(0.42, 0.36, 0.28), r.randf()))
	B.merge(n)
	var m: Mesh = (n.get_child(n.get_child_count() - 1) as MeshInstance3D).mesh
	n.free()
	return m
