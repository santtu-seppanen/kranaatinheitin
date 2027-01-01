extends Node3D
## Raskaan kranaatinheitinkomppanian muut heittimet: kolme joukkuetta omissa asemissaan, kussakin kolme heitintä.
## Numerot 1–3 ovat 1. joukkueessa, 4–6 toisessa ja 7–9 kolmannessa. Pelaajan heitin on 2, joten täällä on kahdeksan muuta.
## Miehistö on paistettuja verkkoja (tools/paista_miehisto.gd), joita vaihdetaan latauksen ja laukauksen mukaan; kalusto on
## MultiMesheinä ja vallit yhtenä verkkona.

const B := preload("res://scripts/build.gd")
const Korpi := preload("res://scripts/korpi.gd")
const Looks := preload("res://scripts/looks.gd")

const TIEDOSTO := "res://assets/characters/miehisto.res"
## Miehistön ruudut (s latauksen alusta): lepo, kranaatin luovutus, nosto, suulla, putkessa, HUOMIO, laukaus.
const RUUDUT := [0.0, 1.0, 1.5, 2.2, 2.6, 2.95, 3.25]
const LAUKAUS_KESTO := 0.5  # laukausruutu näkyy näin kauan (s)
## numero -> asema (x, z) omasta heittimestä (m). Joukkueen keskimmäinen heitin on hieman edempänä.
const ASEMAT := {1: Vector2(-26, 2), 2: Vector2(0, 0), 3: Vector2(27, 1), 4: Vector2(-116, 34), 5: Vector2(-93, 28), 6: Vector2(-70, 34),
	7: Vector2(70, 34), 8: Vector2(93, 28), 9: Vector2(116, 34)}
## joukkue -> tähtäyspisteen siirto käsketystä (m: oikealle, pitkäksi). Tuli leviää maalin molemmin puolin; siirrot kumoavat
## toisensa, joten iskemien keskipiste pysyy maalissa.
const HAJAUTUS := {1: Vector2.ZERO, 2: Vector2(-12, 20), 3: Vector2(12, -20)}
const VARIT := [Color(1.0, 0.95, 0.8), Color(1.0, 0.72, 0.35), Color(0.55, 0.85, 1.0)]  # joukkueittain
const RAIVAUS := 7.5  # aukko heittimen ympärillä (m)
const AMPUMA_AUKKO := 32.0  # ja putken edessä
const NAKOLINJA := 3.5  # oman joukkueen heittimien välissä aukko (puolikas leveys, m): naapurit näkyvät omalle heittimelle
const KUVA_SILMA := Vector3(0, 66, 138)  # yleiskuva kaikista kolmesta asemasta
const KUVA_KATSE := Vector3(0, 0, 18)
const KUVA_FOV := 62.0
const AMMUNNAN_KATSE := Vector3(0, 32, 18)  # lähdöissä enemmän taivasta: nousevat kranaatit näkyvät
const LIESKA_KUVASSA := 11.0  # lieskan pituus yleiskuvassa (m): oikeankokoinen ei erottuisi 130 m:n päästä
const KYLTTI := Vector3(3.3, 0, -2.7)
const ALUSTA := Vector3(-3.1, 0, 8.7)  # tyhjä kuljetusalusta heittimen takana
const AUTO := Vector3(6.0, 0, 17.0)

var peli: Node
var _miehet := {}  # numero -> MeshInstance3D
var _verkot: Array = []
var _alku := {}  # numero -> latauksen alku (kello)
var _iso_savu: QuadMesh
var _ampui := {}  # numero -> laukauksen hetki (kello)
var _kello := 0.0


static func joukkue(nro: int) -> int:
	return (nro - 1) / 3 + 1


static func vari(nro: int) -> Color:
	return VARIT[joukkue(nro) - 1]


func _maassa(x: float, z: float) -> Vector3:
	return Vector3(x, peli._h(x, z) + Korpi.kohouma_asema(Vector2(x, z)), z)


func asema(nro: int) -> Vector3:
	return _maassa(ASEMAT[nro].x, ASEMAT[nro].y) if nro != 2 else Vector3.ZERO


## Joukkueen kolmen heittimen keskipiste: siitä lasketaan joukkueen ampuma-arvot.
func keskikohta(j: int) -> Vector3:
	return (asema(j * 3 - 2) + asema(j * 3 - 1) + asema(j * 3)) / 3.0


## Muiden heittimien numerot ja paikat (m omasta heittimestä).
func muut() -> Dictionary:
	var ulos := {}
	for nro: int in _miehet:
		ulos[nro] = asema(nro)
	return ulos


func rakenna(game: Node) -> void:
	peli = game
	var lib: MeshLibrary = load(TIEDOSTO)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/miehisto.gdshader")
	mat.set_shader_parameter("kuvio", Looks.camo_texture())
	for i in RUUDUT.size():
		_verkot.append(lib.get_item_mesh(lib.find_item_by_name("miehet_%d" % i)))
	var heittimet: Array[Transform3D] = []
	var alustat: Array[Transform3D] = []
	var autot: Array[Transform3D] = []
	var kyltit: Array[Transform3D] = []
	var laatikot := Node3D.new()
	add_child(laatikot)
	for nro: int in ASEMAT:
		var p := asema(nro)
		kyltit.append(Transform3D(Basis.IDENTITY, p + KYLTTI))
		_numero(nro, p + KYLTTI)
		if nro == 2:
			continue
		heittimet.append(Transform3D(Basis.IDENTITY, p))
		alustat.append(Transform3D(Basis(Vector3.UP, 0.5), _maassa(p.x + ALUSTA.x, p.z + ALUSTA.z)))
		if nro % 3 == 2:
			autot.append(Transform3D(Basis(Vector3.UP, 1.2), _maassa(p.x + AUTO.x, p.z + AUTO.z)))
		for q: Array in [[0.0, 0.13, 0.0, 0.0], [0.0, 0.39, 0.0, 0.1], [0.48, 0.13, 0.1, 0.25]]:
			peli._ammuslaatikko(laatikot, p + Vector3(peli.AMMUSLAATIKKO.x + q[0], q[1], peli.AMMUSLAATIKKO.z + q[2]), q[3])
		var valli := Node3D.new()
		valli.position = p
		valli.rotation.y = PI  # maalien poteroissa kulkuaukko on edessä, asemassa takana
		add_child(valli)
		peli._rakenna_valli(valli)
		var mi := MeshInstance3D.new()
		mi.mesh = _verkot[0]
		mi.material_override = mat
		mi.position = p
		add_child(mi)
		_miehet[nro] = mi
	B.merge(laatikot)
	_monista(lib.get_item_mesh(lib.find_item_by_name("heitin")), heittimet, mat)
	_monista(lib.get_item_mesh(lib.find_item_by_name("alusta")), alustat, mat)
	_monista(lib.get_item_mesh(lib.find_item_by_name("auto")), autot, mat)
	_monista(B.boxm(Vector3(0.05, 1.0, 0.05)), _siirra(kyltit, Vector3(0, 0.45, -0.03)), B.mat(Color(0.3, 0.22, 0.14)))
	_monista(B.boxm(Vector3(0.44, 0.44, 0.025)), _siirra(kyltit, Vector3(0, 0.95, 0)), B.mat(Color(0.2, 0.24, 0.16)))
	_raivaa()


static func _siirra(t: Array[Transform3D], d: Vector3) -> Array[Transform3D]:
	var ulos: Array[Transform3D] = []
	for x in t:
		ulos.append(x.translated(d))
	return ulos


func _monista(m: Mesh, paikat: Array[Transform3D], mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = paikat.size()
	for i in paikat.size():
		mm.set_instance_transform(i, paikat[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	add_child(n)


func _numero(nro: int, p: Vector3) -> void:
	var l := Label3D.new()
	l.text = str(nro)
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = 0.0042
	l.modulate = Color(0.95, 0.94, 0.88)
	l.shaded = true
	l.position = p + Vector3(0, 0.95, 0.016)
	add_child(l)


## Puut pois asemista ja putkien edestä (paistettu metsä ei muutu, vain tämän pelin esiintymät).
func _raivaa() -> void:
	for puu: Dictionary in peli._puut:
		if puu.poikki or absf(puu.p.x) > 160.0 or absf(puu.p.z) > 70.0:
			continue
		if absf(puu.p.z - 1.0) < NAKOLINJA and absf(puu.p.x) < 27.0:
			peli.poista_puu(puu)
			continue
		for nro: int in ASEMAT:
			if nro == 2:  # oma asema on jo auki
				continue
			var d := Vector2(puu.p.x, puu.p.z) - Vector2(ASEMAT[nro])
			var edessa := d.y < 0.0 and d.y > -AMPUMA_AUKKO and absf(d.x) < 4.0 - d.y * 0.12
			var takana := d.y > 0.0 and d.y < 11.0 and absf(d.x) < 5.0
			var auto: bool = nro % 3 == 2 and d.distance_to(Vector2(AUTO.x, AUTO.z)) < 5.5
			if d.length() < RAIVAUS or edessa or takana or auto:
				peli.poista_puu(puu)
				break


# --- Lataus ja laukaus ---------------------------------------------------------------------------------------------

## Nämä heittimet lataavat: miehistö käy latauksen läpi ja odottaa kranaatti putkessa laukausta.
func lataa(numerot: Array) -> void:
	for nro: int in numerot:
		_alku[nro] = _kello + peli.rng.randf_range(0.0, 0.35)
		_ampui.erase(nro)


func laukaus(nro: int) -> void:
	_ampui[nro] = _kello
	savu(nro)


## Suuliekki ja savu. Savun materiaali ohittaa solmun skaalan (billboard), joten koko annetaan neliöllä: yleiskuvassa isompi,
## jotta laukaus erottuu noin 150 m:n päästä.
func savu(nro: int) -> void:
	var d: Vector3 = peli._tube_dir()
	var m := suu(nro)
	var yleiskuva: bool = peli._cam_mode == "komppania"
	var k := 4.0 if yleiskuva else 1.0
	peli.Suuliekki.tee(peli._stage, m, d.normalized(), LIESKA_KUVASSA if yleiskuva else peli.LIESKA * peli._kr, 0.32 if yleiskuva else 0.2)
	if yleiskuva:  # savu vasta lieskan jälkeen
		peli._after(0.22, _savupilvi.bind(m, d, k, true))
	else:
		_savupilvi(m, d, k, false)


func _savupilvi(m: Vector3, d: Vector3, k: float, yleiskuva: bool) -> void:
	for i in 3:
		peli._puff(m + d * (0.4 + i * 0.7) * k, Color(0.82, 0.82, 0.79), 1.0, 2.2 + i * 0.3, 0.0, d * 2.4 + Vector3(0, 0.3, 0))
	if yleiskuva:
		if _iso_savu == null:
			_iso_savu = QuadMesh.new()
			_iso_savu.size = Vector2(9, 9)
		for pf: Array in peli._puffs.slice(-3):
			(pf[0] as MeshInstance3D).mesh = _iso_savu


## Yleiskuvaan siirryttäessä: juuri ampuneiden heittimien savu on vielä ilmassa.
func yleiskuvan_savut() -> void:
	savu(peli.OMA_RYHMA)
	for nro: int in _ampui:
		if nro != peli.OMA_RYHMA and _kello - float(_ampui[nro]) < 1.5:
			savu(nro)


func suu(nro: int) -> Vector3:
	return asema(nro) + peli._muzzle()


func _process(delta: float) -> void:
	_kello += delta
	if not visible:
		return
	for nro: int in _miehet:
		var k := 0
		if _ampui.has(nro):
			k = RUUDUT.size() - 1 if _kello - float(_ampui[nro]) < LAUKAUS_KESTO else 0
		elif _alku.has(nro):
			var t: float = _kello - float(_alku[nro])
			while k < RUUDUT.size() - 2 and t >= RUUDUT[k + 1]:
				k += 1
		var mi: MeshInstance3D = _miehet[nro]
		if mi.mesh != _verkot[k]:
			mi.mesh = _verkot[k]


func lopeta() -> void:
	_alku.clear()
	_ampui.clear()
