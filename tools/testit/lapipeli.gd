extends Node
## Läpipeli: ajaa harjoituksen alusta tulosruutuun asti ja tarkistaa, ettei matkalla tule virheitä eikä peli
## jumitu. Ajo: `godot ./ -- --lapipeli=johtaja` tai `--lapipeli=suuntaaja`/`apusuuntaaja` (main.gd lisää tämän solmun).
## `--lapipeli=laskija --korjaa`: laskija aloittaa TJ:n ilmoituksesta ja korjaa TJ:n käskyjen mukaan.
##
## Muunnelmat: `--kiikari` pitää kiikaria silmillä koko ajan, `--huti` ampuu aina ohi, `--katso` katsoo välinäytökset loppuun,
## `--sulku` pakottaa kaikki tulitehtävät suluiksi (`--huti`: kukaan ei ammu ja vihollinen pääsee läpi,
## `--myohassa`: ensimmäinen sulku 20 s myöhässä), `--sekoitus` pelaa sulun, iskun ja normaalin peräkkäin,
## `--kauas` ampuu suurimmalla panoksella kilometrien päähän,
## `--nopeus=3` nopeuttaa peliaikaa, `--rike` komentaa turvakulman ulkopuolelle (odotettu lopputulos on rike) ja `--uusi` pelaa heti perään toisen harjoituksen.
##
## Testi ei pelaa hyvin: johtaja antaa komennot oikeassa järjestyksessä mutta ei korjaa tulta, joten maali
## loppuu laukauksiin (MAX_SHOTS). Tarkoitus on käydä läpi kaikki vaiheet: varustus, rooli, pystytys, kolme
## tulitehtävää cutsceneineen, ruodut ja tulos.

const G := preload("res://scripts/kranaatinheitin_game.gd")
const ODOTA := 300.0  # kauanko ajoa enintään (s)

var main: Node
var rooli := "johtaja"
var vikoja := 0
var kuvat := ""  # --kuvat=<kansio>: kuva jokaisesta vaiheesta ja mitalin kiinnityksestä
var _kirja_katsottu := false
var _pelattu := 0  # valmiiksi pelattuja harjoituksia (--uusi)
var _nahdyt := {}  # vaiheet, joissa on käyty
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
		_nahdyt[vaihe] = int(_nahdyt.get(vaihe, 0)) + 1
		if vaihe == viimeksi:
			jumi = 0 if vaihe == "ammunta" and not (peli.get("_flying") as Array).is_empty() else jumi + 1  # pitkä lento ei ole jumi
		else:
			jumi = 0
			viimeksi = vaihe
			await _kuva(vaihe)
		if kuvat != "" and String(peli.get("_mitali")) != "" and not _nahdyt.has("mitali"):
			_nahdyt["mitali"] = 1
			await _kuva("mitali")
		match vaihe:
			"taso":
				peli.call("valitse_taso", "asemaanmeno" if _lippu("asema") else "vaikea" if "--vaikea" in OS.get_cmdline_user_args() else "tutustuminen")
			"menetelma":
				peli.call("valitse_menetelma", "joukkue" if _lippu("joukkue") else "koord" if rooli == "laskija" or _lippu("sulku") or _lippu("sekoitus") or _lippu("koord") else "suora")
			"rooli":
				peli.set("tulimuoto_pakotus", _muodot())
				peli.get("_tm").botti = -1.0 if _lippu("ennakko") else 8.0 if _lippu("hidas") else 0.0
				if _lippu("myohassa"):
					peli.set("hajonta", 0.0)  # mitataan myöhästymistä, ei satunnaishajontaa
				peli.call("choose", rooli)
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
				await _komenna(peli)
			"pystytys":
				jumi = 0  # asemaanajo katsotaan loppuun (noin 30 s)
				if _lippu("asema"):
					await _asemaanmeno(peli)
			"ammunta":  # joukkueen isku kestää hetken: katsotaan --katso-ajossa, muuten ohitetaan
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
			"ruotu", "loppuruotu":
				# Ruodussa vänrikki puhuu ja kiinnittää mitalin omilla ajastimillaan: odotetaan rauhassa ja
				# kiirehditään vasta, jos mitään ei tapahdu 20 sekuntiin.
				if jumi > 60:
					peli.call("advance")
			"tulos":
				if _lippu("hj"):
					_tarkista_ajoitus(peli)
				print("TESTI tulos: arvosana %s, pisteet %.0f, mitali '%s', kaatuneita %d/%d" % [peli.call("grade"),
					peli.call("score"), peli.get("_mitali"), _kaatuneet(peli),
					(peli.get("_results") as Array).reduce(func(n: int, r: Dictionary) -> int: return n + int(r.of), 0)])
				_tarkista_iskemat(peli)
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


## Kummankin suuntaimen roolin näppäimet liikuttavat vain omia säätimiä (kerran harjoituksessa).
var _saatimet_tehty := false


func _tarkista_saatimet(peli: Node) -> void:
	if _saatimet_tehty or not rooli in ["suuntaaja", "apusuuntaaja"]:
		return
	_saatimet_tehty = true
	var apu := rooli == "apusuuntaaja"
	if not apu:
		peli.call("lay_confirm")  # tähtäysvaiheeseen
	var koro := float(peli.get("tube_e"))
	var sivu := float(peli.get("tube_s"))
	await _paina("forward")
	if (float(peli.get("tube_e")) != koro) != apu:
		_vika("korkokampi väärällä roolilla")
	await _paina("right")
	if not apu and float(peli.get("tube_s")) == sivu:
		_vika("suuntakampi ei käänny")
	print("TESTI säätimet: %s" % rooli)


## Asemaanmenon oma vaihe: Enter liian aikaisin ei kelpaa, oikea suoritus kelpaa (oikealla näppäinpainalluksella).
var _asema_tehty := {}


func _asemaanmeno(peli: Node) -> void:
	var t: RefCounted = peli.call("asematehtava")
	if t == null:
		return _vika("asemaanmenossa ei ole pelaajan vaiheita")
	if not t.odottaa():
		return
	var v: String = t.vaihe()
	if v != "kiinnitys" and v != "tuki":  # alkuarvot ovat aina väärin
		await _enter()
		if t.vaihe() != v or t.virhe == "":
			_vika("asemaanmenon väärä suoritus kelpasi: " + v)
	await _kuva("asema_" + v)
	var ohjaus: Array = {"keha": ["right", "keha"], "seivas": ["right", "seivas"], "tuki": ["forward", "paikka"],
		"suuntain": ["right", "sivu"], "kiinnitys": ["forward", "paikka"], "ruudut": ["forward", "ruutu_i"],
		"paikka": ["right", "piste"], "perus": ["right", "viiva"], "vastin": ["forward", "paikka"],
		"vastaanotto": ["forward", "paikka"]}[v]
	var ennen: Variant = t.get(ohjaus[1])
	await _paina(ohjaus[0])
	if t.get(ohjaus[1]) == ennen:
		_vika("asemaanmenon näppäinohjaus ei vaikuta: " + v)
	t.ratkaise()
	await _enter()
	if t.vaihe() == v:
		_vika("asemaanmenon oikea suoritus ei kelvannut: %s (%s)" % [v, t.virhe])
	_asema_tehty[v] = true
	print("TESTI asemaanmeno: %s" % v)


## Johtajan tulikomento: komento vihkosta oikeilla luvuilla, sitten Enter, kunnes tuli on annettu.
func _komenna(peli: Node) -> void:
	if rooli in ["suuntaaja", "apusuuntaaja"]:
		peli.call("repeat")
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
			var neula := G.taso_piste(float(m.s), float(m.r))
			if peli.call("sulku"):
				var sr: Vector2 = peli.get("_sulku").sulku_sr()
				neula = G.taso_piste(sr.x, sr.y)
			if "--korjaa" in OS.get_cmdline_user_args():  # TJ:n ilmoituksesta ja korjauksista kuten pelaaja
				neula = peli.get("_tahystys")
				if peli.get("_on_korjaus"):
					var k: Vector2 = peli.get("_korjaus")
					neula = peli.call("_tj_siirto", peli.get("_vanha_neula"), k.x, k.y)
				var oikea := G.taso_piste(peli.call("_tahtays_sr").x, peli.call("_tahtays_sr").y)
				var tj: Vector2 = peli.get("_tj")
				print("TESTI KORJAUS maali %d: %s, neula TJ:stä %.0f m, maali TJ:stä %.0f m, neula maalista %.0f m" % [
					int(peli.get("target_i")) + 1, peli.call("korjaus_teksti") if peli.get("_on_korjaus") else "ilmoitus",
					(neula - tj).length(), (oikea - tj).length(), (neula - oikea).length()])
			peli.set("_neula", neula)
			await _enter()
			if int(peli.get("_taso_vaihe")) != G.MITTARI:
				_vika("Enter ei painanut neulaa tasolle")
				return
			await _paina("takaisin")
			if int(peli.get("_taso_vaihe")) != G.NEULA or (peli.get("_neula") as Vector2).distance_to(neula) > 0.1:
				_vika("mittarilta ei päässyt takaisin neulaan")
			await _enter()
			if absf(float(peli.get("_varsi")) - roundf(G.taso_sivu_matka(peli.call("_lukupiste")).x)) > 0.5:
				_vika("mittarin varsi ei käänny lukupisteen kautta")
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
		peli.set("val_s", a.s)
		peli.set("val_e", a.e)
		peli.call("anna_komento")
	elif not peli.get("_annettu"):
		var maali: Dictionary = G.TARGETS[int(peli.get("target_i"))]
		peli.set("val_s", 2600.0 if _lippu("rike") else (float(maali.s) - float(peli.get("_suunnastus")) + (100.0 if _lippu("huti") else 0.0)))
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


## Kolmen tulitehtävän tulimuodot: testi ei riipu arvonnasta.
func _muodot() -> Array:
	if _lippu("sulku"):
		return ["sulku", "sulku", "sulku"]
	if _lippu("hj"):  # heittimenjohtajan tulimuodot (--koord tai --joukkue)
		return ["yhteislaukaus" if _lippu("joukkue") else "normaali", "isku", "tuloaika"]
	if _lippu("sekoitus"):
		return ["sulku", "isku", "normaali"]
	if _lippu("joukkue"):  # molemmat: iskutehtävä ja tavallinen tehoammunta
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


## Jokainen laukaus näkyy iskemänä maalissa: joukkueena kolmelta heitinryhmältä, muuten yhdeltä.
func _tarkista_iskemat(peli: Node) -> void:
	if rooli == "laskija":
		for res: Dictionary in peli.get("_results"):
			if res.get("tarkka", false) and float(res.yli) > 200.0:
				print("TESTI hidas mutta tarkka: %d s yli, %d p" % [int(res.yli), int(res.pts)])
				if float(res.pts) < 65.0:
					_vika("tarkan laskijan pisteet %d vain ajan takia" % int(res.pts))
		var hahmot: Dictionary = peli.get("_people")
		if String(peli.get("_mitali")) != "" and (String(peli.get("_mitali")) != "laskenta" or not (hahmot.laskija as Node).has_meta("mitali")
				or (hahmot.johtaja as Node).has_meta("mitali")):
			_vika("mitali ei mennyt laskijalle (%s)" % peli.get("_mitali"))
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
	if _lippu("kauas") and (peli.get("_kauko_paikka") as Vector3).length() < G.KAUKOMETSA_ALKU:
		_vika("kaukometsä ei siirtynyt iskemän ympärille")
	var laukauksia := 0
	for res: Dictionary in peli.get("_results"):
		laukauksia += int(res.shots)
	var iskemia := 0
	for e: Dictionary in peli.get("_series_log"):
		iskemia += int(e.rounds)
	var odotettu := laukauksia * (3 if _lippu("joukkue") else 1)
	var putkia := 3 if _lippu("joukkue") else 1
	var iskuja := (peli.get("_series_log") as Array).filter(func(e: Dictionary) -> bool: return e.isku and int(e.rounds) == putkia * G.ISKU_N).size()
	var iskuja_pitaa := _muodot().count("isku")
	if iskuja_pitaa > 0:
		print("TESTI iskuja %d" % iskuja)
		if iskuja != iskuja_pitaa:
			_vika("iskuja %d, piti olla %d" % [iskuja, iskuja_pitaa])
		elif (_lippu("katso") or _lippu("hj")) and not _isku_kaari:
			_vika("iskussa ei näytetty kranaatin kaarta")
	print("TESTI iskemiä %d, omia laukauksia %d" % [iskemia, laukauksia])
	if iskemia != odotettu:
		_vika("iskemiä %d, piti olla %d" % [iskemia, odotettu])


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
	var pakolliset := ["varustus", "taso", "rooli", "pystytys", "kasky", "ammunta", "cutscene", "ruotu", "loppuruotu", "tulos"]
	if Settings.get_v("ei_maalialuetta"):
		pakolliset.erase("cutscene")
	if _lippu("sulku") and _lippu("huti"):
		pakolliset = ["kasky", "ruotu", "loppuruotu", "tulos"]
	if _lippu("rike"):
		pakolliset = ["varustus", "taso", "rooli", "pystytys", "kasky", "rike"]
	if _lippu("asema") and _asema_tehty.size() != preload("res://scripts/asematehtava.gd").VAIHEET[rooli].size():
		_vika("asemaanmenon vaiheita jäi tekemättä: %s" % ", ".join(_asema_tehty.keys()))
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
