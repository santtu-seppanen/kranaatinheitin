extends RefCounted
## Ajoneuvon pellin muovautuminen osumakohdassa: lommo (panssari) ja ulospäin repeytynyt reikä (räjähtänyt auto). Ajoneuvo saa
## ensimmäisestä osumasta oman kopion jaetusta verkosta, ja kolmiot jaetaan pieniksi vain osuman kohdalta.

const B := preload("res://scripts/build.gd")
const SARMA := 0.35  # kolmiot jaetaan, kunnes särmä on enintään tämä osuus säteestä
const NOKI := Color(0.045, 0.043, 0.04)
const METALLI := Color(0.42, 0.41, 0.38)
const PALANUT := Color(0.10, 0.075, 0.06)  # repeämän sisäpinta


## Pinnan kolmiot kohdan p ympäriltä pienemmiksi. Muuttaa taulukkoa arr (kärjet lisätään loppuun) ja palauttaa [kaukaiset, lähellä
## olevat] kolmioiden indekseinä. Särmä jaetaan vain oman pituutensa ja paikkansa perusteella: viereisten kolmioiden väliin ei jää rakoja.
static func _jaa(arr: Array, p: Vector3, sade: float) -> Array:
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var on_vari: bool = arr[Mesh.ARRAY_COLOR] != null
	var on_uv: bool = arr[Mesh.ARRAY_TEX_UV] != null
	var on_tangentti: bool = arr[Mesh.ARRAY_TANGENT] != null
	var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR] if on_vari else PackedColorArray()
	var us: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if on_uv else PackedVector2Array()
	var ts: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if on_tangentti else PackedFloat32Array()
	var vanhat := PackedInt32Array(range(vs.size())) if arr[Mesh.ARRAY_INDEX] == null else arr[Mesh.ARRAY_INDEX] as PackedInt32Array
	var kaukana := PackedInt32Array()
	var lahella := PackedInt32Array()
	var pino: Array[PackedInt32Array] = []
	var alue := AABB(p - Vector3.ONE * sade, Vector3.ONE * sade * 2.0)
	for i in range(0, vanhat.size(), 3):
		if AABB(vs[vanhat[i]], Vector3.ZERO).expand(vs[vanhat[i + 1]]).expand(vs[vanhat[i + 2]]).grow(0.001).intersects(alue):
			pino.append(vanhat.slice(i, i + 3))
		else:
			kaukana.append_array(vanhat.slice(i, i + 3))
	var raja := sade * SARMA
	while not pino.is_empty():
		var t: PackedInt32Array = pino.pop_back()
		var pisin := -1
		var pituus := raja
		for k in 3:
			var a := vs[t[k]]
			var b := vs[t[(k + 1) % 3]]
			if a.distance_to(b) > pituus and Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p) < sade * 1.2:
				pituus = a.distance_to(b)
				pisin = k
		if pisin < 0:
			# Särmät ovat kaukana, mutta osuma voi olla ison kolmion keskellä: jaetaan pisimmästä särmästä.
			var ala := (vs[t[1]] - vs[t[0]]).cross(vs[t[2]] - vs[t[0]])
			if ala.length() > raja * raja and Geometry3D.segment_intersects_triangle(p + ala.normalized() * sade, p - ala.normalized() * sade,
					vs[t[0]], vs[t[1]], vs[t[2]]) != null:
				for k in 3:
					var d := vs[t[k]].distance_to(vs[t[(k + 1) % 3]])
					if d > pituus:
						pituus = d
						pisin = k
		if pisin < 0:
			lahella.append_array(t)
			continue
		var i0 := t[pisin]
		var i1 := t[(pisin + 1) % 3]
		var i2 := t[(pisin + 2) % 3]
		var uusi := vs.size()
		vs.append((vs[i0] + vs[i1]) * 0.5)
		ns.append((ns[i0] + ns[i1]).normalized())
		if on_vari:
			cs.append(cs[i0].lerp(cs[i1], 0.5))
		if on_uv:
			us.append((us[i0] + us[i1]) * 0.5)
		if on_tangentti:
			ts.append_array(ts.slice(i0 * 4, i0 * 4 + 4))
		pino.append(PackedInt32Array([i0, uusi, i2]))
		pino.append(PackedInt32Array([uusi, i1, i2]))
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	if on_vari:
		arr[Mesh.ARRAY_COLOR] = cs
	if on_uv:
		arr[Mesh.ARRAY_TEX_UV] = us
	if on_tangentti:
		arr[Mesh.ARRAY_TANGENT] = ts
	arr[Mesh.ARRAY_TEX_UV2] = null
	return [kaukana, lahella]


## Painaa yksipintaiseen, kärkivärilliseen verkkoon lommon kohtaan p (verkon koordinaateissa), pinnan normaali n. Pohja nokeentuu,
## ja reunasta maali on kulunut metallille.
static func lommo(mi: MeshInstance3D, p: Vector3, n: Vector3, sade: float, syvyys: float) -> void:
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var idx: Array = _jaa(arr, p, sade)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in vs.size():
		var ero := vs[i] - p
		var r := ero.length() / sade
		if r >= 1.0:
			continue
		var kupu := (1.0 - r * r) * (1.0 - r * r)
		vs[i] -= n * syvyys * kupu
		if ns[i].dot(n) > 0.5:
			var ulos := (ero - n * ero.dot(n)) / sade
			ns[i] = (ns[i] - ulos * 4.0 * (1.0 - r * r) * syvyys / sade * 1.6).normalized()
		cs[i] = cs[i].lerp(METALLI, 0.75 * smoothstep(0.45, 0.65, r) * (1.0 - smoothstep(0.7, 0.95, r))) \
			.lerp(NOKI, 0.9 * (1.0 - smoothstep(0.15, 0.6, r)))
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = (idx[0] as PackedInt32Array) + (idx[1] as PackedInt32Array)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = am


## Sisältä ulospäin repeytynyt reikä kohtaan p: keskeltä pelti puuttuu, ja reunan liuskat kääntyvät ulos (n). Toimii kaikille
## verkon pinnoille (kori, lasit, listat). Liuskojen sisäpuoli on oma, palanut pintansa.
static func repeama(mi: MeshInstance3D, p: Vector3, n: Vector3, sade: float) -> void:
	var am := ArrayMesh.new()
	var sivu := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var yla := sivu.cross(n)
	var vaihe := randf() * TAU
	var reika := func(a: float) -> float: return 0.44 + 0.13 * sin(a * 3.0 + vaihe) + 0.07 * sin(a * 7.0 - vaihe)
	var nurja_v := PackedVector3Array()
	var nurja_n := PackedVector3Array()
	var nurja_c := PackedColorArray()
	for pinta in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(pinta)
		var mat := mi.get_active_material(pinta)
		var osat: Array = _jaa(arr, p, sade)
		var idx: PackedInt32Array = osat[0]
		var lahi: PackedInt32Array = osat[1]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uudet := PackedVector3Array()
		var kaytetyt := PackedInt32Array()
		for i in range(0, lahi.size(), 3):
			var keski := (vs[lahi[i]] + vs[lahi[i + 1]] + vs[lahi[i + 2]]) / 3.0 - p
			if keski.length() / sade < float(reika.call(atan2(keski.dot(yla), keski.dot(sivu)))):
				continue
			var k := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
			var liikkui := false
			for q in 3:
				var v := vs[lahi[i + q]]
				var ero := v - p
				var r := ero.length() / sade
				if r < 1.0:
					liikkui = true
					var a := atan2(ero.dot(yla), ero.dot(sivu))
					var u := clampf((1.0 - r) / 0.56, 0.0, 1.0)
					var liuska := 0.65 + 0.35 * sin(a * 5.0 + vaihe * 2.0)  # liuskat kääntyvät eri verran
					v += n * sade * 0.62 * pow(u, 1.4) * liuska + (ero - n * ero.dot(n)) * 0.35 * u
				k[q] = v
			if not liikkui:
				idx.append_array(lahi.slice(i, i + 3))
				continue
			var fn: Vector3 = (k[2] - k[0]).cross(k[1] - k[0]).normalized()
			for q in 3:
				kaytetyt.append(lahi[i + q])
				uudet.append(k[q])
			for q: int in [0, 2, 1]:
				nurja_v.append(k[q] - fn * 0.006)
				nurja_n.append(-fn)
				nurja_c.append(PALANUT)
		# Rypistyneet kolmiot omina kärkinään ja tasaisin normaalein: pelti näyttää revityltä eikä kumimaiselta.
		var alku := vs.size()
		for j in kaytetyt.size():
			var i0 := j - j % 3
			vs.append(uudet[j])
			ns.append((uudet[i0 + 2] - uudet[i0]).cross(uudet[i0 + 1] - uudet[i0]).normalized())
			idx.append(alku + j)
		for tyyppi: int in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
			if arr[tyyppi] != null:
				var lista: Variant = arr[tyyppi]
				for j in kaytetyt:
					lista.append(lista[j])
				arr[tyyppi] = lista
		if arr[Mesh.ARRAY_TANGENT] != null:
			var ts: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for j in kaytetyt:
				ts.append_array(ts.slice(j * 4, j * 4 + 4))
			arr[Mesh.ARRAY_TANGENT] = ts
		if idx.is_empty():
			continue
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_INDEX] = idx
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	if nurja_v.is_empty():
		return
	var na := []
	na.resize(Mesh.ARRAY_MAX)
	na[Mesh.ARRAY_VERTEX] = nurja_v
	na[Mesh.ARRAY_NORMAL] = nurja_n
	na[Mesh.ARRAY_COLOR] = nurja_c
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
	am.surface_set_material(am.get_surface_count() - 1, B.vcol_srgb_mat())
	mi.material_override = null  # pinnoilla on nyt omat materiaalinsa
	mi.mesh = am


## Noki vain osumakohdan p ympärillä (juuren koordinaateissa): muu maali jää näkyviin.
static func nokea(juuri: Node3D, p: Vector3, sade: float) -> void:
	for mi: MeshInstance3D in juuri.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("jalki"):
			continue
		var xf := mi.global_transform.affine_inverse() * juuri.global_transform
		if (mi.get_aabb().grow(sade)).has_point(xf * p):
			mi.material_overlay = noki(xf * p, sade)


static func noki(p: Vector3, sade: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/noki.gdshader")
	m.set_shader_parameter("kohta", p)
	m.set_shader_parameter("sade", sade)
	return m
