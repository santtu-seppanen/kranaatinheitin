extends Node
## Paistaa raskaan komppanian muiden heittimien miehistön ja kaluston verkoiksi (assets/characters/miehisto.res,
## MeshLibrary): peli ajaa oman miehistön latauksen ja laukauksen, ja sen hahmot tallennetaan komppania.gd RUUDUT-hetkillä
## yhdeksi verkoksi ilman luurankoa. Näin kahdeksan heitintä ja 40 miestä eivät tarvitse asennonlaskentaa.
## Ajo (kun hahmot, lataus tai raskas heitin muuttuvat): godot --headless --fixed-fps 20 res://tools/paista_miehisto.tscn

const Raskas := preload("res://scripts/raskas.gd")
const Komppania := preload("res://scripts/komppania.gd")
const Looks := preload("res://scripts/looks.gd")

const KORO := 500.0
const MIES_KOLMIOITA := 2200  # iho ja vaatteet
const VARUSTE_KOLMIOITA := 900  # kypärä ja muut jäykät varusteet harvennetaan erikseen, muuten ne katoaisivat vaatteiden alta
const KALUSTO_KOLMIOITA := 3000
const MIEHET := ["suuntaaja", "apusuuntaaja", "lataaja", "ammusmies", "johtaja"]
const POIS := ["eyelashes", "eyebrow", "short"]

var g: Node
var _kuvat := {}


func _ready() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 12:
		await get_tree().process_frame
	g = m.get("game")
	g.valitse_taso("raskas")
	g.valitse_menetelma("suora")
	g.choose("johtaja")
	if g.phase == "pystytys":
		g._pystytys_valmis()
	g.phase = "ammunta"
	g.tube_e = KORO
	for i in 60:
		await get_tree().process_frame
	var lib := MeshLibrary.new()
	_lisaa(lib, 0, "heitin", _tiivista([_kokoa(g._parts["vastin"]), _kokoa(g._parts["putki"]), _kokoa(g._parts["tuki"])], KALUSTO_KOLMIOITA))
	for q: Array in [["alusta", Raskas.alusta()], ["auto", Raskas.auto()]]:
		add_child(q[1])
		_lisaa(lib, lib.get_item_list().size(), q[0], _tiivista([_kokoa(q[1])], KALUSTO_KOLMIOITA))
	g._sarja_id += 1
	g._rounds = 3
	g._series = []
	var t := 0.0
	for i in Komppania.RUUDUT.size():
		var raja: float = Komppania.RUUDUT[i]
		if i == 1:
			g._load_and_fire(false, g._sarja_id)
		while t < raja - 0.01:
			await get_tree().process_frame
			t += 0.05
		var osat: Array = []
		for r: String in MIEHET:
			osat.append(_harvenna(_kokoa(g._people[r], 1), MIES_KOLMIOITA))
			osat.append(_harvenna(_kokoa(g._people[r], 2), VARUSTE_KOLMIOITA))
		if g._held != null:
			osat.append(_kokoa(g._held))
		_lisaa(lib, lib.get_item_list().size(), "miehet_%d" % i, _tiivista(osat, 0))
	print("tallennus: ", ResourceSaver.save(lib, Komppania.TIEDOSTO, ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()


func _lisaa(lib: MeshLibrary, id: int, nimi: String, m: Mesh) -> void:
	lib.create_item(id)
	lib.set_item_name(id, nimi)
	lib.set_item_mesh(id, m)
	print(nimi, " kolmioita ", m.surface_get_array_index_len(0) / 3, " ", m.get_aabb())


## Solmun näkyvät verkot maailman avaruudessa: [kärjet, normaalit, värit, UV, indeksit]. Tekstuurin väri tulee
## kärkiväriksi, paitsi maastokuvio, joka jää tekstuuriksi (alfa 0, shaders/miehisto.gdshader).
## osat: 0 = kaikki, 1 = luurangon mukana taipuvat, 2 = jäykät.
func _kokoa(juuri: Node3D, osat := 0) -> Array:
	var ulos := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	var solmut: Array = juuri.find_children("*", "MeshInstance3D", true, false)
	if juuri is MeshInstance3D:
		solmut.append(juuri)
	for mi: MeshInstance3D in solmut:
		if not mi.is_visible_in_tree() or mi.mesh == null or POIS.any(func(s: String) -> bool: return s in String(mi.name)):
			continue
		if osat == 1 and mi.skin == null or osat == 2 and mi.skin != null:
			continue
		for pinta in mi.mesh.get_surface_count():
			_pinta(ulos, mi, pinta)
	return ulos


func _pinta(ulos: Array, mi: MeshInstance3D, pinta: int) -> void:
	var lepo: Array = mi.mesh.surface_get_arrays(pinta)
	if lepo.is_empty() or lepo[Mesh.ARRAY_VERTEX] == null or lepo[Mesh.ARRAY_NORMAL] == null:
		print("ohitettu: ", mi.get_path(), " ", mi.mesh, " ", lepo.size())
		return
	var vs: PackedVector3Array = lepo[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = lepo[Mesh.ARRAY_NORMAL]
	var vl := vs.duplicate()
	var xf := mi.global_transform
	if mi.skin != null:
		var sk := mi.get_parent() as Skeleton3D
		xf = sk.global_transform
		_nahka(mi, sk, lepo, vs, ns)
	var cs := _varit(mi, pinta, lepo)
	var mat := mi.get_active_material(pinta)
	var uvt: Variant = lepo[Mesh.ARRAY_TEX_UV]
	var skaala := Vector2(mat.uv1_scale.x, mat.uv1_scale.y) if mat is StandardMaterial3D else Vector2.ONE
	# Kaksipuolisena piirretty kypärä on tehty sisäpinta ulospäin: käännetään, koska tämä verkko on yksipuolinen.
	var nurin: bool = mat is StandardMaterial3D and mat.cull_mode == BaseMaterial3D.CULL_DISABLED
	var nb := xf.basis.inverse().transposed()
	var iho := mi.skin != null and mi.name == "Body"
	var uusi := PackedInt32Array()
	uusi.resize(vs.size())
	uusi.fill(-1)
	var ix: PackedInt32Array = lepo[Mesh.ARRAY_INDEX] if lepo[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
	for t in range(0, ix.size(), 3):
		if iho and range(3).any(func(q: int) -> bool: return vl[ix[t + q]].y < 1.44 and absf(vl[ix[t + q]].x) < 0.60):
			continue  # vaatteiden alla
		for q: int in ([0, 2, 1] if nurin else [0, 1, 2]):
			var k := ix[t + q]
			if uusi[k] < 0:
				uusi[k] = ulos[0].size()
				var n := (nb * ns[k]).normalized() * (-1.0 if nurin else 1.0)
				ulos[0].append(xf * vs[k])
				ulos[1].append(n)
				var v := cs[k] * lerpf(0.62, 1.0, smoothstep(-0.9, 0.35, n.y))  # alapinnat varjossa
				v.a = cs[k].a
				ulos[2].append(v)
				ulos[3].append((uvt[k] as Vector2) * skaala if uvt != null else Vector2.ZERO)
			ulos[4].append(uusi[k])


func _varit(mi: MeshInstance3D, pinta: int, lepo: Array) -> PackedColorArray:
	var n: int = lepo[Mesh.ARRAY_VERTEX].size()
	var cs := PackedColorArray()
	cs.resize(n)
	cs.fill(Color.WHITE)
	var mat := mi.get_active_material(pinta)
	var vari := Color.WHITE
	var valmis := false  # kärkiväri sellaisenaan
	var tx: Texture2D = null
	if mat is StandardMaterial3D:
		vari = mat.albedo_color
		tx = mat.albedo_texture
		if mat.vertex_color_use_as_albedo and lepo[Mesh.ARRAY_COLOR] != null:
			cs = (lepo[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
			valmis = true
	elif mat is ShaderMaterial:
		var c: Variant = mat.get_shader_parameter("color")
		if c == null:
			c = mat.get_shader_parameter("vari")  # liivi
		vari = c if c is Color else Color(c.x, c.y, c.z).linear_to_srgb()
		var x: Variant = mat.get_shader_parameter("tex")
		tx = x if x is Texture2D else null
	var kuvio := tx != null and tx.resource_path == Looks.CAMO_PNG
	var kuva := _kuva(tx) if not kuvio else null
	for k in n:
		if kuva != null and lepo[Mesh.ARRAY_TEX_UV] != null:
			var uv: Vector2 = lepo[Mesh.ARRAY_TEX_UV][k]
			cs[k] *= kuva.get_pixel(int(fposmod(uv.x, 1.0) * (kuva.get_width() - 1)), int(fposmod(uv.y, 1.0) * (kuva.get_height() - 1)))
		cs[k] *= vari
		cs[k].a = 0.0 if kuvio else 1.0 if valmis else 0.75
	return cs


func _kuva(tx: Texture2D) -> Image:
	if tx == null:
		return null
	if not _kuvat.has(tx):
		var k: Image = tx.get_image() if tx.resource_path == "" else Image.load_from_file(tx.resource_path)  # --headless ei lue kuvaa tekstuurista
		print("kuva ", tx.resource_path, " ", k)
		if k.is_compressed():
			k.decompress()
		_kuvat[tx] = k
	return _kuvat[tx]


func _nahka(mi: MeshInstance3D, sk: Skeleton3D, lepo: Array, vs: PackedVector3Array, ns: PackedVector3Array) -> void:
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
				var x := mat[luut[k * per + q]]
				p += (x * vs[k]) * w
				n += (x.basis * ns[k]) * w
		vs[k] = p
		ns[k] = n.normalized()


func _taulukot(o: Array) -> Array:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = o[0]
	arr[Mesh.ARRAY_NORMAL] = o[1]
	arr[Mesh.ARRAY_COLOR] = o[2]
	arr[Mesh.ARRAY_TEX_UV] = o[3]
	arr[Mesh.ARRAY_INDEX] = o[4]
	return arr


func _harvenna(o: Array, kolmioita: int) -> Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, _taulukot(o))
	im.generate_lods(60.0, 0.0, [])
	var ix: PackedInt32Array = o[4]
	for l in im.get_surface_lod_count(0):
		var ehdokas := im.get_surface_lod_indices(0, l)
		if ehdokas.size() / 3 >= kolmioita * 0.6:
			ix = ehdokas
	var uusi := {}
	var ulos := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	for k in ix:
		if not uusi.has(k):
			uusi[k] = ulos[0].size()
			for q in 4:
				ulos[q].append(o[q][k])
		ulos[4].append(uusi[k])
	return ulos


## Palat yhdeksi verkoksi, jossa on valmiina kaukotasot (LOD).
func _tiivista(palat: Array, kolmioita: int) -> Mesh:
	var o := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	for p: Array in palat:
		var alku: int = o[0].size()
		for q in 4:
			o[q].append_array(p[q])
		for k: int in p[4]:
			o[4].append(k + alku)
	if kolmioita > 0:
		o = _harvenna(o, kolmioita)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, _taulukot(o))
	im.generate_lods(60.0, 0.0, [])
	return im.get_mesh()
