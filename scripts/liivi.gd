extends RefCounted
## Nykyaikainen taisteluliivi (MOLLE-nauhat, keskisulku soljin, lipas- ja yleistaskut) ja sirpaleliivi (paksu, ehyt,
## korkea kaulus, ei taskuja). Liivi on puvun takin verkosta
## otettu kerros samoilla luupainoilla, joten se taipuu selän mukana; muoto ja nauharivit piirtää yksi jaettu varjostin
## lepoasennon koordinaateista. Taskut ja soljet ovat jäykkiä paloja selkärangan luissa.

const B := preload("res://scripts/build.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")

const VARI := Color(0.36, 0.38, 0.25)
const NAUHA := Color(0.29, 0.31, 0.2)
const SOLKI := Color(0.06, 0.065, 0.06)
const IRTI := 0.014  # liivin etäisyys takin pinnasta (m)

const VARJOSTIN := """shader_type spatial;
render_mode cull_disabled;
// UV = lepoasennon (sivu, korkeus vyötäröltä), UV2.x = syvyys eteen; mitat metreinä.
uniform vec3 vari : source_color;
uniform vec3 nauha : source_color;
uniform float paksuus = 0.0;  // sirpaleliivi: lisäpullistus normaalin suuntaan
instance uniform float sirpale = 0.0;
instance uniform float korkeus = 0.45;
void vertex() {
	VERTEX += NORMAL * paksuus * sirpale;
}
void fragment() {
	float x = abs(UV.x);
	float y = UV.y;
	bool edessa = UV2.x > 0.0;
	float ylos = y / korkeus;
	float reuna = mix(0.215, 0.135, smoothstep(0.52, 0.72, ylos));  // kädentiet
	float kaula = mix(0.0, 0.085, smoothstep(0.62, 1.0, ylos));
	if (sirpale > 0.5) {
		kaula = mix(0.0, 0.055, smoothstep(0.9, 1.08, ylos));
		if (y < -0.03 || ylos > 1.07 || x > mix(0.23, 0.165, smoothstep(0.55, 0.76, ylos)) || (edessa && x < kaula)) {
			discard;
		}
		vec3 s = vari * 0.86;
		if (abs(x - 0.012) < 0.004 && edessa) {
			s *= 0.6;  // vetoketjuläppä
		}
		if (abs(y - 0.035) < 0.004 || abs(ylos - 0.62) < 0.009 || ylos > 0.99 || y < -0.015) {
			s *= 0.72;  // saumat, kaulus ja helma
		}
		ALBEDO = s;
		ROUGHNESS = 0.95;
	} else {
	if (y < 0.0 || ylos > 1.0 || x > reuna || (edessa && x < max(kaula, 0.009)) || (!edessa && ylos > 0.93 && x < 0.07)) {
		discard;
	}
	vec3 c = vari;
	float rivi = fract(y / 0.048);
	if (ylos < 0.74 && rivi < 0.5) {
		c = nauha;
		if (fract(UV.x / 0.038) < 0.09) {
			c *= 0.55;  // tikkaukset
		}
	}
	if (edessa && ylos > 0.76 && x > kaula + 0.015) {
		c = x < kaula + 0.075 ? vec3(0.055, 0.062, 0.07) : vari;  // harmaat olkalaput
	}
	if (x > reuna - 0.012 || (edessa && x < kaula + 0.012) || y < 0.016) {
		c = nauha * 0.75;  // kanttaus
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
	}
}
"""

static var _mat: ShaderMaterial
static var _verkot := {}  # takin verkko -> [liivin verkko, pintapisteet]


static func pue(ch: Node3D, sirpale := false) -> void:
	var sk: Skeleton3D = ch.skeleton
	var takki: MeshInstance3D = null
	var osat: Dictionary = Mpfb.meshes(sk)
	for n: String in osat:
		if n.begins_with("Shirt"):
			takki = osat[n]
	if takki == null:
		return
	var lepo := func(luu: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(luu)).origin
	var vyo: float = (lepo.call("spine_01") as Vector3).y - 0.03
	var ylin: float = (lepo.call("neck_01") as Vector3).y + 0.005
	var eteen := signf((lepo.call("ball_l") as Vector3).z - (lepo.call("foot_l") as Vector3).z)
	var oikea := signf((lepo.call("upperarm_r") as Vector3).x)
	var keski: float = (lepo.call("spine_02") as Vector3).z
	if not _verkot.has(takki.mesh):
		_verkot[takki.mesh] = _leikkaa(takki.mesh, vyo, ylin, eteen, keski)
	if _mat == null:
		var s := Shader.new()
		s.code = VARJOSTIN
		_mat = ShaderMaterial.new()
		_mat.shader = s
		_mat.set_shader_parameter("vari", VARI)
		_mat.set_shader_parameter("nauha", NAUHA)
		_mat.set_shader_parameter("paksuus", 0.012)
	var mi := MeshInstance3D.new()
	mi.name = "Liivi"
	mi.mesh = _verkot[takki.mesh][0]
	mi.skin = takki.skin
	mi.transform = takki.transform
	mi.material_override = _mat
	mi.set_instance_shader_parameter("korkeus", ylin - vyo)
	mi.set_instance_shader_parameter("sirpale", 1.0 if sirpale else 0.0)
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)
	if sirpale:
		return
	_taskut(ch, _verkot[takki.mesh][1], vyo, ylin - vyo, eteen, oikea)


## Takin kolmiot vyötäröltä kaulaan (ei hihoja), pinnasta irti nostettuina. Palauttaa [verkko, lepoasennon pisteet].
static func _leikkaa(lahde: Mesh, vyo: float, ylin: float, eteen: float, keski: float) -> Array:
	var a := lahde.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var luut: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var painot: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var uusi := v.duplicate()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	uv.resize(v.size())
	uv2.resize(v.size())
	var pinta := PackedVector3Array()
	for i in v.size():
		uusi[i] = v[i] + n[i] * IRTI
		uv[i] = Vector2(v[i].x, v[i].y - vyo)
		uv2[i] = Vector2((v[i].z - keski) * eteen, 0)
		if absf(v[i].x) < 0.22 and v[i].y > vyo - 0.05 and v[i].y < ylin + 0.05:
			pinta.append(uusi[i])
	var valitut := PackedInt32Array()
	for t in range(0, ind.size(), 3):
		var mukana := true
		for k in 3:
			var p := v[ind[t + k]]
			mukana = mukana and absf(p.x) < 0.27 and p.y > vyo - 0.06 and p.y < ylin + 0.05
		if mukana:
			for k in 3:
				valitut.append(ind[t + k])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = uusi
	b[Mesh.ARRAY_NORMAL] = n
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_TEX_UV2] = uv2
	b[Mesh.ARRAY_BONES] = luut
	b[Mesh.ARRAY_WEIGHTS] = painot
	b[Mesh.ARRAY_INDEX] = valitut
	var am := ArrayMesh.new()
	var liput := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if luut.size() == v.size() * 8 else 0
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, liput)
	return [am, pinta]


## Liivin etu- (suunta 1) tai takapinnan syvyys kohdassa (x, y).
static func _syvyys(pinta: PackedVector3Array, x: float, y: float, eteen: float) -> float:
	var paras := -INF
	var sade := 0.04
	while paras == -INF and sade < 0.2:
		for p in pinta:
			if absf(p.x - x) < sade and absf(p.y - y) < sade:
				paras = maxf(paras, p.z * eteen)
		sade += 0.03
	return paras * eteen


static func _taskut(ch: Node3D, pinta: PackedVector3Array, vyo: float, h: float, eteen: float, oikea: float) -> void:
	# [x (+ = kantajan oikea), korkeus vyötäröltä, leveys, korkeus, paksuus, nauharivejä (0 = lipastasku soljella)]
	for t: Array in [[-0.055, 0.075, 0.078, 0.17, 0.055, 0], [-0.138, 0.075, 0.078, 0.17, 0.055, 0], [0.085, 0.085, 0.105, 0.18, 0.062, 4],
			[0.172, 0.05, 0.06, 0.1, 0.06, 1], [0.084, h * 0.62, 0.07, 0.105, 0.032, 0]]:
		var n := Node3D.new()
		var w: float = t[2]
		var k: float = t[3]
		var d: float = t[4]
		var kangas := VARI.lightened(0.08)
		# Pehmeä säkki: ydin, pyöristetyt pystyreunat ja kupera yläosa.
		B.mesh(n, B.boxm(Vector3(w - d * 0.5, k, d)), Vector3(0, 0, -d * 0.5), kangas)
		B.mesh(n, B.boxm(Vector3(w, k, d * 0.55)), Vector3(0, 0, -d * 0.3), kangas)
		for sx: float in [-1.0, 1.0]:
			B.mesh(n, B.cyl(d * 0.25, d * 0.25, k, 10), Vector3(sx * (w * 0.5 - d * 0.25), 0, -d * 0.75), kangas)
		B.mesh(n, B.cyl(d * 0.5, d * 0.5, w, 14), Vector3(0, k * 0.5, -d * 0.5), kangas.lightened(0.04), Vector3(0, 0, 90))
		if int(t[5]) > 0:
			for i in int(t[5]):
				B.mesh(n, B.boxm(Vector3(w - 0.006, 0.02, 0.005)), Vector3(0, k * (0.36 - i * 0.24), -d), NAUHA)
		else:
			B.mesh(n, B.boxm(Vector3(w + 0.003, k * 0.42, 0.006)), Vector3(0, k * 0.3, -d - 0.001), kangas.lightened(0.05))  # läppä
			B.mesh(n, B.boxm(Vector3(w + 0.004, k * 0.17, 0.005)), Vector3(0, -k * 0.38, -d), NAUHA)
			B.mesh(n, B.boxm(Vector3(0.014, k * 0.5, 0.005)), Vector3(0, k * 0.1, -d - 0.005), NAUHA)
			B.mesh(n, B.boxm(Vector3(0.026, 0.034, 0.009)), Vector3(0, -k * 0.16, -d - 0.006), Color(0.47, 0.44, 0.31))
			B.mesh(n, B.boxm(Vector3(0.014, 0.02, 0.0095)), Vector3(0, -k * 0.16, -d - 0.0065), NAUHA)
		B.merge(n)
		var x: float = t[0] * oikea
		var y: float = vyo + t[1]
		_kiinnita(ch, n, "spine_01" if t[1] < 0.2 else "spine_03", Vector3(x, y, _syvyys(pinta, x, y, eteen)), eteen)
	for i in 4:  # keskisulun soljet
		var y := vyo + h * (0.1 + i * 0.17)
		var n := Node3D.new()
		B.mesh(n, B.boxm(Vector3(0.042, 0.022, 0.012)), Vector3(0, 0, -0.004), SOLKI)
		B.mesh(n, B.boxm(Vector3(0.075, 0.014, 0.005)), Vector3.ZERO, NAUHA)
		B.merge(n)
		_kiinnita(ch, n, "spine_01" if i < 2 else "spine_02", Vector3(0, y, _syvyys(pinta, 0.02 * oikea, y, eteen)), eteen)


## Pala luuhun lepoasennon kohtaan p (luuston avaruus); palan -Z osoittaa eteen.
static func _kiinnita(ch: Node3D, n: Node3D, luu: String, p: Vector3, eteen: float) -> void:
	var sk: Skeleton3D = ch.skeleton
	var ba := BoneAttachment3D.new()
	ba.bone_name = luu
	sk.add_child(ba)
	var kanta := Basis(Vector3.UP, PI if eteen > 0.0 else 0.0)
	var mitta: float = 1.0 / (ch.model.transform * sk.transform).basis.get_scale().y
	n.transform = sk.get_bone_global_rest(sk.find_bone(luu)).affine_inverse() * Transform3D(kanta.scaled(Vector3.ONE * mitta), p)
	ba.add_child(n)
