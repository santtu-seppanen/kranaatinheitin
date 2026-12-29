extends RefCounted
## M05-maastopuvun yksityiskohdat takin ja housujen päälle: pystykaulus, hihan lippu ja reisitaskut. Kangas on kaikilla
## sama jaettu maastokangas; palat kiinnittyvät luihin lepoasennosta mitatulle vaatteen pinnalle.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")

static var _kaulus: ArrayMesh
static var _tasku: Mesh


static func viimeistele(ch: Node3D, maastotakki: bool) -> void:
	var sk: Skeleton3D = ch.skeleton
	var osat: Dictionary = Mpfb.meshes(sk)
	var takki: Mesh = null
	var housut: Mesh = null
	for n: String in osat:
		if n.begins_with("Shirt"):
			takki = osat[n].mesh
		elif n.begins_with("Pants"):
			housut = osat[n].mesh
	if takki == null or housut == null:
		return
	var eteen := signf(_lepo(sk, "ball_l").z - _lepo(sk, "foot_l").z)
	if maastotakki:
		var kaula := _lepo(sk, "neck_01")
		_kiinnita(sk, "spine_03", _pala(_kaulan_verkko()), Transform3D(Basis(Vector3.UP, 0.0 if eteen > 0.0 else PI), kaula))
	var pisteet: PackedVector3Array = takki.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var olka := _lepo(sk, "upperarm_l")
	var varsi := (_lepo(sk, "lowerarm_l") - olka).normalized()
	var ulos := (Vector3.UP - varsi * Vector3.UP.dot(varsi)).normalized()
	var kohta := olka + varsi * 0.13
	var lippu := Node3D.new()
	for p: Array in [[Vector3(0.056, 0.036, 0.002), Vector3.ZERO, Color(0.93, 0.94, 0.95)],
			[Vector3(0.056, 0.0095, 0.0026), Vector3.ZERO, Color(0.06, 0.2, 0.5)], [Vector3(0.0095, 0.036, 0.0026), Vector3(-0.009, 0, 0), Color(0.06, 0.2, 0.5)]]:
		B.mesh(lippu, B.boxm(p[0]), p[1], p[2])
	B.merge(lippu)
	_kiinnita(sk, "upperarm_l", lippu, Transform3D(Basis((-varsi).cross(ulos), -varsi, ulos), kohta + ulos * (_pinta(pisteet, kohta, ulos) + 0.001)))
	pisteet = housut.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for lr: String in ["_l", "_r"]:
		var lonkka := _lepo(sk, "thigh" + lr)
		var reisi := (lonkka - _lepo(sk, "calf" + lr)).normalized()
		var sivu := Vector3(signf(lonkka.x), 0, 0)
		sivu = (sivu - reisi * sivu.dot(reisi)).normalized()
		var p := lonkka.lerp(_lepo(sk, "calf" + lr), 0.62)
		if _tasku == null:
			_tasku = _kangaslaatikko(Vector3(0.14, 0.17, 0.02))
		var tasku := _pala(_tasku)
		var lappa := _pala(_tasku)
		lappa.scale = Vector3(1.03, 0.3, 1.25)
		lappa.position = Vector3(0, 0.063, 0.001)
		tasku.add_child(lappa)
		_kiinnita(sk, "thigh" + lr, tasku, Transform3D(Basis(reisi.cross(sivu), reisi, sivu), p + sivu * _pinta(pisteet, p, sivu)))


## Pystykaulus vetoketjuaukkoineen: kaksinkertainen kangas, alareuna leviää takin pääntielle. +Z eteen.
static func _kaulan_verkko() -> ArrayMesh:
	if _kaulus != null:
		return _kaulus
	var renkaat := [[-0.075, 0.158, 0.112, 0.01], [-0.035, 0.114, 0.098, 0.012], [0.0, 0.078, 0.084, 0.01], [0.034, 0.074, 0.08, 0.012],
		[0.038, 0.069, 0.075, 0.012], [0.0, 0.07, 0.076, 0.01]]  # [korkeus, puolileveys, puolisyvyys, keskikohta eteen]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 36
	for r in renkaat.size():
		var o: Array = renkaat[r]
		for i in seg + 1:
			var a := lerpf(0.07, TAU - 0.07, float(i) / seg)  # aukko edessä
			var etu := 0.5 + 0.5 * cos(a)
			st.set_uv(Vector2(float(i) / seg * 0.5, 0.1 * r / renkaat.size()))
			st.add_vertex(Vector3(sin(a) * float(o[1]), float(o[0]) - 0.022 * etu + minf(float(o[0]), 0.0) * -0.75 * pow(sin(a), 2.0), cos(a) * float(o[2]) + float(o[3])))
	for r in renkaat.size() - 1:
		for i in seg:
			var k := r * (seg + 1) + i
			for q: int in [k, k + seg + 1, k + 1, k + 1, k + seg + 1, k + seg + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_kaulus = st.commit()
	return _kaulus


## Laatikko, jonka kuvio jatkuu samassa mittakaavassa kuin puvussa (BoxMeshin oma UV venyttäisi sen raidoiksi).
static func _kangaslaatikko(koko: Vector3) -> ArrayMesh:
	var laatikko := BoxMesh.new()
	laatikko.size = koko
	var a := laatikko.get_mesh_arrays()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		uv[i] = Vector2(0.3 + v[i].x + v[i].z, 0.4 + v[i].y + v[i].z)
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _pala(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Looks.kypara_material()
	return mi


static func _lepo(sk: Skeleton3D, luu: String) -> Vector3:
	return sk.get_bone_global_rest(sk.find_bone(luu)).origin


## Vaatteen pinnan etäisyys pisteestä p suuntaan u.
static func _pinta(pisteet: PackedVector3Array, p: Vector3, u: Vector3) -> float:
	var paras := 0.0
	for v in pisteet:
		var d := v - p
		var ulos := d.dot(u)
		if ulos > paras and ulos < 0.16 and (d - u * ulos).length() < 0.035:
			paras = ulos
	return paras


static func _kiinnita(sk: Skeleton3D, luu: String, n: Node3D, t: Transform3D) -> void:
	var ba := BoneAttachment3D.new()
	ba.bone_name = luu
	sk.add_child(ba)
	n.transform = sk.get_bone_global_rest(sk.find_bone(luu)).affine_inverse() * t
	ba.add_child(n)
