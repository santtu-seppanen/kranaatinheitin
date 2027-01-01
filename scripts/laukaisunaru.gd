extends Node3D
## Raskaan heittimen laukaisunaru: punos putken perän laukaisimesta heittimen johtajan vasempaan käteen ja sen päässä puukapula.
## Naru on yksi MultiMesh, jonka lenkit siirretään joka ruutu, joten se on yksi piirtokutsu eikä varaa muistia.

const B := preload("res://scripts/build.gd")

const LENKIT := 20
const PAKSUUS := 0.005
const KAPULA_R := 0.014
const LAUKAISIN := Vector3(-0.075, 0.1, 0.06)  # laukaisimen vivun pää putken avaruudessa: takana vasemmalla, johtajan puolella
const VASTIN_R := 0.6  # tätä lähempänä naru lepää vastimen levyllä eikä maassa
const VASTIN_Y := 0.18
const VARI := Color(0.66, 0.58, 0.4)

var kapula: MeshInstance3D
var _mm: MultiMesh


func _init() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = B.cyl(PAKSUUS, PAKSUUS, 1.0, 5)
	_mm.instance_count = LENKIT
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.material_override = B.mat(VARI)
	add_child(n)
	kapula = B.mesh(self, B.cyl(KAPULA_R, KAPULA_R, 0.13, 10), Vector3.ZERO, Color(0.45, 0.32, 0.18))


## Naru laukaisimesta (a) kapulaan (b), kumpikin emon avaruudessa. kireys 0 = lepää maassa, 1 = suora. keski = vastimen
## paikka ja maa = maanpinnan korkeus; akseli = kapulan suunta.
func aseta(a: Vector3, b: Vector3, kireys: float, keski: Vector3, maa: float, akseli: Vector3) -> void:
	var painuma := (1.0 - kireys) * 0.95
	var ed := a
	for i in LENKIT:
		var u := float(i + 1) / LENKIT
		var p := a.lerp(b, u)
		p.y -= painuma * 4.0 * u * (1.0 - u)
		# Löysä naru ei kulje suoraan: loiva mutka maassa.
		p += (b - a).cross(Vector3.UP).normalized() * sin(u * TAU) * 0.09 * (1.0 - kireys)
		var pohja := maa + VASTIN_Y if Vector2(p.x - keski.x, p.z - keski.z).length() < VASTIN_R else maa
		p.y = maxf(p.y, pohja + PAKSUUS)
		var d := p - ed
		var y := d.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
		_mm.set_instance_transform(i, Transform3D(Basis(x, d * 1.03, x.cross(y)), (ed + p) * 0.5))
		ed = p
	var yk := akseli.normalized()
	var xk := yk.cross(Vector3.RIGHT if absf(yk.x) < 0.9 else Vector3.BACK).normalized()
	kapula.transform = Transform3D(Basis(xk, yk, xk.cross(yk)), b)
