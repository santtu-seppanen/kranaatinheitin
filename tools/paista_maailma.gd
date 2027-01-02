extends Node
## Laskee pelin muuttumattoman maailman (maasto, metsä, aluskasvit) ja sovitetut animaatiot valmiiksi tiedostoihin, jotta
## käynnistys ei laske niitä: assets/maasto/maailma.res (kevyt), maailma_raskas.res ja assets/characters/mpfb/*_animaatiot.res.
## Aja, kun maastoa, metsää, korpi.gd:tä tai käytettyjä animaatioita muutetaan:
##   godot --headless res://tools/paista_maailma.tscn
##   godot --headless res://tools/paista_maailma.tscn -- --tarkista   (vertaa tiedostoa koodiin, tarkista.sh)

const Mpfb := preload("res://scripts/mpfb_rig.gd")


func _ready() -> void:
	var g: GDScript = load("res://scripts/kranaatinheitin_game.gd")
	g.paistaa = true
	Mpfb.paistaa = true
	g.maailma = {}
	var peli: Node = g.new()
	peli.auto = true
	add_child(peli)
	await get_tree().process_frame
	var tarkista := "--tarkista" in OS.get_cmdline_user_args()
	var ero := ""
	for iso in [false, true]:  # kevyen ja raskaan heittimen maailmat
		if iso:
			peli._vaihda_maailma(true)
		var tiedosto: String = g.MAAILMA_RASKAS if iso else g.MAAILMA
		if tarkista:
			ero = ero if ero != "" else _ero(tiedosto.get_file(), load(tiedosto).get_meta("maailma"), g.maailma)
		else:
			var res := Resource.new()
			res.set_meta("maailma", g.maailma)
			print(tiedosto.get_file(), ": ", ResourceSaver.save(res, tiedosto, ResourceSaver.FLAG_COMPRESS))
	for kind: String in Mpfb.KINDS:
		if not tarkista:
			print(kind, ": ", ResourceSaver.save(Mpfb._libs[kind], Mpfb.VALMIIT_ANIMAATIOT % kind, ResourceSaver.FLAG_COMPRESS))
		elif (load(Mpfb.VALMIIT_ANIMAATIOT % kind) as AnimationLibrary).get_animation_list() != (Mpfb._libs[kind] as AnimationLibrary).get_animation_list():
			ero = kind + ": animaatiot"
	if tarkista:
		print("TESTI OK" if ero == "" else "TESTI VIKA paistettu maailma on vanhentunut (%s): aja tools/paista_maailma.tscn" % ero)
	get_tree().quit()


## Ensimmäinen eroava kohta tai "". Luvut saavat erota pyöristyksen verran (eri suorittimet).
func _ero(polku: String, a: Variant, b: Variant) -> String:
	if a is Dictionary:
		if a.keys() != b.keys():
			return polku + ": avaimet"
		for k: Variant in a:
			var e := _ero("%s/%s" % [polku, k], a[k], b[k])
			if e != "":
				return e
	elif a is Array or a is PackedVector3Array or a is PackedFloat32Array:
		if a.size() != b.size():
			return polku + ": koko"
		for i in a.size():
			if a is Array:
				var e := _ero("%s/%d" % [polku, i], a[i], b[i])
				if e != "":
					return e
			elif (a is PackedVector3Array and a[i].distance_to(b[i]) > 0.01) or (a is PackedFloat32Array and absf(a[i] - b[i]) > 0.01):
				return "%s/%d" % [polku, i]
	elif a is Mesh:
		return _ero(polku + "/kärjet", a.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], b.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	elif a != b:
		return polku
	return ""
