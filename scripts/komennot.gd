extends RefCounted
## Repliikki äänitiedostoiksi (assets/sounds/komennot/, tehty tools/aanet/tee_komennot.py:llä): kokonainen lause tai
## lauseen osa, ja etäisyys lukusanoista koottuna. Johtajan äänet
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
const AANET := {"suuntaaja": "suuntaaja/", "lataaja": "lataaja/", "valvoja": "valvoja/",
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


## Tulikomennon lukuosa: panos, sivu ("23-25!") tai koro lukusanana ("tuhatsata!"), myös peruslukemakomento.
static func arvokomento(teksti: String) -> bool:
	var luku := "(yksi|kaksi|kolme|neljä|viisi|kuusi|seitsemän|kahdeksan|yhdeksän|kymmenen|kymmentä|toista|sataa|sata|tuhatta|tuhat|nolla)"
	return teksti.ends_with(" panos!") or teksti.begins_with("Peruslukemilla suuntaa") \
		or RegEx.create_from_string("^(\\d+-\\d\\d|%s+)!?$" % luku).search(teksti) != null


## Kuplan tekstistä näytellyllä äänellä sanottava osa: panosta, sivua ja koroa ei toisteta. Tyhjä = ei puhetta.
static func puhuttava(teksti: String) -> String:
	if arvokomento(teksti) or teksti.begins_with("Panos ") or teksti.begins_with("Millä panoksella"):
		return ""
	if teksti.begins_with("Kuuluuko siellä?"):
		return "Kuuluuko siellä?"
	if teksti.begins_with("Lataan "):  # "Lataan kerran ensimmäisellä!" -> "Lataan kerran!"
		return teksti.substr(0, teksti.rfind(" ")) + "!"
	teksti = teksti.trim_prefix("Häh? ")  # lyhyt äännähdys kuulosti naurahdukselta: vain kuplaan
	for arvo: String in ["ammus ja panos", "sivuttaissuunta", "koro"]:
		teksti = teksti.replace(" Ensin %s." % arvo, "")
	return teksti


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
	var sanat := [t]
	if t.ends_with(" m") and t.trim_suffix(" m").is_valid_int():  # etäisyys
		sanat = _luku(t.trim_suffix(" m").to_int()) + ["metriä"]
	elif RegEx.create_from_string("\\d").search(t) != null:
		return []
	var out := []
	for s: String in sanat:
		if not ResourceLoader.exists(tiedosto(avain(s), puhuja)):
			return []
		out.append(avain(s))
	return out
