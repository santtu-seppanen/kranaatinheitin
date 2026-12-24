extends RefCounted
## MPFB/MakeHuman-hahmot (tools/blender/luo_hahmot.py): ruumiintyypin valinta, luuston siistiminen ja Quaterniuksen
## UAL-animaatioiden sovitus MPFB-luurankoon. Luuranko on leivottu T-asentoon kuten Quaterniuksen, joten animaatio
## siirtyy maailmankierron muutoksena lepoasennosta (global delta), ja luuakselien erot (roll) sulavat siihen.
const Lukko := preload("res://scripts/lukko.gd")

const DIR := "res://assets/characters/mpfb/"
const ANIM_FILE := "res://assets/characters/ual_kaytossa.scn"  # UAL-paketista riisuttu (tools/riisu_animaatiot.gd)
const KINDS := ["m_norm", "m_heavy"]  # harjoituksen hahmot: tavallinen ja tukeva miesrunko
const TEX := DIR + "tex/"
const VALMIIT_ANIMAATIOT := DIR + "%s_animaatiot.res"
static var paistaa := false
## Runkojen pituudet (m, luo_hahmot.py:n loki); look.height skaalaa niistä.
const HEIGHT := {"m_norm": 1.793, "m_heavy": 1.781}
## Jalkapohjan nosto (m, mallin mittakaava) animaatioryhmittäin, mitattu `mpfb_hahmot.tscn maa` (alin jalan/kengän piste y = 0:n alla).
## Avain on animaation nimen alku, "" = muut jaloilla tehtävät. Istuessa, ajaessa ja uidessa ei nostoa (sovitus kontaktilla).
const SOLE := {
	"m_norm": {"": 0.034, "Walk": 0.043, "Jog": 0.037, "Sprint": 0.012, "Crouch": 0.009},
	"m_heavy": {"": 0.033, "Walk": 0.041, "Jog": 0.035, "Sprint": 0.010, "Crouch": 0.010},
}
## look.hair (Quaternius-nimi) -> MPFB-hiusverkko (glb:n verkon nimi). "" = kalju.
const HAIR := {"Hair_Buzzed": "short03", "short": "short02", "parted": "short02"}
## look.shoe -> MPFB-kenkä (1..6)
const SHOE := {"saapas": 1}
## Runkoon ja päähän kiinnitettyjen asusteiden luut: paikka on absoluuttinen Quaterniuksen mukaan (attach_shift).
const CORE_BONES := ["Head", "neck_01", "spine_03", "spine_02", "spine_01", "pelvis"]  # ks. Q_ORIGINS
const LEAF_FINGERS := ["thumb", "index", "middle", "ring", "pinky"]

static var _libs := {}  # tyyppi -> AnimationLibrary
## tyyppi -> PackedScene. Pidetään muistissa: muuten glb luetaan levyltä jokaiselle hahmolle (6 ms/hahmo, kun mikään
## ei pidä kohtausta ladattuna; muistista 0,1 ms). Yhdeksän tyyppiä.
static var _scenes := {}
static var _src_lib: AnimationLibrary
static var _src_rest := {}  # luu -> [parent-nimi, rest-kierto paikallinen, rest-paikka]
static var _src_order: Array = []
static var _src_origin := {}  # luu -> rest-origo mallin avaruudessa


## Ruumiintyyppi vartalon mukaan: tukeva (kaljamaha tai leveä) tai tavallinen.
static func kind_for(look: Dictionary) -> String:
	if look.has("mpfb_kind"):
		return String(look.mpfb_kind)
	var belly := float(look.get("belly", 0.0))
	var bulk := float(look.get("bulk", 0.0))
	return "m_heavy" if belly >= 0.55 or bulk >= 0.45 else "m_norm"


static func instantiate(kind: String) -> Node3D:
	var ps: PackedScene = Lukko.hae(_scenes, kind)
	if ps == null:
		ps = load(DIR + kind + "_kaytossa.scn")  # käyttämättömät verkot riisuttu (tools/riisu_hahmot.gd)
		Lukko.aseta(_scenes, kind, ps)
	var s: Node3D = ps.instantiate()
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D")[0]
	_fix_skeleton(sk)
	# MPFB-runko on origoon nähden eri syvyydessä kuin Quaterniuksen (lantio 6 cm edessä): siirretään luusto (ja sen verkot)
	# niin, että lantio on Quaterniuksen paikalla. Hahmon pyörähdys, istuinpaikat ja jalan asettelu pysyvät samoina.
	_load_source()
	var pel := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
	sk.position = Vector3(0.0, 0.0, (_src_origin["pelvis"] as Vector3).z - pel.z)
	return s


static func _fix_skeleton(sk: Skeleton3D) -> void:
	for pair in [["Root", "root"], ["head", "Head"]]:
		var i := sk.find_bone(pair[0])
		if i >= 0:
			sk.set_bone_name(i, pair[1])
			# Skinin sidonnat viittaavat luuhun nimellä: päivitä ne, muuten verkko jää origoon.
			for mi in sk.get_children():
				if mi is MeshInstance3D and (mi as MeshInstance3D).skin != null:
					var skin: Skin = (mi as MeshInstance3D).skin
					for b in skin.get_bind_count():
						if skin.get_bind_name(b) == pair[0]:
							skin.set_bind_name(b, pair[1])
	for lr in ["_l", "_r"]:
		_add_leaf(sk, "ball" + lr, "ball_leaf" + lr, 0.075)
		for f in LEAF_FINGERS:
			var l3 := sk.find_bone("%s_03%s" % [f, lr])
			if l3 >= 0:
				var parent_len := sk.get_bone_rest(l3).origin.length()
				_add_leaf(sk, "%s_03%s" % [f, lr], "%s_04_leaf%s" % [f, lr], parent_len * 0.9)


static func _add_leaf(sk: Skeleton3D, parent: String, leaf: String, length: float) -> void:
	var p := sk.find_bone(parent)
	if p < 0 or sk.find_bone(leaf) >= 0:
		return
	sk.add_bone(leaf)
	var i := sk.find_bone(leaf)
	sk.set_bone_parent(i, p)
	sk.set_bone_rest(i, Transform3D(Basis(), Vector3(0, length, 0)))
	sk.set_bone_pose_position(i, Vector3(0, length, 0))


## UAL-animaatiot sovitettuna tämän tyypin luurankoon (kerran per tyyppi).
static func library(kind: String, model: Node3D, sk: Skeleton3D, base: AnimationLibrary) -> AnimationLibrary:
	if Lukko.on(_libs, kind):
		return Lukko.hae(_libs, kind)
	if not paistaa and ResourceLoader.exists(VALMIIT_ANIMAATIOT % kind):  # sovitettu valmiiksi (tools/paista_maailma.gd)
		Lukko.aseta(_libs, kind, load(VALMIIT_ANIMAATIOT % kind))
		return Lukko.hae(_libs, kind)
	_load_source()
	var skpath := str(model.get_path_to(sk))
	var n := sk.get_bone_count()
	# MPFB: rest-kierrot maailmassa (lehtiluut mukana, ne perivät vanhemmaltaan).
	var m_par: Array[int] = []
	var m_rest_local: Array[Quaternion] = []
	var m_rg: Array[Quaternion] = []
	var m_name: Array[String] = []
	for i in n:
		m_par.append(sk.get_bone_parent(i))
		m_rest_local.append(sk.get_bone_rest(i).basis.get_rotation_quaternion())
		m_name.append(sk.get_bone_name(i))
	for i in n:
		var p := m_par[i]
		m_rg.append((m_rg[p] if p >= 0 else Quaternion.IDENTITY) * m_rest_local[i])
	# Lähde: rest-kierrot maailmassa.
	var s_rg := {}
	for nm: String in _src_order:
		var info: Array = _src_rest[nm]
		var p: String = info[0]
		s_rg[nm] = (s_rg[p] if p != "" else Quaternion.IDENTITY) * (info[1] as Quaternion)
	# Pelvis-paikan siirtymä: lähteen lantio vs MPFB:n lantio (korkeuksien suhde).
	var pel_u: Vector3 = _src_rest["pelvis"][2]
	var pel_m := sk.get_bone_rest(sk.find_bone("pelvis")).origin
	var k_pos := pel_m.length() / maxf(pel_u.length(), 0.001)
	var root_u: Quaternion = s_rg["root"]
	var root_m: Quaternion = m_rg[sk.find_bone("root")]
	var lib := AnimationLibrary.new()
	for an in base.get_animation_list():
		var src: Animation = base.get_animation(an)
		var dst := Animation.new()
		dst.length = src.length
		dst.loop_mode = src.loop_mode
		var rot_track := {}
		var pos_track := -1
		for t in src.get_track_count():
			var path := str(src.track_get_path(t))
			var bn := path.get_slice(":", 1)
			if src.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				rot_track[bn] = t
			elif src.track_get_type(t) == Animation.TYPE_POSITION_3D and bn == "pelvis":
				pos_track = t
		var steps := maxi(int(ceil(src.length * 30.0)), 1)
		var tracks: Array[int] = []
		var is_src: Array[bool] = []
		for i in n:
			var has: bool = s_rg.has(m_name[i])
			is_src.append(has)
			var ti := -1
			if has:
				ti = dst.add_track(Animation.TYPE_ROTATION_3D)
				dst.track_set_path(ti, "%s:%s" % [skpath, m_name[i]])
				dst.track_set_interpolation_type(ti, Animation.INTERPOLATION_LINEAR)
			tracks.append(ti)
		var ptrack := -1
		if pos_track >= 0:
			ptrack = dst.add_track(Animation.TYPE_POSITION_3D)
			dst.track_set_path(ptrack, "%s:pelvis" % skpath)
		for s in steps + 1:
			var tm := minf(float(s) / 30.0, src.length)
			# lähteen paikalliset kierrot -> maailman kierrot
			var gu := {}
			for nm: String in _src_order:
				var info: Array = _src_rest[nm]
				var lq: Quaternion = info[1]
				if rot_track.has(nm):
					lq = src.rotation_track_interpolate(rot_track[nm], tm)
				var p: String = info[0]
				gu[nm] = (gu[p] if p != "" else Quaternion.IDENTITY) * lq
			var gm: Array[Quaternion] = []
			for i in n:
				var q: Quaternion
				if is_src[i]:
					q = (gu[m_name[i]] as Quaternion) * (s_rg[m_name[i]] as Quaternion).inverse() * m_rg[i]
				else:
					q = (gm[m_par[i]] if m_par[i] >= 0 else Quaternion.IDENTITY) * m_rest_local[i]
				gm.append(q)
			for i in n:
				if tracks[i] < 0:
					continue
				var pq: Quaternion = gm[m_par[i]] if m_par[i] >= 0 else Quaternion.IDENTITY
				dst.rotation_track_insert_key(tracks[i], tm, (pq.inverse() * gm[i]).normalized())
			if ptrack >= 0:
				var pu := src.position_track_interpolate(pos_track, tm)
				# lähteen siirtymä lepopaikasta maailmaan, skaalaus jalkojen pituuden suhteessa, MPFB:n juuren kehykseen
				var d_world := root_u * (pu - pel_u)
				dst.position_track_insert_key(ptrack, tm, pel_m + root_m.inverse() * d_world * k_pos)
		lib.add_animation(an, dst)
	Lukko.aseta(_libs, kind, lib)
	return lib


static func _load_source() -> void:
	if _src_lib != null:
		return
	var scene: Node = load(ANIM_FILE).instantiate()
	var usk: Skeleton3D = scene.find_children("*", "Skeleton3D")[0]
	for i in usk.get_bone_count():
		var p := usk.get_bone_parent(i)
		var nm := usk.get_bone_name(i)
		_src_order.append(nm)
		_src_rest[nm] = [usk.get_bone_name(p) if p >= 0 else "", usk.get_bone_rest(i).basis.get_rotation_quaternion(), usk.get_bone_rest(i).origin]
		_src_origin[nm] = usk.get_bone_global_rest(i).origin
	_src_lib = AnimationLibrary.new()
	scene.free()


## Näytä vain valitut osat: hius (HAIR-avain), kenkä, paita ja housut. Palauttaa {mesh-nimi: MeshInstance3D}.
static func meshes(sk: Skeleton3D) -> Dictionary:
	var out := {}
	for mi in sk.get_children():
		if mi is MeshInstance3D:
			out[String(mi.name).trim_prefix("Human_")] = mi
	return out


## Mesh-nimestä tekstuuri jaetusta kansiosta (glb:ssä ei ole kuvia).
static func texture_for(mesh_name: String, kind: String) -> Texture2D:
	var f := ""
	if mesh_name == "Body":
		f = "skin_%s.jpg" % kind
	elif mesh_name.begins_with("eyebrow"):
		f = "eyebrow001.png"
	elif mesh_name.begins_with("eyelashes"):
		f = "eyelashes02.png"
	elif mesh_name == "low-poly":
		f = "brown_eye.png"
	elif mesh_name.begins_with("shoes"):
		f = mesh_name + "_diffuse.jpg"
	elif mesh_name.begins_with("Shirt") or mesh_name.begins_with("Pants"):
		return null
	else:
		f = mesh_name + "_diffuse.png"
	var path := TEX + f
	return load(path) if ResourceLoader.exists(path) else null


static func mesh_key(mi: MeshInstance3D) -> String:
	return String(mi.name).trim_prefix("Human_")


## Pään ja kaulan asusteiden (kypärä, kuulosuojaimet) mitat on sovitettu Quaterniuksen hahmomallin luiden
## lepopaikkoihin; MPFB:n pääluu on eri korkeudella. Kohde on absoluuttinen (Quaterniuksen paikka), joten siirtymä
## on Q-luun paikka - M-luun paikka (luuston siirto mukana). Paikat on mitattu kerran Quaterniuksen Superhero-
## miesmallista (Universal Base Characters, CC0, pituus 1,8 m) eikä mallia tarvitse enää ladata pelin mukana.
const Q_ORIGINS := {
	"Head": Vector3(0.0, 1.5998, -0.0174), "neck_01": Vector3(0.0, 1.5205, -0.0414),
	"spine_03": Vector3(0.0, 1.3109, 0.0069), "spine_02": Vector3(0.0, 1.1778, 0.0039),
	"spine_01": Vector3(0.0, 1.0720, -0.0069), "pelvis": Vector3(0.0, 0.9491, -0.0430),
}


static func attach_shift(sk: Skeleton3D, bone: String, kind: String) -> Vector3:
	if not bone in CORE_BONES:
		return Vector3.ZERO
	var i := sk.find_bone(bone)
	if i < 0:
		return Vector3.ZERO
	var q: Vector3 = Q_ORIGINS[bone]
	# Quaternius-hahmo on skaalattu look.height / 1,8 ja MPFB-hahmo look.height / runkopituus: Q-paikka muunnetaan MPFB:n mittakaavaan.
	q *= float(HEIGHT.get(kind, 1.8)) / 1.8
	return q - sk.transform * sk.get_bone_global_rest(i).origin
