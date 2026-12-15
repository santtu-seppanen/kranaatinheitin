extends Node
## Kosketusnappien testi: `godot ./ -- --kosketustesti`. Napauttaa kosketus.gd:n nappeja oikeilla
## kosketustapahtumilla ja tarkistaa, että harjoitus reagoi kuten näppäimiin: Q kuulosuojaimet, E eteenpäin
## roolivalintaan, ↓ vaihtaa roolia, II avaa ja sulkee taukovalikon.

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
		Input.parse_input_event(t)
	for i in 3:
		await get_tree().process_frame
	return true


func _aja() -> void:
	await get_tree().create_timer(1.5).timeout
	var peli: Node = main.get("game")
	_ok(main.get("_kosketus") != null, "kosketusnapit näkyvissä")
	_ok(String(peli.phase) == "varustus", "harjoitus alkaa varustuksesta")
	var suojaimet: bool = peli.get("_wear_muffs")
	_ok(await _napauta("bell") and peli.get("_wear_muffs") != suojaimet, "Q-nappi vaihtaa kuulosuojaimet")
	_ok(_nappi("forward").size == Vector2.ZERO, "varustuksessa ei nuolia")
	for i in 30:
		if String(peli.phase) == "rooli":
			break
		await _napauta("interact")
		await get_tree().create_timer(0.3).timeout
	_ok(String(peli.phase) == "rooli", "E-nappi vie roolivalintaan")
	await get_tree().process_frame
	var sel: int = peli.get("_sel")
	_ok(await _napauta("back") and int(peli.get("_sel")) != sel, "↓-nappi vaihtaa roolia")
	_ok(await _napauta("esc") and main.get("_tauko") != null and get_tree().paused, "II-nappi avaa taukovalikon")
	_ok(_nappi("back").size != Vector2.ZERO, "taukovalikossa nuolet")
	await _napauta("esc")
	await get_tree().process_frame
	_ok(main.get("_tauko") == null and not get_tree().paused, "II-nappi sulkee taukovalikon")
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)
