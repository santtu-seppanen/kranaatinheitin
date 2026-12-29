extends SubViewport
## Koro- ja sivukupla suurennettuina. Oma maailma ja kamera; piirretään vain, kun peli pyytää (paivita).

const B := preload("res://scripts/build.gd")

const TUMMA := Color(0.07, 0.08, 0.07)
const ASTEIKKO := Color(0.9, 0.9, 0.84)
const PUNAINEN := Color(0.85, 0.12, 0.08)
const KUPLA_VARA := 0.24  # kuplan liike putkessa keskeltä reunaan
const ALA := Vector2(2.3, 1.25)  # näkyviin mahtuva leveys ja korkeus katsepisteen tasossa
const KATSE := Vector3(0.05, 0.3, 0.0)
const SUUNTA := Vector3(0.02, 0.16, 1.0)
const KUPLAT := [Vector3(-0.65, 0.25, 0.0), Vector3(0.65, 0.05, 0.0)]  # [korokupla, sivukupla]
const NIMET := [Vector3(0, 0.52, 0), Vector3(0, 0.22, 0)]

var _kamera: Camera3D
var _kuplat: Array[MeshInstance3D] = []  # [korokupla, sivukupla]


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
	B.mesh(n, B.boxm(Vector3(0.82, 0.22, 0.14)), Vector3(0, 0, -0.08), TUMMA)
	B.mesh(n, B.boxm(Vector3(0.72, 0.14, 0.02)), Vector3(0, 0, 0.0), Color(0.6, 0.78, 0.28))
	for x: float in [-0.11, 0.11]:
		B.mesh(n, B.boxm(Vector3(0.012, 0.14, 0.012)), Vector3(x, 0, 0.045), PUNAINEN)
	var kupla := B.mesh(n, B.capsule(0.052, 0.2), Vector3(0, 0, 0.02), ASTEIKKO, Vector3(0, 0, 90))
	kupla.scale.z = 0.4
	_kuplat.append(kupla)
	_teksti(self, "KOROKUPLA" if pysty else "SIVUKUPLA", paikka + NIMET[0 if pysty else 1], 32, ASTEIKKO)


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


## Kuplat ajan tasalle (-1..1, 0 = keskellä) ja yksi ruutu piirtoon.
func paivita(koko: Vector2i, korokupla: float, sivukupla: float) -> void:
	size = koko
	var k := [korokupla, sivukupla]
	for i in 2:
		var x := clampf(k[i], -1.0, 1.0)
		_kuplat[i].position.x = x * KUPLA_VARA
		_kuplat[i].material_override = B.mat(Color(0.3, 1.0, 0.4) if absf(x) < 0.2 else Color(0.96, 0.98, 0.88))
	var korkeus := maxf(ALA.y, ALA.x * koko.y / maxf(koko.x, 1))
	var etaisyys := korkeus * 0.5 / tan(deg_to_rad(_kamera.fov) * 0.5)
	_kamera.look_at_from_position(KATSE + SUUNTA.normalized() * etaisyys, KATSE)
	render_target_update_mode = SubViewport.UPDATE_ONCE
