extends Node
## Trailerin kuvaaja: ajaa yhden kohtauksen peliä ohjatuilla kameroilla. Kuva tallennetaan Godotin videotallennuksella:
## `godot ./ --write-movie k.avi --fixed-fps 30 -- --traileri=isku` (tools/traileri/tee_traileri.sh).
## Leikkauskohdat ja repliikit tulostuvat MERKKI-riveinä (sekunteja videon alusta), joista leikkaa.py leikkaa.

const G := preload("res://scripts/kranaatinheitin_game.gd")

var main: Node
var kohtaus := ""
var peli: Node
var _ajo := {}  # kamera-ajo: {a: [silmä, katse, fov], b: [...], t, kesto}
var _seuraa := Callable()  # kamera, joka lasketaan joka ruutu: palauttaa [silmä, katse, fov]
var _joka_ruutu := Callable()  # kohtauksen oma säätö pelin askeleen jälkeen
var _fps := 30.0  # tallennuksen ruutunopeus (--luonnos: 10)


func _ready() -> void:
	process_priority = 1000  # pelin jälkeen: tämän kamera jää voimaan
	seed(11)
	_aja()


func _process(delta: float) -> void:
	if peli == null or not is_instance_valid(peli):
		return
	for b: Array in peli._bubbles:  # repliikit puhutaan (puhe.py): kuplat pois kuvasta, ajat merkeiksi
		merkki("puhe|%s|%s" % [b[0], b[1]])
	peli._bubbles.clear()
	for pf: Array in peli._puffs:  # suusavu lähikuvassa ohuempana: peittäisi muuten miehistön
		if (pf[8] as Color).is_equal_approx(Color(0.78, 0.78, 0.75)):
			pf[7] = minf(pf[7], 0.22)
	peli._keys.visible = false  # peli näyttää rivin joka ruudulla uudestaan; ei näppäinohjeita kuvaan
	if _joka_ruutu.is_valid():
		_joka_ruutu.call(delta)
	var k: Array = []
	if _seuraa.is_valid():
		k = _seuraa.call()
	elif not _ajo.is_empty():
		_ajo.t += delta
		var u := clampf(_ajo.t / _ajo.kesto, 0.0, 1.0)
		k = [_ajo.a[0].lerp(_ajo.b[0], u), _ajo.a[1].lerp(_ajo.b[1], u), lerpf(_ajo.a[2], _ajo.b[2], u)]
	if not k.is_empty():
		var tarina: float = peli._shake * 0.02
		peli._cam.near = 0.05
		peli._cam.fov = k[2]
		peli._cam.look_at_from_position(k[0] + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * tarina, k[1])
	if not DisplayServer.window_can_draw():  # peittynyttä ikkunaa macOS ei piirrä, ja tallenteen kuva jäätyisi
		RenderingServer.force_draw(false)


## Leikkausmerkki: aika videon alusta.
func merkki(nimi: String) -> void:
	print("MERKKI|%.3f|%s" % [Engine.get_process_frames() / _fps, nimi])


func aja_kamera(nimi: String, silma: Vector3, katse: Vector3, fov: float, silma2: Vector3, katse2: Vector3, fov2: float, kesto: float) -> void:
	_seuraa = Callable()
	_ajo = {"a": [silma, katse, fov], "b": [silma2, katse2, fov2], "t": 0.0, "kesto": kesto}
	merkki(nimi)


func pelin_kamera(nimi: String) -> void:
	_ajo = {}
	_seuraa = Callable()
	merkki(nimi)


func ui(paalla: bool) -> void:
	peli._view.visible = paalla


func odota(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


func odota_kunnes(ehto: Callable, enintaan := 60.0) -> void:
	var t := 0.0
	while not ehto.call() and t < enintaan:
		await get_tree().process_frame
		t += get_process_delta_time()
	if t >= enintaan:
		print("KUVAAJA: ehto ei täyttynyt, vaihe ", peli.phase)


## Liukuva arvo 0..1 kesto-ajassa.
func liuku(kesto: float, f: Callable) -> void:
	var t := 0.0
	while t < kesto:
		await get_tree().process_frame
		t += get_process_delta_time()
		f.call(smoothstep(0.0, 1.0, clampf(t / kesto, 0.0, 1.0)))


func aloita(rooli: String, menetelma: String, muoto := "normaali", maali := 0) -> void:
	while peli.phase == "varustus":
		peli.advance()
		await get_tree().process_frame
	peli.valitse_taso("tutustuminen")
	peli.valitse_menetelma(menetelma)
	peli.tulimuoto_pakotus = [muoto, muoto, muoto]
	peli.target_i = maali
	peli.choose(rooli)
	peli._cam.far = 7500.0


func asemaan_heti() -> void:
	peli._pystytys_valmis()
	await get_tree().process_frame


func maali_w(ylos := 0.0) -> Vector3:
	var t: Dictionary = G.TARGETS[peli._maali_i()]
	return G.ground_at(t.s, t.r) + Vector3(0, ylos, 0)


## Piste maalin ympärillä: eteen = kohti heitintä (m), sivu = heittimeltä katsoen oikealle.
func maalista(eteen: float, sivu: float, ylos: float) -> Vector3:
	var m := maali_w()
	var e := Vector3(-m.x, 0, -m.z).normalized()
	var p := m + e * eteen + Vector3(0, 1, 0).cross(e) * sivu
	return Vector3(p.x, G._h(p.x, p.z) + ylos, p.z)


func _aja() -> void:
	await get_tree().process_frame
	peli = main.game
	peli.auto = true
	peli.rng.seed = 5
	if "--luonnos" in OS.get_cmdline_user_args():  # nopea koekuva: tallenna --fixed-fps 10
		_fps = 10.0
	else:
		peli._vp.msaa_3d = Viewport.MSAA_4X
		peli._vp.scaling_3d_scale = 1.5  # ylinäytteistys: puut ja kaukaiset hahmot eivät välky
	Settings.values["ei_maalialuetta"] = false
	ui(false)
	await odota(0.6)
	await call("_k_" + kohtaus)
	merkki("loppu")
	await odota(0.2)
	get_tree().quit()


# --- Kohtaukset ---------------------------------------------------------------------------------------------------

func _k_maisema() -> void:
	await aloita("johtaja", "suora")
	await asemaan_heti()
	peli._bubbles.clear()
	aja_kamera("lento", Vector3(46, 34, 120), Vector3(0, 6, -60), 50, Vector3(16, 27, 40), Vector3(0, 0.0, -8), 44, 9.0)
	await odota(9.0)
	aja_kamera("sankari", Vector3(2.7, 1.9, 4.6), Vector3(-3.0, 1.1, -0.9), 48, Vector3(2.3, 1.7, 4.5), Vector3(-3.0, 1.15, -0.9), 46, 9.0)
	await odota(9.0)


func _k_asema() -> void:
	await aloita("johtaja", "koord")
	aja_kamera("juoksu", Vector3(1.0, 0.45, -1.7), Vector3(0.1, 0.95, 3.5), 50, Vector3(0.9, 0.5, -1.9), Vector3(0.1, 0.8, 2.0), 46, 3.0)
	await _asemaan(3.0)
	aja_kamera("osoitus", Vector3(2.4, 1.6, -2.4), Vector3(0, 0.75, 0.6), 44, Vector3(2.2, 1.5, -2.3), Vector3(0, 0.7, 0.5), 40, 2.8)
	await _asemaan(8.4)
	aja_kamera("vastin", Vector3(1.9, 0.55, -1.0), Vector3(0, 0.35, 0.2), 42, Vector3(1.7, 0.5, -1.1), Vector3(0, 0.35, 0.2), 38, 2.4)
	await _asemaan(13.0)
	aja_kamera("tuki", Vector3(-3.0, 1.0, -3.0), Vector3(-0.2, 0.7, 0.2), 46, Vector3(-2.4, 0.9, -3.0), Vector3(0, 0.6, -0.3), 42, 2.2)
	await _asemaan(15.3)
	aja_kamera("putki", Vector3(2.6, 1.3, 2.4), Vector3(0.1, 0.7, 0.0), 46, Vector3(2.5, 0.9, 1.6), Vector3(0.1, 0.7, -0.2), 40, 2.2)
	await _asemaan(17.5)
	var l: Vector3 = peli._laatta.global_position
	aja_kamera("seivas", l + Vector3(2.3, 1.2, 1.5), l + Vector3(0, 0.95, 0.15), 46, l + Vector3(2.0, 1.1, 1.5), l + Vector3(0, 0.95, 0.15), 42, 2.0)
	await _asemaan(23.5)
	aja_kamera("valmis", Vector3(3.4, 1.9, 3.6), Vector3(-0.3, 0.9, -0.8), 46, Vector3(2.6, 1.7, 3.8), Vector3(-0.3, 1.0, -0.8), 42, 4.0)
	await odota(4.0)


## Odottaa asemaanajon hetkeen u (asemaanajo.gd).
func _asemaan(u: float) -> void:
	while is_instance_valid(peli._asema) and peli._asema.kaynnissa() and peli._asema.t < u:
		await get_tree().process_frame


## Neula liukuu kohteeseen 10 m:n ruuduittain kuten pelaajan askeltamana.
func _neula_kohti(kohde: Vector2, kesto: float) -> void:
	var alku: Vector2 = peli._neula
	await liuku(kesto, func(u: float) -> void:
		peli._neula = alku.lerp(kohde, u) if u >= 1.0 or peli._on_korjaus else peli.koord_ruutuun(alku.lerp(kohde, u)))
	peli._neula = kohde


func _k_laskenta() -> void:
	await aloita("laskija", "koord")
	await asemaan_heti()
	var oikea := G.taso_piste(G.TARGETS[0].s, G.TARGETS[0].r)
	aja_kamera("laskija", Vector3(-6.3, 2.05, 2.1), Vector3(-4.6, 0.95, 2.3), 48, Vector3(-5.9, 2.1, 1.8), Vector3(-4.6, 0.95, 2.3), 42, 4.0)
	await odota(4.0)
	peli._tahystys = peli.koord_ruutuun(oikea + Vector2(28, -46))
	peli._kohde = peli._tahystys
	peli.advance()
	peli._neula = G.taso_piste(3000.0, 420.0)
	ui(true)
	pelin_kamera("taso")
	merkki("maali|" + peli.koord_teksti(peli._tahystys))
	await odota(0.8)
	await _neula_kohti(peli._tahystys, 1.8)
	await odota(0.3)
	peli._taso_enter()
	merkki("mittari")
	var varsi: float = peli._varsi
	peli._mittari_panos = 1
	peli._varsi = 3000.0
	await odota(0.3)
	await liuku(1.4, func(u: float) -> void: peli._varsi = roundf(lerpf(3000.0, varsi, u)))
	peli._varsi = varsi
	merkki("luettu")
	await odota(2.0)
	peli._taso_enter()
	await odota_kunnes(func() -> bool: return peli.phase == "cutscene")
	await odota(1.0)
	peli.skip_cutscene()
	await odota_kunnes(func() -> bool: return peli.phase == "kasky" and peli.kirja_auki())
	merkki("korjausnelio")
	merkki("tukom|" + peli.korjaus_teksti())
	var suunta: float = peli.taso_sivu_matka(peli._vanha_neula - peli._tj).x
	peli._ympyra = suunta - 700.0
	await odota(0.5)
	await liuku(1.4, func(u: float) -> void: peli._ympyra = snappedf(lerpf(suunta - 700.0, suunta, u), 10.0))
	await odota(0.4)
	peli._taso_enter()
	merkki("siirto")
	await _neula_kohti(peli._tj_siirto(peli._vanha_neula, peli._korjaus.x, peli._korjaus.y), 1.5)
	await odota(0.5)
	peli._mittari_panos = 1
	peli._taso_enter()
	await odota(1.5)


func _k_saa() -> void:
	await aloita("laskija", "koord", "normaali", 1)
	await asemaan_heti()
	peli.advance()
	ui(true)
	peli._bubbles.clear()
	pelin_kamera("saasanoma")
	await odota(0.8)
	var oikeat: Array = peli.saa_oikeat()
	for i in oikeat.size():
		peli._saa_kentta = i
		var alku: float = peli._saa_arvot[i]
		await liuku(0.3, func(u: float) -> void: peli._saa_arvot[i] = roundi(lerpf(alku, oikeat[i], u)))
		peli._saa_arvot[i] = oikeat[i]
		Sfx.play("sot_naksu", -10.0)
		await odota(0.15)
	await odota(1.5)


## Johtaja: pöytäkirja, komennot, lataus, laukaus, tähystys kiikarilla, korjaus ja tehoammunta.
func _k_johto() -> void:
	await aloita("johtaja", "suora")
	await asemaan_heti()
	peli.advance()
	var m: Dictionary = G.TARGETS[0]
	peli.val_s = 3000.0
	peli.val_p = 1
	peli.val_e = 440.0
	ui(true)
	peli._bubbles.clear()
	pelin_kamera("kirja")
	await odota(0.7)
	peli.johtaja_enter()
	await liuku(1.1, func(u: float) -> void: peli.val_s = roundf(lerpf(3000.0, m.s - 25.0, u)))
	peli.johtaja_enter()
	var koro := roundf(G.e_for(m.r - 70.0, 1) / 10.0) * 10.0
	await liuku(1.1, func(u: float) -> void: peli.val_e = roundf(lerpf(440.0, koro, u)))
	peli.val_s = m.s - 25.0
	peli.val_e = koro
	await odota(0.4)
	peli.johtaja_enter()
	peli.val_n = 1
	await odota(0.6)
	ui(false)
	await _komento_ja_laukaus(1)
	# Tähystys: iskemä kiikarissa.
	peli._kiikari_hold = true
	ui(true)
	pelin_kamera("kiikari")
	peli._ymparisto.fog_density = peli.SUMU * 0.35  # iskemä erottuu pienessäkin kuvassa
	for fl: Array in peli._flying:
		fl[3] = fl[4] - 1.6
	await odota_kunnes(func() -> bool: return peli.phase != "ammunta")
	merkki("kiikari_iskemä")
	await odota(4.5)
	peli.skip_cutscene()
	peli._kiikari_hold = false
	await odota_kunnes(func() -> bool: return peli.kirja_auki())
	merkki("korjaus")
	await odota(0.5)
	peli._kentta = 1
	await liuku(0.8, func(u: float) -> void: peli.val_s = roundf(lerpf(m.s - 25.0, m.s, u)))
	peli._kentta = 2
	var uusi := roundf(G.e_for(m.r, 1))
	await liuku(0.8, func(u: float) -> void: peli.val_e = roundf(lerpf(koro, uusi, u)))
	peli._kentta = 3
	for n in [2, 3, 4]:
		await odota(0.25)
		peli.val_n = n
	peli.hajonta = 0.7
	await odota(0.6)
	ui(false)
	await _komento_ja_laukaus(2)
	peli._maalissa_nahty = true
	await odota_kunnes(func() -> bool: return peli._series.size() >= 4)
	var eka: Array = peli._flying[0]
	var kelaus: float = eka[4] - eka[3] - 2.0
	for fl: Array in peli._flying:
		fl[3] += kelaus
	peli._cam_mode = "maali"
	peli._isku_alku = -1
	aja_kamera("teho_maali", maalista(19, 10, 4), maali_w(2.2), 44, maalista(17, 6, 3.4), maali_w(2.2), 42, 12.0)
	await odota_kunnes(func() -> bool: return not peli._impacts.is_empty() and peli._impacts.size() >= 2)
	merkki("teho_iskemä")
	await odota_kunnes(func() -> bool: return peli.phase != "ammunta")
	peli._set_cam("maali")
	await odota(9.0)


func _komento_ja_laukaus(nro: int) -> void:
	var p := "%d_" % nro
	peli.kosketus = true  # ei pöytäkirjanappia puhekuplien päälle
	ui(true)
	aja_kamera(p + "johtaja", Vector3(1.6, 2.5, 4.4), Vector3(-0.9, 1.25, 0.0), 44, Vector3(1.0, 2.2, 4.3), Vector3(-0.8, 1.25, 0.0), 41, 8.0)
	Engine.time_scale = 0.7 if nro == 1 else 1.0  # komennon osien väliin mahtuu toisto
	peli.anna_komento()
	await odota_kunnes(func() -> bool: return peli._cmd.has("lataus"))
	await odota(1.7)
	Engine.time_scale = 1.0
	ui(false)
	peli.kosketus = false
	aja_kamera(p + "suuntaaja", Vector3(-1.7, 1.0, -1.35), Vector3(-0.3, 0.85, -0.25), 42, Vector3(-1.5, 0.95, -1.45), Vector3(-0.3, 0.8, -0.25), 38, 4.0)
	await odota_kunnes(func() -> bool: return peli.phase == "ammunta")
	aja_kamera(p + "lataus", Vector3(-0.8, 1.85, 1.6), Vector3(0.15, 1.15, -0.45), 44, Vector3(-0.65, 1.8, 1.4), Vector3(0.1, 1.2, -0.45), 40, 3.0)
	await odota_kunnes(func() -> bool: return peli._ote_irti)
	merkki(p + "valuu")
	await odota_kunnes(func() -> bool: return not peli._flying.is_empty())
	merkki(p + "laukaus")
	await odota(0.7)
	if nro == 2:
		aja_kamera(p + "sarja", Vector3(3.0, 1.7, 3.6), Vector3(-0.2, 1.1, -0.6), 44, Vector3(2.4, 1.6, 3.8), Vector3(-0.2, 1.15, -0.6), 40, 8.0)
	await odota(0.9)


func _k_suuntaus() -> void:
	await aloita("suuntaaja", "suora")
	await asemaan_heti()
	peli.manual_dial = true
	peli.force_q = 13.0  # laatta ja apukeppi kokonaan kuvassa
	peli._est_s = 3120.0
	peli._est_r = 580.0
	peli.advance()
	ui(true)
	pelin_kamera("komento")
	var kuittaus := func() -> void:
		while peli.phase == "kasky":
			await odota(0.9)
			if not peli._pending.is_empty():
				peli.repeat()
	await kuittaus.call()
	merkki("rummut")
	peli._note_t = 0.0
	var s0: float = peli.dial_s
	var e0: float = peli.dial_e
	var tila := {"tilt": 7.0}
	_joka_ruutu = func(_d: float) -> void:
		if peli.phase == "suuntaus":
			peli.tilt = tila.tilt
	await liuku(1.3, func(u: float) -> void: peli.dial_s = roundf(lerpf(s0, peli.ordered_s, u)))
	await liuku(1.1, func(u: float) -> void: peli.dial_e = roundf(lerpf(e0, peli.ordered_e, u)))
	peli.lay_confirm()
	peli._note_t = 0.0
	merkki("suuntaa")
	var ts: float = peli.ordered_s - 42.0
	await liuku(2.6, func(u: float) -> void: peli.tube_s = lerpf(ts, peli.ordered_s, u))
	peli.tube_s = peli.ordered_s
	await odota(0.8)
	peli.lay_confirm()
	peli._note_t = 0.0
	merkki("kuplat")
	var te: float = peli.ordered_e - 9.0
	await liuku(1.8, func(u: float) -> void:
		peli.tube_e = lerpf(te, peli.ordered_e, u)
		tila.tilt = lerpf(7.0, 0.0, u))
	peli.tube_e = peli.ordered_e
	await odota(0.5)
	peli.lay_confirm()
	merkki("valmis")
	await odota(1.5)


func _laskijan_komento(neula: Vector2) -> void:
	peli._neula = neula
	peli._taso_vaihe = peli.NEULA
	peli._taso_enter()
	peli._mittari_panos = peli._panos_matkalle(neula.length())
	peli._taso_enter()


## Isku joukkueena: 3 putkea, 9 kranaattia kustakin.
func _k_isku() -> void:
	await aloita("laskija", "joukkue", "isku")
	await asemaan_heti()
	peli._hit = true  # haarukointi on tehty: seuraava komento on isku
	aja_kamera("ryhmittyy", maalista(13, 6, 2.0), maali_w(1.0), 44, maalista(12, 2, 1.9), maali_w(1.0), 42, 5.0)
	await odota(4.0)
	peli.advance()
	aja_kamera("johtaja", Vector3(-2.3, 1.45, -0.1), Vector3(-1.5, 1.62, 1.4), 42, Vector3(-2.1, 1.5, 0.05), Vector3(-1.5, 1.62, 1.4), 38, 6.0)
	var t: Dictionary = G.TARGETS[0]
	_laskijan_komento(G.taso_piste(t.s, t.r))
	await odota_kunnes(func() -> bool: return peli.phase == "ammunta")
	peli._maalissa_nahty = true  # kamera pysyy omissa käsissä
	aja_kamera("lataus", Vector3(-1.3, 1.5, -1.5), Vector3(0.2, 1.1, -0.45), 44, Vector3(-1.0, 1.4, -1.7), Vector3(0.15, 1.15, -0.45), 40, 5.0)
	await odota(5.0)
	aja_kamera("sarja", Vector3(3.0, 1.7, 3.6), Vector3(-0.2, 1.1, -0.6), 44, Vector3(2.4, 1.6, 3.8), Vector3(-0.2, 1.15, -0.6), 40, 5.0)
	await odota(4.6)
	peli._cam_mode = "lento"
	peli._maalissa_nahty = true
	pelin_kamera("taivas")
	await odota_kunnes(func() -> bool: return peli._flying.any(func(fl: Array) -> bool: return fl[4] - fl[3] < 0.8))
	peli._cam_mode = "maali"
	peli._ymparisto.fog_density = peli.SUMU
	aja_kamera("iskemat1", maalista(32, 16, 9), maali_w(2.0), 46, maalista(28, 11, 7.5), maali_w(2.0), 44, 9.0)
	await odota(9.0)
	aja_kamera("iskemat2", maalista(25, -9, 8.0), maali_w(1.5), 46, maalista(22, -4, 6.5), maali_w(1.8), 44, 9.0)
	await odota_kunnes(func() -> bool: return peli.phase != "ammunta")
	merkki("ohi")
	await odota(3.0)


## Sulku joukkueena: vihollinen juoksee kohti, tuli johdetaan sen eteen.
func _k_sulku() -> void:
	await aloita("laskija", "joukkue", "sulku")
	await asemaan_heti()
	peli.advance()
	var ryhma := func(edessa: float, sivu: float, ylos: float) -> Vector3:
		var sr: Vector2 = peli._sulku.paikka(peli._sulku.kello)
		var c := G.ground_at(sr.x, sr.y)
		var e := Vector3(-c.x, 0, -c.z).normalized()
		var p := c + e * edessa + Vector3.UP.cross(e) * sivu
		return Vector3(p.x, G._h(p.x, p.z) + ylos, p.z)
	peli.taso = "vaikea"  # pidemmät syöksyt
	peli._sulku.kello = 13.9
	peli._sulku._liikuta(1000.0, true)
	merkki("hyokkays")
	_seuraa = func() -> Array: return [ryhma.call(24.0, 3.0, 1.5), ryhma.call(0.0, 0.0, 1.5), 42.0]
	await odota(6.5)
	merkki("hyokkays2")
	_seuraa = func() -> Array: return [ryhma.call(16.0, -18.0, 4.0), ryhma.call(0.0, 0.0, 1.0), 44.0]
	await odota(6.5)
	aja_kamera("johtaja", Vector3(-2.3, 1.45, -0.1), Vector3(-1.5, 1.62, 1.4), 42, Vector3(-2.1, 1.5, 0.05), Vector3(-1.5, 1.62, 1.4), 38, 6.0)
	var sr: Vector2 = peli._sulku.sulku_sr()
	_laskijan_komento(G.taso_piste(sr.x, sr.y))
	await odota_kunnes(func() -> bool: return peli.phase == "ammunta")
	aja_kamera("lataus", Vector3(3.6, 0.5, -2.6), Vector3(0, 1.2, 0), 46, Vector3(3.0, 0.6, -3.0), Vector3(0, 1.2, 0), 42, 5.0)
	await odota_kunnes(func() -> bool: return peli._cam_mode == "maali")
	peli._ymparisto.fog_density = peli.SUMU
	merkki("sulku")
	var keski: Vector3 = ryhma.call(0.0, 0.0, 1.5)
	var silma: Vector3 = ryhma.call(27.0, 9.0, 4.5)
	var silma2: Vector3 = ryhma.call(23.0, 5.0, 4.0)
	aja_kamera("sulku_iskemat", silma, keski, 44, silma2, keski, 40, 9.0)
	await odota(11.0)
