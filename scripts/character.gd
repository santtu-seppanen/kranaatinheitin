extends Node3D
## Hahmo: MPFB/MakeHuman-runko (tools/blender/luo_hahmot.py, CC0) ja Quaterniuksen Universal Animation Library (CC0).
## Kasvot -Z-suuntaan. Animaatiota edistetään käsin, jotta luiden ohitukset ja IK (kädet käsipyörillä, kranaatissa,
## kiikarissa) voidaan lisätä animaation päälle samassa ruudussa. Tässä pelissä kaikki hahmot ovat maastopuvussa,
## joten vaatetus on yksi jaettu materiaali (looks.gd camo_material) eikä hahmokohtaisia kankaita tehdä.

const REST_HEIGHT := 1.8
const DEFAULT_MUSCLE := -0.85  # pohjamalli on superhero: tavallisilla ihmisillä lihakset pienemmiksi
const Lukko := preload("res://scripts/lukko.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Juoksu := preload("res://scripts/juoksu.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const ClothFit := preload("res://scripts/cloth_fit.gd")
const MPFB_HAIR_SHADER := "res://shaders/mpfb_hair.gdshader"

static var _lib: AnimationLibrary
## Asennonlaskennan mittaus (main.gd --mittaa): mikrosekuntia yhteensä ja laskettuja asentoja.
static var profile := false
static var prof_us := 0
static var prof_n := 0
static var prof_niv := 0
static var prof_lap := 0

var skeleton: Skeleton3D
var anim: AnimationPlayer
var model: Node3D
var _mpfb_kind := ""
var _sole := {}  # jalkapohjan nosto animaatioryhmittäin (Mpfb.SOLE)
var _scale := 1.0
var body_mat: ShaderMaterial  # tyhjä (pose.gd lukee): MPFB-vaatteissa ei ole varjostinparametreja
var born_frame := 0  # setup-kutsun ruutu
var profile_key := ""
var body_mi: MeshInstance3D  # vartalon verkko
var body_shape := {}
var shoe_type := "saapas"

var _overrides := {}  # luu -> [akseli hahmon avaruudessa, kulma]
var _ik := {}  # nimi -> [luu a, luu b, luu c, kohde, polvi/kyynärpää-suunta, loppuluun lisäkierto] (hahmon avaruudessa)
var _open := {}  # "_l"/"_r" -> sormien suoristuksen paino 0..1 (set_open_hand)
var _thumb_flat := {}  # "_l"/"_r" -> true: peukalon kärki kämmenen tasoon (set_open_hand thumb_flat)
var _grip := {}  # "_l"/"_r" -> [{luu: Quaternion}, esineen akseli käden luun avaruudessa, pysty-paino, pysty-max]
## true: nivelrajat pois (Nivelet): raajat saavat olla miten vain. Tavallisesti false: ohitukset, IK ja otteet
## rajataan ihmisen liikelaajuuksiin.
var vapaat_nivelet := false
var lapimenot := true  # kehon omat läpimenot korjataan (Lapimenot)
var lapimeno_korjaukset := 0
var nivel_korjaukset := 0  # viimeisen asennon rajattujen luiden määrä (testit)
var _override_base := {}  # luu-indeksi -> animaation kierto ennen ohitusta (Nivelet.rajaa_kohti)
var _current := ""
var _head_bone := -1

## look: shirt, pants, shoes, skin, hair, beard, height (m), belly, bulk, shoulders, muscle.
func setup(look: Dictionary) -> void:
	_setup_mpfb(look)


func _setup_mpfb(look: Dictionary) -> void:
	var kind := Mpfb.kind_for(look)
	_mpfb_kind = kind
	born_frame = Engine.get_process_frames()
	shoe_type = String(look.get("shoe", "saapas"))
	var height := float(look.get("height", REST_HEIGHT))
	profile_key = "mpfb_%s_%.3f_%s" % [kind, height, shoe_type]
	model = Mpfb.instantiate(kind)
	add_child(model)
	model.rotation.y = PI
	model.scale = Vector3.ONE * (height / float(Mpfb.HEIGHT[kind]))
	_scale = model.scale.y
	_sole = (Mpfb.SOLE[kind] as Dictionary).duplicate()
	model.position.y = float(_sole[""]) * _scale
	skeleton = model.find_children("*", "Skeleton3D")[0]
	body_shape = {"belly": float(look.get("belly", 0.0)), "bulk": float(look.get("bulk", 0.0)),
		"shoulders": float(look.get("shoulders", 0.0)), "muscle": float(look.get("muscle", DEFAULT_MUSCLE))}
	body_mat = ShaderMaterial.new()  # tyhjä: pose.gd lukee varjostinparametreja, MPFB-vaatteissa ei ole
	var hair_color: Color = look.get("hair_color", Color(0.25, 0.18, 0.12))
	var skin: Color = look.get("skin", Color(1.0, 0.95, 0.92))
	var shirt_kind := String(look.get("mpfb_shirt", "long"))
	var pants_kind := String(look.get("mpfb_pants", "long"))
	var hair_name: String = Mpfb.HAIR.get(String(look.get("hair", "Hair_Buzzed")), "")
	var shoe_n: int = Mpfb.SHOE.get(shoe_type, 1)
	# Maastopuvun kangas on kaikilla sama (looks.gd camo_material): jaettu materiaali, jolloin hahmot piirtyvät
	# samalla varjostimella eikä jokaiselle synny omaa kangasmateriaaliaan.
	var cloth: Material = look.get("cloth_mat")
	var fit_shirt_mi: MeshInstance3D = null
	var fit_pants_mi: MeshInstance3D = null
	var parts := Mpfb.meshes(skeleton)
	var turhat: Array[MeshInstance3D] = []
	for nm: String in parts:
		var mi: MeshInstance3D = parts[nm]
		var show := true
		if nm.begins_with("short") or nm.begins_with("long") or nm.begins_with("bob") or nm.begins_with("ponytail") \
				or nm.begins_with("braid") or nm.begins_with("afro"):
			show = nm == hair_name
			if show:
				mi.material_override = _hair_mat(Mpfb.mesh_key(mi), hair_color)
		elif nm.begins_with("shoes"):
			show = nm == "shoes%02d" % shoe_n
			if show:
				mi.material_override = _tint_mat(Mpfb.mesh_key(mi), look.get("shoes", Color(0.12, 0.1, 0.1)), 0.7)
		elif nm.begins_with("Shirt_"):
			show = nm == "Shirt_" + shirt_kind
			if show:
				# shirt_mat: paidalle oma jaettu materiaali (harjoituksen johtajan oranssi huomiotakki); muuten
				# sama maastopuvun kangas kuin housuilla.
				mi.material_override = look.get("shirt_mat", cloth)
				fit_shirt_mi = mi
		elif nm.begins_with("Pants_"):
			show = nm == "Pants_" + pants_kind
			if show:
				mi.material_override = cloth
				fit_pants_mi = mi
		elif nm == "Body":
			body_mi = mi
			mi.material_override = _tint_mat(Mpfb.mesh_key(mi), skin, 0.62)
		elif nm.begins_with("eyebrow"):
			mi.material_override = _hair_mat(Mpfb.mesh_key(mi), hair_color)
		elif nm.begins_with("eyelashes"):
			mi.material_override = _hair_mat(Mpfb.mesh_key(mi), hair_color.darkened(0.5))
		elif nm == "low-poly":
			mi.material_override = _tint_mat(Mpfb.mesh_key(mi), Color.WHITE, 0.25)
		if not show:
			turhat.append(mi)
	# Käyttämättömät kampaukset, kengät ja vaatekappaleet pois luurangosta: piilossakin ne ovat solmuja, joiden
	# verkot ja nahat (Skin) pidetään muistissa ja käydään läpi jokaisessa puun päivityksessä.
	for mi in turhat:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	body_mi.set_meta("body", true)
	# Paidan helma (cloth_fit.gd): roikkuu housujen päällä.
	if fit_shirt_mi != null:
		ClothFit.shirt(fit_shirt_mi, skeleton, float(look.get("fit_shirt", 1.0)), fit_pants_mi)
	var q: int = Settings.get_v("quality")
	if q <= 1:
		for gi in model.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).visibility_range_end = [60.0, 90.0][q]
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.add_animation_library("", Mpfb.library(kind, model, skeleton, _library()))
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	play("Idle", 0.0)
	anim.seek(randf() * 2.0, true)


## Jaetut materiaalit: iho, silmät, kengät ja kampaukset ovat kaikilla saman mallin hahmoilla samat, joten sama
## materiaali kelpaa kaikille (ennen jokainen hahmo teki omansa: 6 hahmoa x 6 materiaalia).
static var _mats := {}


static func _shared(key: String, make: Callable) -> Material:
	var m: Material = Lukko.hae(_mats, key)
	if m == null:
		m = make.call()
		Lukko.aseta(_mats, key, m)
	return m


## Ihon, silmien ja kenkien materiaali: jaettu tekstuuri kerrotaan värillä.
func _tint_mat(mesh_key: String, color: Color, rough: float) -> Material:
	var kind := _mpfb_kind
	return _shared("tint/%s/%s/%s/%.2f" % [mesh_key, kind, color.to_html(), rough], func() -> Material:
		var d := StandardMaterial3D.new()
		d.albedo_texture = Mpfb.texture_for(mesh_key, kind)
		d.albedo_color = color
		d.roughness = rough
		return d)


## Hiukset ja kulmat: tekstuurin kirkkaus antaa suortuvat, väri tulee look-arvosta.
func _hair_mat(mesh_key: String, color: Color) -> Material:
	var kind := _mpfb_kind
	return _shared("hair/%s/%s/%s" % [mesh_key, kind, color.to_html()], func() -> Material:
		var sm := ShaderMaterial.new()
		sm.shader = load(MPFB_HAIR_SHADER)
		sm.set_shader_parameter("tex", Mpfb.texture_for(mesh_key, kind))
		sm.set_shader_parameter("color", color)
		return sm)


## Seisoskelu ilman jatkuvaa hytkettä: lepoanimaatio pysähtyy asentoonsa ja liikahtaa vain välillä (satunnaisesti
## muutaman sekunnin välein, 1–2 s kerrallaan).
const LEPO := ["Idle", "Crouch_Idle"]
var _lepo_t := 0.0  # aika animaation alusta
var _lepo_seuraava := 0.0  # seuraavan liikahduksen alku
var _lepo_liike := 0.0  # liikahdusta jäljellä
var _nopeus := 1.0
var _pysahtynyt_laskettu := false


func _lepo(delta: float) -> void:
	if not _current in LEPO:
		return
	var ennen := _lepo_t
	_lepo_t += delta
	# Siirtymä edellisestä animaatiosta loppuun. Piilosta tuleva hahmo saa kertyneen ajan kerralla: sekin ruutu ajetaan.
	if ennen < 0.6:
		return
	if _lepo_liike > 0.0:
		_lepo_liike -= delta
	elif _lepo_t >= _lepo_seuraava:
		_lepo_liike = randf_range(1.0, 2.0)
		_lepo_seuraava = _lepo_t + randf_range(4.0, 10.0)
	anim.speed_scale = _nopeus if _lepo_liike > 0.0 else 0.0


func play(anim_name: String, blend := 0.2, speed := 1.0) -> void:
	_nopeus = speed
	if _current == anim_name:
		if not anim_name in LEPO:
			anim.speed_scale = speed
		return
	_lepo_t = 0.0
	_lepo_liike = 0.0
	_lepo_seuraava = randf_range(2.0, 8.0)
	_current = anim_name
	anim.speed_scale = speed
	anim.play(anim_name, blend)
	_lift_sole(anim_name)


## Sama animaatio alusta (esim. kirveen isku uudestaan).
func restart(anim_name: String, blend := 0.1, speed := 1.0) -> void:
	_nopeus = speed
	_lepo_t = 0.0
	_current = anim_name
	anim.speed_scale = speed
	anim.play(anim_name, blend)
	anim.seek(0.0, true)
	_lift_sole(anim_name)


## Malli kengänpohjan verran ylös animaation mukaan (SOLE).
func _lift_sole(anim_name: String) -> void:
	var lift: float = _sole[""]
	for pre: String in _sole:
		if pre != "" and anim_name.begins_with(pre):
			lift = _sole[pre]
	model.position.y = lift * _scale


## Laskettu asento animaation päälle (juoksu.gd): hölkkä vauhdilla v (m/s, 0 = ei juokse) tai korkea polviasento. Kutsu
## joka ruutu; paino liukuu, joten vaihto kävelyyn tai seisomaan on pehmeä. heti = ilman liukua.
var _juoksu_v := 0.0
var _juoksu_vaihe := 0.0
var _juoksu_w := 0.0
var _juoksee := false
var _polvi := false
var _polvi_w := 0.0


func liiku(v: float, polvi := false, heti := false) -> void:
	_juoksee = v > 0.0
	if _juoksee:
		_juoksu_v = v
	_polvi = polvi
	if heti:
		_juoksu_w = 1.0 if _juoksee else 0.0
		_polvi_w = 1.0 if _polvi else 0.0


func _laskettu_asento(delta: float) -> void:
	_juoksu_w = move_toward(_juoksu_w, 1.0 if _juoksee else 0.0, delta / 0.22)
	_polvi_w = move_toward(_polvi_w, 1.0 if _polvi else 0.0, delta / 0.5)
	if _juoksu_w > 0.0:
		_juoksu_vaihe = fposmod(_juoksu_vaihe + delta * Juoksu.tahti(_juoksu_v), 1.0)
		if _polvi_w < 1.0:
			Juoksu.juokse(self, _juoksu_vaihe, _juoksu_v, smoothstep(0.0, 1.0, _juoksu_w))
	if _polvi_w > 0.0:
		Juoksu.polvistu(self, smoothstep(0.0, 1.0, _polvi_w))


func current() -> String:
	return _current


func anim_length(anim_name: String) -> float:
	return anim.get_animation(anim_name).length


## Kiertää luuta hahmon omassa avaruudessa (esim. Vector3.RIGHT = eteen/taakse heilautus) animaation päälle.
func set_override(bone: String, axis: Vector3, angle: float) -> void:
	_overrides[bone] = [axis, angle]


func clear_overrides() -> void:
	_overrides.clear()
	_override_base.clear()


## Kaksiniveinen IK: ketju a -> b -> c (esim. reisi, sääri, jalkaterä) kurottaa c:n kohteeseen,
## taipuen pole-pisteen suuntaan. Kohde ja pole hahmon avaruudessa; päivitetään joka ruutu.
## twist: loppuluun (käsi, jalkaterä) lisäkierto hahmon avaruudessa ratkaisun jälkeen (esim. kämmen reiden suuntaan).
func set_ik(chain: String, a: String, b: String, c: String, target: Vector3, pole: Vector3, twist := Basis()) -> void:
	_ik[chain] = [a, b, c, target, pole, twist]


## Loppuluun (käsi, jalkaterä) asento suoraan hahmon avaruudessa painolla w (0 = IK:n tulos, 1 = orient), kun
## suhteellinen kierto (twist) vaihtelisi kyynärvarren asennon mukana. Kutsu set_ik:n jälkeen.
func set_ik_orient(chain: String, orient: Basis, w: float) -> void:
	if _ik.has(chain):
		var c: Array = _ik[chain]
		c.resize(8)
		c[6] = orient
		c[7] = w


## Avoin kämmen kontaktiin: sormien paikalliset kierrot animaatiosta kohti lepoasentoa (suorat sormet) painolla w,
## peukalo puolella painolla (lepoasennossa se sojottaisi kämmenpuolelle). Lr "_l"/"_r"; kutsu joka ruutu otteen ajan,
## clear_ik nollaa. Paikallinen kierto kohti lepoa, joten vasen ja oikea ovat peilikuvat ilman etumerkkejä.
## thumb_flat: peukalon kärki nostetaan kämmenen tasoon (ks. _flat_thumb), kun kämmen painaa vaatetta (tanssin selkäkäsi).
func set_open_hand(lr: String, w: float, thumb_flat := false) -> void:
	_open[lr] = clampf(w, 0.0, 1.0)
	if thumb_flat:
		_thumb_flat[lr] = true
	else:
		_thumb_flat.erase(lr)


## Sylinteriote (scripts/ote.gd): sormien paikalliset kierrot asetetaan joka ruutu animaation päälle. pysty (Ote.hold):
## {"up", "f", "n", "a": esineen akseli ja käden kehys käden luun avaruudessa, "w": paino 0..1, "kyynarpaa": saa
## koukistaa kyynärpäätä}; tyhjä = esine seuraa kättä sellaisenaan.
func set_grip(lr: String, rots: Dictionary, pysty := {}) -> void:
	# Sormien kierrot ovat paikallisia ja vakioita: nivelrajat kerran tässä, ei joka ruudulla (Nivelet).
	var r2 := {}
	for i: int in rots:
		r2[i] = rots[i] if vapaat_nivelet or Nivelet.pois else Nivelet.rajaa_kierto(self, i, rots[i])
	_grip[lr] = [r2, pysty]


## Otteessa olevan esineen tavoiteltu yläsuunta maailmassa (pysty-otteella; oletus ylös). Juominen: tölkin suu kohti
## suuta (esim. ylös kallistettuna kasvoja kohti). Vector3.ZERO palauttaa pystyn.
func set_grip_up(lr: String, world_up: Vector3) -> void:
	if not _grip.has(lr) or (_grip[lr][1] as Dictionary).is_empty():
		return
	var p: Dictionary = _grip[lr][1]
	if world_up.length() < 1e-4:
		p.erase("want")
	else:
		p["want"] = world_up.normalized()


func clear_grip(lr: String) -> void:
	_grip.erase(lr)


func has_grip(lr: String) -> bool:
	return _grip.has(lr)


func _apply_grip_fingers() -> void:
	for lr: String in _grip:
		var rots: Dictionary = _grip[lr][0]
		for bi: int in rots:
			skeleton.set_bone_pose_rotation(bi, rots[bi])


## Ihmisen nivelten liikeradat (astetta, animaation asennosta lähtien; vrt. AAOS:n normaalit liikelaajuudet: ranne
## koukistus 80, ojennus 70, värttinäluun puolelle 20, kyynärluun puolelle 30, kyynärvarsi kierto 80 + 80,
## kyynärpää koukistus 150). Hieman normaalia pienemmät, jotta asento näyttää luontevalta eikä ääriasennolta.
const WRIST_FLEX := 70.0
const WRIST_EXT := 60.0
const WRIST_RADIAL := 18.0
const WRIST_ULNAR := 28.0
const FOREARM_TWIST := 75.0
const ELBOW_MAX := 140.0
const ELBOW_ADD := 100.0  # kyynärpää koukistuu animaatiosta enintään näin paljon
const PYSTY_ELBOW_FROM := 12.0  # kyynärpää koukistuu vasta, kun ranne ja kyynärvarsi jättävät näin paljon kallistusta


## Pitää otteessa olevan esineen pystyssä ihmisen nivelten rajoissa: ensin kyynärvarren kierto (pronaatio/supinaatio:
## värttinäluu kiertyy kyynärluun ympäri, joten kierto tehdään kyynärvarren luuhun eikä ranteeseen, ja käsi kiertyy sen
## mukana), sitten ranteen koukistus/ojennus ja sivutaivutus. Jos esine jää yhä vinoon (roikkuva käsi: tölkki
## vaakatasossa, eikä ranne taivu niin), kyynärpää koukistuu eteen (juoma kädessä: kyynärpää koukussa, peukalo ylös)
## ja ranne tarkennetaan uudestaan. IK:n kättä (set_ik) ei siirretä: silloin vain ranne ja kyynärvarren kierto.
func _apply_grip_upright() -> void:
	for lr: String in _grip:
		var p: Dictionary = _grip[lr][1]
		if p.is_empty() or float(p.get("w", 0.0)) <= 0.0:
			continue
		var w: float = p.w
		var hi := skeleton.find_bone("hand" + lr)
		var li := skeleton.find_bone("lowerarm" + lr)
		var ui := skeleton.find_bone("upperarm" + lr)
		if hi < 0 or li < 0 or ui < 0:
			continue
		var to_sk := (global_transform * model.transform * skeleton.transform).basis.orthonormalized().inverse()
		var want := (to_sk * (p.get("want", Vector3.UP) as Vector3)).normalized()  # set_grip_up: esim. juodessa kallistettu
		# Ensin pelkkä ranne ja kyynärvarren kierto. Jos esine jää yli PYSTY_ELBOW_FROM vinoon, ne perutaan ja kyynärpää
		# koukistuu ensin (roikkuva käsi, peukalo eteen: 90° koukistus nostaa peukalon ylös), sitten ranne tarkentaa.
		var lq := skeleton.get_bone_pose_rotation(li)
		var hq := skeleton.get_bone_pose_rotation(hi)
		var tot := {"twist": 0.0, "flex": 0.0, "dev": 0.0}
		_upright_wrist(lr, p, want, w, tot)
		var ik_arm := false
		for chain in _ik:
			if _ik[chain][2] == "hand" + lr:
				ik_arm = true
		if not bool(p.get("kyynarpaa", true)) or ik_arm:
			continue
		var u0: Vector3 = (skeleton.get_bone_global_pose(hi).basis.orthonormalized() * (p.up as Vector3)).normalized()
		if rad_to_deg(u0.angle_to(want)) <= PYSTY_ELBOW_FROM:
			continue
		skeleton.set_bone_pose_rotation(li, lq)
		skeleton.set_bone_pose_rotation(hi, hq)
		# Kyynärpään koukistus eteen: akseli olkavarren ja vartalon etusuunnan ristitulo (sama kummallekin kädelle).
		var ug := skeleton.get_bone_global_pose(ui)
		var lg := skeleton.get_bone_global_pose(li)
		var hg := skeleton.get_bone_global_pose(hi)
		var upper := (lg.origin - ug.origin).normalized()
		var fore := (hg.origin - lg.origin).normalized()
		var front := (to_sk * (global_basis.orthonormalized() * Vector3(0, 0, -1))).normalized()
		var ax := upper.cross(front)
		if ax.length() > 0.1:
			ax = ax.normalized()
			var u: Vector3 = (hg.basis.orthonormalized() * (p.up as Vector3)).normalized()
			var bent := rad_to_deg(upper.angle_to(fore))
			var lim := deg_to_rad(clampf(ELBOW_MAX - bent, 0.0, ELBOW_ADD))
			var d := clampf(_best_angle(u, want, ax), 0.0, lim) * w
			_set_global_rot(li, Basis(ax, d) * lg.basis.orthonormalized())
		tot = {"twist": 0.0, "flex": 0.0, "dev": 0.0}
		_upright_wrist(lr, p, want, w, tot)


## Kulma akselin ax ympäri, jolla vektori u kääntyy lähimmäs vektoria want.
static func _best_angle(u: Vector3, want: Vector3, ax: Vector3) -> float:
	var up := u - ax * u.dot(ax)
	var wp := want - ax * want.dot(ax)
	if up.length() < 1e-4 or wp.length() < 1e-4:
		return 0.0
	return atan2(ax.dot(up.cross(wp)), up.dot(wp))


## Kyynärvarren kierto ja ranteen kaksi akselia, kukin rajoissaan (tot = tähän mennessä käytetyt kulmat, rad).
func _upright_wrist(lr: String, p: Dictionary, want: Vector3, w: float, tot: Dictionary) -> void:
	var hi := skeleton.find_bone("hand" + lr)
	var li := skeleton.find_bone("lowerarm" + lr)
	var steps := [["twist", -FOREARM_TWIST, FOREARM_TWIST], ["flex", -WRIST_EXT, WRIST_FLEX], ["dev", -WRIST_ULNAR, WRIST_RADIAL]]
	for st in steps:
		var hg := skeleton.get_bone_global_pose(hi)
		var hb := hg.basis.orthonormalized()
		var u: Vector3 = (hb * (p.up as Vector3)).normalized()
		var f: Vector3 = (hb * (p.f as Vector3)).normalized()
		var n: Vector3 = (hb * (p.n as Vector3)).normalized()
		var a: Vector3 = (hb * (p.a as Vector3)).normalized()
		var ax: Vector3
		match st[0]:
			"twist":
				ax = (hg.origin - skeleton.get_bone_global_pose(li).origin).normalized()  # kyynärvarren akseli
			"flex":
				ax = f.cross(n).normalized()  # + = sormet kohti kämmenen puolta
			_:
				ax = f.cross(a).normalized()  # + = peukalon (värttinäluun) puolelle
		var cur: float = tot[st[0]]
		var lo := deg_to_rad(st[1])
		var hi_l := deg_to_rad(st[2])
		var nxt := clampf(cur + _best_angle(u, want, ax) * w, lo, hi_l)
		var d := nxt - cur
		tot[st[0]] = nxt
		if absf(d) < 1e-5:
			continue
		if st[0] == "twist":
			var lg := skeleton.get_bone_global_pose(li)
			_set_global_rot(li, Basis(ax, d) * lg.basis.orthonormalized())
		else:
			_set_global_rot(hi, Basis(ax, d) * hb)


## Yksi IK-ketju pois (muut ja ote jäävät).
func clear_ik_chain(chain: String) -> void:
	_ik.erase(chain)


func clear_ik() -> void:
	_ik.clear()
	_open.clear()
	_thumb_flat.clear()
	remove_meta("kosketus_luut")  # tarkoituksellinen kämmenkosketus


## Luun paikka tämän solmun avaruudessa.
func bone_position(bone: String) -> Vector3:
	var p := skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	return (model.transform * skeleton.transform * p)


## Luun nykyinen kierto lepoasennosta hahmon avaruudessa (esim. päänkallistus: kierrä sillä lepoasennon siirtymä).
func bone_delta(bone: String) -> Basis:
	var i := skeleton.find_bone(bone)
	var m := (model.transform * skeleton.transform).basis
	return m * (skeleton.get_bone_global_pose(i).basis * skeleton.get_bone_global_rest(i).basis.inverse()) * m.inverse()


## Kiinnittää solmun luuhun; offset hahmon avaruudessa lepoasennosta, pysyy pystyssä lepoasennossa.
func attach(bone: String, node: Node3D, offset: Vector3) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skeleton.add_child(ba)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var inv_model := (model.transform * skeleton.transform).affine_inverse()
	var target := rest.origin + (inv_model.basis * offset)
	if _mpfb_kind != "":
		target += Mpfb.attach_shift(skeleton, bone, _mpfb_kind)
	node.transform = Transform3D(rest.basis.inverse() * inv_model.basis, rest.basis.inverse() * (target - rest.origin))
	ba.add_child(node)
	return ba


## Kaukana tai piilossa olevat hahmot päivittyvät harvemmin (luuston animaatio ja IK ovat kalliita: kylässä on
## 130-190 hahmoa): kertynyt aika ajetaan kerralla, joten animaatio ei hidastu. Lähellä joka ruutu.
const LOD_STEPS := [[35.0, 1], [80.0, 2], [160.0, 4], [INF, 8]]
static var _cam_frame := -1
static var _cam_pos := Vector3.INF
var _pending := 0.0
var _phase := -1


func _lod_interval() -> int:
	var f := Engine.get_process_frames()
	if f != _cam_frame:
		_cam_frame = f
		var cam := get_viewport().get_camera_3d()
		_cam_pos = cam.global_position if cam != null else Vector3.INF
	if _cam_pos == Vector3.INF:
		return 1
	var d := global_position.distance_to(_cam_pos)
	for st in LOD_STEPS:
		if d < st[0]:
			return st[1]
	return 8


func _process(delta: float) -> void:
	if anim == null:
		return
	_pending += delta
	if not is_visible_in_tree():
		_pending = minf(_pending, 2.0)  # piilossa ei päivitetä; näkyviin tullessa animaatio jatkuu luontevasti
		return
	var every := _lod_interval()
	if every > 1:
		if _phase < 0:
			_phase = get_instance_id() % 8
		if (Engine.get_process_frames() + _phase) % every != 0:
			return
	delta = _pending
	_pending = 0.0
	_lepo(delta)
	# Pysähtynyt lepoasento ilman IK:ta ja ohituksia: asento ei muutu, joten sitä ei lasketa uudelleen (läpimenot ja
	# nivelrajat ovat asennon kallein osa). Ensimmäinen pysähtynyt ruutu lasketaan vielä.
	var pysahtynyt := _current in LEPO and anim.speed_scale == 0.0 and _ik.is_empty() and _overrides.is_empty() \
		and not _juoksee and _juoksu_w == 0.0 and not _polvi and _polvi_w == 0.0
	if pysahtynyt and _pysahtynyt_laskettu:
		return
	_pysahtynyt_laskettu = pysahtynyt
	_update_pose(delta)


## Laskee asennon heti (lepo, animaatio, ohitukset ja IK), jotta paistettu verkko ja luiden paikat ovat ajan tasalla
## ilman ruudun odotusta (Contact.resolve, Pose.sit).
func refresh_pose() -> void:
	if anim != null:
		_update_pose(0.0)


func _update_pose(delta: float) -> void:
	var _t0 := Time.get_ticks_usec() if profile else 0
	# Luut, joilla ei ole animaatioraitaa, eivät nollaudu itsestään: palautetaan lepoon ennen animaatiota.
	for bone in _overrides:
		var bi := skeleton.find_bone(bone)
		skeleton.set_bone_pose_rotation(bi, skeleton.get_bone_rest(bi).basis.get_rotation_quaternion())
	# IK-ketjujen luiden paikat lepoon: animaatiossa ei ole niille paikkaraitoja, joten virhe ei saa kertyä.
	for chain in _ik:
		for bn in _ik[chain].slice(0, 3):
			var bj := skeleton.find_bone(bn)
			skeleton.set_bone_pose_position(bj, skeleton.get_bone_rest(bj).origin)
			skeleton.set_bone_pose_scale(bj, Vector3.ONE)
	anim.advance(delta)
	_laskettu_asento(delta)
	var to_skel := (model.transform * skeleton.transform).basis.inverse()
	for bone in _overrides:
		var o: Array = _overrides[bone]
		if is_zero_approx(o[1]):
			continue
		var i := skeleton.find_bone(bone)
		var parent := skeleton.get_bone_parent(i)
		var parent_rot := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
		var axis: Vector3 = (to_skel * o[0]).normalized()
		var q := Quaternion(axis, o[1])
		var base := skeleton.get_bone_pose_rotation(i)
		_override_base[i] = base
		skeleton.set_bone_pose_rotation(i, (parent_rot.inverse() * q * parent_rot * base).normalized())
	_open_fingers()
	_apply_grip_fingers()
	_apply_ik()
	_apply_grip_upright()
	var _t1 := Time.get_ticks_usec() if profile else 0
	nivel_korjaukset = 0 if vapaat_nivelet or Nivelet.pois else _rajaa_nivelet()
	var _t2 := Time.get_ticks_usec() if profile else 0
	if lapimenot and not vapaat_nivelet:
		var vuoro := _lapimeno_nyt() or lapimeno_korjaukset > 0
		var kadet := vuoro or _ohjatut(["upperarm", "lowerarm", "hand"])
		var jalat := vuoro or _ohjatut(["thigh", "calf", "foot"])
		if kadet or jalat:
			lapimeno_korjaukset = Lapimenot.korjaa(self, kadet, jalat)
	if profile:
		prof_niv += _t2 - _t1
		prof_lap += Time.get_ticks_usec() - _t2
	if profile:
		prof_us += Time.get_ticks_usec() - _t0
		prof_n += 1


## Läpimenotarkistus (Lapimenot) on asennon kallein osa, joten se tehdään joka ruutu vain hahmoille, joiden raajoja
## koodi ohjaa (IK, luiden ohitukset tai ote): vain silloin raaja voi osua vartaloon. Pelkkää animaatiota toistava
## hahmo tarkistetaan harvakseltaan (animaatiot on tehty käsin eivätkä mene itsensä läpi), eri ruuduilla kuin muut.
## Edellisellä kerralla korjattu raaja tarkistetaan joka ruutu, kunnes korjattavaa ei enää ole.
const LAPIMENO_VALI := 6


## Ohjaako koodi (IK, ohitus tai ote) jotakin näistä luista: vain silloin raaja voi mennä vartalon läpi.
func _ohjatut(osat: Array) -> bool:
	if not _grip.is_empty():
		for osa: String in osat:
			if osa == "hand":
				return true
	for chain: String in _ik:
		for bn: String in (_ik[chain] as Array).slice(0, 3):
			for osa: String in osat:
				if (bn as String).begins_with(osa):
					return true
	for bone: String in _overrides:
		for osa: String in osat:
			if bone.begins_with(osa):
				return true
	return false


func _lapimeno_nyt() -> bool:
	if _phase < 0:
		_phase = get_instance_id() % 8
	return (Engine.get_process_frames() + _phase) % LAPIMENO_VALI == 0


## Nivelrajat (Nivelet) luille, joita koodi on kääntänyt animaation päälle: IK-ketjut, otteet ja ohitukset. Animaatiot
## itse on mitattu valmiiksi (docs/nivelet.md), joten niitä ei rajata joka ruudulla. Palauttaa korjattujen luiden määrän.
func _rajaa_nivelet() -> int:
	if _ik.is_empty() and _grip.is_empty() and _overrides.is_empty():
		return 0
	var n := 0
	var done := {}
	for chain in _ik:
		var c: Array = _ik[chain]
		n += Nivelet.rajaa_ketju(self, c[0], c[1], c[2])
		for k in 3:
			done[c[k]] = true
	for lr: String in _grip:
		if not done.has("hand" + lr):
			n += Nivelet.rajaa_ketju(self, "upperarm" + lr, "lowerarm" + lr, "hand" + lr)
			done["hand" + lr] = true
	if not _overrides.is_empty():
		var idx := []
		for bone: String in _overrides:
			if not done.has(bone) and not is_zero_approx(float(_overrides[bone][1])):
				idx.append(skeleton.find_bone(bone))
		idx.sort()  # vanhemmat ensin
		for i: int in idx:
			n += Nivelet.rajaa_kohti(self, i, _override_base.get(i, skeleton.get_bone_pose_rotation(i)))
	return n


## set_open_hand: sormet kohti lepoasentoa ennen IK:ta (IK kääntää vain ranteen, sormet seuraavat).
func _open_fingers() -> void:
	for lr: String in _open:
		var w: float = _open[lr]
		if w <= 0.0:
			continue
		for f in ["thumb", "index", "middle", "ring", "pinky"]:
			var fw := w * 0.5 if f == "thumb" else w
			for k in ["01", "02", "03"]:
				var i := skeleton.find_bone("%s_%s%s" % [f, k, lr])
				if i < 0:
					continue
				var rest := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
				skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(rest, fw))
		if _thumb_flat.has(lr):
			_flat_thumb(lr, w)


## Peukalo jää puolikkaaseen asentoon ja sen kärki ulottuu kämmenen tason alle (tanssin selkäkäsi: 13 mm), jolloin kynsi pistää
## painetun vaatteen läpi (kangas painuu vain kämmenen tasolle). Peukaloa kierretään tyvestään (thumb_01) kämmenselän suuntaan,
## kunnes kärki on etusormen rystysen tasolla - THUMB_FLAT. Kaikki käden avaruudessa (kämmenselkä = +X oikealla, -X vasemmalla,
## Pose.palm_on), joten vasen ja oikea ovat peilikuvat ja tulos ei riipu IK:sta. w = painoarvo (set_open_hand).
const THUMB_FLAT := 0.004
func _flat_thumb(lr: String, w: float) -> void:
	var ih := skeleton.find_bone("hand" + lr)
	var i1 := skeleton.find_bone("thumb_01" + lr)
	var i2 := skeleton.find_bone("thumb_02" + lr)
	var i3 := skeleton.find_bone("thumb_03" + lr)
	var ik := skeleton.find_bone("index_01" + lr)
	if ih < 0 or i1 < 0 or i2 < 0 or i3 < 0 or ik < 0 or skeleton.get_bone_parent(i1) != ih:
		return
	var hg := skeleton.get_bone_global_pose(ih)
	var hb := hg.basis.orthonormalized()
	var to_h := func(q: Vector3) -> Vector3: return hb.inverse() * (q - hg.origin)
	var back := Vector3(1.0 if lr == "_r" else -1.0, 0, 0)
	var g2 := skeleton.get_bone_global_pose(i2)
	var g3 := skeleton.get_bone_global_pose(i3)
	var base: Vector3 = to_h.call(skeleton.get_bone_global_pose(i1).origin)
	var tip: Vector3 = to_h.call(g3.origin + g3.basis.orthonormalized().y * g2.origin.distance_to(g3.origin))
	var lim: float = (to_h.call(skeleton.get_bone_global_pose(ik).origin) as Vector3).dot(back) - THUMB_FLAT
	var v := tip - base
	if tip.dot(back) >= lim or v.length() < 0.001:
		return
	var axis := v.cross(back)
	if axis.length() < 0.0001:
		return
	var vb := v.dot(back)
	var now := atan2(vb, sqrt(maxf(v.length_squared() - vb * vb, 0.0)))
	var want := asin(clampf((lim - base.dot(back)) / v.length(), -1.0, 1.0))
	var q := Quaternion(axis.normalized(), (want - now) * w)
	# thumb_01:n pose on käden avaruudessa (vanhempi = käsi): kierto käden kehyksessä tyven ympäri.
	skeleton.set_bone_pose_rotation(i1, (q * skeleton.get_bone_pose_rotation(i1)).normalized())


func _apply_ik() -> void:
	if _ik.is_empty():
		return
	var to_skel := (model.transform * skeleton.transform).affine_inverse()
	for chain in _ik:
		var c: Array = _ik[chain]
		var ia := skeleton.find_bone(c[0])
		var ib := skeleton.find_bone(c[1])
		var ic := skeleton.find_bone(c[2])
		var ga := skeleton.get_bone_global_pose(ia)
		var gb := skeleton.get_bone_global_pose(ib)
		var gc := skeleton.get_bone_global_pose(ic)
		var t: Vector3 = to_skel * c[3]
		var pole: Vector3 = to_skel * c[4]
		var a := ga.origin
		var l1 := a.distance_to(gb.origin)
		var l2 := gb.origin.distance_to(gc.origin)
		var to_t := t - a
		var d := clampf(to_t.length(), 0.01, (l1 + l2) * 0.999)
		var dir := to_t.normalized()
		var bend := (pole - a) - dir * (pole - a).dot(dir)
		if bend.length() < 0.001:
			bend = (gb.origin - a) - dir * (gb.origin - a).dot(dir)
		bend = bend.normalized()
		var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
		var knee := a + dir * cos_a * l1 + bend * sqrt(1.0 - cos_a * cos_a) * l1
		# Kierretään a niin, että b osuu polveen, sitten b niin, että c osuu kohteeseen.
		var q1 := _arc(gb.origin - a, knee - a)
		_set_global_rot(ia, Basis(q1) * ga.basis)
		gb = skeleton.get_bone_global_pose(ib)
		gc = skeleton.get_bone_global_pose(ic)
		var q2 := _arc(gc.origin - gb.origin, (a + dir * d) - gb.origin)
		_set_global_rot(ib, Basis(q2) * gb.basis)
		var tw: Basis = c[5]
		if tw != Basis():
			var ts := to_skel.basis.orthonormalized()
			gc = skeleton.get_bone_global_pose(ic)
			_set_global_rot(ic, (ts * tw * ts.inverse()) * gc.basis)
		if c.size() > 7 and c[6] != null and float(c[7]) > 0.0:
			gc = skeleton.get_bone_global_pose(ic)
			var want: Basis = to_skel.basis.orthonormalized() * (c[6] as Basis)
			var q := gc.basis.orthonormalized().get_rotation_quaternion().slerp(want.get_rotation_quaternion(), clampf(float(c[7]), 0.0, 1.0))
			_set_global_rot(ic, Basis(q))


## Asettaa luun globaalin kierron muuttamalla vain paikallista kiertoa (paikka ja mittakaava ennallaan).
func _set_global_rot(i: int, gbasis: Basis) -> void:
	var parent := skeleton.get_bone_parent(i)
	var pg := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis()
	skeleton.set_bone_pose_rotation(i, (pg.orthonormalized().inverse() * gbasis.orthonormalized()).get_rotation_quaternion())


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	var axis := f.cross(t)
	if axis.length() < 0.00001:
		return Quaternion.IDENTITY
	return Quaternion(axis.normalized(), f.angle_to(t))


## Pelin käyttämät UAL-animaatiot (kranaatinheitin_game.gd): muut jätetään sovittamatta.
const KAYTOSSA := ["Idle", "Crouch_Idle", "Interact", "Idle_Talking", "Fixing_Kneeling", "Hit_Head", "Jog_Fwd", "Walk"]


static func _library() -> AnimationLibrary:
	if _lib != null:
		return _lib
	var scene: Node = load(Mpfb.ANIM_FILE).instantiate()
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
	var src := ap.get_animation_library("")
	var lib := AnimationLibrary.new()  # valmiina vasta lopussa: toinen säie ei saa nähdä keskeneräistä kirjastoa
	for n in src.get_animation_list():
		if not n in KAYTOSSA:
			continue  # sovitus MPFB-runkoon on kallis (GDScript, 30 ruutua/s): vain pelin käyttämät
		var a: Animation = src.get_animation(n).duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			var ty := a.track_get_type(t)
			var path := str(a.track_get_path(t))
			if ty == Animation.TYPE_SCALE_3D or (ty == Animation.TYPE_POSITION_3D and not path.ends_with(":pelvis")):
				a.remove_track(t)
		lib.add_animation(n, a)
	scene.free()
	_lib = lib
	return _lib


## Vartalomesh, jonka verteksiväri kertoo vaateluokan (painavimman luun mukaan).
const NIPPLE_MALE := Vector2(0.098, 1.31)
const BUST_CENTER := Vector2(0.082, 1.32)  # rinnan etupinnan näkyvä keskikohta lepoasennossa (naisen malli)


## Nännin paikka lepoasennon koordinaateissa (UV2) ja pinnan venymä sen ympärillä: [paikka, metriikka]. Naisella
## paikka on rinnan kärki (muotoillun verkon uloin piste rinnan korkeudella), miehellä NIPPLE_MALE. Metriikka (m.x, m.y,
## m.z) kertoo, kuinka pitkä lepoasennon siirtymä (dx, dy) on muotoillulla pinnalla: d² = m.x·dx² + 2·m.y·dx·dy + m.z·dy².
## Se sovitetaan pienimmän neliösumman tasona P ≈ P0 + A·dx + B·dy kärjen ympäristön pisteisiin (m = A·A, A·B, B·B).
## Tulos talteen verkkoon.

