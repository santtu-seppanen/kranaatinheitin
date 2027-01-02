extends Node
## Läpipeli: ajaa harjoituksen alusta tulosruutuun asti ja tarkistaa, ettei matkalla tule virheitä eikä peli
## jumitu. Ajo: `godot ./ -- --lapipeli=johtaja` tai `--lapipeli=suuntaaja`/`apusuuntaaja` (main.gd lisää tämän solmun).
## `--lapipeli=laskija --korjaa`: laskija aloittaa TJ:n ilmoituksesta ja korjaa TJ:n käskyjen mukaan.
##
## Muunnelmat: `--kiikari` pitää kiikaria silmillä koko ajan, `--huti` ampuu aina ohi, `--katso` katsoo välinäytökset loppuun,
## `--sulku` pakottaa kaikki tulitehtävät suluiksi (`--huti`: kukaan ei ammu ja vihollinen pääsee läpi,
## `--myohassa`: ensimmäinen sulku 20 s myöhässä), `--sekoitus` pelaa sulun, iskun ja normaalin peräkkäin,
## `--vajaa` aloittaa iskutehtävät niin, että iskuun jää 2 kranaattia ja seuraavassa iskussa 1,
## `--vaikea` ja `--raskas` valitsevat vaikeustason (kevyt tai raskas heitin),
## `--kauas` ampuu suurimmalla panoksella kilometrien päähän,
## `--vastatuli` (raskas, koord) tuo vihollisen vastatulen jokaisen sarjan jälkeen ja `--hajauta` sijoittaa joukkueet sen
## ulottumattomiin,
## `--nopeus=3` nopeuttaa peliaikaa (ilman ikkunaa nopein on Godotin oma `--fixed-fps 20`, ks. tarkista.sh),
## `--rike` komentaa turvakulman ulkopuolelle (odotettu lopputulos on rike) ja `--uusi` pelaa heti perään toisen harjoituksen.
##
## Testi ei pelaa hyvin: johtaja antaa komennot oikeassa järjestyksessä mutta ei korjaa tulta, joten maali
## loppuu laukauksiin (MAX_SHOTS). Tarkoitus on käydä läpi kaikki vaiheet: varustus, rooli, pystytys, kolme
## tulitehtävää cutsceneineen, ruodut ja tulos.

const G := preload("res://scripts/kranaatinheitin_game.gd")
const ESTEEN_MAALIT := 12  # estetehtävässä on 6 + 6 hahmoa ja enemmän kranaatteja
const ODOTA := 300.0  # kauanko ajoa enintään (s)

var main: Node
var rooli := "johtaja"
var vikoja := 0
var kuvat := ""  # --kuvat=<kansio>: kuva jokaisesta vaiheesta
var _kirja_katsottu := false
var _loppu_p := false
var _pelattu := 0  # valmiiksi pelattuja harjoituksia (--uusi)
var _nahdyt := {}  # vaiheet, joissa on käyty
var _vajaat := {}  # --vajaa: tulitehtävä -> valmiiksi kulutetut kranaatit
var _isku_kaari := false  # iskussa näytettiin kranaatin kaari
var _t0 := 0.0


func _ready() -> void:
	_t0 = Time.get_ticks_msec() / 1000.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nopeus="):
			Engine.time_scale = a.substr(9).to_float()
	_aja()


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _peli() -> Node:
	var g: Node = main.get("game")
	return g if g != null and is_instance_valid(g) else null


func _aja() -> void:
	var peli := await _odota_peliä()
	if peli == null:
		_vika("peli ei käynnistynyt")
		return _lopeta()
	Settings.values["ei_maalialuetta"] = _lippu("piilossa")  # testi ei riipu käyttäjän asetuksesta
	peli.set("auto", true)  # ei näppäinten lukua: testi kutsuu toimintoja suoraan
	var viimeksi := ""
	var jumi := 0
	while Time.get_ticks_msec() / 1000.0 - _t0 < ODOTA:
		await get_tree().create_timer(0.35).timeout
		peli = _peli()
		if peli == null:
			continue
		peli.set("auto", true)
		var vaihe := String(peli.get("phase"))
		if _lippu("kiikari"):
			peli.set("_kiikari_hold", peli.get("role") == "johtaja" and vaihe in ["ammunta", "cutscene", "havainto"])
		if _lippu("sormet"):
			peli.set("_mittatapa", 1 + int(peli.get("_shots")) % 2)
		# Peli päättää tehtävän ilman iskua, jos kaikki kaatuvat jo haarukointiin. Testissä isku ammutaan aina: tehtävä ei
		# pääty kaatuneisiin, kun komentoja on vasta yksi.
		if peli.get("_isku_tehtava") and not peli.call("isku"):
			peli.set("_komento_n", mini(1, int(peli.get("_komento_n"))))
		_nahdyt[vaihe] = int(_nahdyt.get(vaihe, 0)) + 1
		if vaihe == viimeksi:
			jumi = 0 if vaihe == "ammunta" and not (peli.get("_flying") as Array).is_empty() else jumi + 1  # pitkä lento ei ole jumi
		else:
			jumi = 0
			viimeksi = vaihe
			await _kuva(vaihe)
		# Viimeisen tehtävän jälkeen pöytäkirjaa ei saa auki (piirto kaatui: tarkista.sh näkee SCRIPT ERRORin).
		if vaihe == "havainto" and int(peli.get("target_i")) >= G.TARGETS.size() and not _loppu_p and peli.get("role") == "johtaja":
			_loppu_p = true
			await _paina("poytakirja")
			if peli.call("kirjanappi_kaytossa"):
				_vika("pöytäkirja käytössä viimeisen tehtävän jälkeen")
			continue
		match vaihe:
			"taso":
				peli.call("valitse_taso", "raskas" if _lippu("raskas") else "vaikea" if _lippu("vaikea") else "tutustuminen")
			"menetelma":
				peli.call("valitse_menetelma", "koord" if rooli == "laskija" or _lippu("sulku") or _lippu("sekoitus") or _lippu("koord") else "suora")
			"rooli":
				peli.set("tulimuoto_pakotus", _muodot())
				peli.get("_tm").botti = -1.0 if _lippu("ennakko") else 8.0 if _lippu("hidas") else 0.0
				if _lippu("myohassa"):
					peli.set("hajonta", 0.0)  # mitataan myöhästymistä, ei satunnaishajontaa
				peli.call("choose", rooli)
				if _lippu("vastatuli"):  # jokaisen sarjan jälkeen, kunhan edellisestä siirrosta on ammuttu
					peli.get("_vasta").raja = 1.0
			"suunnittelu":  # raskaan komppanian tuliasemat: 2. ja sitten 3. joukkue
				if _lippu("hajauta"):  # vastatulen ulottumattomiin
					peli.get("_suunnittelu").paikat.merge({2: Vector2(-140, 80), 3: Vector2(140, 80)}, true)
				peli.call("advance")
			"kasky", "havainto":
				if not peli.get("_wear_muffs"):
					_vika("kuulosuojaimet eivät menneet päähän ammunnan alkaessa")
					return _lopeta()
				if peli.call("sulku"):  # sulun lähtöä odotetaan pidempään kuin muita vaiheita
					jumi = 0
					if _lippu("huti"):  # kukaan ei ammu: vihollisen on päästävä läpi
						continue
					var sulku: RefCounted = peli.get("_sulku")
					if _lippu("myohassa") and (sulku.sulut as Array).is_empty() and not peli.get("_annettu") \
							and float(sulku.pelaajan_aika()) < float(sulku.aikaraja()) + 20.0:
						continue  # ensimmäinen komento 20 s myöhässä
				var maali := int(peli.get("target_i"))
				if _lippu("vajaa") and peli.get("_isku_tehtava") and int(peli.get("_shots")) == 0 and not _vajaat.has(maali):
					_vajaat[maali] = 3 + _vajaat.size()
					peli.set("_shots", _vajaat[maali])
					peli.call("_tayta_ammuspoyta")
				await _komenna(peli)
			"pystytys":
				jumi = 0  # asemaanajo katsotaan loppuun (noin 30 s)
			"ammunta":
				_lahtokuva = _lahtokuva or peli.get("_cam_mode") == "komppania" and (peli.get("_flying") as Array).size() > 1
				# Joukkueen isku kestää hetken: katsotaan --katso-ajossa, muuten ohitetaan
				if rooli == "suuntaaja" and not peli.call("isku") and not _lento_ohitettu and peli.call("lento_ohitettavissa"):
					await _ohita_lento(peli)
				if peli.get("_tm").hj() and (peli.get("_tm").odottaa() or peli.call("isku")):
					jumi = 0  # tuloaikaa odotetaan pitkään, eikä johtaja voi ohittaa iskua (ODOTA rajaa koko ajon)
					_isku_kaari = _isku_kaari or peli.call("isku") and peli.get("_cam_mode") == "lento"
				elif peli.call("isku"):
					if _lippu("katso"):
						jumi = 0
						_isku_kaari = _isku_kaari or peli.get("_cam_mode") == "lento"
					else:
						peli.call("ohita_isku")
			"cutscene":
				if rooli == "suuntaaja" and not _tauko_iskemissa:
					await _esc_iskemissa(peli)
				if not _lippu("katso"):
					peli.call("skip_cutscene")
			"suuntaus":
				# Suuntaaja tekee työnsä tarkasti: rummut, putki ja kuplat käskyn mukaan, sitten vaiheen kuittaus.
				await _tarkista_saatimet(peli)
				for k: String in ["s", "e"]:
					peli.set("dial_" + k, peli.get("ordered_" + k))
					peli.set("tube_" + k, peli.get("ordered_" + k))
				peli.set("tilt", 0.0)
				peli.call("lay_confirm")
			"tulos":
				if _lippu("vastatuli"):
					_tarkista_vastatuli(peli)
				if _lippu("hj"):
					_tarkista_ajoitus(peli)
				print("TESTI tulos: arvosana %s, pisteet %.0f, kaatuneita %d/%d" % [peli.call("grade"),
					peli.call("score"), _kaatuneet(peli),
					(peli.get("_results") as Array).reduce(func(n: int, r: Dictionary) -> int: return n + int(r.of), 0)])
				_tarkista_iskemat(peli)
				_tarkista_analyysi(peli)
				_pelattu += 1
				if _lippu("uusi") and _pelattu < 2:  # tulosruudusta uuteen harjoitukseen
					peli.call("advance")
					_t0 = Time.get_ticks_msec() / 1000.0
					continue
				return _lopeta()
			"rike":
				if _lippu("rike"):
					print("TESTI rike kuten pitää: %s, arvosana %s" % [peli.get("_rike"), peli.call("grade")])
				else:
					_vika("harjoitus keskeytyi rikkeeseen: " + String(peli.get("_rike")))
				return _lopeta()
			_:
				peli.call("advance")
		if jumi > 60:  # yli 20 s samassa vaiheessa ilman etenemistä
			_vika("jumitti vaiheeseen " + vaihe)
			return _lopeta()
	_vika("tulosruutu ei tullut %.0f sekunnissa (vaihe %s)" % [ODOTA, viimeksi])
	_lopeta()


## Lento ohitetaan pitämällä Enteriä pohjassa; napautus ei riitä (kerran ajossa).
var _lento_ohitettu := false
var _lahtokuva := false  # raskaan lähdöt yleiskuvassa


func _ohita_lento(peli: Node) -> void:
	_lento_ohitettu = true
	var jaljella := func() -> float: return (peli.get("_flying") as Array).reduce(
		func(m: float, fl: Array) -> float: return minf(m, fl[4] - fl[3]), INF)
	var ennen: float = jaljella.call()
	await _enter()
	if not peli.call("lento_ohitettavissa"):
		_vika("Enterin napautus ohitti lennon")
	main.game.set("auto", false)
	for alas in [true, false]:
		var e := InputEventAction.new()
		e.action = "interact"
		e.pressed = alas
		Input.parse_input_event(e)
		await get_tree().create_timer(1.1 if alas else 0.05).timeout
	main.game.set("auto", true)
	if peli.call("lento_ohitettavissa"):
		_vika("Enter pohjassa ei ohittanut lentoa")
	print("TESTI lento ohitettu, jäljellä oli %.1f s" % ennen)


## Esc avaa iskemienkin aikana taukovalikon eikä ohita niitä (kerran ajossa).
var _tauko_iskemissa := false


func _esc_iskemissa(peli: Node) -> void:
	_tauko_iskemissa = true
	main.game.set("auto", false)
	for alas in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = alas
		Input.parse_input_event(e)
		for i in 2:
			await get_tree().process_frame
	var valikko: Node = main.get("_tauko")
	if valikko == null or not get_tree().paused or peli.get("phase") != "cutscene":
		_vika("Esc ei avannut taukoa iskemien aikana")
	else:
		valikko.queue_free()
		main.call("_tauko_valinta", "jatka")
		print("TESTI Esc avasi tauon iskemien aikana")
	main.game.set("auto", true)


## Kummankin suuntaimen roolin näppäimet liikuttavat vain omia säätimiä (kerran harjoituksessa).
var _saatimet_tehty := false


func _tarkista_saatimet(peli: Node) -> void:
	if _saatimet_tehty or not rooli in ["suuntaaja", "apusuuntaaja"]:
		return
	_saatimet_tehty = true
	var apu := rooli == "apusuuntaaja"
	if not apu:  # rumpujen merkintä ei liikuta heitintä
		peli.set("_lay_step", 0)
		var ennen := Vector2(peli.get("tube_s"), peli.get("tube_e"))
		var rummut := Vector2(peli.get("dial_s"), peli.get("dial_e"))
		await _paina("right")
		await _paina("forward")
		if Vector2(peli.get("dial_s"), peli.get("dial_e")) == rummut:
			_vika("rummut eivät käänny")
		if Vector2(peli.get("tube_s"), peli.get("tube_e")) != ennen:
			_vika("rumpujen merkintä liikutti heitintä")
		# Puolivälisääntö: kampi kääntää puoliväliin ja suoristus tuo loput.
		var s0 := float(peli.get("tube_s"))
		var t0 := float(peli.get("tilt"))
		peli.set("tilt", 0.0)
		peli.set("_tilt_k", 0.1)
		peli.call("turn_screws", 10.0, 0.0, 0.0)
		peli.call("turn_screws", 0.0, 0.0, -float(peli.get("tilt")))
		if not is_equal_approx(float(peli.get("tube_s")), s0 + 20.0):
			_vika("suoristus ei tuonut putkea puolivälistä kohdalleen")
		peli.set("tube_s", s0)
		peli.set("tilt", t0)
		peli.set("dial_s", peli.get("ordered_s"))
		peli.set("dial_e", peli.get("ordered_e"))
		if int(peli.get("_lay_step")) == 0:
			peli.call("lay_confirm")  # tähtäysvaiheeseen
		if bool(peli.call("voi_palata")):
			_vika("oikeilta rummuilta pääsi takaisin")
	var koro := float(peli.get("tube_e"))
	var sivu := float(peli.get("tube_s"))
	await _paina("forward")
	if (float(peli.get("tube_e")) != koro) != apu:
		_vika("korkokampi väärällä roolilla")
	await _paina("right")
	if not apu and float(peli.get("tube_s")) == sivu:
		_vika("suuntakampi ei käänny")
	print("TESTI säätimet: %s" % rooli)
	if apu:
		for r: String in ["s", "e"]:
			peli.set("dial_" + r, float(peli.get("ordered_" + r)) - 50.0)
		peli.call("_miehiston_pari", 0.1)
		if float(peli.get("dial_s")) <= float(peli.get("ordered_s")) - 50.0 or float(peli.get("dial_e")) != float(peli.get("ordered_e")) - 50.0:
			_vika("suuntaaja ei aseta sivua ennen koroa")
		if not peli.call("vaikea"):
			var alku := [peli.get("tilt"), peli.get("_onko_kysytty"), peli.get("phase"), peli.get("tube_e")]
			peli.set("phase", "suuntaus")
			peli.set("tilt", 8.0)
			var vuorot := []
			for v: Array in [[false, 0.0], [false, 12.0], [true, 12.0]]:  # [suuntaaja puolivälissä, korokuplan virhe]
				peli.set("_onko_kysytty", v[0])
				peli.set("tube_e", float(peli.get("sight_e")) + v[1])
				vuorot.append(peli.call("_vuorossa_kampi"))
			if vuorot != ["", "korotusruuvi", "sivuruuvi"]:
				_vika("kampien vuorot väärin: %s" % [vuorot])
			for i in 4:
				peli.set(["tilt", "_onko_kysytty", "phase", "tube_e"][i], alku[i])
		await _kadet_vakaat(peli)
		await _tasaa_oikeasti(peli)
	else:
		await _suuntaa_oikeasti(peli)


## Odottaa, kunnes ehto täyttyy (enintään 20 s peliaikaa). Palauttaa sinä aikana nähdyt puhekuplat "rooli: teksti".
func _kuplat_kunnes(peli: Node, ehto: Callable) -> Array:
	var nahty := []
	for i in 400:
		for b: Array in peli.get("_bubbles"):
			var t := "%s: %s" % [b[0], b[1]]
			if not t in nahty:
				nahty.append(t)
		if ehto.call():
			return nahty
		await get_tree().create_timer(0.05).timeout
	_vika("suuntaus jäi kesken: %s" % ", ".join(nahty))
	return nahty


## Puolivälisääntö alusta loppuun ilman valmiiksi asetettuja arvoja: ensin arvio menee pieleen, sitten korjataan.
func _suuntaa_oikeasti(peli: Node) -> void:
	peli.set("tilt", 0.0)
	peli.set("tube_s", float(peli.get("ordered_s")) - 60.0)
	peli.set("tube_e", float(peli.get("ordered_e")) - 8.0)
	peli.call("turn_screws", 15.0, 0.0, 0.0)  # vasta neljännes matkasta
	peli.call("lay_confirm")
	var kuplat := await _kuplat_kunnes(peli, func() -> bool: return int(peli.get("_lay_step")) == 1)
	var jaljella := float(peli.get("ordered_s")) - float(peli.get("tube_s"))
	if absf(jaljella - 30.0) > 1.0:
		_vika("suoristus toi putken väärään kohtaan: jäljellä %.1f, piti olla 30" % jaljella)
	peli.call("turn_screws", 15.0, 0.0, 0.0)
	peli.call("lay_confirm")
	kuplat += await _kuplat_kunnes(peli, func() -> bool: return String(peli.get("phase")) != "suuntaus")
	for t: String in ["suuntaaja: Onko?", "apusuuntaaja: On!", "apusuuntaaja: On – on!"]:
		if not t in kuplat:
			_vika("repliikki puuttuu: " + t)
	if absf(float(peli.get("tube_s")) - float(peli.get("ordered_s"))) > 1.0:
		_vika("puolivälistä suoristettu putki ei ole kohdallaan")
	print("TESTI puoliväli: %s" % ", ".join(kuplat))


## Heittimen ääriasennoissa kädet pysyvät paikallaan: ranteen ratkaisu ei saa heilua asennosta toiseen.
func _kadet_vakaat(peli: Node) -> void:
	var sivu: float = peli.get("tube_s")
	var koro: float = peli.get("tube_e")
	for i in 200:  # ensin tuen jalat maahan: niitä kannettaessa kädet liikkuvat mukana
		await get_tree().create_timer(0.05).timeout
		if i > 40 and float(peli.get("_jalkaote")) == 0.0:
			break
	for e: float in [200.0, 300.0, 351.0, 600.0, 750.0]:
		peli.set("tube_e", e)
		await get_tree().create_timer(0.8).timeout
		for i in 15:  # kuormitetulla koneella 0,8 s on vain muutama ruutu
			await get_tree().process_frame
		var ennen := {}
		var hyppyja := 0
		for i in 12:
			await get_tree().process_frame
			for r: String in ["suuntaaja", "apusuuntaaja"]:
				var ch: Node3D = peli.get("_people")[r]
				for lr: String in ["_l", "_r"]:
					var p: Vector3 = ch.to_global(ch.bone_position("hand" + lr))
					hyppyja += int(ennen.has(r + lr) and p.distance_to(ennen[r + lr]) > 0.04)
					ennen[r + lr] = p
		if hyppyja > 0:
			_vika("kädet heiluvat, koro %d: %d hyppyä" % [int(e), hyppyja])
	peli.set("tube_s", sivu)
	peli.set("tube_e", koro)


## Apusuuntaaja kuittaa vain keskellä olevat kuplat ja on muuten hiljaa.
func _tasaa_oikeasti(peli: Node) -> void:
	peli.set("tilt", 0.0)
	peli.set("tube_s", float(peli.get("ordered_s")) - 60.0)
	peli.set("_onko_kysytty", false)
	await _kuplat_kunnes(peli, func() -> bool: return bool(peli.get("_onko_kysytty")))
	peli.set("tube_e", float(peli.get("sight_e")) - 10.0)
	var kuittaus := func() -> String:
		(peli.get("_bubbles") as Array).clear()
		peli.call("lay_confirm")
		for b: Array in peli.get("_bubbles"):
			if b[0] == "apusuuntaaja":
				return b[1]
		return ""
	var saatu := [kuittaus.call()]
	peli.call("turn_screws", 0.0, 0.0, -float(peli.get("tilt")))
	saatu.append(kuittaus.call())
	peli.call("turn_screws", 0.0, 10.0, 0.0)
	saatu.append(kuittaus.call())
	if saatu != ["", "On!", "On – on!"] or String(peli.get("phase")) == "suuntaus":
		_vika("apusuuntaajan kuittaukset väärin: %s" % [saatu])
	print("TESTI kuittaukset: %s" % [saatu])


## Johtajan tulikomento: komento vihkosta oikeilla luvuilla, sitten Enter, kunnes tuli on annettu.
func _komenna(peli: Node) -> void:
	if rooli in ["suuntaaja", "apusuuntaaja"]:
		peli.call("kuittaa")
		return
	if rooli == "laskija":  # oikeilla Enter-painalluksilla kuten pelaaja: (ympyrä ->) neula -> mittari -> komento
		if not peli.get("_annettu") and peli.call("kirja_auki"):
			if not (peli.get("_kirja") as Array).is_empty() and not _kirja_katsottu:  # pöytäkirja auki ja kiinni
				_kirja_katsottu = true
				await _paina("poytakirja")
				if not peli.get("_kirja_nakyvissa"):
					_vika("pöytäkirja ei auennut painikkeella")
				await _kuva("poytakirja")
				print("TESTI pöytäkirja avattu, komentoja %d" % (peli.get("_kirja") as Array).size())
				await _enter()
				if peli.get("_kirja_nakyvissa") or peli.get("_annettu"):
					_vika("Enter ei vain sulkenut pöytäkirjaa")
			var m: Dictionary = G.TARGETS[int(peli.get("target_i"))]
			if int(peli.get("_taso_vaihe")) == G.SAA:  # sääsanoma: lasketut arvot kenttiin ja Enter jokaisessa
				peli.set("_saa_arvot", peli.call("saa_oikeat"))
				await _kuva("saasanoma")
				await _paina("hint")  # ohjelomake vihjenäppäimellä; Enter vain sulkee sen
				if not peli.get("_saa_ohje"):
					_vika("sääsanoman ohjelomake ei auennut vihjenäppäimellä")
				await _kuva("saasanoma_ohjeet")
				await _enter()
				if peli.get("_saa_ohje") or int(peli.get("_saa_kentta")) != 0:
					_vika("Enter ei vain sulkenut sääsanoman ohjelomaketta")
				for i in G.SAA_KENTAT.size():
					if i == G.SAA_KENTAT.size() - 1 and not peli.call("vaikea"):  # väärä arvo: syy näkyy lomakkeella
						var arvot: Array = peli.get("_saa_arvot")
						arvot[i] += 20
						await _enter()
						if int(peli.get("_taso_vaihe")) != G.SAA or (peli.get("_saa_virhe") as Array).is_empty():
							_vika("sääsanoman väärästä arvosta ei kerrottu")
						await _kuva("saasanoma_virhe")
						arvot[i] -= 20
					await _enter()
				if int(peli.get("_taso_vaihe")) != G.NEULA:
					_vika("sääsanoman jälkeen ei päästy neulaan")
					return
				peli.set("_tt", float(peli.get("_tt")) + 400.0)  # hidas laskija: tarkoista arvoista saa silti hyvät pisteet
				print("TESTI SÄÄ maali %d: %s" % [int(peli.get("target_i")) + 1, G.saakorj_teksti(peli.get("_saakorj"))])
			if int(peli.get("_taso_vaihe")) == G.YMPYRA:
				await _enter()
				await _paina("takaisin")  # liian aikainen Enter: suunnastukseen pääsee takaisin
				if int(peli.get("_taso_vaihe")) != G.YMPYRA:
					_vika("neulasta ei päässyt takaisin korjausneliön suunnastukseen")
				await _enter()
			var neula: Vector2 = peli.taso_piste(float(m.s), float(m.r))
			if peli.call("sulku"):
				var sr: Vector2 = peli.get("_sulku").sulku_sr()
				neula = peli.taso_piste(sr.x, sr.y)
			if "--korjaa" in OS.get_cmdline_user_args():  # TJ:n ilmoituksesta ja korjauksista kuten pelaaja
				neula = peli.get("_tahystys")
				if peli.get("_on_korjaus"):
					var k: Vector2 = peli.get("_korjaus")
					neula = peli.call("_tj_siirto", peli.get("_vanha_neula"), k.x, k.y)
				var oikea: Vector2 = peli.taso_piste(peli.call("_tahtays_sr").x, peli.call("_tahtays_sr").y)
				var tj: Vector2 = peli.get("_tj")
				print("TESTI KORJAUS maali %d: %s, neula TJ:stä %.0f m, maali TJ:stä %.0f m, neula maalista %.0f m" % [
					int(peli.get("target_i")) + 1, peli.call("korjaus_teksti") if peli.get("_on_korjaus") else "ilmoitus",
					(neula - tj).length(), (oikea - tj).length(), (neula - oikea).length()])
			peli.set("_neula", neula)
			if absf(float(peli.get("_varsi_nakyva"))) < 1000.0 and (peli.get("_kirja") as Array).is_empty() and not peli.call("sulku"):
				_vika("mittari on sektorien päällä ennen neulan painamista")
			await _enter()
			if int(peli.get("_taso_vaihe")) != G.MITTARI:
				_vika("Enter ei painanut neulaa tasolle")
				return
			await _paina("takaisin")
			if int(peli.get("_taso_vaihe")) != G.NEULA or (peli.get("_neula") as Vector2).distance_to(neula) > 0.1:
				_vika("mittarilta ei päässyt takaisin neulaan")
			await _enter()
			if absf(float(peli.get("_varsi")) - roundf(wrapf(G.kartta_suunta(peli.call("_lukupiste")), -3000.0, 3000.0))) > 0.5:
				_vika("mittarin varsi ei käänny lukupisteen kautta")
			await get_tree().create_timer(2.5).timeout
			if absf(float(peli.get("_varsi_nakyva")) - float(peli.get("_varsi"))) > 0.5:
				_vika("piirretty viivain ei kääntynyt neulan kohdalle")
			peli.set("_mittari_panos", peli.call("_panos_matkalle", (peli.call("_lukupiste") as Vector2).length()))
			if peli.get("_saakorj") != Vector2.ZERO:  # viivain sinisen renkaan, ei neulan, kautta
				await _kuva("mittari_saa")
			await _enter()
		return
	# Tähdätään oikein (maalin todelliset luvut), jotta osumat, kaatuvat hahmomaalit ja palkinto tulevat ajetuiksi.
	# Komento vihkosta (anna_komento), sitten Enter: korjaus väärin toistettuun tai VALMIIN jälkeen tuli.
	if not peli.get("_annettu") and not (peli.get("_tm").arvot as Dictionary).is_empty():  # koord: laskijan arvot
		var a: Dictionary = peli.get("_tm").arvot
		peli.set("val_p", a.p)
		peli.set("val_ps", a.ps)
		peli.set("val_s", a.s)
		peli.set("val_e", a.e)
		peli.call("anna_komento")
	elif not peli.get("_annettu"):
		var maali: Dictionary = G.TARGETS[int(peli.get("target_i"))]
		peli.set("val_s", 2400.0 if _lippu("rike") else (float(maali.s) - float(peli.get("_suunnastus")) + (100.0 if _lippu("huti") else 0.0)))
		peli.set("val_p", int(maali.p))  # suorasuuntauksen lomake alkaa peruslukemista
		peli.set("val_e", roundf(G.e_for(float(maali.r), int(peli.get("val_p"))) / 10.0) * 10.0)
		if _lippu("kauas"):  # väärä panos: kranaatti lentää kilometrien päähän
			peli.set("val_p", G.PANOS_MAX)
		peli.call("anna_komento")
	else:
		peli.call("johtaja_enter")


## Heittimenjohtajan merkit: ajallaan annetuista ei virheitä, ennakoiduista ja myöhäisistä on.
func _tarkista_ajoitus(peli: Node) -> void:
	var virheet: Array = peli.get("_tm").virheet
	print("TESTI ajoitusvirheitä %d: %s" % [virheet.size(), " | ".join(virheet)])
	if (_lippu("ennakko") or _lippu("hidas")) == virheet.is_empty():
		_vika("ajoitusvirheet väärin")


## Tulosruudun analyysi: jokainen tehtävä, vähintään yksi havainto kummassakin osassa. Koordinaattimenetelmässä kumpikin
## perussuunta on ollut käytössä.
func _tarkista_analyysi(peli: Node) -> void:
	var a: Dictionary = peli.get("_tulos")
	print("TESTI analyysi:\n  %s\n  + %s\n  - %s" % ["\n  ".join(a.tehtavat), "\n  + ".join(a.hyvaa), "\n  - ".join(a.parannettavaa)])
	if (a.tehtavat as Array).size() != 3 or (a.hyvaa as Array).is_empty() or (a.parannettavaa as Array).is_empty():
		_vika("analyysi vajaa")
	if peli.call("koord") and not (0 in peli.get("_ps_jono") and 1 in peli.get("_ps_jono")):
		_vika("vain yksi perussuunta: %s" % [peli.get("_ps_jono")])


## Kolmen tulitehtävän tulimuodot: testi ei riipu arvonnasta.
func _muodot() -> Array:
	if _lippu("sulku"):
		return ["sulku", "sulku", "sulku"]
	if _lippu("muodot"):  # peite ja ryöppy
		return ["peite", "ryoppy", "normaali"]
	if _lippu("hj"):  # heittimenjohtajan tulimuodot (--ennakko: myös tavallinen tehtävä)
		return ["normaali" if _lippu("ennakko") else "yhteislaukaus", "isku", "tuloaika"]
	if _lippu("sekoitus"):
		return ["sulku", "isku", "normaali"]
	if _lippu("iskut"):  # molemmat: iskutehtävä ja tavallinen tehoammunta
		return ["isku", "normaali", "isku"]
	return ["normaali", "normaali", "normaali"]


func _lippu(nimi: String) -> bool:
	return "--" + nimi in OS.get_cmdline_user_args()


## Kaatuneet hahmomaalit kaikissa maaleissa (18 = kaikki).
func _kaatuneet(peli: Node) -> int:
	var n := 0
	for i in 3:
		n += int(peli.call("fallen_count", i))
	return n


## Jokainen laukaus näkyy iskemänä maalissa: koordinaattimenetelmässä kolmelta heitinryhmältä, muuten yhdeltä.
## --vastatuli: vastatulta tuli, se menetti heittimiä, ja --hajauta rajasi sen yhteen joukkueeseen.
func _tarkista_vastatuli(peli: Node) -> void:
	var vasta: RefCounted = peli.get("_vasta")
	var odotus := 1 if _lippu("hajauta") else 3
	print("TESTI vastatuli %d kertaa, menetetyt heittimet %s" % [vasta.iskut.size(), vasta.tuhotut])
	if vasta.iskut.is_empty() or vasta.iskut.any(func(js: Array) -> bool: return js.size() != odotus):
		_vika("vastatulen piti osua %d joukkueeseen: %s" % [odotus, vasta.iskut])
	if vasta.tuhotut.size() != odotus * mini(2, vasta.iskut.size()) or (peli.get("_komppania").muut() as Dictionary).size() != 8 - vasta.tuhotut.size():
		_vika("menetettyjen heittimien määrä väärä: %s" % [vasta.tuhotut])
	if not _nahdyt.has("vasta") or int(_nahdyt.get("pystytys", 0)) < 2:
		_vika("siirtymistä vaihtoasemaan ei näkynyt")


func _tarkista_iskemat(peli: Node) -> void:
	if rooli == "laskija":
		for res: Dictionary in peli.get("_results"):
			if res.get("tarkka", false) and float(res.yli) > 200.0:
				print("TESTI hidas mutta tarkka: %d s yli, %d p" % [int(res.yli), int(res.pts)])
				if float(res.pts) < 65.0:
					_vika("tarkan laskijan pisteet %d vain ajan takia" % int(res.pts))
	if _lippu("sulku"):
		var loput: Array = (peli.get("_results") as Array).map(func(r: Dictionary) -> String: return r.loppu)
		print("TESTI sulut: %s" % ", ".join(loput))
		if _lippu("huti") != ("läpimurto" in loput) or (not _lippu("huti") and not "torjuttu" in loput):
			_vika("sulkujen lopputulos väärä: " + ", ".join(loput))
		for s: Array in peli.get("_sulku").sulut:
			print("TESTI sulku: myöhässä %.1f s, lähin iskemä %.0f m" % s)
		if _lippu("myohassa"):
			var eka: Array = peli.get("_sulku").sulut[0]
			if float(eka[0]) < 15.0 or float(eka[1]) < 12.0:
				_vika("myöhästynyt sulku ei pudonnut ryhmän taakse")
	if _lippu("raskas") and peli.call("koord") and not _lahtokuva:
		_vika("komppanian lähtöjä ei näytetty yleiskuvassa ennen lentoratanäkymää")
	if _lippu("kauas") and (peli.get("_kauko_paikka") as Vector3).length() < G.KAUKOMETSA_ALKU:
		_vika("kaukometsä ei siirtynyt iskemän ympärille")
	var laukauksia := 0
	for res: Dictionary in peli.get("_results"):
		laukauksia += int(res.shots)
	var iskemia := 0
	for e: Dictionary in peli.get("_series_log"):
		iskemia += int(e.rounds)
	var putkia := (9 if peli.get("raskas") else 3) if peli.call("koord") else 1  # raskaalla koko komppania
	if peli.get("_vasta").iskut.is_empty() and (peli.get("_series_log") as Array).any(func(e: Dictionary) -> bool: return int(e.putkia) != putkia):
		_vika("sarjoissa piti olla %d heitintä" % putkia)
	var iskuja := (peli.get("_series_log") as Array).filter(func(e: Dictionary) -> bool: return e.isku and int(e.rounds) % int(e.putkia) == 0).size()
	var iskuja_pitaa := _muodot().filter(func(m: String) -> bool: return G.MASSATULI.has(m)).size()
	if iskuja_pitaa > 0:
		print("TESTI iskuja %d" % iskuja)
		if iskuja != iskuja_pitaa:
			_vika("iskuja %d, piti olla %d" % [iskuja, iskuja_pitaa])
		elif (_lippu("katso") or _lippu("hj")) and not _isku_kaari:
			_vika("iskussa ei näytetty kranaatin kaarta")
	print("TESTI iskemiä %d, omia laukauksia %d" % [iskemia, laukauksia])
	for res: Dictionary in peli.get("_results"):
		if int(res.of) != ESTEEN_MAALIT and int(res.shots) > G.MAX_SHOTS:
			_vika("tulitehtävässä %d kranaattia, enintään %d" % [int(res.shots), G.MAX_SHOTS])
	if _lippu("vajaa"):
		var koot := (peli.get("_series_log") as Array).filter(func(e: Dictionary) -> bool: return e.isku).map(func(e: Dictionary) -> int: return int(e.rounds) / int(e.putkia))
		print("TESTI vajaat iskut: %s" % [koot])
		# Iskuun jää se, mitä haarukoinnilta säästyy: laskijalla menee yksi laukaus, heittimenjohtajalla 1–2 (tulenjohdon
		# ensimmäinen ilmoitus on likimääräinen).
		var pitaa := []
		for i: int in _vajaat:
			pitaa.append(G.MAX_SHOTS - int(peli.get("_results")[i].haarukka))
			var haarukointi := int(peli.get("_results")[i].haarukka) - int(_vajaat[i])
			if haarukointi < 1 or haarukointi > (2 if _lippu("hj") else 1):
				_vika("haarukointiin meni %d laukausta" % haarukointi)
		if koot != pitaa:
			_vika("vajaan iskun koko väärin: %s, piti olla %s" % [koot, pitaa])
		for k: int in _vajaat.values():
			laukauksia -= k
	# Jokainen ampuva heitin ampuu joka sarjassa yhtä monta kuin oma (vastatulen jälkeen heittimiä on vähemmän).
	var omat := 0
	for e: Dictionary in peli.get("_series_log"):
		if int(e.rounds) % int(e.putkia) != 0:
			_vika("sarjassa %d iskemää, %d heitintä" % [int(e.rounds), int(e.putkia)])
		omat += int(e.rounds) / int(e.putkia)
	if omat != laukauksia:
		_vika("iskemiä %d: omia %d, laukauksia %d" % [iskemia, omat, laukauksia])


## Kuva vaiheesta (--kuvat=<kansio>).
func _kuva(nimi: String) -> void:
	if kuvat == "" or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(kuvat)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(kuvat.path_join(nimi + ".png"))


func _odota_peliä() -> Node:
	for i in 60:
		var g := _peli()
		if g != null:
			return g
		await get_tree().process_frame
	return null


func _lopeta() -> void:
	var vaiheet: Array = _nahdyt.keys()
	vaiheet.sort()
	print("TESTI vaiheet: %s" % ", ".join(vaiheet))
	# Kun maalialuetta ei näytetä, cutscene-vaihetta ei ole.
	var pakolliset := ["taso", "rooli", "pystytys", "kasky", "ammunta", "cutscene", "tulos"]
	if Settings.get_v("ei_maalialuetta"):
		pakolliset.erase("cutscene")
	if _lippu("sulku") and _lippu("huti"):
		pakolliset = ["kasky", "tulos"]
	if _lippu("rike"):
		pakolliset = ["taso", "rooli", "pystytys", "kasky", "rike"]
	for pakollinen in pakolliset:
		if not _nahdyt.has(pakollinen):
			_vika("vaihe '%s' jäi käymättä" % pakollinen)
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)


## Enter kuten pelaaja: toiminto pohjaan pariksi ruuduksi (peli lukee Input.is_action_just_pressed).
func _enter() -> void:
	await _paina("interact")


func _paina(toiminto: String) -> void:
	main.game.set("auto", false)  # näppäimet luetaan vain ilman automaattitilaa
	for alas in [true, false]:  # tapahtumana kuten oikea näppäin: käsitellään seuraavan ruudun alussa
		var e := InputEventAction.new()
		e.action = toiminto
		e.pressed = alas
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
	if is_instance_valid(main.game):
		main.game.set("auto", true)
