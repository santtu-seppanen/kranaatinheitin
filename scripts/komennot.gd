extends RefCounted
## Repliikki äänitiedostoiksi (assets/sounds/komennot/, tehty tools/aanet/tee_komennot.py:llä): kokonainen lause tai
## lauseen osa. Sivu ja koro kootaan kahdesta luvusta (sivu_31 + pari_26, sadat_5 + luku_83) ja etäisyys lukusanoista. Johtajan äänet
## ovat kansion juuressa, muiden puhujien alikansioissa. Repliikki, jolle ei ole ääntä, näkyy vain puhekuplassa.

const DIR := "res://assets/sounds/komennot/"


## Tiedoston nimi (sama sääntö kuin tee_komennot.py avain()).
static func avain(teksti: String) -> String:
	var t := teksti.to_lower().replace("ä", "a").replace("ö", "o")
	var osat: PackedStringArray = []
	for m in RegEx.create_from_string("[a-z]+").search_all(t):
		osat.append(m.get_string())
	return "_".join(osat)


## Puhujat, joilla on oma ääni (alikansio); muut käyttävät johtajan ääntä.
const AANET := {"suuntaaja": "suuntaaja/", "apusuuntaaja": "apusuuntaaja/", "lataaja": "lataaja/", "valvoja": "valvoja/",
	"laskija": "laskija/", "ryhmat": "laskija/"}


static func tiedosto(a: String, puhuja := "johtaja") -> String:
	# "Heitinryhmä, asemaan!" on vänrikin äänellä juuressa (asemaanajo.gd).
	return DIR + String(AANET.get(puhuja, "")) + a + ".ogg"


static func kiireellinen(teksti: String) -> bool:
	return teksti in ["HUOMIO!", "TULTA!", "HUOMIO, TULTA!"] or teksti.begins_with("TULI SEIS")


## Etäisyys metreinä (100–999) äänitteiksi.
static func _luku(n: int) -> Array:
	if n % 100 == 0:
		return ["tasan_%d" % (n / 100)]
	return ["sadat_%d" % (n / 100), "luku_%d" % (n % 100)]


## Tulikomennon lukuosa: panos, sivu ("23-25!") tai koro lukusanana ("tuhatsata!"), myös peruslukemakomento.
static func arvokomento(teksti: String) -> bool:
	var luku := "(yksi|kaksi|kolme|neljä|viisi|kuusi|seitsemän|kahdeksan|yhdeksän|kymmenen|kymmentä|toista|sataa|sata|tuhatta|tuhat|nolla)"
	return teksti.ends_with(" panos!") or teksti.begins_with("Peruslukemilla suuntaa") \
		or RegEx.create_from_string("^(\\d+-\\d\\d|%s+)!?$" % luku).search(teksti) != null


## Laskijan ilmoitus heittimenjohtajalle ("Panos 1, sivu 31-26, koro 540.") äänitteinä.
static func laskijan_osat(teksti: String) -> Array:
	var m := RegEx.create_from_string("^Panos (\\d), sivu (\\d+)-(\\d\\d), koro (\\d+)").search(teksti)
	if m == null:
		return []
	var koro := m.get_string(4).to_int()
	var out := ["panos_" + m.get_string(1), "sivu_%d" % m.get_string(2).to_int(), "pari_" + m.get_string(3)]
	out += ["koro_%d" % (koro / 100), "luku_%d" % (koro % 100)] if koro % 100 > 0 else ["koro_tasan_%d" % (koro / 100)]
	for a: String in out:
		if not ResourceLoader.exists(tiedosto(a, "laskija")):
			return []
	return out


## Johtajan lukukomento äänitteinä: sivu "31-26", koro (piiruina) tai panos ja peruslukemakomento kokonaisina.
static func arvon_osat(teksti: String, koro: int) -> Array:
	var sivu := RegEx.create_from_string("^(\\d+)-(\\d\\d)!?$").search(teksti)
	var out := []
	if sivu != null:
		out = ["sivu_%d" % sivu.get_string(1).to_int(), "pari_" + sivu.get_string(2)]
	elif koro > 0:
		out = ["sadat_%d" % (koro / 100), "luku_%d" % (koro % 100)] if koro % 100 > 0 else ["tasan_%d" % (koro / 100)]
	else:
		out = [avain(teksti)]
	for a: String in out:
		if not ResourceLoader.exists(tiedosto(a)):
			return []
	return out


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
	var avaimet := [avain(t)]
	if t.ends_with(" m") and t.trim_suffix(" m").is_valid_int():  # etäisyys
		avaimet = _luku(t.trim_suffix(" m").to_int()) + ["metria"]
	elif RegEx.create_from_string("\\d").search(t) != null:
		return []
	var out := []
	for a: String in avaimet:
		if not ResourceLoader.exists(tiedosto(a, puhuja)):
			return []
		out.append(a)
	return out
