extends Node
## Tuhoutumisen testi: `godot ./ -- --tuhotesti`. Ajoneuvo pysähtyy moottoriosumasta, jatkaa perä palaen peräosumasta,
## räjähtää toisesta ja kestää kaukaisen, panssari kestää suoran osuman, ja maalialueen puut katkeavat: latva kaatuu maahan ja tynkä jää.

const G := preload("res://scripts/kranaatinheitin_game.gd")
const Korpi := preload("res://scripts/korpi.gd")

var main: Node
var vikoja := 0


func _ready() -> void:
	_aja()


func _ok(ehto: bool, t: String) -> void:
	if ehto:
		print("OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


## Viholliset eivät kulje esteiden läpi eivätkä jää jumiin, kaatuva puu kaataa alle jäävän ja taulun tolpat särkyvät.
func _liike_ja_puut(peli: Node) -> void:
	peli.set("target_i", 0)
	var ryhma: Array = peli.get("_jokot")[0]
	for jk: Array in ryhma:
		jk[1] = false
	var sisalla := 0
	var ulkona := 0
	var matka := 0.0
	for i in 3000:  # 5 min peliaikaa
		var ennen: Array = ryhma.map(func(jk: Array) -> Vector3: return (jk[0] as Node3D).position)
		peli.call("_step_viholliset", 0.1)
		for k in ryhma.size():
			var p: Vector3 = (ryhma[k][0] as Node3D).position
			matka += p.distance_to(ennen[k])
			if i > 100 and peli.call("_este_kohdalla", 0, p, 0.0):
				sisalla += 1
			if Korpi.maalin_etaisyys(Vector2(p.x, p.z)) > 0.4:
				ulkona += 1
	_ok(sisalla == 0, "viholliset eivät kulje esteiden läpi (%d)" % sisalla)
	_ok(ulkona == 0, "viholliset pysyvät juoksuhaudoissa (%d)" % ulkona)
	_ok(matka > 200.0, "viholliset liikkuvat (%.0f m)" % matka)
	var uhri: Node3D = ryhma[0][0]
	var kaato := {"tyvi": uhri.global_position + Vector3(-3, 0, 0), "karki": uhri.global_position + Vector3(3, 0, 0),
		"latva": (peli.get("_latvat") as Array)[0]}
	(peli.get("_kaadot") as Array).append(kaato)
	peli.call("_puu_maahan", kaato)
	_ok(ryhma[0][1], "kaatuva puu kaatoi alle jääneen")
	_ok((peli.get("_latvat") as Array).any(func(l: Node3D) -> bool: return l.has_meta("palaa")), "katkenneita latvoja syttyi")
	_ok((peli.get("_puut") as Array).any(func(q: Dictionary) -> bool: return q.has("pysty")), "pystypuita syttyi")
	_ok((peli.get("_puupalot") as Array).size() <= G.PALAVIA_PUITA, "palavien puiden määrä on rajattu")
	peli.call("_kaada_lahella", (ryhma[1][0] as Node3D).global_position + Vector3(0.5, 0, 0))
	_ok(ryhma[1][1] and (ryhma[1][0] as Node3D).has_meta("hajalla"), "suora osuma hajotti piippalakin")
	peli.set("target_i", 2)
	var tolpat: Array = (peli.get("_props")[2].palat as Array).filter(func(q: Variant) -> bool: return is_instance_valid(q) and (q as Node).has_meta("tolppa") and not (q as Node).has_meta("rikki"))
	if not tolpat.is_empty():  # aiempi räjähdys on voinut jo rikkoa ne
		peli.call("_hit_props", (tolpat[0] as Node3D).global_position, 9.0, 2)
		_ok(not is_instance_valid(tolpat[0]) or (tolpat[0] as Node).has_meta("rikki"), "taulun tolppa särkyi")
	await get_tree().process_frame


## Korin kolmioiden määrä (ilman pinnalle lisättyjä jälkiä).
func _kolmioita(n: Node3D) -> int:
	var k := 0
	for c in n.get_children():
		if c is MeshInstance3D and not c.has_meta("jalki"):
			k += (c as MeshInstance3D).mesh.get_faces().size() / 3
	return k


## Raskaan kranaatti (säde 12 m): panssariin lommo omaan verkkoonsa, toinen vaunu ennallaan; panssaroimattomat räjähtävät kerralla.
func _raskas(peli: Node, vaunu: Dictionary, toinen: Dictionary) -> void:
	var keho := (vaunu.n as Node3D).get_child(0) as MeshInstance3D
	var ehja: Mesh = ((toinen.n as Node3D).get_child(0) as MeshInstance3D).mesh
	var t0 := Time.get_ticks_usec()
	peli.call("_osu_ajoneuvoon", vaunu, (vaunu.n as Node3D).global_position, 0.0, 12.15)
	print("TESTI lommot %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	_ok(not vaunu.rikki and int(vaunu.get("lommoja", 0)) >= 2, "raskaan täysosuma lommotti panssarin (%d)" % int(vaunu.get("lommoja", 0)))
	_ok(keho.mesh != ehja and keho.get_aabb().size.distance_to(ehja.get_aabb().size) < 0.3, "lommo on vain osuman saaneessa vaunussa")
	var juuri: Node3D = peli.call("_maalijuuri", 1)
	for malli: String in G.AJONEUVO_MALLIT:
		for rad: float in [9.0, 12.15]:
			var aj: Dictionary = peli.call("_lisaa_ajoneuvo", juuri, Vector3(300, 0, 0), 0.4, malli)
			var alussa := _kolmioita(aj.n)
			t0 = Time.get_ticks_usec()
			peli.call("_osu_ajoneuvoon", aj, (aj.n as Node3D).to_global(Vector3((aj.laatikko as AABB).end.x + 1.5, 0, 0.3)), 1.5, rad)
			if rad > 9.0:
				print("TESTI %s räjähdys %.1f ms" % [malli, (Time.get_ticks_usec() - t0) / 1000.0])
				_ok(_kolmioita(aj.n) != alussa, "%s: osumakohta repesi" % malli)
			_ok(aj.has("tuhottu") == (rad > 9.0), "%s, %s heitin: %s" % [malli, "raskas" if rad > 9.0 else "kevyt", "räjähti kerralla" if rad > 9.0 else "vaurioitui"])


## Hyökkäys: ajoneuvot etenevät tietä pitkin, jalkaväki kiertää puunrungot, osuma tuhoaa panssarin ja muut kiertävät hylyn.
func _hyokkays(peli: Node) -> void:
	peli.set("target_i", 1)
	peli.set("_sulku_tehtava", true)
	var sulku: RefCounted = peli.get("_sulku")
	sulku.aloita()
	var vaunut: Array = sulku.get("_vaunut")
	var tie: Array = G.hyokkaystie(1)
	_ok(vaunut.size() == 3 and (sulku.get("_rungot") as Array).size() > 50, "ajoneuvot ja reitin puut (%d)" % (sulku.get("_rungot") as Array).size())
	var alku: Vector3 = (vaunut[0][0].n as Node3D).global_position
	var rungossa := 0
	var ohi := 0.0
	for i in 800:  # 80 s
		sulku.kello += 0.1
		sulku.call("_liikuta", 0.1, true)
		if i == 400:
			peli.call("_hit_props", (vaunut[0][0].n as Node3D).global_position, 9.0, 0)
			_ok(not vaunut[0][0].rikki and int(vaunut[0][0].get("jalkia", 0)) > 0, "panssari kesti suoran osuman, jälki jäi")
			_raskas(peli, vaunut[0][0], vaunut[1][0])
		for v: Array in vaunut:
			var p: Vector3 = (v[0].n as Node3D).global_position
			var d := INF
			for k in tie.size() - 1:
				d = minf(d, Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), tie[k], tie[k + 1]).distance_to(Vector2(p.x, p.z)))
			if not v[0].rikki:
				ohi = maxf(ohi, d)
		for jk: Array in peli.get("_jokot")[1]:
			var h: Vector3 = (jk[0] as Node3D).global_position
			for e: Array in sulku.get("_rungot"):
				if not jk[1] and Vector2(h.x, h.z).distance_to(e[0]) < float(e[1]):
					rungossa += 1
	_ok(rungossa == 0, "jalkaväki ei juokse puiden läpi (%d)" % rungossa)
	_ok(ohi < 3.6, "ajoneuvot pysyvät tiellä (%.1f m)" % ohi)
	var kuormuri: Dictionary = vaunut[2][0]
	_ok((vaunut[0][0].n as Node3D).global_position.distance_to(alku) > 30.0, "panssari eteni")
	var auto: Node3D = kuormuri.n
	var ennen := auto.global_position
	peli.call("_hit_props", auto.to_global(Vector3(0, 0, -5.0)), 9.0, 0)
	sulku.kello += 5.0
	sulku.call("_liikuta", 0.1, true)
	_ok(kuormuri.has("perapalo") and auto.global_position.distance_to(ennen) > 1.0, "kuorma-auto jatkoi perä tulessa")
	peli.call("_hit_props", auto.to_global(Vector3(0, 0, 4.5)), 9.0, 0)
	_ok(kuormuri.rikki and not kuormuri.has("tuhottu"), "kuorma-auto pysähtyi moottoriosumaan")
	var seisoo: Vector3 = (kuormuri.n as Node3D).global_position
	sulku.kello += 5.0
	sulku.call("_liikuta", 0.1, true)
	_ok((kuormuri.n as Node3D).global_position.distance_to(seisoo) < 0.01, "vaurioitunut kuorma-auto jäi paikalleen")
	peli.set("_sulku_tehtava", false)
	await get_tree().process_frame


func _aja() -> void:
	await get_tree().create_timer(1.0).timeout
	var peli: Node = main.get("game")
	var puut: Array = peli.get("_puut")
	var isoin := 0.0
	for ti in G.TARGETS.size():
		peli.set("target_i", ti)
		var juuri: Node3D = peli.call("_maalijuuri", ti)
		var lahella := puut.filter(func(q: Dictionary) -> bool: return (q.p as Vector3).distance_to(juuri.global_position) < 45.0)
		_ok(lahella.size() >= 100 and lahella.size() <= G.MAALIN_PUITA, "maali %d: puita %d" % [ti + 1, lahella.size()])
		var hylyt: Array = []
		for malli: String in G.AJONEUVO_MALLIT:
			for paa in [false, true]:
				var aj: Dictionary = peli.call("_lisaa_ajoneuvo", juuri, Vector3(60 + 40 * hylyt.size(), 0, 0), 0.4, malli)
				(peli.get("_props")[ti].ajoneuvot as Array).append(aj)
				var car: Node3D = aj.n
				var ab: AABB = aj.laatikko
				var reuna := car.to_global(Vector3(0, 0, ab.end.z) if paa else Vector3(ab.end.x, 0, 0))
				var ulos := (reuna - car.global_position).normalized()
				peli.call("_hit_props", reuna + ulos * 12.0, 9.0, 0)
				_ok(not aj.rikki, "%s ehjä 12 m:n päässä osuneesta" % malli)
				var keula: bool = not paa  # +Z on perä, kyljestä osuma etupyörän kohdalle
				var kohta: Vector3 = reuna + ulos * 4.0 if paa else car.to_global(Vector3(ab.end.x + 3.0, 0, ab.position.z + 0.5))
				peli.call("_hit_props", kohta, 9.0, 0)
				_ok(int(aj.get("jalkia", 0)) > 0 and aj.rikki == keula and aj.has("moottorisavu" if keula else "perapalo") and not aj.has("tuhottu"),
					"%s: %s" % [malli, "moottori hajosi ja auto pysähtyi" if keula else "perä syttyi, auto kulkee"])
				peli.call("_hit_props", kohta, 9.0, 0)
				_ok(aj.has("tuhottu") and aj.rikki, "%s räjähti toisesta osumasta" % malli)
				hylyt.append([malli, aj])
		await get_tree().create_timer(1.0).timeout
		for hy: Array in hylyt:
			(peli.get("_props")[ti].ajoneuvot as Array).erase(hy[1])
		var ehja: Array = lahella.filter(func(q: Dictionary) -> bool: return not q.poikki)
		if ehja.is_empty():
			_ok(false, "ei ehjää puuta katkaistavaksi")
			continue
		var puu: Dictionary = ehja[0]
		var ennen: int = (peli.get("_stage") as Node).get_child_count()
		var t0 := Time.get_ticks_usec()
		peli.call("_katko_puut", (puu.p as Vector3) + Vector3(2, 0, 0), G.PUU_R)
		isoin = maxf(isoin, (Time.get_ticks_usec() - t0) / 1000.0)
		_ok(puu.poikki, "puu katkesi")
		_ok((peli.get("_stage") as Node).get_child_count() > ennen, "tynkä ja latva syntyivät")
		peli.call("_explosion", (puu.p as Vector3) + Vector3(2, 0, 0))
	await _liike_ja_puut(peli)
	await _hyokkays(peli)
	await get_tree().create_timer(6.0).timeout  # myös ketjuräjähdysten katkomat ehtivät kaatua
	var pystyssa := 0  # kaatuneen latvan pitää olla lähes vaakatasossa
	for latva: Node3D in peli.get("_latvat"):
		if latva.global_basis.y.normalized().y > 0.4:
			pystyssa += 1
			print("TESTI pystyssä: %s, kohdassa %s" % [latva.global_basis.y.normalized(), latva.position])
	_ok(pystyssa == 0 and not (peli.get("_latvat") as Array).is_empty(), "latvat kaatuivat maahan (%d)" % (peli.get("_latvat") as Array).size())
	print("TESTI katkenneita puita %d, katkaisu enintään %.1f ms" % [
		puut.filter(func(q: Dictionary) -> bool: return q.poikki).size(), isoin])
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)
