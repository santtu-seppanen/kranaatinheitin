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


## Hahmon pinnan pisteet (space-solmun avaruudessa), joiden pääluu on bones-listassa (esim. rintaranka: mitalin
## kiinnityskohta). Verkko lasketaan luiden nykyasennosta (ei bake_mesh: se päivittyy vasta seuraavassa ruudussa),
## ja housujen kankaan paksuus lisätään pinnan normaalin suuntaan, jotta esine tulee kankaan päälle eikä ihoon.
## Ilman näyttöä (headless) verkkoa ei paisteta: palauttaa tyhjän, ja kutsuja käyttää varalla luuta.
## weights (valinnainen): jokaista palautettua pistettä kohden {luun nimi: paino} (ote.gd:n sovitus).
static func limb_points(ch: Node3D, space: Node3D, bones: Array, weights: Variant = null) -> PackedVector3Array:
	var out := PackedVector3Array()
	if DisplayServer.get_name() == "headless":
		return out
	const PUFF := 0.014  # housujen kankaan paksuus (m)
	var skel: Skeleton3D = ch.skeleton
	for mi in skel.get_children():
		if not mi is MeshInstance3D or (mi as MeshInstance3D).skin == null or not (mi as MeshInstance3D).visible:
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
		for bind in sk.get_bind_count():
			var nm := str(sk.get_bind_name(bind))
			var bn: int = sk.get_bind_bone(bind) if nm == "" else skel.find_bone(nm)
			if nm == "":
				nm = skel.get_bone_name(bn)
			if nm in bones and bn >= 0:
				want[bind] = skel.get_bone_global_pose(bn) * sk.get_bind_pose(bind)
		var xf: Transform3D = skel.global_transform
		for v in rv.size():
			var best := 0
			for k in per:
				if bw[v * per + k] > bw[v * per + best]:
					best = k
			if not want.has(bi[v * per + best]):
				continue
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
			if weights != null:
				var paino := {}
				for k in per:
					var b: int = bi[v * per + k]
					var nimi := str(sk.get_bind_name(b))
					if nimi == "":
						nimi = skel.get_bone_name(sk.get_bind_bone(b))
					paino[nimi] = float(paino.get(nimi, 0.0)) + bw[v * per + k]
				weights.append(paino)
			var pants: bool = mi == ch.body_mi and cs.size() == rv.size() and roundi(cs[v].r * 4.0) == 2
			out.append(space.to_local(xf * (vp + np * (PUFF if pants else 0.0))))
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
