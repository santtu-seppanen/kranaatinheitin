extends RefCounted
## Staattiset apurit primitiivimuotojen rakentamiseen (heitin, maalit, hiekkasäkit, kyltit) sekä jaetut materiaalit.
## Samankokoinen laatikko, sylinteri tai pallo on yksi jaettu mesh ja sama väri yksi jaettu materiaali, joten
## lavastuksen tuhannet palat eivät tee tuhansia resursseja.
const Lukko := preload("res://scripts/lukko.gd")

static var _mats := {}
static var _fonts := {}
static var _diag := -1


## Diagnostiikkatulosteet vain testiajoissa: testit välittävät omat argumenttinsa (--lapipeli, --mittaa, --shot),
## tavallinen pelikäynnistys (godot ./) ei. Varoitukset ja oikeat viat tulostetaan aina.
static func diag() -> bool:
	if _diag < 0:
		_diag = 0 if OS.get_cmdline_user_args().is_empty() else 1
	return _diag == 1

## Järjestelmäfontti välimuistista: jokainen SystemFont lataa fonttitiedoston ja rasteroi kirjaimet omaan atlakseensa,
## joten kyltti kohden uusi fontti vei satoja megatavuja.
static func sys_font(names: PackedStringArray, weight := 400) -> SystemFont:
	var key := "%s/%d" % [",".join(names), weight]
	if not Lukko.on(_fonts, key):
		var f := SystemFont.new()
		f.font_names = names
		f.font_weight = weight
		Lukko.aseta(_fonts, key, f)
	return Lukko.hae(_fonts, key)

## Värin mukaan jaettu materiaali (ei saa muokata: kopioi ensin). Heikko viittaus kuten primitiiveissä: satunnaiset
## värit eivät jää muistiin, kun niitä käyttävät solmut vapautuvat.
static var _color_mats := {}  # väri -> WeakRef(StandardMaterial3D)
static var _color_added := 0


static func mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	var m: StandardMaterial3D = Lukko.hae_heikko(_color_mats, key)
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		_color_added += 1
		Lukko.aseta_heikko(_color_mats, key, m, _color_added % 2048 == 0)
	return m


## Materiaali, joka käyttää verteksiväriä (yhdistetyt meshit, MultiMeshit).

## Materiaali, joka käyttää verteksiväriä (yhdistetyt meshit, MultiMeshit).
static func vcol_mat() -> StandardMaterial3D:
	if not Lukko.on(_mats, "vcol"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.85
		Lukko.aseta(_mats, "vcol", m)
	return Lukko.hae(_mats, "vcol")


## Verteksiväri sRGB:nä (kuten mat(color):n väri): yhdistetyt koristeet näyttävät samalta kuin erillisinä.

## Verteksiväri sRGB:nä (kuten mat(color):n väri): yhdistetyt koristeet näyttävät samalta kuin erillisinä.
static func vcol_srgb_mat() -> StandardMaterial3D:
	if not Lukko.on(_mats, "vcol_srgb"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.85
		Lukko.aseta(_mats, "vcol_srgb", m)
	return Lukko.hae(_mats, "vcol_srgb")



## Primitiivimeshit jaetaan: samankokoinen laatikko, sylinteri tai pallo on yksi resurssi (ennen jokainen kutsu
## teki oman meshinsä: kymmeniätuhansia resursseja ja omat verteksipuskurit). Palautettua meshiä ei saa muokata.
## Välimuisti pitää vain heikon viittauksen: mesh jaetaan niin kauan kuin jokin solmu käyttää sitä ja vapautuu
## sen jälkeen. Ennen satunnaisen kokoiset (junamatkan maisemapuut, lätäköt) jäivät tänne pysyvästi (muistivuoto).
static var _prims := {}  # avain -> WeakRef(PrimitiveMesh)
static var _prims_added := 0


static func _prim(key: String, make: Callable) -> PrimitiveMesh:
	var m: PrimitiveMesh = Lukko.hae_heikko(_prims, key)
	if m == null:
		m = make.call()
		_prims_added += 1
		Lukko.aseta_heikko(_prims, key, m, _prims_added % 4096 == 0)
	return m


static func boxm(size: Vector3) -> BoxMesh:
	return _prim("b%.3f,%.3f,%.3f" % [size.x, size.y, size.z], func() -> PrimitiveMesh:
		var b := BoxMesh.new()
		b.size = size
		return b)


static func cyl(top: float, bottom: float, height: float, segments := 12) -> CylinderMesh:
	return _prim("c%.4f,%.4f,%.3f,%d" % [top, bottom, height, segments], func() -> PrimitiveMesh:
		var c := CylinderMesh.new()
		c.top_radius = top
		c.bottom_radius = bottom
		c.height = height
		c.radial_segments = segments
		c.rings = 0
		return c)


static func sphere(radius: float, segments := 16) -> SphereMesh:
	return _prim("s%.4f,%d" % [radius, segments], func() -> PrimitiveMesh:
		var s := SphereMesh.new()
		s.radius = radius
		s.height = radius * 2.0
		s.radial_segments = segments
		s.rings = segments / 2
		return s)


static func capsule(radius: float, height: float) -> CapsuleMesh:
	return _prim("k%.4f,%.3f" % [radius, height], func() -> PrimitiveMesh:
		var c := CapsuleMesh.new()
		c.radius = radius
		c.height = height
		c.radial_segments = 12
		c.rings = 4
		return c)


static func mesh(parent: Node3D, m: Mesh, pos: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(color)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


## Sylinteri kahden pisteen välille (putket, pinnat).
static func tube(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mi := mesh(parent, cyl(radius, radius, a.distance_to(b), 6), (a + b) / 2.0, color)
	var dir := (b - a).normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) < 0.999:
		var axis := up.cross(dir).normalized()
		mi.basis = Basis(axis, up.angle_to(dir))
	return mi


## Laatikko, oletuksena törmäyksellä (StaticBody3D).

static func box_shape(size: Vector3, pos := Vector3.ZERO) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	return cs



static func sign_plate(parent: Node3D, text: String, bg: Color, fg: Color, height := 0.3, font := 44,
		border := Color.WHITE, typeface := "") -> Node3D:
	var plate := Node3D.new()
	parent.add_child(plate)
	var lines := text.split("\n")
	var sf: Font = ThemeDB.fallback_font
	if typeface != "":
		sf = sys_font(PackedStringArray([typeface, "Helvetica", "Arial", "Liberation Sans"]), 500)
	# Leveys fontin todellisesta tekstileveydestä (Label3D: 1 px = 0.005 m) + reunavarat.
	var text_w := 0.0
	for l in lines:
		text_w = maxf(text_w, sf.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, font).x * 0.005)
	var w := text_w + 0.22
	var h := maxf(height * lines.size(), sf.get_height(font) * 0.005 * lines.size() + 0.08)
	mesh(plate, boxm(Vector3(w + 0.06, h + 0.06, 0.02)), Vector3.ZERO, border)
	mesh(plate, boxm(Vector3(w, h, 0.03)), Vector3.ZERO, bg)
	for side in [0.0, PI]:
		var l := Label3D.new()
		l.text = text
		l.font_size = font
		l.pixel_size = 0.005
		l.modulate = fg
		l.outline_size = 0
		l.double_sided = false
		l.rotation.y = side
		l.position = Vector3(0, 0, 0.02 if side == 0.0 else -0.02)
		if typeface != "":
			l.font = sf
		plate.add_child(l)
	plate.set_meta("width", w + 0.06)
	plate.set_meta("height", h + 0.06)
	return plate




## Yhdistää solmun alla olevat yksinkertaiset palat (PrimitiveMesh + jaettu värimateriaali) yhdeksi verkoksi,
## jossa väri on verteksivärinä: liikkumaton ryhmä (hiekkasäkkirengas, kuorma-auto, pahvimaali) piirtyy yhtenä
## kutsuna kymmenien sijaan. Palat, joilla on lapsia tai meta "pala" (pirstoutuvat osat), jätetään ennalleen.
## Palauttaa yhdistettyjen palojen määrän.
static func merge(root: Node3D) -> int:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var merged: Array[MeshInstance3D] = []
	var inv := root.global_transform.affine_inverse() if root.is_inside_tree() else root.transform.affine_inverse()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		if m == null or not (mi.mesh is PrimitiveMesh) or mi.get_child_count() > 0 or not mi.visible or mi.has_meta("pala"):
			continue
		var xf: Transform3D = inv * (mi.global_transform if mi.is_inside_tree() else mi.transform)
		var arr: Array = (mi.mesh as PrimitiveMesh).get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var nb := xf.basis.inverse().transposed()
		var col := m.albedo_color
		for i in ind:
			st.set_color(col)
			st.set_normal((nb * ns[i]).normalized())
			st.add_vertex(xf * vs[i])
		merged.append(mi)
	if merged.is_empty():
		return 0
	var out := MeshInstance3D.new()
	out.mesh = st.commit()
	out.material_override = vcol_srgb_mat()
	root.add_child(out)
	for mi in merged:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	return merged.size()
