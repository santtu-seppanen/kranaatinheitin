extends SubViewport
## Koro- ja sivukupla suurennettuina: kulunut oliivinvihreä valurunko, jonka soikeassa aukossa on lasiputki. Oma maailma
## ja kamera; piirretään vain, kun peli pyytää (paivita).

const B := preload("res://scripts/build.gd")

const TUMMA := Color(0.07, 0.08, 0.07)
const RUNKO := Color(0.31, 0.33, 0.2)  # suuntaimen maali (suuntain.gd)
const ASTEIKKO := Color(0.9, 0.9, 0.84)
const TERAS := Color(0.5, 0.5, 0.47)
const KUPLA_VARA := 0.2  # kuplan liike putkessa keskeltä reunaan
const ALA := Vector2(2.3, 1.25)  # näkyviin mahtuva leveys ja korkeus katsepisteen tasossa
const KATSE := Vector3(0.05, 0.3, 0.0)
const ALA_EDESTA := Vector2(1.8, 1.24)  # sama apusuuntaajan suurennoksessa
const KATSE_EDESTA := Vector3(0.03, 0.08, 0.0)
const SUUNTA := Vector3(0.02, 0.16, 1.0)
const KESKELLA := 0.2  # tätä pienempi poikkeama (-1..1) = kupla keskellä
const KUPLAT := [Vector3(-0.65, 0.25, 0.0), Vector3(0.65, 0.05, 0.0)]  # [korokupla, sivukupla]
const KUPLAT_EDESTA := [Vector3(0.55, 0.0, 0.0), Vector3(-0.38, -0.02, 0.0)]  # apusuuntaaja katsoo suuntainta edestä
const NIMET := [Vector3(0, 0.55, 0), Vector3(0, 0.23, 0)]

const LASIPUTKI := preload("res://shaders/lasiputki.gdshader")
const MAALI := preload("res://shaders/kulunut_maali.gdshader")

var _kamera: Camera3D
var _lasit: Array[ShaderMaterial] = []  # [korokupla, sivukupla]
var _putket: Array[Node3D] = []
var _kehykset: Array[MeshInstance3D] = []
var _nimet: Array[Label3D] = []


func _init() -> void:
	own_world_3d = true
	transparent_bg = true  # pelin tumman rajauksen päälle
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	var ymparisto := WorldEnvironment.new()
	ymparisto.environment = Environment.new()
	ymparisto.environment.background_mode = Environment.BG_CLEAR_COLOR
	ymparisto.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ymparisto.environment.ambient_light_color = Color(0.75, 0.78, 0.8)
	ymparisto.environment.ambient_light_energy = 0.55
	add_child(ymparisto)
	var valo := DirectionalLight3D.new()
	valo.rotation_degrees = Vector3(-40, -30, 0)
	add_child(valo)
	_kamera = Camera3D.new()
	_kamera.fov = 40.0
	add_child(_kamera)
	_rakenna_kupla(true, KUPLAT[0])
	_rakenna_kupla(false, KUPLAT[1])


func _rakenna_kupla(pysty: bool, paikka: Vector3) -> void:
	var n := Node3D.new()
	n.position = paikka
	if pysty:
		n.rotation_degrees.z = -90.0  # paikallinen +X osoittaa alas
	add_child(n)
	_putket.append(n)
	var runko := _soikio(n, 0.15, 0.96, -0.11, 0.7, RUNKO)
	var maali := _varjostin(MAALI)
	maali.set_shader_parameter("vari", RUNKO)
	maali.set_shader_parameter("siemen", 1.0 if pysty else 4.0)
	runko.material_override = maali
	for x: float in [-0.395, 0.395]:  # kiinnitysruuvit putken päissä
		B.mesh(n, B.cyl(0.036, 0.036, 0.02, 24), Vector3(x, 0, -0.012), TUMMA, Vector3(90, 0, 0))
		B.mesh(n, B.cyl(0.028, 0.031, 0.02, 24), Vector3(x, 0, -0.002), TERAS, Vector3(90, 0, 0))
		B.mesh(n, B.boxm(Vector3(0.046, 0.008, 0.004)), Vector3(x, 0, 0.008), TUMMA, Vector3(0, 0, 35 if x < 0 else -20))
	_kehykset.append(_soikio(n, 0.092, 0.68, -0.01, 0.25, TUMMA))
	var levy := QuadMesh.new()
	levy.size = Vector2(0.62, 0.15)
	var lasi := _varjostin(LASIPUTKI)
	lasi.set_shader_parameter("koko", levy.size)
	B.mesh(n, levy, Vector3(0, 0, 0.02), TUMMA).material_override = lasi
	_lasit.append(lasi)
	_nimet.append(_teksti(self, "KOROKUPLA" if pysty else "SIVUKUPLA", paikka + NIMET[0 if pysty else 1], 60, ASTEIKKO))


func _varjostin(varjostin: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = varjostin
	return m


## Vaakasuora pyöristetty tanko, litistettynä syvyyssuunnassa.
func _soikio(n: Node3D, sade: float, pituus: float, z: float, litistys: float, vari: Color) -> MeshInstance3D:
	var m := B.mesh(n, B.capsule(sade, pituus), Vector3(0, 0, z), vari, Vector3(0, 0, 90))
	m.scale.z = litistys
	return m


func _teksti(vanhempi: Node, teksti: String, paikka: Vector3, koko: int, vari: Color, reunus := 8) -> Label3D:
	var l := Label3D.new()
	l.text = teksti
	l.position = paikka
	l.font_size = koko
	l.pixel_size = 0.0018
	l.modulate = vari
	l.outline_size = reunus
	l.double_sided = false
	vanhempi.add_child(l)
	return l


## Kuplat ajan tasalle (-1..1, 0 = keskellä) ja yksi ruutu piirtoon. Edestä katsottuna sivukupla on vasemmalla ja korokupla
## oikealla. Ilman vihjettä (vaikea) väri ei kerro, onko kupla keskellä.
func paivita(koko: Vector2i, korokupla: float, sivukupla: float, edesta := false, vihje := true) -> void:
	size = koko
	var k := [korokupla, sivukupla]
	for i in 2:
		var x := clampf(k[i], -1.0, 1.0)
		_lasit[i].set_shader_parameter("kupla", x * KUPLA_VARA)
		_lasit[i].set_shader_parameter("keskella", 1.0 if vihje and absf(x) < KESKELLA else 0.0)
		_putket[i].position = (KUPLAT_EDESTA if edesta else KUPLAT)[i]
		_nimet[i].position = _putket[i].position + NIMET[i]
		_kehykset[i].material_override = B.mat(Color(0.15, 0.6, 0.2) if edesta and vihje and absf(x) < KESKELLA else TUMMA)
	var ala := ALA_EDESTA if edesta else ALA
	var katse := KATSE_EDESTA if edesta else KATSE
	var korkeus := maxf(ala.y, ala.x * koko.y / maxf(koko.x, 1))
	var etaisyys := korkeus * 0.5 / tan(deg_to_rad(_kamera.fov) * 0.5)
	_kamera.look_at_from_position(katse + SUUNTA.normalized() * etaisyys, katse)
	render_target_update_mode = SubViewport.UPDATE_ONCE
