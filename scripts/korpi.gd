extends RefCounted
## Maalialueiden ja heitinaseman korpikuusikko: neulaskarikkeen ruskea maa, sammalmättäät ja vanhat juoksuhaudat, paljaat rungot kuivine
## oksineen ja risut. Kaikki koordinaatit ovat maalin omia: origo ryhmän keskellä, +Z kohti heitintä.
##
## Mättäät ja hautojen vallit ovat pelkkää kohokuviota maaston (_h) päällä, joten poteron ja ajoneuvon kohdalla maa pysyy
## tasaisena eikä hahmojen, maalien tai iskemien korkeus muutu.

const B := preload("res://scripts/build.gd")

const SADE := 46.0  # maalialueen maastoverkon säde (m)
const RUUTU := 0.7  # verkon ruutu (m)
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
## Hyökkäystie maalialueen läpi (maalin koordinaatit, sama joka maalilla): tasaista maata, ei puita eikä kiviä.
const TIE := [Vector2(34, -60), Vector2(27, -30), Vector2(26, 0), Vector2(22, 25), Vector2(12, 52)]
const SAMMAL := Color(0.21, 0.25, 0.11)
const SAMMAL_VAALEA := Color(0.34, 0.38, 0.23)
const KARIKE := Color(0.20, 0.13, 0.09)
const KARIKE_VAALEA := Color(0.31, 0.22, 0.15)
const REUNA := Color(0.27, 0.27, 0.16)  # metsänpohjan häivytys ympäröivään maastoon
const MULTA := Color(0.14, 0.09, 0.06)


const TEKSTUURIT := "res://assets/maasto/"  # pelin omat (tools/tekstuurit/tee_tekstuurit.py)
static var _materiaalit := {}


## Maaston, puiden ja kivien jaetut materiaalit nimellä: "maasto", kasvit ("kuusenoksa", "puu_kuusi", "puu_manty",
## "puu_koivu", "kasvit"), "kuori" (verteksiväri x kaarna) ja "kivi" (verteksiväri x kivi, triplanaarinen).
static func materiaali(nimi: String) -> Material:
	if _materiaalit.has(nimi):
		return _materiaalit[nimi]
	var m: Material
	if nimi == "maasto":
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/maasto.gdshader")
		s.set_shader_parameter("karike", load(TEKSTUURIT + "karike.webp"))
		s.set_shader_parameter("sammal", load(TEKSTUURIT + "sammal.webp"))
		s.set_shader_parameter("normaalit", load(TEKSTUURIT + "maa_normaali.webp"))
		m = s
	elif nimi == "tie":
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/tie.gdshader")
		s.set_shader_parameter("karike", load(TEKSTUURIT + "karike.webp"))
		s.set_shader_parameter("sammal", load(TEKSTUURIT + "sammal.webp"))
		s.set_shader_parameter("normaalit", load(TEKSTUURIT + "maa_normaali.webp"))
		m = s
	elif nimi in ["kuori", "kivi"]:
		var d := StandardMaterial3D.new()
		d.vertex_color_use_as_albedo = true
		d.vertex_color_is_srgb = true
		d.albedo_color = Color(1.45, 1.45, 1.45) if nimi == "kuori" else Color(1.8, 1.8, 1.8)  # tekstuurin keskiarvo kumotaan
		d.albedo_texture = load(TEKSTUURIT + nimi + ".webp")
		d.normal_enabled = true
		d.normal_texture = load(TEKSTUURIT + nimi + "_normaali.webp")
		d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		d.roughness = 0.92
		d.metallic_specular = 0.25
		if nimi == "kivi":
			d.uv1_triplanar = true
			d.uv1_world_triplanar = true
			d.uv1_scale = Vector3.ONE * 0.8
		m = d
	else:
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/kasvi.gdshader")
		s.set_shader_parameter("tex", load(TEKSTUURIT + nimi + ".webp"))
		s.set_shader_parameter("huojunta", {"kuusenoksa": 0.10, "kasvit": 0.05}.get(nimi, 0.03))
		if nimi == "puu_koivu":
			s.set_shader_parameter("vaihtelu", 0.35)
		m = s
	_materiaalit[nimi] = m
	return m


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


static func tien_etaisyys(p: Vector2) -> float:
	var d := INF
	for i in TIE.size() - 1:
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, TIE[i], TIE[i + 1]).distance_to(p))
	return d


## Tulenjohtajan katselinja: TJ on noin 300 m ryhmän sivulla (kummalla vain), korkeintaan 80 m heittimen puolella.
static func tj_linjalla(p: Vector2) -> bool:
	var kulma := absf(atan2(p.x, p.y))  # 0 = heittimen suunta
	return kulma > 1.18 and kulma < 1.68


## Kohokuvion paino: nolla poterossa ja sen vallilla, ajoneuvojen kohdalla ja verkon reunalla.
static func _paino(p: Vector2) -> float:
	var w := smoothstep(11.5, 15.5, p.length()) * (1.0 - smoothstep(SADE - 9.0, SADE - 1.0, p.length()))
	var sivu := Vector2(maxf(absf(absf(p.x) - 16.0) - 8.0, 0.0), maxf(absf(p.y + 5.0) - 10.0, 0.0))
	return w * smoothstep(0.0, 3.0, sivu.length()) * smoothstep(3.4, 6.5, tien_etaisyys(p))


## Mättäiden ja hautavallien korkeus maaston päällä (m). Etupuolella matalampi, ettei maali jää piiloon.
static func kohouma(p: Vector2) -> float:
	# Vihollisen haudat vallineen, ja niiden välissä matalia mättäitä (ettei maalialueen keskusta ole tasaista kenttää).
	var m := maalin_etaisyys(p)
	var haudat := smoothstep(0.45, 0.9, m) * (1.0 - smoothstep(1.1, 2.0, m)) * 0.6
	haudat = maxf(haudat, maxf(0.0, _mattaat.get_noise_2d(p.x * 1.7, p.y * 1.7) + 0.1) * 0.6 * smoothstep(1.2, 2.4, m)
		* (1.0 - smoothstep(12.0, 15.0, p.length())))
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
		col = col.lerp(MULTA, (1.0 - smoothstep(0.7, 1.7, maalin_etaisyys(p) + rae * 0.3)) * 0.9)
	col = col.darkened(clampf(-rae * 0.35, 0.0, 0.22))
	return col.lerp(REUNA, smoothstep(SADE - 12.0, SADE - 1.0, p.length()))


## Maaston väri pisteessä p (maalin tai aseman koordinaatit); nousu nostaa sammaleen osuutta kuten mättäillä.
static func vari(p: Vector2, nousu: float, asema: bool) -> Color:
	return _vari(p, nousu, _paino_asema(p) if asema else _paino(p), asema)


## Maalialueen maa yhtenä verkkona juuren koordinaateissa. korkeus: maaston korkeus maailman pisteessä (x, z).
static func maan_verkko(juuri: Node3D, korkeus: Callable, asema := false, kumpareet: Array = []) -> Mesh:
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
	# Neliön kulmat jäävät ympyrän ulkopuolelle: vain käytetyt kärjet talteen, ja paikat 16 bitissä (alle 2 mm:n tarkkuus).
	var uusi := PackedInt32Array()
	uusi.resize(n * n)
	uusi.fill(-1)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var c2 := PackedColorArray()
	for q in idx.size():
		var k := idx[q]
		if uusi[k] < 0:
			uusi[k] = v2.size()
			v2.append(verts[k])
			n2.append(norms[k])
			c2.append(cols[k])
		idx[q] = uusi[k]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v2
	arr[Mesh.ARRAY_NORMAL] = n2
	arr[Mesh.ARRAY_COLOR] = c2
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return am


static func maa(juuri: Node3D, verkko: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = verkko
	mi.material_override = materiaali("maasto")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("draped", true)
	juuri.add_child(mi)


## Kuusen runko, korkeus 1 (skaalataan puun pituudeksi): harmaanruskea, tyvessä sammalta ja kyljissä jäkälää.
static func runko(siemen: int) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = siemen
	var sivuja := 10
	var renkaita := 9
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in renkaita:
		var t := float(j) / (renkaita - 1)
		var sade := lerpf(0.17, 0.05, t) + 0.07 * maxf(0.0, 1.0 - t * 16.0)
		for i in sivuja + 1:
			var a := TAU * i / sivuja
			var nn := Vector3(cos(a), 0, sin(a))
			verts.append(nn * sade + Vector3(0, t - 0.5, 0))
			norms.append(nn)
			uvs.append(Vector2(2.0 * i / sivuja, t * 9.0))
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
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _tangentit(am)


## Normaalikartan tarvitsemat tangentit verkkoon.
static func _tangentit(m: ArrayMesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.generate_tangents()
	return st.commit()


const KARAHKA_UV := Vector2(0.03, 0.97)  # kuusenoksa.webp: umpinainen valkoinen ruutu, väri verteksistä


## Kuusen oksisto, korkeus 1 (sama asento kuin rungolla): alhaalla kuivia karahkoja, ylhäällä riippuvia havuoksia
## (tekstuuri kuusenoksa). Yksikkömitat: x ja z metreinä puun koolla 1, y osuutena pituudesta (oksien kaltevuus on
## sovitettu 13 m:n puuhun).
static func oksisto(siemen: int) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = siemen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var karki_ := func(p: Vector3, uv: Vector2, n: Vector3, col: Color) -> void:
		st.set_color(col)
		st.set_uv(uv)
		st.set_normal(n)
		st.add_vertex(p)
	for i in 46:  # kuivat oksat
		var y := r.randf_range(0.07, 0.62) - 0.5
		var a := r.randf() * TAU
		var suunta := Vector3(cos(a), 0, sin(a))
		var pit := r.randf_range(0.35, 1.3)
		var tyvi := suunta * 0.08 + Vector3(0, y, 0)
		var karki := tyvi + suunta * pit + Vector3(0, -r.randf_range(0.0, 0.035), 0)
		var sivulle := Vector3(-suunta.z, 0, suunta.x) * 0.018
		var col := Color(0.060, 0.048, 0.036).lerp(Color(0.16, 0.165, 0.12), r.randf() * r.randf())
		for kulmat: Array in [[tyvi - sivulle, tyvi + sivulle, karki], [tyvi - Vector3(0, 0.0025, 0), tyvi + Vector3(0, 0.0025, 0), karki]]:
			for v: Vector3 in kulmat:
				karki_.call(v, KARAHKA_UV, Vector3.UP, col)
	for i in 84:  # havuoksat kiehkuroina: kolmessa osassa kaartuva pinta, kärki riippuu
		var t := 0.40 + 0.585 * pow(float(i) / 83.0, 0.9) + r.randf_range(-0.006, 0.006)
		var a := i * 2.4 + r.randf_range(-0.3, 0.3)
		var suunta := Vector3(cos(a), 0, sin(a))
		var pit := lerpf(2.5, 0.42, smoothstep(0.40, 1.0, t)) * r.randf_range(0.75, 1.15) * smoothstep(0.34, 0.5, t)
		var lev := pit * r.randf_range(0.40, 0.50)
		var sivu := Vector3(-suunta.z, r.randf_range(-0.012, 0.012), suunta.x)
		var tyvi := Vector3(0, t - 0.5, 0)
		var nousu := lerpf(-0.014, 0.02, smoothstep(0.45, 1.0, t))  # latvassa oksat osoittavat ylös
		var pisteet: Array[Vector3] = []
		for j in 4:
			var f := j / 3.0
			pisteet.append(tyvi + suunta * pit * f + Vector3(0, (nousu * f - 0.030 * f * f) * pit * 0.75, 0))
		for j in 3:
			var f0 := j / 3.0
			var f1 := (j + 1) / 3.0
			for q: Array in [[f0, -1.0, j], [f1, -1.0, j + 1], [f1, 1.0, j + 1], [f0, -1.0, j], [f1, 1.0, j + 1], [f0, 1.0, j]]:
				var f: float = q[0]
				var reuna := Vector3(0, -0.012 * pit * 0.5, 0)  # laidat riippuvat
				var n := (Vector3.UP * 0.75 + suunta * (0.25 + 0.55 * f)).normalized()
				var ao := lerpf(0.32, 1.0, f) * lerpf(0.72, 1.08, smoothstep(0.4, 1.0, t))
				karki_.call(pisteet[q[2]] + sivu * lev * float(q[1]) + reuna, Vector2(0.5 + 0.5 * float(q[1]) * 0.86, 1.0 - f * 0.98), n, Color(ao, ao, ao))
	return st.commit()


## Kauko- ja taimipuun lehvistö: kolme ristikkäistä pystytasoa (koko puun tekstuuri) ja vinoja lapekerroksia, jotta puu ei
## näytä ylhäältä ristiltä. Mitat -1..1 sivulle ja -0,5..0,5 korkeus. havu: kuusen kerrokset kapenevat latvaa kohti.
static func levypuu(havu: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nelio := func(kulmat: Array, uvt: Array, normaalit: Array, savyt: Array) -> void:
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color.WHITE * float(savyt[i]))
			st.set_uv(uvt[i])
			st.set_normal((normaalit[i] as Vector3).normalized())
			st.add_vertex(kulmat[i])
	for k in 3:
		var u := Vector3(cos(k * PI / 3.0), 0, sin(k * PI / 3.0))
		var ylos := Vector3(0, 0.7, 0)
		nelio.call([-u + Vector3(0, -0.5, 0), -u + Vector3(0, 0.5, 0), u + Vector3(0, 0.5, 0), u + Vector3(0, -0.5, 0)],
			[Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], [-u + ylos, -u * 0.4 + ylos * 2.0, u * 0.4 + ylos * 2.0, u + ylos], [0.8, 1.05, 1.05, 0.8])
	if havu:  # oksakiehkurat ylhäältä katsottuna: puun kuvan leveimmästä osasta leikatut lappeet
		for k in 3:
			var y := -0.36 + k * 0.22
			var lev := 0.92 - k * 0.27
			for j in 3:
				var a := j * TAU / 3.0 + k * 0.7
				var ulos := Vector3(cos(a), 0, sin(a))
				var sivu := Vector3(-ulos.z, 0, ulos.x) * lev * 0.75
				var karki := ulos * lev + Vector3(0, y - 0.05, 0)
				var tyvi := Vector3(0, y + 0.02, 0)
				nelio.call([tyvi - sivu * 0.35, karki - sivu, karki + sivu, tyvi + sivu * 0.35],
					[Vector2(0.25, 0.62), Vector2(0.06, 0.95), Vector2(0.94, 0.95), Vector2(0.75, 0.62)], [Vector3.UP, ulos + Vector3.UP, ulos + Vector3.UP, Vector3.UP], [0.55, 1.0, 1.0, 0.55])
	else:
		for k in 2:
			var y := 0.05 + k * 0.2
			var u := Vector3(1, 0.10, 0.2) * (0.85 - k * 0.2)
			var v := Vector3(-0.2, 0.12, 1) * (0.85 - k * 0.2)
			var o := Vector3(0, y, 0)
			nelio.call([o - u - v, o - u + v, o + u + v, o + u - v], [Vector2(0.1, 0.62), Vector2(0.1, 0.12), Vector2(0.9, 0.12), Vector2(0.9, 0.62)],
				[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [0.95, 0.95, 0.95, 0.95])
	return st.commit()


## Aluskasvi: kolme ristikkäistä levyä kasvit-tekstuurin ruudusta (0 heinä, 1 varpu, 2 kanerva, 3 saniainen), korkeus 1.
static func levykasvi(ruutu: int, levyja := 3) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in levyja:
		var a := k * PI / levyja + 0.2
		var u := Vector3(cos(a), 0, sin(a)) * 0.55
		var o := Vector3(-sin(a), 0, cos(a)) * 0.10 * (k - 1)
		var kulmat := [o - u + Vector3(0, -0.04, 0), o - u + Vector3(0, 0.96, 0), o + u + Vector3(0, 0.96, 0), o + u + Vector3(0, -0.04, 0)]
		var uvt := [Vector2(0.01, 0.995), Vector2(0.01, 0.01), Vector2(0.99, 0.01), Vector2(0.99, 0.995)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color.WHITE * (0.45 if i in [0, 3] else 1.0))
			st.set_uv(Vector2((ruutu + (uvt[i] as Vector2).x) * 0.25, (uvt[i] as Vector2).y))
			st.set_normal(Vector3.UP)
			st.add_vertex(kulmat[i])
	return st.commit()


## Siirtolohkare: kohinalla muotoiltu pallo, harmaa graniitti ja päällä sammalta.
static func lohkare(siemen: int) -> Mesh:
	var n := _kohina(0.9, siemen)
	var hieno := _kohina(2.6, siemen + 1)
	var pallo := SphereMesh.new()
	pallo.radius = 0.55
	pallo.height = 1.1
	pallo.radial_segments = 20
	pallo.rings = 12
	var arr := pallo.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	for i in vs.size():
		var d := vs[i].normalized()
		var s := 0.55 * (1.0 + 0.40 * n.get_noise_3dv(d) + 0.10 * hieno.get_noise_3dv(d))
		vs[i] = Vector3(d.x * s, d.y * s * 0.68 + 0.08, d.z * s * 0.85)
		var sam := smoothstep(0.45, 0.85, d.y + hieno.get_noise_3dv(d * 2.0) * 0.6)
		cols.append(Color(0.27, 0.27, 0.26).lerp(SAMMAL_VAALEA.darkened(0.3), sam * 0.85))
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Vanha kranaattikuoppa: tumma multapohja, epätasainen harja ja heittele ulospäin.
static func kuoppa() -> Mesh:
	var n := _kohina(1.6, 77)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[0.0, 0.015], [0.45, 0.02], [0.8, 0.09], [1.05, 0.22], [1.3, 0.16], [1.7, 0.05], [2.15, -0.12]]
	var seg := 28
	for r: Array in prof:
		for i in seg + 1:
			var a := TAU * (i % seg) / seg
			var d := Vector2(cos(a), sin(a))
			var kh := n.get_noise_2dv(d * (1.0 + float(r[0])))
			var s: float = r[0] * (1.0 + 0.16 * kh)
			st.set_color(MULTA.lerp(KARIKE, clampf(float(r[0]) / 2.0 + kh * 0.3, 0.0, 1.0)))
			st.set_uv(d * s)
			st.add_vertex(Vector3(d.x * s, float(r[1]) + (0.09 * kh if r[0] > 0.7 and r[0] < 2.0 else 0.0), d.y * s))
	for j in prof.size() - 1:
		for i in seg:
			var k := j * (seg + 1) + i
			for q in [k, k + seg + 1, k + 1, k + 1, k + seg + 1, k + seg + 2]:
				st.add_index(q)
	st.generate_normals()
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
