extends RefCounted
## Staattiset apurit primitiivimuotojen rakentamiseen (heitin, maalit, hiekkasäkit, kyltit) sekä jaetut materiaalit.
## Samankokoinen laatikko, sylinteri tai pallo on yksi jaettu mesh ja sama väri yksi jaettu materiaali, joten
## lavastuksen tuhannet palat eivät tee tuhansia resursseja.
const Lukko := preload("res://scripts/lukko.gd")

static var _mats := {}
static var _diag := -1


## Diagnostiikkatulosteet vain testiajoissa: testit välittävät omat argumenttinsa (--lapipeli, --mittaa, --shot),
## tavallinen pelikäynnistys (godot ./) ei. Varoitukset ja oikeat viat tulostetaan aina.
static func diag() -> bool:
	if _diag < 0:
		_diag = 0 if OS.get_cmdline_user_args().is_empty() else 1
	return _diag == 1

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


## Varjostamaton väri (vilkkuvat valot ja hehkuvat pinnat): ei reagoi valaistukseen.
static func unshaded(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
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



## Yhdistää solmun alla olevat yksinkertaiset palat (PrimitiveMesh + jaettu värimateriaali) yhdeksi verkoksi,
## jossa väri on verteksivärinä: liikkumaton ryhmä (hiekkasäkkirengas, pöydät, vihollishahmo) piirtyy yhtenä
## kutsuna kymmenien sijaan. Palat, joilla on lapsia tai meta "pala" (pirstoutuvat osat), jätetään ennalleen.
## Palauttaa yhdistettyjen palojen määrän.
static func merge(root: Node3D) -> int:
	# Indeksoidut taulukot suoraan (kärki kerran, indeksit siirrettyinä): SurfaceTool kärki kerrallaan vei kymmeniä
	# millisekunteja pyöreillä paloilla (säkkirengas ~40 ms).
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var inds := PackedInt32Array()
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
		var base := verts.size()
		var n := vs.size()
		verts.resize(base + n)
		norms.resize(base + n)
		cols.resize(base + n)
		var col := m.albedo_color
		for i in n:
			verts[base + i] = xf * vs[i]
			norms[base + i] = (nb * ns[i]).normalized()
			cols[base + i] = col
		var ib := inds.size()
		inds.resize(ib + ind.size())
		for i in ind.size():
			inds[ib + i] = ind[i] + base
		merged.append(mi)
	if merged.is_empty():
		return 0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = inds
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var out := MeshInstance3D.new()
	out.mesh = am
	out.material_override = vcol_srgb_mat()
	root.add_child(out)
	for mi in merged:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	return merged.size()
