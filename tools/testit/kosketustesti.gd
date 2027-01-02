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


## Pystyssä peli on tauolla eikä nappeja ole; vaakaan käännettäessä se jatkuu, ja avattu taukovalikko pysyy tauolla.
func _pystyasento() -> void:
	var ikkuna := get_window()
	var alku := ikkuna.size  # ilman ikkunaa 64 x 64
	var koko := Vector2i(1280, 720)
	var pysty := Vector2i(390, 844)
	var kaanna := func(uusi: Vector2i) -> void:
		ikkuna.size = uusi
		for i in 4:
			await get_tree().process_frame
	await kaanna.call(pysty)
	_ok(get_tree().paused and (main.get("_kosketus").get("_napit") as Array).is_empty(), "pystyssä peli on tauolla ilman nappeja")
	await kaanna.call(koko)
	_ok(not get_tree().paused and _nappi("interact").size != Vector2.ZERO, "vaakaan käännettynä peli jatkuu")
	await _napauta("esc")
	await get_tree().process_frame
	await kaanna.call(pysty)
	await kaanna.call(koko)
	_ok(get_tree().paused and main.get("_tauko") != null, "taukovalikko pysyy auki kääntämisen yli")
	await _napauta("esc")
	await get_tree().process_frame
	_ok(not get_tree().paused, "peli jatkuu taukovalikon jälkeen")
	await kaanna.call(alku)


## Valintakortit eivät jää nuoliristin eivätkä Enterin alle (vaaka-asento 844 x 390, myös neljä roolia).
func _kortit_vapaat(peli: Node) -> void:
	var ikkuna := get_window()
	var alku := ikkuna.size
	ikkuna.size = Vector2i(844, 390)
	for tila: Array in [["taso", "suora", 2], ["menetelma", "suora", 2], ["rooli", "suora", 3], ["rooli", "koord", 4]]:
		var vanha := [peli.phase, peli.menetelma]
		peli.phase = tila[0]
		peli.menetelma = tila[1]
		for i in 4:
			await get_tree().process_frame
		var s: Vector2 = peli.call("_size")
		var peitossa := 0
		for i in int(tila[2]):
			var r: Rect2 = peli.call("_kortti_rect", s, s.y / 720.0, i, tila[2])
			for n: Array in main.get("_kosketus").get("_napit"):
				peitossa += int(r.intersects(n[1]))
		_ok(peitossa == 0, "%s (%d korttia): napit eivät peitä kortteja" % [tila[0], tila[2]])
		peli.phase = vanha[0]
		peli.menetelma = vanha[1]
	ikkuna.size = alku
	for i in 4:
		await get_tree().process_frame


## Korkea tilanneruutu (koordinaattimenetelmässä kahdeksan riviä) ei saa jäädä taukonapin alle.
func _tauko_tilanneruudun_alla(peli: Node) -> void:
	var vanha: float = peli.get("_status_ala")
	peli.set("_status_ala", 214.0)
	for i in 4:
		await get_tree().process_frame
	var s: Vector2 = peli.call("_size")
	var ala: float = float(peli.get("_status_ala")) * s.y / 720.0
	for n: Array in main.get("_kosketus").get("_napit"):
		if n[0] == "esc":
			_ok(n[1].position.y >= ala, "taukonappi on tilanneruudun alapuolella")
	peli.set("_status_ala", vanha)


## Pitkä kerrontateksti vierii rullalla ja sormella, pysyy rajoissa ja alkaa uuden tekstin tullessa alusta.
func _vieritys(peli: Node) -> void:
	peli.call("choose", "johtaja")
	peli.call("_narrate", "Pitkä ohje, jota ei saa mahtumaan laatikkoon kerralla. ".repeat(40), 99.0)
	await get_tree().process_frame
	var s: Vector2 = peli.call("_size")
	var r: Rect2 = peli.call("_kerronta_rect", s, s.y / 720.0)
	_ok(Rect2(Vector2.ZERO, s).encloses(r) and r.size.y < s.y * 0.45, "kerrontalaatikko mahtuu ruutuun: %s" % r)
	var rulla := func(nappi: MouseButton, n: int) -> void:
		for i in n:
			var e := InputEventMouseButton.new()
			e.button_index = nappi
			e.position = r.get_center()
			e.pressed = true
			peli.call("_input", e)
	rulla.call(MOUSE_BUTTON_WHEEL_DOWN, 2)
	_ok(int(peli.get("_note_rivi")) == 2, "rulla vierittää alas")
	var veto := InputEventMouseMotion.new()
	veto.button_mask = MOUSE_BUTTON_MASK_LEFT
	veto.position = r.get_center()
	veto.relative = Vector2(0, -60.0 * s.y / 720.0)
	peli.call("_input", veto)
	_ok(int(peli.get("_note_rivi")) == 4, "veto ylös vierittää alas")
	rulla.call(MOUSE_BUTTON_WHEEL_DOWN, 200)
	var loppu := int(peli.get("_note_rivi"))
	rulla.call(MOUSE_BUTTON_WHEEL_DOWN, 1)
	_ok(loppu > 4 and int(peli.get("_note_rivi")) == loppu, "vieritys pysähtyy loppuun")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vierityskuva="):  # vain ikkunassa: ilman sitä ruutua ei piirretä
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.get_slice("=", 1))
	peli.call("_narrate", "Uusi", 1.0)
	_ok(int(peli.get("_note_rivi")) == 0, "uusi teksti alkaa alusta")


## Palautetta ei ohiteta napautuksella eikä edellisessä vaiheessa alkaneella painalluksella, vaan pitämällä Enter pohjassa.
## Raskaan komppanian tuliasemat kartalla: nuolet, kartan napautus, Enter-nappi ja TAKAISIN.
func _kaskynanto(peli: Node) -> void:
	var kn: RefCounted = peli.get("_kaskynanto")
	var vanha: String = peli.phase
	var valittu: int = peli.get("_sel")
	peli.phase = "rooli"
	kn.aloita("suuntaaja")
	for i in 4:
		await get_tree().process_frame
	_ok(String(peli.phase) == "kaskynanto", "roolin jälkeen tulee käskynanto")
	await _napauta("takaisin")
	_ok(String(peli.phase) == "rooli" and peli.call("_roolit")[peli.get("_sel")] == "suuntaaja", "TAKAISIN palaa käskynannosta samaan rooliin")
	# Tilanne jatkuu edellisen tulitehtävän tuloksesta.
	var taytetty := {"hit": true, "fallen": 6, "of": 10}
	var vajaa := {"hit": true, "fallen": 5, "of": 10}
	peli.set("_results", [])
	_ok(kn.jatko(0) == "", "ensimmäisellä tulitehtävällä ei ole edellistä")
	peli.set("_results", [taytetty, vajaa])
	_ok("täytetty" in kn.jatko(1) and "toimintakykyiseksi" in kn.jatko(2), "seuraava tulitehtävä kertoo edellisen tuloksen")
	_ok("1/3" in kn.lopputulos(), "tulosruudun tilanne: %s" % kn.lopputulos())
	_ok(kn.onnistui({"este": true, "loppu": "torjuttu"}) and not kn.onnistui({"este": true, "loppu": "läpimurto", "hit": true, "fallen": 10, "of": 10}),
		"este onnistuu vain torjuttuna")
	peli.set("_results", [])
	peli.phase = vanha
	peli.set("_sel", valittu)


func _suunnittelu(peli: Node) -> void:
	var menetelma: String = peli.menetelma
	peli.menetelma = "koord"
	peli.call("choose", "laskija")
	for i in 4:
		await get_tree().process_frame
	var su: RefCounted = peli.get("_suunnittelu")
	_ok(String(peli.phase) == "suunnittelu" and su.valittu == 2, "raskas koordinaattimenetelmä avaa ensin tuliasemakartan")
	var peitossa := 0
	for n: Array in main.get("_kosketus").get("_napit"):
		peitossa += int((su.get("_kartta") as Rect2).intersects(n[1]))
	_ok(peitossa == 0, "napit eivät peitä karttaa")
	var x: float = su.paikat[2].x
	await _napauta("left")
	_ok(su.paikat[2].x < x, "←-nappi siirtää 2. joukkuetta")
	await get_tree().create_timer(0.5).timeout
	_klikkaa(peli, su.ruudulle(Vector2(-150, 120)))
	_ok(su.paikat[2].distance_to(Vector2(-150, 120)) < 3.0, "napautus kartalla sijoittaa joukkueen: %s" % su.paikat[2])
	_klikkaa(peli, su.ruudulle(Vector2(-330, 0)))
	_ok(su.paikat[2].distance_to(Vector2(-150, 120)) < 3.0 and su.virhe != "", "yli 300 m:n paikka hylätään: %s" % su.virhe)
	_klikkaa(peli, su.ruudulle(su.paikat[3]))
	_ok(su.valittu == 3, "joukkueen merkin napautus valitsee sen")
	await _napauta("takaisin")
	_ok(String(peli.phase) == "suunnittelu" and su.valittu == 2, "TAKAISIN palaa 2. joukkueeseen")
	await _napauta("interact")
	_ok(su.valittu == 3, "Enter siirtyy 3. joukkueeseen")
	await _napauta("takaisin")
	await _napauta("takaisin")
	_ok(String(peli.phase) == "rooli", "TAKAISIN palaa roolin valintaan")
	peli.menetelma = menetelma


## Hiiren painallus ja irrotus kohdassa p (kosketus tuottaa samat tapahtumat).
func _klikkaa(peli: Node, p: Vector2) -> void:
	for alas in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.pressed = alas
		peli.call("_input", e)


func _pito(peli: Node) -> void:
	await _enter_alas(true)  # painallus jää pohjaan jo ennen tulosruutua
	peli.call("_show_result")
	await get_tree().create_timer(1.2).timeout
	_ok(is_instance_valid(peli) and String(peli.phase) == "tulos", "ennen tulosruutua alkanut painallus ei ohita sitä")
	await _enter_alas(false)
	for i in 4:
		await _enter_alas(true)
		await _enter_alas(false)
	_ok(is_instance_valid(peli) and String(peli.phase) == "tulos", "napautukset eivät ohita tulosruutua")
	await _enter_alas(true)
	await get_tree().create_timer(1.2).timeout
	await _enter_alas(false)
	_ok(not is_instance_valid(peli) or peli.get("_done"), "Enter pohjassa jatkaa tulosruudusta")


func _enter_alas(alas: bool) -> void:
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = alas
	Input.parse_input_event(e)
	for i in 3:
		await get_tree().process_frame


## Napautus valintakortin yläosaan (hiiritapahtumana, jonka Godot tekee kosketuksesta).
func _kortti(peli: Node, i: int) -> void:
	var s: Vector2 = peli.call("_size")
	var r: Rect2 = peli.call("_kortti_rect", s, s.y / 720.0, i, peli.TASOT.size())
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = r.get_center()
	e.pressed = true
	peli.call("_input", e)


func _aja() -> void:
	await get_tree().create_timer(1.5).timeout
	var peli: Node = main.get("game")
	_ok(main.get("_kosketus") != null, "kosketusnapit näkyvissä")
	_ok(String(peli.phase) == "taso", "harjoitus alkaa vaikeustason valinnasta")
	await get_tree().process_frame
	_ok(_nappi("right").size != Vector2.ZERO, "vaikeustason valinnassa nuolet")
	_kortti(peli, 1)
	_ok(String(peli.phase) == "menetelma" and peli.call("vaikea"), "kortin napautus valitsee vaikean tason")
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
	_kortti(peli, 2)
	_ok(String(peli.phase) == "menetelma" and peli.call("vaikea") and peli.get("raskas"), "kolmas kortti valitsee raskaan heittimen")
	await get_tree().create_timer(0.5).timeout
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
	_ok(is_instance_valid(main.game) and main.game != peli and String(main.game.phase) == "rooli" and main.game.get("raskas"),
		"asemaanajosta takaisin roolin valintaan samoilla valinnoilla")
	await get_tree().create_timer(0.5).timeout
	await _kaskynanto(main.game)
	await _suunnittelu(main.game)
	await _pystyasento()
	await _kortit_vapaat(main.game)
	await _tauko_tilanneruudun_alla(main.game)
	await _vieritys(main.game)
	await _pito(main.game)
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)
