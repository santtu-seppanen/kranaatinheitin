extends Node
## Laskee pelin muuttumattoman maailman (maasto, metsä, aluskasvit) ja sovitetut animaatiot valmiiksi tiedostoihin, jotta
## käynnistys ei laske niitä: assets/maasto/maailma.res ja assets/characters/mpfb/*_animaatiot.res.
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
	if "--tarkista" in OS.get_cmdline_user_args():
		var ero := _ero("maailma", load(g.MAAILMA).get_meta("maailma"), g.maailma)
		for kind: String in Mpfb.KINDS:
			var a: AnimationLibrary = load(Mpfb.VALMIIT_ANIMAATIOT % kind)
			if a.get_animation_list() != (Mpfb._libs[kind] as AnimationLibrary).get_animation_list():
				ero = kind + ": animaatiot"
		print("TESTI OK" if ero == "" else "TESTI VIKA paistettu maailma on vanhentunut (%s): aja tools/paista_maailma.tscn" % ero)
	else:
		var res := Resource.new()
		res.set_meta("maailma", g.maailma)
		print("maailma: ", ResourceSaver.save(res, g.MAAILMA, ResourceSaver.FLAG_COMPRESS))
		for kind: String in Mpfb.KINDS:
			print(kind, ": ", ResourceSaver.save(Mpfb._libs[kind], Mpfb.VALMIIT_ANIMAATIOT % kind, ResourceSaver.FLAG_COMPRESS))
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
