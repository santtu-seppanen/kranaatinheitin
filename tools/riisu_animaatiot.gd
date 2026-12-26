extends SceneTree
## Riisuu Quaterniuksen UAL-animaatiopaketista (7 Mt: mallihahmo ja kymmeniä animaatioita) pelin tarvitseman osan:
## luuranko lepoasentoineen ja vain character.gd KAYTOSSA -animaatiot. Tulos assets/characters/ual_kaytossa.scn on
## mpfb_rig.gd:n ANIM_FILE; alkuperäinen glb jätetään viennistä pois (export_presets.cfg), mikä pienentää selaimen
## pelidataa ja käynnistystä. Ajo (kun KAYTOSSA muuttuu): godot --headless --script res://tools/riisu_animaatiot.gd

const LAHDE := "res://assets/characters/UAL1_Standard.glb"
const KOHDE := "res://assets/characters/ual_kaytossa.scn"
const KAYTOSSA := ["Idle", "Crouch_Idle", "Interact", "Idle_Talking", "Fixing_Kneeling", "Hit_Head", "Jog_Fwd", "Walk"]


func _init() -> void:
	var src: Node = (load(LAHDE) as PackedScene).instantiate()
	var usk: Skeleton3D = src.find_children("*", "Skeleton3D")[0]
	var ap: AnimationPlayer = src.find_children("*", "AnimationPlayer")[0]
	var juuri := Node3D.new()
	juuri.name = "UAL"
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	juuri.add_child(sk)
	sk.owner = juuri
	for i in usk.get_bone_count():
		sk.add_bone(usk.get_bone_name(i))
	for i in usk.get_bone_count():
		sk.set_bone_parent(i, usk.get_bone_parent(i))
		sk.set_bone_rest(i, usk.get_bone_rest(i))
	var uusi := AnimationPlayer.new()
	uusi.name = "AnimationPlayer"
	juuri.add_child(uusi)
	uusi.owner = juuri
	var lib := AnimationLibrary.new()
	var vanha := ap.get_animation_library("")
	for n in KAYTOSSA:
		lib.add_animation(n, vanha.get_animation(n).duplicate(true))
	uusi.add_animation_library("", lib)
	var ps := PackedScene.new()
	ps.pack(juuri)
	print("tallennus: ", ResourceSaver.save(ps, KOHDE, ResourceSaver.FLAG_COMPRESS))
	src.free()
	juuri.free()
	quit()
