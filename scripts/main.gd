extends Node3D
## Pelin runko: käynnistää heitinharjoituksen (kranaatinheitin_game.gd) ja aloittaa sen alusta, kun harjoitus
## päättyy tai pelaaja lopettaa. Tässä pelissä ei ole muuta maailmaa: peli alkaa heittimeltä.

const KranaatinheitinGame := preload("res://scripts/kranaatinheitin_game.gd")
const Tauko := preload("res://scripts/tauko.gd")
const Kosketus := preload("res://scripts/kosketus.gd")

var game: Node
var _tauko: Node
var _kosketus: Node  # puhelimen napit, jos kosketusnäyttö


func _ready() -> void:
	_start()
	var args := OS.get_cmdline_user_args()
	if DisplayServer.is_touchscreen_available() or "--kosketus" in args or "--kosketustesti" in args:
		_kosketus = Kosketus.new()  # puhelimen napit (kosketus.gd)
		_kosketus.main = self
		add_child(_kosketus)
	_shot_mode()
	_measure_mode()
	_test_mode()


func _start() -> void:
	game = KranaatinheitinGame.new()
	game.alone = true  # lopetus ja harjoituksen loppu aloittavat alusta
	game.esc_tauko = true  # Esc avaa taukovalikon: muuten pelistä ei pääsisi pois
	game.finished.connect(_on_finished)
	game.tauko.connect(_avaa_tauko)
	add_child(game)


func _on_finished(r: Dictionary) -> void:
	print("Harjoitus ohi: %s" % r)
	game = null
	_start.call_deferred()


## Taukovalikko (Esc): peli pysähtyy, kunnes pelaaja valitsee jatkaako, aloittaako uuden harjoituksen vai lopettaako.
func _avaa_tauko() -> void:
	if _tauko != null and is_instance_valid(_tauko):
		return
	_tauko = Tauko.new()
	_tauko.valittu.connect(_tauko_valinta)
	add_child(_tauko)


func _tauko_valinta(mita: String) -> void:
	_tauko = null
	get_tree().paused = false
	match mita:
		"uusi":
			if is_instance_valid(game):
				game.call("_finish", true)  # vapauttaa harjoituksen; _on_finished aloittaa uuden
		"lopeta":
			get_tree().quit()


## Testikuva: `godot ./ -- --shot=kuva.png --odota=3` ajaa harjoitusta annetut sekunnit ja tallentaa ruudun.
## --rooli=johtaja|suuntaaja valitsee roolin, --vaihe ohittaa varustuksen.
func _shot_mode() -> void:
	var path := ""
	var wait := 3.0
	var role := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7)
		elif a.begins_with("--odota="):
			wait = a.substr(8).to_float()
		elif a.begins_with("--rooli="):
			role = a.substr(8)
	if path == "":
		return
	if "--tauko" in OS.get_cmdline_user_args():  # kuva taukovalikosta
		await get_tree().create_timer(1.0).timeout
		_avaa_tauko()
		await get_tree().process_frame
	var etene := "--etene" in OS.get_cmdline_user_args()
	if role != "":
		game.set("auto", not etene)
		await get_tree().create_timer(0.6).timeout
		while game.get("phase") == "varustus":
			game.call("advance")
			await get_tree().process_frame
		game.call("choose", role)
		if etene:
			game.call("toggle_muffs")  # kuulosuojaimet päähän, muuten ensimmäinen laukaus on rike
	var _komento_i := 0
	if etene:  # painaa toimintonäppäintä, jotta harjoitus etenee vaiheesta toiseen
		var t0 := Time.get_ticks_msec()
		while (Time.get_ticks_msec() - t0) < wait * 1000.0:
			if not is_instance_valid(game):
				break
			if role == "johtaja" and game.get("phase") == "kasky":
				# Tulikomento järjestyksessä; lataus ja tuli vasta, kun suuntaaja on ilmoittanut VALMIS.
				var osat := ["varoitus", "ammus", "suunta", "korotus", "kaksi", "tuli"]
				var osa: String = osat[mini(_komento_i, osat.size() - 1)]
				if osa in ["kaksi", "tuli"] and not game.get("_valmis"):
					pass
				else:
					game.call("give", osa)
					_komento_i = mini(_komento_i + 1, osat.size() - 1)
			else:
				game.call("advance")
			await get_tree().create_timer(1.6).timeout
	else:
		await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("kuva ", path)
	get_tree().quit()


## Mittaus: `godot ./ -- --mittaa=5` ajaa harjoitusta 5 s ja tulostaa piirtokutsut, kolmiot, solmut ja ruutuajan.
func _measure_mode() -> void:
	var secs := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mittaa="):
			secs = a.substr(9).to_float()
	if secs <= 0.0:
		return
	preload("res://scripts/character.gd").profile = true
	game.set("auto", true)  # ei näppäimien odotusta; mittaus tehdään varustusvaiheen laajassa kuvassa
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # mittaus ilman ruudunpäivityksen rajaa
	Engine.max_fps = 0
	await get_tree().create_timer(1.0).timeout
	var t0 := Time.get_ticks_usec()
	var frames := 0
	var calls := 0
	var proc := 0.0
	var tris := 0
	var headless := DisplayServer.get_name() == "headless"
	while (Time.get_ticks_usec() - t0) < secs * 1e6:
		if headless:
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		frames += 1
		calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		tris += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / maxf(frames, 1)
	var ch := preload("res://scripts/character.gd")
	print("HAHMOT asentoja %d, %.2f ms/ruutu (nivelrajat %.2f, läpimenot %.2f)" % [ch.prof_n, ch.prof_us / 1000.0 / maxi(frames, 1), ch.prof_niv / 1000.0 / maxi(frames, 1), ch.prof_lap / 1000.0 / maxi(frames, 1)])
	print("MITTAUS fps %.0f, skripti %.2f ms, ruutuja %d, %.2f ms/ruutu, piirtokutsuja %d, kolmioita %d, solmuja %d" % [Engine.get_frames_per_second(), proc / maxi(frames, 1) * 1000.0, frames, ms,
		calls / maxi(frames, 1), tris / maxi(frames, 1), get_tree().get_node_count()])
	get_tree().quit()


## Läpipelitesti: `godot ./ -- --lapipeli=johtaja` ajaa harjoituksen tulosruutuun asti (tools/testit/lapipeli.gd).
func _test_mode() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--kosketustesti":
			var kt: Node = preload("res://tools/testit/kosketustesti.gd").new()
			kt.main = self
			add_child(kt)
			return
		if a == "--taukotesti":
			var tt: Node = preload("res://tools/testit/taukotesti.gd").new()
			tt.main = self
			add_child(tt)
			return
		if a.begins_with("--lapipeli="):
			var t: Node = preload("res://tools/testit/lapipeli.gd").new()
			t.main = self
			t.rooli = a.substr(11)
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--kuvat="):
					t.kuvat = b.substr(8)
			add_child(t)
			return
