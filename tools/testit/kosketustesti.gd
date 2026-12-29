extends Node
## Kosketusnappien testi: `godot ./ -- --kosketustesti`. Napauttaa kosketus.gd:n nappeja oikeilla
## kosketustapahtumilla ja tarkistaa, että harjoitus reagoi kuten näppäimiin: Enter eteenpäin roolivalintaan,
## → vaihtaa valintaa (valinnat ovat vierekkäin), II avaa ja sulkee taukovalikon.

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


func _nappi(toiminto: String) -> Rect2:
	for n: Array in main.get("_kosketus").get("_napit"):
		if n[0] == toiminto:
			return n[1]
	return Rect2()


## Yksi napautus napin keskelle: painallus ja irrotus samassa ruudussa, kuten nopea sormi.
func _napauta(toiminto: String) -> bool:
	var r := _nappi(toiminto)
	if r.size == Vector2.ZERO:
		return false
	for alas in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = r.get_center()
		t.pressed = alas
		main.get("_kosketus")._input(t)  # suoraan kerrokselle: osumatesti ja painallus samat, toimii myös ilman ikkunaa
	for i in 3:
		await get_tree().process_frame
	return true


## Napautus valintakortin yläosaan (hiiritapahtumana, jonka Godot tekee kosketuksesta).
func _kortti(peli: Node, i: int) -> void:
	var s: Vector2 = peli.call("_size")
	var r: Rect2 = peli.call("_kortti_rect", s, s.y / 720.0, i, 3)  # vaikeustasokortteja on kolme
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = r.get_center()
	e.pressed = true
	peli.call("_input", e)


func _aja() -> void:
	await get_tree().create_timer(1.5).timeout
	var peli: Node = main.get("game")
	_ok(main.get("_kosketus") != null, "kosketusnapit näkyvissä")
	_ok(String(peli.phase) == "varustus", "harjoitus alkaa varustuksesta")
	_ok(_nappi("forward").size == Vector2.ZERO, "varustuksessa ei nuolia")
	for i in 30:
		if String(peli.phase) == "taso":
			break
		await _napauta("interact")
		await get_tree().create_timer(0.3).timeout
	await get_tree().process_frame
	_ok(_nappi("right").size != Vector2.ZERO, "vaikeustason valinnassa nuolet")
	_kortti(peli, 1)
	_ok(String(peli.phase) == "menetelma" and peli.call("vaikea") and not peli.itse_asemaan, "kortin napautus valitsee vaikean tason")
	_kortti(peli, 1)
	_ok(String(peli.phase) == "menetelma", "kaksoisnapautus ei valitse seuraavaa korttia")
	await get_tree().create_timer(0.5).timeout
	await _napauta("interact")
	_ok(String(peli.phase) == "rooli", "Enter-nappi vie roolivalintaan")
	await get_tree().process_frame
	_ok(await _napauta("takaisin") and String(peli.phase) == "menetelma", "TAKAISIN palaa menetelmän valintaan")
	await get_tree().process_frame
	_ok(await _napauta("takaisin") and String(peli.phase) == "taso" and int(peli.get("_sel")) == 1, "TAKAISIN palaa vaikeustasoon, vanha valinta korostettuna")
	await get_tree().process_frame
	_ok(_nappi("takaisin").size == Vector2.ZERO, "ensimmäisessä valinnassa ei TAKAISIN-nappia")
	await _napauta("interact")
	await _napauta("interact")
	await get_tree().process_frame
	var sel: int = peli.get("_sel")
	_ok(await _napauta("right") and int(peli.get("_sel")) != sel, "→-nappi vaihtaa roolia")
	_ok(await _napauta("esc") and main.get("_tauko") != null and get_tree().paused, "II-nappi avaa taukovalikon")
	_ok(_nappi("back").size != Vector2.ZERO, "taukovalikossa nuolet")
	await _napauta("esc")
	await get_tree().process_frame
	_ok(main.get("_tauko") == null and not get_tree().paused, "II-nappi sulkee taukovalikon")
	peli.call("choose", "suuntaaja")  # roolin valinnan jälkeenkin voi vielä palata: harjoitus alkaa roolin valinnasta
	await get_tree().process_frame
	_ok(await _napauta("takaisin"), "TAKAISIN näkyy asemaanajossa")
	for i in 5:
		await get_tree().process_frame
	_ok(is_instance_valid(main.game) and main.game != peli and String(main.game.phase) == "rooli" and main.game.call("vaikea"),
		"asemaanajosta takaisin roolin valintaan samoilla valinnoilla")
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)
