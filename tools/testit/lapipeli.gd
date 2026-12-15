extends Node
## Läpipeli: ajaa harjoituksen alusta tulosruutuun asti ja tarkistaa, ettei matkalla tule virheitä eikä peli
## jumitu. Ajo: `godot ./ -- --lapipeli=johtaja` tai `--lapipeli=suuntaaja` (main.gd lisää tämän solmun).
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
var _nahdyt := {}  # vaiheet, joissa on käyty
var _t0 := 0.0


func _ready() -> void:
	_t0 = Time.get_ticks_msec() / 1000.0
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
	peli.set("auto", true)  # ei näppäinten lukua: testi kutsuu toimintoja suoraan
	var suojaimet := false
	var viimeksi := ""
	var jumi := 0
	while Time.get_ticks_msec() / 1000.0 - _t0 < ODOTA:
		await get_tree().create_timer(0.35).timeout
		peli = _peli()
		if peli == null:
			continue
		var vaihe := String(peli.get("phase"))
		_nahdyt[vaihe] = int(_nahdyt.get(vaihe, 0)) + 1
		if vaihe == viimeksi:
			jumi += 1
		else:
			jumi = 0
			viimeksi = vaihe
			await _kuva(vaihe)
		if kuvat != "" and String(peli.get("_mitali")) != "" and not _nahdyt.has("mitali"):
			_nahdyt["mitali"] = 1
			await _kuva("mitali")
		if not suojaimet and vaihe in ["rooli", "pystytys"]:
			peli.call("toggle_muffs")  # kuulosuojaimet päähän ennen ensimmäistä laukausta
			suojaimet = true
		match vaihe:
			"rooli":
				peli.call("choose", rooli)
			"kasky", "havainto":
				_komenna(peli)
			"cutscene":
				peli.call("skip_cutscene")
			"suuntaus":
				peli.call("lay_confirm")
			"ruotu", "loppuruotu":
				# Ruodussa vääpeli puhuu ja kiinnittää mitalin omilla ajastimillaan: odotetaan rauhassa ja
				# kiirehditään vasta, jos mitään ei tapahdu 20 sekuntiin.
				if jumi > 60:
					peli.call("advance")
			"tulos":
				print("TESTI tulos: arvosana %s, pisteet %.0f, mitali '%s', kaatuneita %d/18" % [peli.call("grade"),
					peli.call("score"), peli.get("_mitali"), _kaatuneet(peli)])
				return _lopeta()
			"rike":
				_vika("harjoitus keskeytyi rikkeeseen: " + String(peli.get("_rike")))
				return _lopeta()
			_:
				peli.call("advance")
		if jumi > 60:  # yli 20 s samassa vaiheessa ilman etenemistä
			_vika("jumitti vaiheeseen " + vaihe)
			return _lopeta()
	_vika("tulosruutu ei tullut %.0f sekunnissa (vaihe %s)" % [ODOTA, viimeksi])
	_lopeta()


## Johtajan tulikomento: annetaan aina se osa, jota peli odottaa (_expected). Lataus ja tuli vasta, kun suuntaaja
## on ilmoittanut VALMIS, muuten lataus ennen suuntausta olisi turvallisuusrike.
func _komenna(peli: Node) -> void:
	if rooli != "johtaja":
		peli.call("repeat")
		return
	var odotetut: Array = peli.call("_expected")
	if odotetut.is_empty():
		return
	# Tähdätään oikein (maalin todelliset luvut), jotta osumat, kaatuvat hahmomaalit ja palkinto tulevat ajetuiksi.
	var maali: Dictionary = G.TARGETS[int(peli.get("target_i"))]
	peli.set("val_s", float(maali.s))
	peli.set("val_e", G.e_for(float(maali.r), int(peli.get("val_p"))))
	var luokka := String(odotetut[0])
	var osa: String = {"varoitus": "varoitus", "ammus": "ammus", "suunta": "suunta", "korotus": "korotus",
		"lataus": "kaksi", "laukaisu": "tuli"}.get(luokka, "")
	if osa == "":
		return
	if luokka in ["lataus", "laukaisu"] and not peli.get("_valmis"):
		return
	peli.call("give", osa)


## Kaatuneet hahmomaalit kaikissa maaleissa (18 = kaikki).
func _kaatuneet(peli: Node) -> int:
	var n := 0
	for i in 3:
		n += int(peli.call("fallen_count", i))
	return n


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
	for pakollinen in ["varustus", "rooli", "pystytys", "kasky", "ammunta", "cutscene", "ruotu", "loppuruotu", "tulos"]:
		if not _nahdyt.has(pakollinen):
			_vika("vaihe '%s' jäi käymättä" % pakollinen)
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)
