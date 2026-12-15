extends RefCounted
## Asentojen apurit: kämmenen suunta pintaa vasten ja hahmon pinnan pisteet (mitali rintaan, läpimenotarkistus).
## Käyttö: const Pose := preload("res://scripts/pose.gd"); Pose.palm_on(sormet, pintaan, vasen).

static func palm_on(fingers: Vector3, into: Vector3, left: bool) -> Basis:
	var y := fingers.normalized()
	var x := (-into - y * y.dot(-into)).normalized()
	var b := Basis(x, y, x.cross(y)).orthonormalized()
	return b * Basis(Vector3.UP, PI) if left else b


## Kämmen tarkasti alas: sormet suuntaan fingers, jonka pystykomponentti litistyy pois (kämmen pysyy vaakatasossa).
static func palm_down(fingers: Vector3, left: bool) -> Basis:
	var y := fingers.normalized()
	var other := y.cross(Vector3.UP).normalized()
	var b := Basis(Vector3.UP, y, -other).orthonormalized()
	return b * Basis(Vector3.UP, PI) if left else b


## Hahmon pinnan pisteet (space-solmun avaruudessa), joiden pääluu on bones-listassa (esim. reisi ja sääri). Verkko
## lasketaan nykyasentoon (luiden asennosta, heti ajan tasalla), ja housujen pöyhennys (pants_puff, varjostin) lisätään, jotta käsi ja jalat
## sovitetaan näkyvään pintaan eikä luuhun kiinteällä välillä (tuulipuku on paksumpi kuin farkut).
## meshes: 0 = vartalo ja hiukset, 1 = vain vartalo (ja vaatteet), 2 = vain hiukset (painuvat kuten varjostimessa).
## Ilman näyttöä (headless) verkkoa ei paisteta: palauttaa tyhjän, ja kutsuja käyttää varalla luuta.
## weights (valinnainen, Array-viite): jokaista palautettua pistettä kohden {luun nimi: paino} (Contact: elävä napataulu).
## tris (valinnainen): kolmiot palautettujen pisteiden indekseinä (3 per kolmio), vain kolmiot, joiden kaikki kärjet ovat mukana.
## shirt: myös paidan pöyhennys (shirt_puff, varjostin) paidan peittämille vartalon pisteille (ei paljaille: crop_y, tube_y,
## sleeve_x; ei käsille), jolloin pinta on topin ulkopinta. Oletus pois (vanhat mittaukset ennallaan); tanssin selkäkäsi ja KOHDE.
static func limb_points(ch: Node3D, space: Node3D, bones: Array, meshes := 0, weights: Variant = null, tris: Variant = null,
		shirt := false) -> PackedVector3Array:
	var out := PackedVector3Array()
	if DisplayServer.get_name() == "headless":
		return out
	var pp: Variant = ch.body_mat.get_shader_parameter("pants_puff")
	var puff: float = pp if pp != null else 0.014  # varjostimen oletus
	var bikini: bool = ch.body_mat.get_shader_parameter("string_bikini") == true  # lappubikinit: ei pöyhennystä
	var shoe_on: bool = ch.body_mat.get_shader_parameter("shoe_on") == true  # kengän sisään painuneet jalkaterän kärjet pois
	var sc: Variant = ch.body_mat.get_shader_parameter("shoe_cut")
	var shoe_cut: Vector4 = sc if sc != null else Vector4(0, 0, 1, 10.0)
	var shp: Variant = ch.body_mat.get_shader_parameter("shirt_puff")
	var spuff: float = (shp if shp != null else 0.022) if shirt and not bikini else 0.0  # varjostimen oletus
	var bare_v := Vector3(-1.0, 9.0, -1.0)  # crop_y, sleeve_x, tube_y (varjostimen bare(); oletukset = ei paljasta)
	for i in 3:
		var bv: Variant = ch.body_mat.get_shader_parameter(["crop_y", "sleeve_x", "tube_y"][i])
		if bv != null:
			bare_v[i] = float(bv)
	var skel: Skeleton3D = ch.skeleton
	for mi in skel.get_children():
		if not mi is MeshInstance3D or (mi as MeshInstance3D).skin == null or not (mi as MeshInstance3D).visible:
			continue  # piilotetut osat (MPFB: vaihtoehtoiset hiukset, kengät, vaatteet) eivät ole pinta
		var is_hair: bool = mi.has_meta("hair_press")
		if (meshes == 1 and is_hair) or (meshes == 2 and not is_hair):
			continue
		var src: Dictionary = _src_arrays(mi as MeshInstance3D)
		if src.is_empty():
			continue
		var rv: PackedVector3Array = src.vs
		var rn: PackedVector3Array = src.ns
		var bi: PackedInt32Array = src.bi
		var bw: PackedFloat32Array = src.bw
		var cs: PackedColorArray = src.cs
		var per: int = src.per
		var sk: Skin = (mi as MeshInstance3D).skin
		var want := {}
		var bnames := {}  # bind -> luun nimi (weights)
		for bind in sk.get_bind_count():
			var nm := str(sk.get_bind_name(bind))
			var bn: int = sk.get_bind_bone(bind) if nm == "" else skel.find_bone(nm)
			if nm == "":
				nm = skel.get_bone_name(bn)
			bnames[bind] = nm
			if nm in bones and bn >= 0:
				want[bind] = skel.get_bone_global_pose(bn) * sk.get_bind_pose(bind)
		# Ihon pinta lasketaan itse luiden nykyasennosta (ei bake_mesh: se päivittyy vasta seuraavassa ruudussa).
		var xf: Transform3D = skel.global_transform
		var vmap := PackedInt32Array()  # verkon kärki -> palautetun pisteen indeksi (-1 = ei mukana; tris)
		if tris != null:
			vmap.resize(rv.size())
			vmap.fill(-1)
		for v in rv.size():
			var best := 0
			for k in per:
				if bw[v * per + k] > bw[v * per + best]:
					best = k
			if not want.has(bi[v * per + best]):
				continue
			var is_body: bool = mi == ch.body_mi
			if shoe_on and is_body and cs.size() == rv.size() and roundi(cs[v].r * 4.0) == 3 \
					and Vector3(shoe_cut.x, shoe_cut.y, shoe_cut.z).dot(rv[v]) < shoe_cut.w:
				continue  # kengän sisällä (varjostin painaa sisään): pinta on kenkäverkossa
			var vp := Vector3.ZERO
			var np := Vector3.ZERO
			for k in per:
				var wk: float = bw[v * per + k]
				if wk <= 0.0:
					continue
				var b: int = bi[v * per + k]
				var m: Transform3D = want[b] if want.has(b) else _bind_mat(skel, sk, b)
				vp += (m * rv[v]) * wk
				np += (m.basis * rn[v]) * wk
			np = np.normalized()
			var pants := is_body and cs.size() == rv.size() and roundi(cs[v].r * 4.0) == 2 and not bikini  # kengän pisteväri ei ole vaateluokka
			var pf := puff if pants else 0.0
			if spuff > 0.0 and is_body and cs.size() == rv.size() and roundi(cs[v].r * 4.0) == 1 and src.uv2.size() == rv.size() \
					and not str(bnames.get(bi[v * per + best], "")).get_slice("_", 0) in ["hand", "thumb", "index", "middle", "ring", "pinky"]:
				var r: Vector2 = src.uv2[v]
				if not ((bare_v.x > 0.0 and r.y < bare_v.x and absf(r.x) < 0.26) or absf(r.x) > bare_v.y or (bare_v.z > 0.0 and r.y > bare_v.z)):
					pf = spuff
			vp += np * pf  # kankaan pöyhennys pinnan normaalin suuntaan
			if tris != null:
				vmap[v] = out.size()
			if weights != null:
				var wd := {}
				for k in per:
					var wk: float = bw[v * per + k]
					if wk > 0.0:
						var bn: String = bnames.get(bi[v * per + k], "")
						wd[bn] = float(wd.get(bn, 0.0)) + wk
				(weights as Array).append(wd)
			out.append(space.to_local(xf * vp))
		if tris != null:
			var ix: PackedInt32Array = src.get("ix", PackedInt32Array())
			if ix.is_empty():  # indeksoimaton verkko: kärjet kolmioittain
				ix = PackedInt32Array(range(rv.size()))
			for i in range(0, ix.size() - 2, 3):
				var i0 := vmap[ix[i]]
				var i1 := vmap[ix[i + 1]]
				var i2 := vmap[ix[i + 2]]
				if i0 >= 0 and i1 >= 0 and i2 >= 0:
					(tris as Array).append_array([i0, i1, i2])
	return out


static var _src_cache := {}


## Verkon lepoasennon taulukot (välimuistissa): vs, ns, bi, bw, cs, per.
static func _src_arrays(mi: MeshInstance3D) -> Dictionary:
	var key := mi.mesh.get_instance_id()
	if _src_cache.has(key):
		return _src_cache[key]
	var a: Array = mi.mesh.surface_get_arrays(0)
	var out := {}
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES] if a[Mesh.ARRAY_BONES] != null else PackedInt32Array()
	if not vs.is_empty() and not bi.is_empty() and bi.size() % vs.size() == 0:
		out = {"vs": vs, "ns": a[Mesh.ARRAY_NORMAL], "bi": bi, "bw": a[Mesh.ARRAY_WEIGHTS], "per": bi.size() / vs.size(),
			"cs": a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray(),
			"ix": a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(),
			"uv2": a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()}
	_src_cache[key] = out
	return out


static func _bind_mat(skel: Skeleton3D, sk: Skin, bind: int) -> Transform3D:
	var nm := str(sk.get_bind_name(bind))
	var bn: int = sk.get_bind_bone(bind) if nm == "" else skel.find_bone(nm)
	return skel.get_bone_global_pose(bn) * sk.get_bind_pose(bind)

## Pinnan yläreuna (suurin y) kohdan p kohdalla: pisteet vaakasäteellä r ja enintään korkeudella max_y. r_above (jos >= 0) on
## vaakasäde p:n yläpuolisille pisteille: pinta, joka on sivulla ja ylempänä (kallistunut vartalo, reiden reuna), ei ole
## kohdan päällä; vain suoraan yläpuolella oleva pinta kertoo, että kohta on pinnan alla. -INF, jos kohdalla ei ole pintaa.
static func top_y(pts: PackedVector3Array, p: Vector3, r := 0.03, max_y := INF, r_above := -1.0) -> float:
	var top := -INF
	for q in pts:
		var rr := r if (q.y <= p.y or r_above < 0.0) else r_above
		if q.y <= max_y and Vector2(q.x - p.x, q.z - p.z).length() < rr:
			top = maxf(top, q.y)
	return top


## Raon tarkistus: luiden a -> b -> c (esim. olkavarsi, kyynärvarsi, käsi) keskilinjan korkeus pinnan pts
## yläpuolella näytepisteissä, space-solmun avaruudessa. Palauttaa [[luu, t, rako], ...]; negatiivinen rako = luu
## on pinnan alla. Testikohtauksiin ja toteuttajan omaan tarkistukseen (rako < raajan paksuus = läpi).
