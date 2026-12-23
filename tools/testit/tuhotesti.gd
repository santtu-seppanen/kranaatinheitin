extends Node
## Tuhoutumisen testi: `godot ./ -- --tuhotesti`. Jokainen ajoneuvomalli räjähtää lähiosumasta (myös korin päästä) mutta ei
## kaukaisesta, ja maalialueen puut katkeavat: latva kaatuu maahan ja tynkä jää.

const G := preload("res://scripts/kranaatinheitin_game.gd")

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


func _aja() -> void:
	await get_tree().create_timer(1.0).timeout
	var peli: Node = main.get("game")
	var puut: Array = peli.get("_puut")
	var isoin := 0.0
	for ti in G.TARGETS.size():
		peli.set("target_i", ti)
		var juuri: Node3D = peli.call("_maalijuuri", ti)
		var lahella := puut.filter(func(q: Dictionary) -> bool: return (q.p as Vector3).distance_to(juuri.global_position) < 45.0)
		_ok(lahella.size() == G.MAALIN_PUITA, "maali %d: puita %d" % [ti + 1, lahella.size()])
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
				peli.call("_hit_props", reuna + ulos * 4.0, 9.0, 0)
				_ok(aj.rikki, "%s räjähti (%s)" % [malli, "pääty" if paa else "kylki"])
				hylyt.append([malli, aj])
		await get_tree().create_timer(1.0).timeout
		for hy: Array in hylyt:
			var car2: Node3D = hy[1].n
			var ala := car2.to_global(Vector3(0, (hy[1].laatikko as AABB).position.y, 0))
			_ok(absf(ala.y - G._h(ala.x, ala.z)) < 0.3, "%s: hylky maassa" % hy[0])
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
