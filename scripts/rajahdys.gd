extends Node3D
## Räjähdys, palovana ja noki Normipäivä-pelin lennokintorjunnasta: tulipallo, savupatsas, kipinät ja maan pölyrengas
## (kranaatin iskemä, bensaroihu ja ajoneuvon tuho). Solmu poistuu itse. Materiaalit ja neliöt ovat jaettuja: uuden
## materiaalin luonti kesken pelin nykii selaimessa (docs/grafiikka.md, Sujuvuus).

const RAJAHDYKSEN_IKA := 9.0  # s: savu on haihtunut
const SAMMUTUS := 5.0  # s: viimeisten hiukkasten haihtuminen

static var _puffit: Array[ImageTexture] = []
static var _materiaalit := {}
static var _noet := {}
var _t := 0.0
var _koko := 1.0
var _maara := 1.0  # osuus hiukkasista
var _kesto := RAJAHDYKSEN_IKA
var _jatkuva := false  # vana: kesto päättyy sammutukseen eikä poistoon


static func _uusi(isa: Node3D, koko: float) -> Node3D:
	var r: Node3D = load("res://scripts/rajahdys.gd").new()
	r._koko = koko
	isa.add_child(r)
	return r


## Räjähdys maassa. paikka isän koordinaateissa, maara = osuus hiukkasista (monta räjähdystä peräkkäin), tuuli kuljettaa savua.
static func rajayta(isa: Node3D, paikka: Vector3, koko := 1.0, maara := 1.0, tuuli := Vector3.ZERO) -> Node3D:
	var r := _uusi(isa, koko)
	r.position = paikka
	r._maara = maara
	r._rakenna(tuuli)
	return r


## Heittimen suupurkaus kohdasta paikka suuntaan d: tulipatsas, kipinät, suihkuna lähtevä ja laajeneva savu sekä maasta pölähtävä
## rengas. korkeus = suun korkeus maasta. yleiskuva = kaukaa katsottuna: savu on tiiviimpi, yhtenäinen patsas, ja välähdys valaisee
## ympäristön. ika = laukauksesta jo kulunut aika (s): vain sen ikäinen savu ja pöly, ei enää tulta.
static func suupurkaus(isa: Node3D, paikka: Vector3, d: Vector3, koko: float, korkeus: float, tuuli := Vector3.ZERO, yleiskuva := false,
		ika := 0.0) -> void:
	var r := _uusi(isa, koko)
	r.position = paikka
	r._kesto = 5.0
	var polya: CPUParticles3D = r._hiukkaset(26, 1.9, 1.0, 2.0, 5.5, Color(0.9, 0.85, 0.8), _g([[0.0, Color(0.36, 0.29, 0.21, 0.0)],
		[0.08, Color(0.36, 0.29, 0.21, 0.55)], [1.0, Color(0.5, 0.45, 0.38, 0.0)]]), 2, 0.15)
	polya.position = Vector3(0, 0.25 * koko - korkeus, 0)
	polya.direction = Vector3.RIGHT
	polya.flatness = 1.0
	polya.emission_sphere_radius = 0.9 * koko
	polya.damping_min = 2.0 * koko
	polya.damping_max = 4.0 * koko
	polya.scale_amount_curve = _kasvu(0.5, 1.2, 2.0)
	var savu: CPUParticles3D = r._hiukkaset(80 if yleiskuva else 48, 3.4, 1.05 if yleiskuva else 0.62, 0.3 if yleiskuva else 2.0, 9.0 if yleiskuva else 11.0, Color(0.95, 0.92, 0.88), _g([[0.0, Color(0.9, 0.45, 0.15, 0.0)],
		[0.05, Color(0.8, 0.5, 0.3, 0.75)], [0.16, Color(0.5, 0.48, 0.46, 0.8)], [0.5, Color(0.62, 0.61, 0.6, 0.45)], [1.0, Color(0.7, 0.7, 0.7, 0.0)]]), 1, 0.35, 15.0)
	savu.damping_min = 4.5 * koko
	savu.damping_max = 7.0 * koko
	savu.gravity += tuuli * 0.4
	savu.scale_amount_curve = _kasvu(0.5, 1.1, 2.0) if yleiskuva else _kasvu(0.5, 1.5, 3.0)
	var tuli: CPUParticles3D = r._hiukkaset(40, 0.3, 0.5, 2.0, 11.0, Color(2.6, 1.9, 1.3), _g([[0.0, Color(1, 0.95, 0.7, 1)],
		[0.35, Color(1, 0.55, 0.12, 1)], [1.0, Color(0.45, 0.1, 0.02, 0)]]), 0, 0.0, 12.0)
	tuli.scale_amount_curve = _kasvu(0.5, 1.2, 0.9)
	var kipinat: CPUParticles3D = r._hiukkaset(30, 0.8, 0.045, 6.0, 20.0, Color(5.0, 2.8, 1.0), _g([[0.0, Color(1, 0.9, 0.6, 1)],
		[1.0, Color(0.9, 0.25, 0.05, 0)]]), 0, -9.0, 26.0, true)
	for p: CPUParticles3D in [savu, tuli, kipinat]:
		p.direction = d
		p.emission_sphere_radius = 0.1 * koko
	for p: CPUParticles3D in [polya, savu]:
		p.preprocess = ika
		p.emitting = true
	for p: CPUParticles3D in [tuli, kipinat]:
		p.emitting = ika == 0.0
	if yleiskuva and ika == 0.0:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.25)
		l.omni_range = 9.0 * koko
		l.light_energy = 9.0
		l.position = d * koko
		r.add_child(l)
		l.create_tween().tween_property(l, "light_energy", 0.0, 0.35).set_ease(Tween.EASE_IN)


## Palava moottori: liekki, kipinät ja musta savu, joka nousee ylös (kohde seisoo paikallaan). Sammuu keston jälkeen.
static func vana(isa: Node3D, paikka: Vector3, koko := 1.0, kesto := 90.0, tuuli := Vector3.ZERO) -> Node3D:
	var r := _uusi(isa, koko)
	r.position = paikka
	r._jatkuva = true
	r._kesto = kesto
	var savu: CPUParticles3D = r._hiukkaset(150, 3.6, 1.3, 2.4, 4.6, Color(0.9, 0.86, 0.82), _g([[0.0, Color(0.5, 0.2, 0.05, 0.0)],
		[0.05, Color(0.16, 0.1, 0.07, 0.9)], [0.3, Color(0.07, 0.065, 0.065, 0.85)], [1.0, Color(0.22, 0.22, 0.23, 0.0)]]), 1, 0.8, 14.0)
	savu.scale_amount_curve = _kasvu(0.45, 1.3, 2.7)
	savu.gravity += tuuli * 0.3
	var tuli: CPUParticles3D = r._hiukkaset(34, 0.42, 0.95, 0.5, 2.2, Color(2.4, 1.9, 1.5), _g([[0.0, Color(1, 0.9, 0.55, 1)],
		[0.4, Color(1, 0.5, 0.1, 1)], [1.0, Color(0.3, 0.06, 0.02, 0)]]), 0, 1.5)
	tuli.scale_amount_curve = _kasvu(0.7, 1.1, 0.5)
	var kip: CPUParticles3D = r._hiukkaset(26, 0.9, 0.07, 1.0, 5.0, Color(5.0, 2.8, 1.0), _g([[0.0, Color(1, 0.9, 0.6, 1)],
		[1.0, Color(0.9, 0.25, 0.05, 0)]]), 0, -5.0, 180.0, true)
	for p: CPUParticles3D in [savu, tuli, kip]:
		p.one_shot = false
		p.explosiveness = 0.0
		p.emission_sphere_radius = 0.12 * koko
		p.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 3.0
	l.omni_range = 9.0 * koko
	r.add_child(l)
	return r


## Palava puu: liekit ja savu rungon matkalta (isän paikallinen +Y, pituus m), myös maassa makaavasta latvasta. Nousu
## tulee painovoimasta, koska lähtönopeus kääntyisi kaatuvan rungon mukana.
static func puupalo(isa: Node3D, pituus: float, kesto := 30.0, tuuli := Vector3.ZERO) -> Node3D:
	var r := _uusi(isa, 1.0)
	r.position = Vector3(0, pituus * 0.5, 0)
	r._jatkuva = true
	r._kesto = kesto
	var savu: CPUParticles3D = r._hiukkaset(34, 3.4, 1.7, 0.1, 0.6, Color(0.9, 0.86, 0.82), _g([[0.0, Color(0.5, 0.2, 0.05, 0.0)],
		[0.08, Color(0.18, 0.13, 0.1, 0.6)], [0.35, Color(0.12, 0.115, 0.11, 0.6)], [1.0, Color(0.26, 0.26, 0.27, 0.0)]]), 1, 1.8)
	savu.scale_amount_curve = _kasvu(0.5, 1.2, 2.4)
	var tuli: CPUParticles3D = r._hiukkaset(46, 0.75, 1.25, 0.1, 0.7, Color(2.4, 1.9, 1.5), _g([[0.0, Color(1, 0.9, 0.55, 0)],
		[0.12, Color(1, 0.8, 0.4, 1)], [0.5, Color(1, 0.45, 0.08, 1)], [1.0, Color(0.3, 0.06, 0.02, 0)]]), 0, 5.0)
	tuli.scale_amount_curve = _kasvu(0.6, 1.1, 0.4)
	var kip: CPUParticles3D = r._hiukkaset(14, 1.8, 0.07, 0.3, 1.6, Color(5.0, 2.8, 1.0), _g([[0.0, Color(1, 0.9, 0.6, 1)],
		[1.0, Color(0.9, 0.25, 0.05, 0)]]), 0, 2.5, 180.0, true)
	for p: CPUParticles3D in [savu, tuli, kip]:
		p.one_shot = false
		p.explosiveness = 0.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.7, pituus * 0.42, 0.7)
		p.gravity += tuuli * 0.3
		p.emitting = true
	return r


## Hylyn savupatsas: musta savu nousee korkealle, juuri hehkuu.
static func savuta(isa: Node3D, paikka: Vector3, koko := 0.5, kesto := 90.0, tuuli := Vector3.ZERO) -> Node3D:
	var r := _uusi(isa, koko)
	r.position = paikka
	r._jatkuva = true
	r._kesto = kesto
	var p: CPUParticles3D = r._hiukkaset(40, 3.5, 1.5, 2.0, 3.6, Color(0.9, 0.85, 0.8), _g([[0.0, Color(0.7, 0.28, 0.06, 0.0)],
		[0.08, Color(0.35, 0.14, 0.05, 0.8)], [0.3, Color(0.08, 0.075, 0.07, 0.75)], [1.0, Color(0.2, 0.2, 0.2, 0.0)]]), 1, 0.7, 14.0)
	p.one_shot = false
	p.explosiveness = 0.0
	p.scale_amount_curve = _kasvu(0.5, 1.2, 2.6)
	p.gravity += tuuli * 0.3
	p.emitting = true
	return r


## Vana loppuu: uusia hiukkasia ei synny, ja solmu poistuu, kun vanhat ovat haihtuneet.
func sammuta() -> void:
	_jatkuva = false
	_t = 0.0
	_kesto = SAMMUTUS
	for c in get_children():
		if c is CPUParticles3D:
			(c as CPUParticles3D).emitting = false
		elif c is Light3D:
			(c as Light3D).visible = false


## Palanut kohde: noki kaikkien osien päälle.
static func nokea(root: Node3D, vahvuus := 0.8) -> void:
	if not _noet.has(vahvuus):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.025, 0.022, 0.02, vahvuus)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		_noet[vahvuus] = m
	for q: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		q.material_overlay = _noet[vahvuus]


func _process(delta: float) -> void:
	_t += delta
	if _t < _kesto:
		return
	if _jatkuva:
		sammuta()
	else:
		queue_free()


## Pilvimäinen hiutale: pyöreä reuna, jota kohina syö (ei tasainen pallo).
static func _puffi(i: int) -> ImageTexture:
	while _puffit.size() <= i:
		var n := FastNoiseLite.new()
		n.seed = 11 + _puffit.size() * 7
		n.frequency = 0.022
		n.fractal_octaves = 5
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
				var k := n.get_noise_2d(x, y) * 0.5 + 0.5
				var a := smoothstep(1.0, 0.35, d + (0.5 - k) * 0.9)
				if d > 0.98:
					a = 0.0
				var v := clampf(0.45 + k * 0.75 - (y / 128.0) * 0.25, 0.0, 1.0)
				im.set_pixel(x, y, Color(v, v, v, a))
		im.generate_mipmaps()
		_puffit.append(ImageTexture.create_from_image(im))
	return _puffit[i]


static func _materiaali(vari: Color, puffi: int, additio: bool) -> StandardMaterial3D:
	var avain := [vari, puffi, additio]
	if not _materiaalit.has(avain):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = _puffi(puffi)
		m.albedo_color = vari
		m.disable_fog = true
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.6
		if additio:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_materiaalit[avain] = m
	return _materiaalit[avain]


func _hiukkaset(maara: int, kesto: float, leveys: float, v0: float, v1: float, vari: Color, ramppi: Gradient, puffi := 0,
		painovoima := 0.0, levitys := 180.0, additio := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * leveys * _koko
	q.material = _materiaali(vari, puffi, additio)
	p.mesh = q
	p.emitting = false
	p.amount = maxi(1, int(maara * _maara))
	p.lifetime = kesto
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5 * _koko
	p.direction = Vector3.UP
	p.spread = levitys
	p.initial_velocity_min = v0 * _koko
	p.initial_velocity_max = v1 * _koko
	p.gravity = Vector3(0, painovoima, 0)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -50.0
	p.angular_velocity_max = 50.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.color_ramp = ramppi
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


static func _g(kohdat: Array) -> Gradient:
	var g := Gradient.new()
	var o := PackedFloat32Array()
	var c := PackedColorArray()
	for k: Array in kohdat:
		o.append(k[0])
		c.append(k[1])
	g.offsets = o
	g.colors = c
	return g


static func _kasvu(a: float, b: float, c: float) -> Curve:
	var k := Curve.new()
	k.max_value = 3.0
	k.add_point(Vector2(0, a))
	k.add_point(Vector2(0.25, b))
	k.add_point(Vector2(1, c))
	return k


func _rakenna(tuuli: Vector3) -> void:
	# Savu ensin (taakse), sitten tuli.
	var savu := _hiukkaset(46, 4.5, 3.4, 1.5, 6.5, Color(0.9, 0.85, 0.8), _g([[0.0, Color(0.5, 0.2, 0.06, 0.0)],
		[0.08, Color(0.32, 0.17, 0.1, 0.9)], [0.3, Color(0.11, 0.1, 0.1, 0.9)], [1.0, Color(0.2, 0.2, 0.21, 0.0)]]), 1, 1.6)
	savu.damping_min = 2.0
	savu.damping_max = 4.0
	savu.scale_amount_curve = _kasvu(0.5, 1.2, 2.3)
	savu.position.y = 1.0 * _koko
	savu.gravity += tuuli * 0.3
	var pilari := _hiukkaset(24, 5.0, 3.0, 5.0, 11.0, Color(0.9, 0.85, 0.8), _g([[0.0, Color(0.9, 0.35, 0.08, 0.0)],
		[0.06, Color(0.75, 0.28, 0.08, 1.0)], [0.25, Color(0.13, 0.11, 0.1, 0.95)], [1.0, Color(0.2, 0.2, 0.2, 0.0)]]), 2, 0.4, 16.0)
	pilari.damping_min = 2.0
	pilari.damping_max = 3.2
	pilari.scale_amount_curve = _kasvu(0.5, 1.2, 2.4)
	pilari.gravity += tuuli * 0.3
	var tuli := _hiukkaset(54, 1.35, 2.6, 3.0, 11.0, Color(2.1, 1.75, 1.5), _g([[0.0, Color(1.0, 0.92, 0.6, 1.0)],
		[0.16, Color(1.0, 0.62, 0.16, 1.0)], [0.45, Color(0.85, 0.24, 0.03, 0.95)], [0.75, Color(0.2, 0.05, 0.02, 0.6)],
		[1.0, Color(0.03, 0.02, 0.02, 0.0)]]), 0, 3.0)
	tuli.damping_min = 6.0
	tuli.damping_max = 11.0
	tuli.scale_amount_curve = _kasvu(0.35, 1.25, 1.7)
	tuli.position.y = 0.9 * _koko
	# Kipinät: nopeita, painovoima.
	var kip := _hiukkaset(130, 1.9, 0.09, 6.0, 21.0, Color(6.0, 3.4, 1.2), _g([[0.0, Color(1, 0.95, 0.7, 1)],
		[0.6, Color(1, 0.55, 0.15, 1)], [1.0, Color(0.8, 0.2, 0.05, 0)]]), 0, -12.0, 85.0, true)
	kip.damping_min = 0.5
	kip.damping_max = 2.0
	# Maan pölyrengas.
	var poly := _hiukkaset(44, 2.4, 2.2, 9.0, 13.0, Color(0.75, 0.66, 0.52), _g([[0.0, Color(0.8, 0.72, 0.6, 0.65)],
		[0.3, Color(0.6, 0.54, 0.46, 0.45)], [1.0, Color(0.5, 0.46, 0.4, 0.0)]]), 1, 0.0)
	poly.direction = Vector3(1, 0.05, 0)
	poly.flatness = 1.0
	poly.damping_min = 5.0
	poly.damping_max = 7.0
	poly.scale_amount_curve = _kasvu(0.4, 1.0, 1.8)
	poly.position.y = 0.3
	for p: CPUParticles3D in [savu, pilari, tuli, kip, poly]:
		p.emitting = true
