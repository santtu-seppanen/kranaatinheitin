extends RefCounted
## Repliikki äänitiedostoiksi (assets/sounds/komennot/, tehty tools/aanet/tee_komennot.py:llä): kokonainen lause tai
## lauseen osa, ja luvut (sivu "23-25": kaksikymmentä-kolme, kaksi, viisi; koro) lukusanoista koottuina. Johtajan äänet
## ovat kansion juuressa, muiden puhujien alikansioissa. Repliikki, jolle ei ole ääntä, näkyy vain puhekuplassa.

const DIR := "res://assets/sounds/komennot/"
const ONES := ["nolla", "yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän"]


## Tiedoston nimi (sama sääntö kuin tee_komennot.py avain()).
static func avain(teksti: String) -> String:
	var t := teksti.to_lower().replace("ä", "a").replace("ö", "o")
	var osat: PackedStringArray = []
	for m in RegEx.create_from_string("[a-z]+").search_all(t):
		osat.append(m.get_string())
	return "_".join(osat)


## Puhujat, joilla on oma ääni (alikansio); muut käyttävät johtajan ääntä.
const AANET := {"suuntaaja": "suuntaaja/", "lataaja": "lataaja/", "ammusmies": "ammusmies/", "valvoja": "valvoja/",
	"laskija": "laskija/", "ryhmat": "laskija/"}


static func tiedosto(a: String, puhuja := "johtaja") -> String:
	# "Heitinryhmä, asemaan!" on vänrikin äänellä juuressa (asemaanajo.gd).
	return DIR + String(AANET.get(puhuja, "")) + a + ".mp3"


static func kiireellinen(teksti: String) -> bool:
	return teksti in ["HUOMIO!", "TULTA!", "HUOMIO, TULTA!"] or teksti.begins_with("TULI SEIS")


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


## Repliikin äänet soittojärjestyksessä (avaimet); tyhjä, jos jokin osa puuttuu. Ensin kokonaiset lauseet, sitten
## pilkuin erotetut osat.
static func osat(teksti: String, puhuja := "johtaja") -> Array:
	if teksti.begins_with("Ei täsmää:"):  # viat luetaan kuplasta
		teksti = "Ei täsmää! Suunnataan uudestaan."
	var kokonaan := _osa(teksti, puhuja)
	if not kokonaan.is_empty():
		return kokonaan
	var out := []
	for lause in RegEx.create_from_string("[^.!?]+[.!?]*").search_all(teksti):
		var l := lause.get_string().strip_edges()
		var aanet := _osa(l, puhuja)
		if aanet.is_empty():
			for p: String in l.replace(": ", ", ").split(", "):
				var a := _osa(p, puhuja)
				if a.is_empty():
					return []
				aanet.append_array(a)
		out.append_array(aanet)
	return out


static func _osa(teksti: String, puhuja: String) -> Array:
	var t := teksti.strip_edges().rstrip(".!?,:")
	var sivu := RegEx.create_from_string("^(\\d\\d?)-(\\d)(\\d)$").search(t)
	var sanat := []
	if sivu != null:
		sanat = _luku(sivu.get_string(1).to_int()) + [ONES[sivu.get_string(2).to_int()], ONES[sivu.get_string(3).to_int()]]
	elif t.is_valid_int():
		sanat = _luku(t.to_int())
	elif t.ends_with(" m") and t.trim_suffix(" m").is_valid_int():
		sanat = _luku(t.trim_suffix(" m").to_int()) + ["metriä"]
	elif not _lukusana(t).is_empty():
		sanat = _lukusana(t)
	elif RegEx.create_from_string("\\d").search(t) == null and ResourceLoader.exists(tiedosto(avain(t), puhuja)):
		return [avain(t)]
	else:
		var alku := t.get_slice(" ", 0)
		if not (alku.to_lower() in ["panos", "sivu", "koro"]) or alku == t:
			return []
		var loppu := _osa(t.substr(alku.length() + 1), puhuja)
		return [] if loppu.is_empty() or not ResourceLoader.exists(tiedosto(avain(alku), puhuja)) else [avain(alku)] + loppu
	var out := []
	for s: String in sanat:
		if not ResourceLoader.exists(tiedosto(avain(s), puhuja)):
			return []
		out.append(avain(s))
	return out
