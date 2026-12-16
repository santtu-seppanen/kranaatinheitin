extends SceneTree
## Riisuu MPFB-rungoista (assets/characters/mpfb/*.glb, 1,9 Mt tuotuna kumpikin) verkot, joita peli ei käytä:
## muut hiukset kuin HAIR-taulukon, muut kengät kuin saappaat (shoes01) sekä muut paidat ja housut kuin pitkät.
## Tulos *_kaytossa.scn on mpfb_rig.gd:n lähde; glb:t ovat viennistä pois (export_presets.cfg).
## Ajo: godot --headless --script res://tools/riisu_hahmot.gd

const DIR := "res://assets/characters/mpfb/"
const HIUKSET := ["short03", "short02"]
const HIUSALUT := ["short", "long", "bob", "ponytail", "braid", "afro"]


func _pidetaan(nimi: String) -> bool:
	var n := nimi.trim_prefix("Human_")
	for h: String in HIUSALUT:
		if n.begins_with(h):
			return n in HIUKSET
	if n.begins_with("shoes"):
		return n == "shoes01"
	if n.begins_with("Shirt_"):
		return n == "Shirt_long"
	if n.begins_with("Pants_"):
		return n == "Pants_long"
	return true


func _init() -> void:
	for kind in ["m_norm", "m_heavy"]:
		var juuri: Node = (load(DIR + kind + ".glb") as PackedScene).instantiate()
		var pois := 0
		for mi in juuri.find_children("*", "MeshInstance3D", true, false):
			if not _pidetaan(String(mi.name)):
				mi.get_parent().remove_child(mi)
				mi.free()
				pois += 1
		var ps := PackedScene.new()
		ps.pack(juuri)
		var tulos := ResourceSaver.save(ps, DIR + kind + "_kaytossa.scn", ResourceSaver.FLAG_COMPRESS)
		print("%s: poistettu %d verkkoa, tallennus %d" % [kind, pois, tulos])
		juuri.free()
	quit()
