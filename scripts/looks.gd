extends RefCounted
## Hahmojen ulkonäöt character.gd:lle: tässä pelissä kaikki ovat reserviläisiä M91-maastopuvussa alusta asti, ja
## asusteina on vain armeijan varusteet (kypärä, kuulosuojaimet, kiikari). Maastopuvun kuvio on yksi jaettu tekstuuri ja materiaali kaikille (camo_material).

const Lukko := preload("res://scripts/lukko.gd")
const Character := preload("res://scripts/character.gd")
const MpfbRig := preload("res://scripts/mpfb_rig.gd")

const PLAYER_HAIR := Color(0.82, 0.66, 0.4)
## M91-maastopuvun värit: vaalea ja tumma vihreä, ruskea ja musta täplä.
const M91 := [Color(0.5, 0.55, 0.34), Color(0.33, 0.41, 0.22), Color(0.17, 0.24, 0.13), Color(0.33, 0.25, 0.15),
	Color(0.07, 0.08, 0.06)]
## Maastokuvion tekstuurin koko. Kuvio on suurilaikkuinen, joten 512 riittää (läiskä on noin 20 kuvapistettä);
## paistaminen on GDScriptiä ja maksaa kerran käynnistyksessä: 1024 vei 344 ms, 512 vie 86 ms.
const CAMO_PX := 512

const SKULL_REF := Vector3(0, 0.088, -0.01)  # vertailumallin kallon keskipiste: asusteiden kiinteät offsetit
const SKULL_MALE := Vector3(0, 0.1, -0.014)  # miehen MPFB-kallon keskipiste pituudella 1,8 (skull_fit)

static var _cap_cache := {}


static func make(parent: Node3D, look: Dictionary) -> Node3D:
	var c := Character.new()
	parent.add_child(c)
	c.setup(look)
	return c


# --- Maastopuku ------------------------------------------------------------------------------------------------

static var _camo_mat: ShaderMaterial
static var _kypara_mat: StandardMaterial3D
const RYPYT := "res://assets/maasto/kangas_normaali.webp"


## Kypärän kangassuojus: sama kuvio kuin puvussa, kireämpi pinta.
static func kypara_material() -> StandardMaterial3D:
	if _kypara_mat == null:
		_kypara_mat = StandardMaterial3D.new()
		_kypara_mat.albedo_texture = camo_texture()
		_kypara_mat.albedo_color = Color(0.70, 0.66, 0.60)
		_kypara_mat.uv1_scale = Vector3(0.8, 0.9, 1)
		_kypara_mat.normal_enabled = true
		_kypara_mat.normal_texture = load(RYPYT)
		_kypara_mat.normal_scale = 0.25
		_kypara_mat.roughness = 0.9
		_kypara_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _kypara_mat
static var _camo_tex: Texture2D
const CAMO_PNG := "res://assets/characters/maastokuvio.png"  # valmiiksi paistettu (tools/tee_maastokuvio.gd)


## Kaikkien maastopukujen yhteinen materiaali: kuvio on paistettu kerran tekstuuriksi (camo_texture), joten
## varjostin on tavallinen kangasvarjostin eikä kuvion kohinaa lasketa uudelleen jokaiselle kuvapisteelle
## (ennen: neljä fbm-kutsua = 12 kohinanäytettä per kuvapiste, jokaisella hahmolla oma materiaali).
static func camo_material() -> ShaderMaterial:
	if _camo_mat != null:
		return _camo_mat
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/mpfb_cloth.gdshader")
	m.set_shader_parameter("color", Color(0.72, 0.68, 0.62))  # pesty ja haalistunut puuvilla, ei neonvihreä
	m.set_shader_parameter("rough", 0.9)
	m.set_shader_parameter("tex", camo_texture())
	m.set_shader_parameter("rypyt", load(RYPYT))
	m.set_shader_parameter("tex_scale", 1.0)  # kuvio kerran kankaan UV-alueella (läiskän koko kuten M91:ssä)
	_camo_mat = m
	return m


## Harjoituksen johtajan oranssi huomiotakki: sama kangasvarjostin kuin maastopuvulla, mutta yksivärinen
## huomio-oranssi ilman maastokuviota ja hihoissa heijastinnauha. Jaettu materiaali kuten camo_material, ei
## hahmokohtaista kangasta.
static var _takki_mat: ShaderMaterial


static func huomiotakki_material() -> ShaderMaterial:
	if _takki_mat != null:
		return _takki_mat
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/mpfb_cloth.gdshader")
	m.set_shader_parameter("rypyt", load(RYPYT))
	m.set_shader_parameter("color", Color(0.90, 0.33, 0.05))
	m.set_shader_parameter("stripe_color", Color(0.93, 0.94, 0.92))
	m.set_shader_parameter("stripes", 1.0)  # heijastinnauha hihan ympäri
	m.set_shader_parameter("triple", 0.0)  # yksi leveä nauha, ei kolmea kapeaa
	m.set_shader_parameter("rough", 0.78)
	m.set_shader_parameter("tex_scale", 0.0)  # ei kuviokangasta
	_takki_mat = m
	return _takki_mat


## M91-tyylinen maastokuvio (kurkkusalaatti) tekstuurina: vaalea- ja tummanvihreät ja ruskeat läiskät ja pienet
## mustat täplät arvokohinasta. Saumaton (toistuva kohina), mipmapit mukana: kaukana hahmo ei kimmellä.
static func camo_texture() -> Texture2D:
	if _camo_tex != null:
		return _camo_tex
	if ResourceLoader.exists(CAMO_PNG):  # valmis kuva: paistaminen GDScriptillä vei ~90 ms käynnistyksessä
		_camo_tex = load(CAMO_PNG)
		return _camo_tex
	_camo_tex = ImageTexture.create_from_image(bake_camo())
	return _camo_tex


## Paistaa kuvion (tools/tee_maastokuvio.gd tallentaa sen CAMO_PNG:ksi; peli käyttää valmista kuvaa).
static func bake_camo() -> Image:
	var n := CAMO_PX
	var img := Image.create_empty(n, n, true, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 3
	noise.frequency = 0.9 / float(n) * 26.0
	var fine := FastNoiseLite.new()
	fine.noise_type = FastNoiseLite.TYPE_VALUE
	fine.frequency = 4.0 / float(n) * 26.0
	# Kolme läiskäkerrosta eri kohdilta kohinaa (siirto = eri kuvio) ja päälle pienet mustat täplät.
	for y in n:
		for x in n:
			var c: Color = M91[0]
			if noise.get_noise_2d(x + 311.0, y + 111.0) > 0.04:
				c = M91[1]
			if noise.get_noise_2d(x * 1.3 + 941.0, y * 1.3 + 411.0) > 0.2:
				c = M91[2]
			if noise.get_noise_2d(x * 1.1 + 1777.0, y * 1.1 + 777.0) > 0.28:
				c = M91[3]
			if fine.get_noise_2d(x, y) > 0.72:
				c = M91[4]
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return img


# --- Asusteiden kiinnitys päähän -------------------------------------------------------------------------------

static func _head_rest_raw(c: Node3D) -> Transform3D:
	var sk: Skeleton3D = c.skeleton
	var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
	var kind: String = c.get("_mpfb_kind") if c.get("_mpfb_kind") != null else ""
	if kind != "":
		rest.origin += MpfbRig.attach_shift(sk, "Head", kind)
	return rest


static func cap_delta(c: Node3D) -> Vector3:
	return (skull_fit(c).center as Vector3) - SKULL_MALE


## Kallon keskipiste ja puoliakselit attach-avaruudessa (ks. skull_dims): levein kohta syvyyssuunnassa.
static func skull_fit(c: Node3D) -> Dictionary:
	var d := skull_dims(c)
	var best: Dictionary = {}
	var hw := 0.0
	for r: Dictionary in (d.rows as Array).slice(0, 5):  # vain kallon yläosa (10 cm laesta): alempana nenä ja kulmat
		hw = maxf(hw, r.half)
		if best.is_empty() or (r.back - r.front) > (best.back - best.front):
			best = r
	var rz: float = (best.back - best.front) * 0.5
	# Keskipisteen korkeus laesta puolikorkeuden verran (pää on syvyyttään hieman matalampi laesta leveimpään kohtaan).
	return {"center": Vector3(0.0, float(d.top) - rz * 0.96, (best.back + best.front) * 0.5), "r": Vector3(hw, rz * 0.96, rz),
		"top": d.top}


## Päähine, joka on mitoitettu vertailumallin kallolle (SKULL_REF, mitat pääluun lepopaikasta kerrottuna hahmon
## mittakaavalla k = pituus / 1,8): siirretään hahmon oman kallon keskipisteen mukaan, jottei kypärä jää otsalle.
static func attach_head(c: Node3D, node: Node3D, offset: Vector3, k := 1.0) -> Node3D:
	return c.attach("Head", node, (skull_fit(c).center as Vector3) + offset - SKULL_REF * k)


## Kallon mitat päähineiden sovitukseen, attach-avaruudessa (Character.attach("Head", n, offset): offset tässä
## kehyksessä, -Z eteen, hahmon mittakaavassa). Mitataan vartaloverkosta: laki (ylin piste), takaraivo, otsa ja
## puolileveys korkeudella y (laesta alaspäin). Tulos välimuistiin verkon ja mittakaavan mukaan.
static func skull_dims(c: Node3D) -> Dictionary:
	var sk: Skeleton3D = c.skeleton
	var body: MeshInstance3D = null
	for mi in sk.get_children():
		if mi is MeshInstance3D and (body == null or mi.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0)):
			body = mi
	var mb: Basis = (c.model.transform * sk.transform).basis
	var s: float = mb.get_scale().y
	var key := "dims/%s/%.3f" % [body.mesh.get_rid(), s]
	if Lukko.on(_cap_cache, key):
		return Lukko.hae(_cap_cache, key)
	var rest := _head_rest_raw(c)
	var pts: Array = []
	var top := -INF
	for v in (body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var q: Vector3 = mb * (v - rest.origin)
		if absf(q.x) < 0.14 * s and q.y > -0.05:
			pts.append(q)
			top = maxf(top, q.y)
	var out := {"top": top, "rows": []}
	for i in 8:
		var y0 := top - 0.02 * s * (i + 1)
		var zf := INF
		var zb := -INF
		var hw := 0.0
		for q: Vector3 in pts:
			if absf(q.y - y0) < 0.008 * s:
				zf = minf(zf, q.z)
				zb = maxf(zb, q.z)
				hw = maxf(hw, absf(q.x))
		if zf > zb:
			# Harva verkko: vyöllä ei pisteitä. Edellisen rivin mitat (tai tyypillinen kallo), ei INF/NaN.
			var prev: Dictionary = (out.rows as Array).back() if not (out.rows as Array).is_empty() \
				else {"front": -0.09 * s, "back": 0.09 * s, "half": 0.075 * s}
			zf = prev.front
			zb = prev.back
			hw = prev.half
		(out.rows as Array).append({"y": y0, "front": zf, "back": zb, "half": hw})
	Lukko.aseta(_cap_cache, key, out)
	return out


## Rintaan kiinnitetty esine (mitali) rinnan pinnalle hahmon asennon mukaan.
static func _align_chest(c: Node3D, chest: Node3D) -> void:
	if not is_instance_valid(c) or not is_instance_valid(chest):
		return
	var at: Vector3 = c.bone_position("spine_03") + Vector3(0, 0.08, -0.155)
	chest.global_transform = c.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.12), at)
	chest.visible = true
