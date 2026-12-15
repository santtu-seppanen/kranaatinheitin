extends Node
## Taukovalikon testi: `godot ./ -- --taukotesti`. Avaa valikon, liikkuu riveillä, muuttaa asetusta ja valitsee
## "uusi harjoitus"; tarkistaa, että peli pysähtyy valikon ajaksi, asetus muuttuu ja harjoitus alkaa alusta.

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


## Yksi näppäinpainallus: toiminto pohjaan yhdeksi ruuduksi (valikko lukee Input.is_action_just_pressed).
func _paina(toiminto: String) -> void:
	Input.action_press(toiminto)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(toiminto)
	await get_tree().process_frame


func _aja() -> void:
	await get_tree().create_timer(1.5).timeout
	var peli: Node = main.get("game")
	_ok(peli != null, "harjoitus käynnissä ennen taukoa")
	main.call("_avaa_tauko")
	await get_tree().process_frame
	var valikko: Node = main.get("_tauko")
	_ok(valikko != null, "taukovalikko aukesi")
	_ok(get_tree().paused, "peli pysähtyi tauon ajaksi")
	if valikko == null:
		return _lopeta()
	# Ääniasetus: kaksi riviä alas ja arvo pienemmäksi.
	var aani_ennen: float = Settings.get_v("vol_master")
	await _paina("back")
	await _paina("back")
	await _paina("left")
	_ok(not is_equal_approx(float(Settings.get_v("vol_master")), aani_ennen), "ääniasetus muuttui valikosta")
	# Takaisin "uusi harjoitus" -riville (yksi ylös) ja valinta.
	await _paina("forward")
	await _paina("interact")
	await get_tree().create_timer(1.5).timeout
	_ok(not get_tree().paused, "peli jatkui valikon jälkeen")
	_ok(main.get("_tauko") == null, "valikko sulkeutui")
	var uusi: Node = main.get("game")
	_ok(uusi != null and uusi != peli, "uusi harjoitus alkoi")
	Settings.set_v("vol_master", aani_ennen)
	_lopeta()


func _lopeta() -> void:
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)
