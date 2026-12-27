extends RefCounted
## Johtajan komento äänitiedostoiksi (assets/sounds/komennot/, tehty tools/aanet/tee_komennot.py:llä): kokonainen repliikki,
## tai sivu ("23-25": kaksikymmentä-kolme, kaksi, viisi) ja koro lukusanoista koottuina. Repliikki, jolle ei ole ääntä,
## näkyy vain puhekuplassa.

const DIR := "res://assets/sounds/komennot/"
const ONES := ["nolla", "yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän"]
const TOISTA := "Kuuluuko siellä? Toista: "


## Tiedoston nimi (sama sääntö kuin tee_komennot.py avain()).
static func avain(teksti: String) -> String:
	var t := teksti.to_lower().replace("ä", "a").replace("ö", "o")
	var osat: PackedStringArray = []
	for m in RegEx.create_from_string("[a-z]+").search_all(t):
		osat.append(m.get_string())
	return "_".join(osat)


static func tiedosto(a: String) -> String:
	return DIR + a + ".mp3"


static func _luku(n: int) -> Array:
	if n == 0:
		return ["nolla"]
	var out := []
	if n >= 1000:
		if n >= 2000:
			out.append(ONES[n / 1000])
		out.append("tuhat")
	var h := (n / 100) % 10
	if h > 0:
		out.append("sata" if h == 1 else ONES[h] + "sataa")
	var t := n % 100
	if t >= 20:
		out.append(ONES[t / 10] + "kymmentä")
		if t % 10 > 0:
			out.append(ONES[t % 10])
	elif t >= 11:
		out.append(ONES[t - 10] + "toista")
	elif t == 10:
		out.append("kymmenen")
	elif t > 0:
		out.append(ONES[t])
	return out


## Yhdyssanaksi kirjoitettu luku (koro: "tuhatsataneljäkymmentäseitsemän") osiksi; tyhjä, jos teksti ei ole lukusana.
static func _lukusana(sana: String) -> Array:
	var luku := "(yksi|kaksi|kolme|neljä|viisi|kuusi|seitsemän|kahdeksan|yhdeksän)"
	var rx := RegEx.create_from_string("%skymmentä|%stoista|%ssataa|kymmenen|sata|tuhatta|tuhat|nolla|%s" % [luku, luku, luku, luku])
	var out := []
	var pituus := 0
	for m in rx.search_all(sana):
		if m.get_start() != pituus:
			return []
		pituus = m.get_end()
		out.append("tuhat" if m.get_string() == "tuhatta" else m.get_string())
	return out if pituus == sana.length() else []


## Repliikin äänet soittojärjestyksessä (avaimet); tyhjä, jos jokin osa puuttuu.
static func osat(teksti: String) -> Array:
	var sivu := RegEx.create_from_string("^(\\d\\d?)-(\\d)(\\d)!?$").search(teksti)
	var sanat := []
	if sivu != null:
		sanat = _luku(sivu.get_string(1).to_int()) + [ONES[sivu.get_string(2).to_int()], ONES[sivu.get_string(3).to_int()]]
	elif not _lukusana(teksti.trim_suffix("!")).is_empty():
		sanat = _lukusana(teksti.trim_suffix("!"))
	elif teksti.begins_with(TOISTA):
		var loppu := osat(teksti.trim_prefix(TOISTA))
		return [] if loppu.is_empty() else [avain(TOISTA)] + loppu
	else:
		sanat = [teksti]
		# "TULI SEIS, TEHTÄVÄ PÄÄTTYI. Maali on tuhottu.": kaksi repliikkiä peräkkäin.
		if not ResourceLoader.exists(tiedosto(avain(teksti))):
			sanat = Array(teksti.split(". "))
	var out := []
	for s: String in sanat:
		var a := avain(s)
		if not ResourceLoader.exists(tiedosto(a)):
			return []
		out.append(a)
	return out
