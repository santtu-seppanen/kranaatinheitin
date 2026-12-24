extends Node3D
## Paistaa vihollissotilaan asennot valmiiksi verkoiksi (assets/characters/vihollinen.res, MeshLibrary): MPFB-miesrunko
## UAL-animaatioissa, päällä sarkamantteli, huopikkaat, reppu, piippalakki ja kivääri. Peli vaihtaa verkkoa ruutu kerrallaan
## (vihollinen.gd), joten 24 juoksevaa sotilasta ei tarvitse luurankoja eikä asennonlaskentaa.
## Ajo (kun ulkoasu muuttuu): godot --headless res://tools/paista_vihollinen.tscn

const Character := preload("res://scripts/character.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const V := preload("res://scripts/vihollinen.gd")

const KOLMIOITA := 5200
const SARKA := Color(0.40, 0.355, 0.255)
const HUOPA := Color(0.36, 0.335, 0.29)
const NAHKA := Color(0.20, 0.13, 0.075)
const PUU := Color(0.30, 0.17, 0.085)
const TERAS := Color(0.085, 0.085, 0.09)

var c: Node3D
var _kohina := FastNoiseLite.new()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


func _ready() -> void:
	_kohina.frequency = 5.0
	_kohina.fractal_octaves = 4
	c = Looks.make(self, {"mpfb_kind": "m_norm", "height": 1.8, "hair": "", "cloth_mat": StandardMaterial3D.new()})
	c.set_process(false)
	c.lapimenot = false
	await get_tree().process_frame
	_varusteet()
	_animaatiot()
	var lib := MeshLibrary.new()
	var id := 0
	for asento: String in V.ASENNOT:
		var t: Array = V.ASENNOT[asento]  # [animaatio, ruutuja, alku, loppu, kivääri]
		for k in int(t[1]):
			var a: Animation = c.anim.get_animation(t[0])
			var osuus := lerpf(t[2], t[3], float(k) / (int(t[1]) if a.loop_mode != Animation.LOOP_NONE else maxi(1, int(t[1]) - 1)))
			await _asento(t[0], a.length * osuus, asento)
			var m := _kokoa(asento)
			lib.create_item(id)
			lib.set_item_name(id, "%s_%d" % [asento, k])
			lib.set_item_mesh(id, m)
			id += 1
			print(asento, " ", k, " ", m.surface_get_array_len(0), " kärkeä, ", m.surface_get_array_index_len(0) / 3, " kolmiota, ", m.get_aabb())
	print("tallennus: ", ResourceSaver.save(lib, V.TIEDOSTO, ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()


## Kaikki tarvittavat animaatiot alkuperäisestä paketista tähän runkoon sovitettuina.
func _animaatiot() -> void:
	var scene: Node = load("res://assets/characters/UAL1_Standard.glb").instantiate()
	var src: AnimationLibrary = (scene.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).get_animation_library("")
	var lib := AnimationLibrary.new()
	for asento: String in V.ASENNOT:
		var nimi: String = V.ASENNOT[asento][0]
		if lib.has_animation(nimi):
			continue
		var a: Animation = src.get_animation(nimi).duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			if a.track_get_type(t) == Animation.TYPE_SCALE_3D or (a.track_get_type(t) == Animation.TYPE_POSITION_3D
					and not str(a.track_get_path(t)).ends_with(":pelvis")):
				a.remove_track(t)
		lib.add_animation(nimi, a)
	scene.free()
	Mpfb._libs.erase("m_norm")
	Mpfb.paistaa = true
	var sovitettu := Mpfb.library("m_norm", c.model, c.skeleton, lib)
	c.anim.remove_animation_library("")
	c.anim.add_animation_library("", sovitettu)


func _varusteet() -> void:
	# Piippalakki: kallon ympärillä istuva kangaslakki, nouseva kärki, ylös käännetty etuläppä ja korvaläpät, punainen tähti.
	var lakki := Node3D.new()
	var kangas := SARKA.darkened(0.12)
	B.mesh(lakki, B.sphere(0.108, 20), Vector3(0, 0.03, 0.004), kangas).scale = Vector3(0.93, 1.02, 1.10)
	B.mesh(lakki, B.cyl(0.012, 0.082, 0.10, 16), Vector3(0, 0.163, 0.006), kangas)
	B.mesh(lakki, B.sphere(0.013, 8), Vector3(0, 0.215, 0.006), kangas)
	for i in 9:  # etu- ja korvaläpät kaarena
		var a := deg_to_rad(-120.0 + i * 30.0)
		var kork := 0.075 if absi(i - 4) <= 1 else 0.062
		var s := B.mesh(lakki, B.boxm(Vector3(0.062, kork, 0.010)), Vector3(sin(a) * 0.107, 0.035, -cos(a) * 0.122 + 0.004), kangas.darkened(0.08))
		s.rotation.y = -a
	for k in 5:
		var a := TAU * k / 5.0
		var s := B.mesh(lakki, B.boxm(Vector3(0.012, 0.032, 0.006)), Vector3(sin(a) * 0.011, 0.045 + cos(a) * 0.011, -0.132), Color(0.50, 0.05, 0.04))
		s.rotation.z = -a
	Looks.attach_head(c, lakki, Vector3(0, 0.088, -0.01))
	# Manttelin pystykaulus.
	var kaulus := Node3D.new()
	for i in 18:
		var a := TAU * i / 18.0
		var s := B.mesh(kaulus, B.boxm(Vector3(0.034, 0.075, 0.016)), Vector3(sin(a) * 0.082, 0.012 * cos(a), -cos(a) * 0.078), SARKA.darkened(0.10))
		s.rotation = Vector3(-0.35 * cos(a), -a, 0)
	c.attach("neck_01", kaulus, Vector3(0, 0.02, -0.012))
	# Reppu, vyö ja patruunataskut.
	var reppu := Node3D.new()
	var rk := Color(0.27, 0.25, 0.17)
	for q: Array in [[Vector3(0.27, 0.30, 0.13), Vector3(0, 0.0, 0.175)], [Vector3(0.25, 0.26, 0.17), Vector3(0, -0.01, 0.175)], [Vector3(0.24, 0.10, 0.18), Vector3(0, 0.11, 0.172)]]:
		B.mesh(reppu, B.boxm(q[0]), q[1], rk.darkened(0.12 if q[0].y < 0.12 else 0.0))
	var viltti := B.mesh(reppu, B.cyl(0.055, 0.055, 0.34, 12), Vector3(0, 0.185, 0.17), Color(0.33, 0.31, 0.27))
	viltti.rotation.z = PI / 2.0
	for sx: float in [-1.0, 1.0]:
		B.tube(reppu, Vector3(sx * 0.10, 0.13, 0.11), Vector3(sx * 0.11, 0.155, -0.02), 0.014, NAHKA)
		B.tube(reppu, Vector3(sx * 0.11, 0.155, -0.02), Vector3(sx * 0.115, 0.02, -0.135), 0.014, NAHKA)
	c.attach("spine_03", reppu, Vector3(0, 0.03, 0.0))
	var vyo := Node3D.new()
	for i in 28:
		var a := TAU * i / 28.0
		var s := B.mesh(vyo, B.boxm(Vector3(0.050, 0.045, 0.012)), Vector3(sin(a) * 0.185, 0, -cos(a) * 0.140), NAHKA)
		s.rotation.y = -atan2(sin(a) * 0.140, cos(a) * 0.185)
	for sx: float in [-0.085, 0.085]:
		B.mesh(vyo, B.boxm(Vector3(0.095, 0.075, 0.05)), Vector3(sx, -0.01, -0.155), NAHKA.lightened(0.05))
	B.mesh(vyo, B.boxm(Vector3(0.045, 0.04, 0.008)), Vector3(0, 0, -0.150), Color(0.42, 0.36, 0.2))
	c.attach("spine_01", vyo, Vector3(0, 0.03, 0.01))


## Kivääri M 1891: tukki, piippu, lukko ja pistin. Akseli +Y = piipun suunta, origo liipaisimella.
func _kivaari() -> Node3D:
	var k := Node3D.new()
	k.set_meta("kivaari", true)
	B.mesh(k, B.boxm(Vector3(0.042, 0.22, 0.10)), Vector3(0, -0.36, 0.045), PUU)
	B.mesh(k, B.boxm(Vector3(0.036, 0.20, 0.055)), Vector3(0, -0.17, 0.02), PUU)
	B.mesh(k, B.cyl(0.017, 0.024, 0.74, 10), Vector3(0, 0.27, 0.0), PUU)
	B.mesh(k, B.cyl(0.008, 0.010, 0.86, 8), Vector3(0, 0.38, -0.017), TERAS)
	B.mesh(k, B.boxm(Vector3(0.028, 0.17, 0.035)), Vector3(0, -0.02, -0.018), TERAS)
	B.mesh(k, B.boxm(Vector3(0.022, 0.07, 0.05)), Vector3(0, 0.03, 0.045), TERAS)
	B.tube(k, Vector3(0, -0.05, -0.02), Vector3(0.055, -0.055, -0.005), 0.007, TERAS)
	B.mesh(k, B.cyl(0.0015, 0.006, 0.40, 6), Vector3(0, 0.98, -0.017), Color(0.32, 0.32, 0.33))
	return k


func _asento(animaatio: String, aika: float, asento: String) -> void:
	for l in get_children():
		if l.has_meta("kivaari"):
			remove_child(l)
			l.free()
	c.clear_ik()
	c.anim.play(animaatio, 0.0)
	c._current = animaatio
	c.anim.seek(aika, true)
	c.refresh_pose()
	c.anim.seek(aika, true)
	c.refresh_pose()
	var kiv := _kivaari()
	add_child(kiv)
	var rinta: Vector3 = c.bone_position("spine_03")
	var ylos := (c.bone_position("neck_01") - c.bone_position("spine_01") as Vector3).normalized()
	var oikea := (c.bone_position("upperarm_r") - c.bone_position("upperarm_l") as Vector3).normalized()
	var eteen := ylos.cross(oikea).normalized()
	var suunta: Vector3
	var liipaisin: Vector3
	match asento:
		"maassa":  # ampuma-asento: kivääri eteenpäin olalla
			suunta = (ylos * Vector3(1, 0, 1)).normalized()
			liipaisin = c.bone_position("Head") * Vector3(1, 0, 1) + oikea * 0.10 + suunta * 0.20 + Vector3(0, c.bone_position("pelvis").y + 0.12, 0)
		"kuolee":  # putoaa viereen
			suunta = (ylos - oikea * 0.5 + eteen * 0.4).normalized()
			liipaisin = rinta + eteen * 0.27 + oikea * 0.18 - ylos * 0.16
			if rinta.y < 0.75:  # maassa hahmon vieressä kyljellään
				suunta = ((ylos + oikea * 0.35) * Vector3(1, 0, 1)).normalized()
				liipaisin = rinta * Vector3(1, 0, 1) + oikea * 0.55 + Vector3(0, 0.05 + maxf(0.0, rinta.y - 0.25), 0)
		_:  # molemmin käsin rinnan edessä vinossa
			suunta = (ylos * 0.72 - oikea * 0.62 + eteen * 0.30).normalized()
			liipaisin = rinta + eteen * 0.25 + oikea * 0.15 - ylos * 0.20
	var taka := (-eteen if asento != "maassa" else Vector3.DOWN)
	if asento == "kuolee" and rinta.y < 0.75:
		taka = suunta.cross(Vector3.UP)
	taka = (taka - suunta * taka.dot(suunta)).normalized()
	kiv.transform = Transform3D(Basis(suunta.cross(taka), suunta, taka).orthonormalized(), liipaisin)
	if asento != "kuolee":
		for q: Array in [["_r", liipaisin - suunta * 0.07 + taka * 0.045, oikea], ["_l", liipaisin + suunta * 0.36 + taka * 0.045, -oikea]]:
			var lr: String = q[0]
			c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, q[1] - (suunta if asento == "maassa" else ylos * 0.6 + suunta * 0.3).normalized() * 0.06,
				rinta + (q[2] as Vector3) * 0.6 - ylos * (0.0 if asento == "maassa" else 0.7) - (Vector3.UP * 0.5 if asento == "maassa" else eteen * 0.1))
		c.refresh_pose()
	await get_tree().process_frame
	await get_tree().process_frame


func _lisaa(vs: PackedVector3Array, ns: PackedVector3Array, cs: PackedColorArray, ix: PackedInt32Array, kelpaa := PackedByteArray()) -> void:
	var uusi := PackedInt32Array()
	uusi.resize(vs.size())
	uusi.fill(-1)
	for t in range(0, ix.size(), 3):
		if not kelpaa.is_empty() and not (kelpaa[ix[t]] and kelpaa[ix[t + 1]] and kelpaa[ix[t + 2]]):
			continue
		for q in 3:
			var k := ix[t + q]
			if uusi[k] < 0:
				uusi[k] = _v.size()
				_v.append(vs[k])
				_n.append(ns[k])
				_c.append(cs[k])
			_i.append(uusi[k])


func _likaa(col: Color, p0: Vector3, maara := 0.22) -> Color:
	var k := _kohina.get_noise_3dv(p0) * maara + _kohina.get_noise_3dv(p0 * 5.0) * maara * 0.4
	return Color(col.r * (1.0 + k), col.g * (1.0 + k), col.b * (1.0 + k))


func _kokoa(asento: String) -> ArrayMesh:
	_v.clear()
	_n.clear()
	_c.clear()
	_i.clear()
	var sk: Skeleton3D = c.skeleton
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", false, false):
		var nimi := String(mi.name).trim_prefix("Human_")
		if nimi.begins_with("eyelashes") or nimi.begins_with("eyebrow") or nimi.begins_with("short"):
			continue
		var xf := sk.global_transform
		var kuva: Image = null
		var tx := Mpfb.texture_for(nimi, "m_norm")
		if tx != null:
			kuva = tx.get_image()
			if kuva.is_compressed():
				kuva.decompress()
		for pinta in mi.mesh.get_surface_count():
			var lepo := mi.mesh.surface_get_arrays(pinta)
			var arr := _nahka(mi, sk, lepo)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var vl: PackedVector3Array = lepo[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = lepo[Mesh.ARRAY_TEX_UV] if lepo[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var cs := PackedColorArray()
			cs.resize(vs.size())
			var kelpaa := PackedByteArray()
			kelpaa.resize(vs.size())
			for k in vs.size():
				var p0 := vl[k]
				kelpaa[k] = 1
				var col := SARKA
				var paksu := 0.0
				if nimi == "Body":  # vain pää, kaula ja kädet
					kelpaa[k] = 1 if p0.y > 1.44 or absf(p0.x) > 0.60 else 0
					col = Color(0.78, 0.58, 0.46)
					if kuva != null:
						var px := Vector2i(int(fposmod(uv[k].x, 1.0) * (kuva.get_width() - 1)), int(fposmod(uv[k].y, 1.0) * (kuva.get_height() - 1)))
						col = kuva.get_pixelv(px) * Color(0.86, 0.78, 0.74)
				elif nimi == "low-poly":
					col = Color(0.75, 0.73, 0.7)
					if kuva != null:
						col = kuva.get_pixelv(Vector2i(int(fposmod(uv[k].x, 1.0) * (kuva.get_width() - 1)), int(fposmod(uv[k].y, 1.0) * (kuva.get_height() - 1))))
				elif nimi.begins_with("Shirt"):
					paksu = 0.016
					col = _likaa(SARKA, p0)
				elif nimi.begins_with("Pants"):  # polvesta alas huopikas
					paksu = 0.022 if p0.y < 0.50 else 0.008
					col = _likaa(HUOPA if p0.y < 0.47 else SARKA.darkened(0.22), p0)
					if p0.y < 0.25:
						col = col.lerp(Color(0.15, 0.11, 0.07), 0.45)
				else:  # saappaat -> huopikkaan jalkaterä
					paksu = 0.006
					col = _likaa(HUOPA.darkened(0.15), p0).lerp(Color(0.15, 0.11, 0.07), 0.4)
				vs[k] = xf * (vs[k] + ns[k] * paksu / xf.basis.get_scale().y)
				ns[k] = (xf.basis * ns[k]).normalized()
				cs[k] = col
			_lisaa(vs, ns, cs, arr[Mesh.ARRAY_INDEX], kelpaa)
	_helma(asento)
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):  # varusteet ja kivääri
		if not (mi.mesh is PrimitiveMesh):
			continue
		var arr: Array = (mi.mesh as PrimitiveMesh).get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cs := PackedColorArray()
		var col := (mi.material_override as StandardMaterial3D).albedo_color
		var nb := mi.global_basis.inverse().transposed()
		for k in vs.size():
			cs.append(_likaa(col, vs[k] + mi.position, 0.15))
			vs[k] = mi.global_transform * vs[k]
			ns[k] = (nb * ns[k]).normalized()
		_lisaa(vs, ns, cs, arr[Mesh.ARRAY_INDEX])
	# Hahmon etupuoli on -Z, pelin vihollisella +Z. Jalat maahan.
	var ala := INF
	for p in _v:
		ala = minf(ala, p.y)
	for k in _v.size():
		_v[k] = Vector3(-_v[k].x, _v[k].y - ala, -_v[k].z)
		_n[k] = Vector3(-_n[k].x, _n[k].y, -_n[k].z)
		# Varjoisat alapinnat ja helman alus tummemmiksi (kevyt valmiiksi laskettu peitto).
		var ao := lerpf(0.62, 1.0, smoothstep(-0.9, 0.35, _n[k].y))
		_c[k] = Color(_c[k].r * ao, _c[k].g * ao, _c[k].b * ao)
	return _harvenna()


## Verkon kärjet ja normaalit luurangon nykyisessä asennossa (luurangon avaruudessa).
func _nahka(mi: MeshInstance3D, sk: Skeleton3D, lepo: Array) -> Array:
	var arr := lepo.duplicate(true)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var luut: PackedInt32Array = lepo[Mesh.ARRAY_BONES]
	var painot: PackedFloat32Array = lepo[Mesh.ARRAY_WEIGHTS]
	var mat: Array[Transform3D] = []
	for b in mi.skin.get_bind_count():
		var luu := sk.find_bone(mi.skin.get_bind_name(b)) if mi.skin.get_bind_name(b) != &"" else mi.skin.get_bind_bone(b)
		mat.append(sk.get_bone_global_pose(luu) * mi.skin.get_bind_pose(b))
	var per := luut.size() / vs.size()
	for k in vs.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for q in per:
			var w := painot[k * per + q]
			if w > 0.0:
				var m := mat[luut[k * per + q]]
				p += (m * vs[k]) * w
				n += (m.basis * ns[k]) * w
		vs[k] = p
		ns[k] = n.normalized()
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	return arr


## Manttelin helma lantiolta polven alle: jokainen rengas kiertää molemmat jalat, joten helma seuraa askelta.
func _helma(asento: String) -> void:
	var hl: Vector3 = c.bone_position("thigh_l")
	var hr: Vector3 = c.bone_position("thigh_r")
	var kl: Vector3 = c.bone_position("calf_l")
	var kr: Vector3 = c.bone_position("calf_r")
	var lantio := (hl + hr) * 0.5
	var polvet := (kl + kr) * 0.5
	var ala := (polvet - lantio).normalized()
	var u := (hr - hl).normalized()
	u = (u - ala * u.dot(ala)).normalized()
	var w := ala.cross(u)
	var renkaita := 9
	var seg := 32
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	for j in renkaita:
		var t := float(j) / (renkaita - 1)
		var f := lerpf(-0.55 if asento == "maassa" else -0.30, 1.26, t)
		var pl := hl.lerp(kl, f)
		var pr := hr.lerp(kr, f)
		var o := (pl + pr) * 0.5
		var r := lerpf(0.115 if asento == "maassa" else 0.095, 0.115 if asento == "maassa" else 0.135, t)
		for i in seg:
			var a := TAU * i / seg
			var d := u * cos(a) + w * sin(a)
			var s := maxf((pl - o).dot(d), (pr - o).dot(d)) + r * (1.0 + 0.10 * absf(sin(a)) * (1.0 - t))
			s += (sin(a * 6.0 + 1.0) * 0.012 + sin(a * 11.0) * 0.006) * t  # laskokset
			if j == 0:  # yläreuna kääntyy vyön alle: rengas ei jää auki
				s *= 0.5
			var p := o + d * s
			vs.append(p)
			cs.append(_likaa(SARKA, Vector3(cos(a), t * 2.0, sin(a)) * 0.4).darkened(0.18 * t * t))
	for j in renkaita - 1:
		for i in seg:
			var k := j * seg + i
			var k2 := j * seg + (i + 1) % seg
			ix.append_array([k, k2, k + seg, k2, k2 + seg, k + seg])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in vs.size():
		st.add_vertex(vs[k])
	for k in ix:
		st.add_index(k)
	st.generate_normals()
	var arr := st.commit_to_arrays()
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var keski := Vector3.ZERO
	for k in seg:
		keski += vs[k + seg * 4] / seg
	if ns[seg * 4].dot(vs[seg * 4] - keski) < 0.0:
		for k in ns.size():
			ns[k] = -ns[k]
		for t in range(0, ix.size(), 3):
			var x := ix[t]
			ix[t] = ix[t + 1]
			ix[t + 1] = x
	_lisaa(vs, ns, cs, ix)


func _harvenna() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_INDEX] = _i
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(60.0, 0.0, [])
	var ix := _i
	for l in im.get_surface_lod_count(0):
		var ehdokas := im.get_surface_lod_indices(0, l)
		if ehdokas.size() / 3 >= KOLMIOITA * 0.6:
			ix = ehdokas
	var uusi := {}
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var c2 := PackedColorArray()
	var i2 := PackedInt32Array()
	for k in ix:
		if not uusi.has(k):
			uusi[k] = v2.size()
			v2.append(_v[k])
			n2.append(_n[k])
			c2.append(_c[k])
		i2.append(uusi[k])
	arr[Mesh.ARRAY_VERTEX] = v2
	arr[Mesh.ARRAY_NORMAL] = n2
	arr[Mesh.ARRAY_COLOR] = c2
	arr[Mesh.ARRAY_INDEX] = i2
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am
