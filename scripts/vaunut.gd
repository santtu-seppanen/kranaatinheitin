extends RefCounted
## Hyökkäyksen ajoneuvot: talvisodan puna-armeijan kevyt panssarivaunu (T-26:n mukaan) ja kuorma-auto (GAZ-AA:n mukaan).
## Kumpikin on yksi yhdistetty verkko (B.merge), joka jaetaan kaikille samanlaisille. Origo maassa, +Z = keula.

const B := preload("res://scripts/build.gd")

const VIHREA := Color(0.25, 0.29, 0.17)
const TELA := Color(0.13, 0.12, 0.11)
const TANKKI := {"panssari": Vector3(0, 1.0, -1.7), "kuormuri": Vector3(0, 0.9, 0.6)}  # polttoaineen paikka (roihu)
static var _verkot := {}


static func tee(parent: Node3D, malli: String) -> MeshInstance3D:
	if not _verkot.has(malli):
		var n := Node3D.new()
		if malli == "panssari":
			_panssari(n)
		else:
			_kuormuri(n)
		B.merge(n)
		_verkot[malli] = (n.get_child(n.get_child_count() - 1) as MeshInstance3D).mesh
		n.free()
	var mi := MeshInstance3D.new()
	mi.mesh = _verkot[malli]
	mi.material_override = B.vcol_srgb_mat()
	parent.add_child(mi)
	return mi


static func _panssari(n: Node3D) -> void:
	for sx: float in [-1.0, 1.0]:
		var x := sx * 1.03
		B.mesh(n, B.boxm(Vector3(0.3, 0.07, 3.5)), Vector3(x, 0.80, 0.05), TELA)  # telan ylä- ja alajuoksu
		B.mesh(n, B.boxm(Vector3(0.3, 0.07, 2.9)), Vector3(x, 0.05, 0), TELA)
		B.mesh(n, B.boxm(Vector3(0.3, 0.07, 0.75)), Vector3(x, 0.36, 1.72), TELA, Vector3(-62, 0, 0))
		B.mesh(n, B.boxm(Vector3(0.3, 0.07, 0.75)), Vector3(x, 0.36, -1.72), TELA, Vector3(62, 0, 0))
		for z: float in [-1.15, -0.7, -0.25, 0.2, 0.65, 1.1]:
			B.mesh(n, B.cyl(0.19, 0.19, 0.26, 12), Vector3(x, 0.27, z), VIHREA.darkened(0.25), Vector3(0, 0, 90))
		for z: float in [-1.75, 1.8]:  # veto- ja johtopyörä
			B.mesh(n, B.cyl(0.27, 0.27, 0.24, 12), Vector3(x, 0.56, z), VIHREA.darkened(0.3), Vector3(0, 0, 90))
		B.mesh(n, B.boxm(Vector3(0.42, 0.04, 3.7)), Vector3(x, 0.91, 0), VIHREA.darkened(0.08))  # lokasuoja
		B.mesh(n, B.boxm(Vector3(0.34, 0.2, 0.7)), Vector3(x, 1.03, -0.5), VIHREA.darkened(0.15))  # työkalulaatikko
	B.mesh(n, B.boxm(Vector3(1.7, 0.6, 3.9)), Vector3(0, 0.66, 0), VIHREA)
	B.mesh(n, B.boxm(Vector3(1.7, 0.5, 1.7)), Vector3(0, 1.15, 0.15), VIHREA.lightened(0.04))
	B.mesh(n, B.boxm(Vector3(1.5, 0.32, 1.35)), Vector3(0, 1.08, -1.3), VIHREA.darkened(0.06), Vector3(-6, 0, 0))  # moottorin kansi
	B.mesh(n, B.boxm(Vector3(0.62, 0.4, 0.06)), Vector3(-0.3, 1.18, 1.03), VIHREA.darkened(0.2))  # ajajan luukku
	B.mesh(n, B.cyl(0.07, 0.07, 1.1, 8), Vector3(0, 1.2, -1.95), Color(0.3, 0.2, 0.14), Vector3(0, 0, 90))  # äänenvaimennin
	B.mesh(n, B.cyl(0.66, 0.7, 0.52, 18), Vector3(0.2, 1.65, 0.2), VIHREA.lightened(0.05))  # torni
	B.mesh(n, B.boxm(Vector3(0.85, 0.36, 0.5)), Vector3(0.2, 1.68, -0.55), VIHREA)
	B.mesh(n, B.cyl(0.25, 0.25, 0.06, 12), Vector3(0.0, 1.94, 0.15), VIHREA.darkened(0.12))
	B.mesh(n, B.boxm(Vector3(0.5, 0.32, 0.22)), Vector3(0.2, 1.66, 0.9), VIHREA.darkened(0.1))
	B.mesh(n, B.cyl(0.035, 0.045, 1.5, 10), Vector3(0.2, 1.68, 1.7), VIHREA.darkened(0.3), Vector3(90, 0, 0))  # 45 mm:n tykki
	B.mesh(n, B.boxm(Vector3(0.02, 0.2, 0.2)), Vector3(0.89, 1.66, 0.2), Color(0.62, 0.1, 0.07))  # punainen tunnus tornissa
	B.mesh(n, B.boxm(Vector3(0.02, 0.2, 0.2)), Vector3(-0.49, 1.66, 0.2), Color(0.62, 0.1, 0.07))


static func _kuormuri(n: Node3D) -> void:
	var puu := Color(0.36, 0.33, 0.2)
	for sx: float in [-1.0, 1.0]:
		for z: float in [1.75, -1.45]:
			B.mesh(n, B.cyl(0.4, 0.4, 0.2 if z > 0.0 else 0.36, 16), Vector3(sx * 0.78, 0.4, z), Color(0.09, 0.09, 0.085), Vector3(0, 0, 90))
			B.mesh(n, B.cyl(0.21, 0.21, 0.24 if z > 0.0 else 0.4, 12), Vector3(sx * 0.78, 0.4, z), VIHREA, Vector3(0, 0, 90))
		B.mesh(n, B.boxm(Vector3(0.1, 0.14, 5.0)), Vector3(sx * 0.4, 0.62, 0), TELA)  # runkopalkki
		B.mesh(n, B.boxm(Vector3(0.3, 0.05, 1.1)), Vector3(sx * 0.8, 0.87, 1.75), VIHREA.darkened(0.2))  # lokasuoja
		B.mesh(n, B.sphere(0.12, 10), Vector3(sx * 0.5, 1.02, 2.35), Color(0.7, 0.7, 0.62))  # ajovalo
		B.mesh(n, B.boxm(Vector3(0.05, 0.5, 3.0)), Vector3(sx * 0.99, 1.24, -1.1), puu)  # lavan laita
	B.mesh(n, B.boxm(Vector3(0.8, 0.5, 1.15)), Vector3(0, 1.0, 1.75), VIHREA)  # konepelti
	B.mesh(n, B.boxm(Vector3(0.68, 0.55, 0.05)), Vector3(0, 0.98, 2.34), VIHREA.darkened(0.45))  # jäähdytin
	B.mesh(n, B.boxm(Vector3(1.4, 0.7, 1.0)), Vector3(0, 1.1, 0.75), VIHREA)  # hytti
	B.mesh(n, B.boxm(Vector3(1.36, 0.5, 0.92)), Vector3(0, 1.68, 0.75), Color(0.14, 0.17, 0.18))  # ikkunat
	B.mesh(n, B.boxm(Vector3(1.46, 0.07, 1.1)), Vector3(0, 1.95, 0.75), VIHREA.darkened(0.1))
	B.mesh(n, B.boxm(Vector3(2.0, 0.08, 3.0)), Vector3(0, 0.98, -1.1), puu.darkened(0.2))  # lava
	B.mesh(n, B.boxm(Vector3(2.0, 0.5, 0.05)), Vector3(0, 1.24, 0.38), puu)
	B.mesh(n, B.boxm(Vector3(2.0, 0.5, 0.05)), Vector3(0, 1.24, -2.58), puu)
	B.mesh(n, B.boxm(Vector3(1.8, 0.62, 2.7)), Vector3(0, 1.5, -1.1), Color(0.37, 0.36, 0.25))  # pressutettu kuorma
	B.mesh(n, B.boxm(Vector3(1.3, 0.2, 2.5)), Vector3(0, 1.88, -1.1), Color(0.34, 0.33, 0.23))
