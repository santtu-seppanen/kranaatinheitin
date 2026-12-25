extends Node3D
## Sormimitta: johtaja pudottaa kiikarin kaulalle ja mittaa piiruja oikean kätensä sormilla, käsi suorana silmien edessä.
## Käsi on oma hahmonsa (sama malli kuin pelaajalla), joka asetetaan kameran mukaan niin, että kamera on sen silmissä. Muu
## vartalo jää kuvan ulkopuolelle. Luodaan vasta ensikäytössä ja piilossa sitä ei lasketa.

const Looks := preload("res://scripts/looks.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Pose := preload("res://scripts/pose.gd")

const FOV := 24.0  # paljas silmä: 150 piiruakin mahtuu kuvaan, ja iskemä erottuu
const SIIRTO := Vector3(0, -0.1, -0.38)  # olkapää työntyy eteen: suora käsi yltää mitan päähän (pää on piilossa)
const NOUSU := 0.4  # s: kiikari putoaa rinnalle ja käsi nousee
const SILMA := Vector3(0, 0.07, -0.17)  # kamera pääluusta: silmien edessä, ettei kasvojen verkko ole kuvassa
## Mittatavat 1–3 (0 = kiikari): nimi, leveys piiruina ja ranteen paikka silmästä (m). Paikat on mitattu mallin
## verkosta niin, että mitan leveys on oikea ja mitta on keskellä kuvaa.
const TAVAT := [
	{"nimi": "kiikari", "napissa": "KIIKARI", "piirut": 0.0, "ranne": Vector3.ZERO, "kallistus": 0.0},
	{"nimi": "1 sormi", "napissa": "1 SORMI", "piirut": 30.0, "ranne": Vector3(-0.0255, -0.2, -0.54), "kallistus": 18.0},
	{"nimi": "3 sormea", "napissa": "3 SORMEA", "piirut": 100.0, "ranne": Vector3(-0.0075, -0.2, -0.54), "kallistus": 4.0},
	{"nimi": "nyrkki", "napissa": "NYRKKI", "piirut": 150.0, "ranne": Vector3(0.0, -0.12, -0.54), "kallistus": 4.0},
]
const KOUKKU := {"01": 72.0, "02": 88.0, "03": 45.0}  # nyrkkiin taivutetun sormen nivelet (astetta)
const SORMET := ["index", "middle", "ring", "pinky"]
const SUORIA := [0, 1, 3, 0]  # montako sormea etusormesta alkaen on suorassa

var _hahmo: Node3D
var _kiikari: Node3D
var _tapa := 0
var _t := 0.0


func _init(look: Dictionary, kiikari: Node3D) -> void:
	set_meta("look", look)
	_kiikari = kiikari


func _ready() -> void:
	_hahmo = Looks.make(self, get_meta("look"))
	_hahmo.lapimenot = false
	_hahmo.vapaat_nivelet = true  # asento on laadittu käsin; rajaus vetäisi käden irti mitasta
	_hahmo.play("Idle", 0.0, 0.0)
	_hahmo.skeleton.set_bone_pose_scale(_hahmo.skeleton.find_bone("Head"), Vector3.ONE * 0.001)
	add_child(_kiikari)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Käsi ja putoava kiikari kameran cam eteen.
func nayta(tapa: int, cam: Transform3D, delta: float) -> void:
	if not visible or _tapa == 0:
		_t = 0.0
	visible = true
	_t += delta
	if tapa != _tapa:
		_tapa = tapa
		_sormet(tapa)
	global_transform = cam
	var silma: Vector3 = _hahmo.bone_position("Head") + SILMA
	_hahmo.position = SIIRTO - silma
	var nousu := smoothstep(0.0, 1.0, _t / NOUSU)
	var ranne: Vector3 = silma - SIIRTO + (TAVAT[tapa].ranne as Vector3) + Vector3(0.1, -0.45, 0.15) * (1.0 - nousu)
	_hahmo.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", ranne, _hahmo.bone_position("upperarm_r") + Vector3(0.3, -0.6, 0))
	_hahmo.set_ik_orient("arm_r", Pose.palm_on(Vector3.UP.rotated(Vector3.FORWARD, deg_to_rad(TAVAT[tapa].kallistus)), Vector3.FORWARD, false), 1.0)
	_kiikari.position = Vector3(0, -0.03, -0.14).lerp(Vector3(0, -0.36, -0.2), pow(clampf(_t / NOUSU, 0.0, 1.0), 2.0))
	_kiikari.visible = _t < NOUSU


func piilota() -> void:
	visible = false
	_tapa = 0


## Mitan ulkopuoliset sormet koukkuun. Peukalo on nyrkissä suorana sen kyljellä ja muuten kämmenen päällä.
func _sormet(tapa: int) -> void:
	var kehykset := Nivelet.frames(_hahmo)
	var kierrot := {}
	for s in SORMET.size():
		for k: String in KOUKKU:
			var i: int = _hahmo.skeleton.find_bone("%s_%s_r" % [SORMET[s], k])
			var suora: bool = s < SUORIA[tapa]
			# Lepoasennossa sormet harottavat: mittaan kuuluvat sormet yhteen.
			var sivulle: float = HAROTUS[s] if suora and k == "01" and tapa == 2 else 0.0
			kierrot[i] = _kierto(kehykset[i], 0.0 if suora else KOUKKU[k], sivulle)
	var peukalo: Array = PEUKALO_SUORA if tapa == 3 else PEUKALO_KOUKUSSA
	for k in 2:
		var i: int = _hahmo.skeleton.find_bone("thumb_0%d_r" % (k + 2))
		kierrot[i] = _kierto(kehykset[i], peukalo[k][0], peukalo[k][1])
	_hahmo.set_grip("_r", kierrot)


const PEUKALO_SUORA := [[0.0, 33.0], [0.0, 0.0]]  # nivelet 02 ja 03: [koukistus, sivulle]
const PEUKALO_KOUKUSSA := [[35.0, 0.0], [45.0, 0.0]]
const HAROTUS := [10.0, 0.0, -5.0]  # etu-, keski- ja nimetön kiinni toisiinsa


## Luun paikallinen kierto: koukistus ja sivutaivutus (astetta) lepoasennosta.
func _kierto(kehys: Dictionary, koukku: float, sivulle: float) -> Quaternion:
	var y0: Vector3 = kehys.y0
	return Quaternion(kehys.f0, deg_to_rad(sivulle)) * Quaternion(y0.cross(kehys.f0).normalized(), deg_to_rad(koukku)) * (kehys.r0 as Quaternion)
