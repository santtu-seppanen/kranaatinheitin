extends RefCounted
## Tulenlieska heittimen suusta, kun kranaatti lähtee: kolme ristikkäistä tasoa putken suunnassa ja niillä kohinasta laskettu
## liekin kuva (vaalea ydin, oranssi reuna, repaleinen kärki). Verkko, kuva ja materiaali ovat kaikille lieskoille yhteiset.

const KESTO := 0.2  # s
const KUVA := Vector2i(64, 128)

static var _mesh: ArrayMesh
static var _mat: StandardMaterial3D


static func _liekkikuva() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 41
	n.frequency = 0.035
	n.fractal_octaves = 3
	var img := Image.create(KUVA.x, KUVA.y, true, Image.FORMAT_RGBA8)
	for y in KUVA.y:
		var u := 1.0 - (y + 0.5) / KUVA.y  # 0 suulla, 1 kärjessä
		var leveys := 0.16 + 0.62 * smoothstep(0.0, 0.38, u) * (1.0 - smoothstep(0.45, 1.05, u))
		for x in KUVA.x:
			var v := absf((x + 0.5) / KUVA.x * 2.0 - 1.0)
			var kohina := n.get_noise_2d(x * 1.6, y * 0.8)
			var t := 1.0 - v / leveys + kohina * (0.35 + 1.1 * u)  # teho: 1 akselilla, 0 reunalla
			t *= 1.0 - smoothstep(0.7, 1.0, u)
			var c := Color(0.85, 0.16, 0.02).lerp(Color(1.0, 0.55, 0.10), smoothstep(0.1, 0.4, t)).lerp(Color(1.0, 0.95, 0.72), smoothstep(0.4, 0.85, t))
			img.set_pixel(x, y, Color(c.r, c.g, c.b, smoothstep(0.0, 0.45, t)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Yksikköverkko: pituus 1 (+Y suusta poispäin), leveys 0,55.
static func _verkko() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := PI * i / 3.0
		var sivu := Vector3(cos(a), 0, sin(a)) * 0.275
		for q: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
			st.set_uv(q)
			st.add_vertex(sivu * (q.x * 2.0 - 1.0) + Vector3(0, 1.0 - q.y, 0))
	_mesh = st.commit()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_texture = _liekkikuva()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.disable_receive_shadows = true
	_mat.render_priority = 2  # savun edessä
	return _mesh


## Lieska suusta kohdassa p suuntaan d (yksikkövektori), pituus metreinä. Kasvaa nopeasti täyteen mittaan ja vetäytyy irti suusta.
static func tee(parent: Node3D, p: Vector3, d: Vector3, pituus: float, kesto := KESTO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _verkko()
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.UP).normalized()
	var kanta := Basis(x, d, x.cross(d)) * Basis(Vector3.UP, randf() * TAU)
	var aseta := func(k: float) -> void:
		var pit := pituus * smoothstep(-0.25, 0.3, k) * (1.0 - 0.55 * smoothstep(0.5, 1.0, k))
		var lev := pituus * (0.75 + 0.5 * k) * (1.0 - smoothstep(0.55, 1.0, k))
		mi.transform = Transform3D(kanta.scaled_local(Vector3(maxf(lev, 0.001), maxf(pit, 0.001), maxf(lev, 0.001))), p + d * pituus * 0.4 * k * k)
	aseta.call(0.0)
	var tw := mi.create_tween()
	tw.tween_method(aseta, 0.0, 1.0, kesto)
	tw.tween_callback(mi.queue_free)
