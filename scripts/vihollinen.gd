extends RefCounted
## Vihollissotilaan verkko ja asennot: valmiiksi paistetut animaatioruudut (tools/paista_vihollinen.gd), joita vaihdetaan
## kuin elokuvaruutuja. Hahmo on yksi MeshInstance3D ilman luurankoa; verkot ja kolme värisävyä ovat kaikille yhteiset.

const TIEDOSTO := "res://assets/characters/vihollinen.res"
## asento -> [UAL-animaatio, ruutuja, alku ja loppu (osuus animaatiosta), kierron kesto (s)]
const ASENNOT := {
	"seisoo": ["Idle", 1, 0.0, 0.0, 1.0],
	"kavelee": ["Walk", 10, 0.0, 1.0, 1.15],
	"juoksee": ["Jog_Fwd", 12, 0.0, 1.0, 0.72],
	"maassa": ["Swim_Fwd", 1, 0.05, 0.05, 1.0],
	"kuolee": ["Death01", 8, 0.0, 1.0, 1.1],
}
const SAVYT := [Color(1.0, 1.0, 1.0), Color(0.86, 0.87, 0.90), Color(0.92, 0.84, 0.76)]

static var _verkot := {}
static var _materiaalit: Array = []


static func _lataa() -> void:
	if not _verkot.is_empty():
		return
	var lib: MeshLibrary = load(TIEDOSTO)
	var id := 0
	for asento: String in ASENNOT:
		var lista: Array = []
		for k in int(ASENNOT[asento][1]):
			lista.append(lib.get_item_mesh(id))
			id += 1
		_verkot[asento] = lista
	for s: Color in SAVYT:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = s
		m.roughness = 0.93
		m.metallic_specular = 0.2
		m.normal_enabled = true  # sarkakankaan laskokset
		m.normal_texture = load("res://assets/maasto/kangas_normaali.webp")
		m.normal_scale = 0.45
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 1.6
		_materiaalit.append(m)


static func tee(parent: Node3D, i: int) -> MeshInstance3D:
	_lataa()
	var mi := MeshInstance3D.new()
	mi.mesh = _verkot.seisoo[0]
	mi.material_override = _materiaalit[i % _materiaalit.size()]
	mi.set_meta("asento", "seisoo")
	parent.add_child(mi)
	return mi


## Asento ajanhetkellä t (s). Kiertävissä asennoissa ruutu kiertää, kuolemassa pysähtyy viimeiseen.
static func aseta(mi: MeshInstance3D, asento: String, t := 0.0) -> void:
	var lista: Array = _verkot[asento]
	var k := int(t / float(ASENNOT[asento][4]) * lista.size())
	mi.mesh = lista[mini(k, lista.size() - 1) if asento == "kuolee" else posmod(k, lista.size())]
	mi.set_meta("asento", asento)
