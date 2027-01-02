extends RefCounted
## Heittimenjohtajan komento-osat äänitiedostoiksi (assets/sounds/komennot/, tehty tools/aanet/tee_komennot.py:llä). Sivu ja koro
## kootaan kahdesta luvusta (sivu_31 + pari_26, sadat_5 + luku_83). Muiden puhujien äänet ovat alikansioissa: laskijan
## ampuma-arvot, harjoituksen johtajan käskyt (valvoja) ja tulenjohdon koordinaatit ja korjaukset.

const DIR := "res://assets/sounds/komennot/"
const ASEMAAN := "Heitinryhmä, asemaan!"
const SUOJATKAA := "Kovapanosammunta alkaa, suojatkaa kuulonne!"
const PERUSSUUNNAT := {"Yksi!": "luku_1", "Kaksi!": "luku_2"}
const PANOKSET := ["Nollas", "Ensimmäinen", "Toinen", "Kolmas", "Neljäs", "Viides"]


## Tiedoston nimi (sama sääntö kuin tee_komennot.py avain()).
static func avain(teksti: String) -> String:
	var t := teksti.to_lower().replace("ä", "a").replace("ö", "o")
	var sanat: PackedStringArray = []
	for m in RegEx.create_from_string("[a-z]+").search_all(t):
		sanat.append(m.get_string())
	return "_".join(sanat)


static func tiedosto(a: String) -> String:
	return DIR + a + ".ogg"


## Tulikomennon osa tai laukauksen komento (LATAA, HUOMIO, TULTA): tehtävä, panos, perussuunta, sivu ("23-25!"), koro ("520!") tai komento ("KERRAN AMPUKAA!").
static func komento_osa(teksti: String) -> bool:
	return teksti in ["TULIKOMENTOJA!", "LATAA!", "HUOMIO!", "TULTA!"] or teksti.trim_suffix("!") in PANOKSET or PERUSSUUNNAT.has(teksti) \
		or RegEx.create_from_string("^(\\d+-\\d\\d|\\d+|(\\S+( KERTAA)?|ISKU,|ESTE,|PEITE,|RYÖPPY,) (AMPUKAA|LATAA))!$").search(teksti) != null


## Komento-osan äänet soittojärjestyksessä; tyhjä, jos jokin puuttuu.
static func osat(teksti: String) -> Array:
	var sivu := RegEx.create_from_string("^(\\d+)-(\\d\\d)!$").search(teksti)
	var out := [avain(teksti)]
	if PERUSSUUNNAT.has(teksti):
		out = [PERUSSUUNNAT[teksti]]
	elif sivu != null:
		out = ["sivu_%d" % sivu.get_string(1).to_int(), "pari_" + sivu.get_string(2)]
	elif teksti.trim_suffix("!").is_valid_int():  # koro
		out = _luku(teksti.to_int())
	return osat_puhujalta(out)


## Osat puhujan kansiosta; tyhjä, jos jokin puuttuu.
static func osat_puhujalta(osat_: Array, puhuja := "") -> Array:
	var out := osat_.map(func(a: String) -> String: return puhuja + a)
	for a: String in out:
		if not ResourceLoader.exists(tiedosto(a)):
			return []
	return out


static func _luku(n: int) -> Array:
	if n < 100:
		return ["luku_%d" % n]
	return ["sadat_%d" % (n / 100), "luku_%d" % (n % 100)] if n % 100 > 0 else ["tasan_%d" % (n / 100)]


## Laskijan ampuma-arvot heittimenjohtajalle: panos, perussuunta (0 tai 1), sivu ja koro.
static func arvot(panos: int, ps: int, sivu: int, koro: int) -> Array:
	return osat_puhujalta([avain(PANOKSET[panos]), "luku_%d" % (ps + 1), "sivu_%d" % (sivu / 100), "pari_%02d" % (sivu % 100)] + _luku(koro), "laskija/")


## Joukkueenjohtajan tulimuoto ja ampumiskomento: "TULO 12.04.35, KERRAN AMPUKAA" tai "ESTE, AMPUKAA".
static func kasky(teksti: String) -> Array:
	var out := []
	if ", " in teksti and not teksti.get_slice(",", 0) in ["ISKU", "ESTE", "PEITE", "RYÖPPY"]:
		var muoto := teksti.get_slice(", ", 0)
		out.append(avain(muoto))  # "tulo" tai "yhteislaukaus"
		for m in RegEx.create_from_string("\\d\\d").search_all(muoto):  # kellonaika numeroina
			out.append("pari_" + m.get_string())
		teksti = teksti.get_slice(", ", 1)
	return osat_puhujalta(out + [avain(teksti)], "valvoja/")


## Tulenjohdon tulikomento: "Tulikomentoja", koordinaatit tai korjaus (tyhjä = arvot eivät muutu) ja ampumiskomento.
static func tulenjohto(keski: Array, ampumiskomento: String) -> Array:
	return osat_puhujalta(["tulikomentoja"] + keski + [avain(ampumiskomento)], "tulenjohto/")


const NATO := {"W": "whiskey", "NM": "november_mike"}  # pelin MGRS-ruudun kirjaimet (35W NM)


## MGRS-koordinaatti "35W NM 3501 1975": numerot yksitellen (äänitteissä pareittain) ja kirjaimet NATO-aakkosin.
static func koordinaatti(teksti: String) -> Array:
	var out := []
	for m in RegEx.create_from_string("\\d\\d|[A-Z]+").search_all(teksti):
		out.append(NATO.get(m.get_string(), "pari_" + m.get_string()))
	return out


## Tulenjohdon korjaus: x + oikealle (piirua), y + jatka (m), täysiä kymmeniä.
static func korjaus(k: Vector2) -> Array:
	var out := []
	for osa: Array in [[k.x, "oikealle", "vasemmalle"], [k.y, "jatka", "lyhenna"]]:
		var n := int(absf(osa[0]))
		if n == 0:
			continue
		out.append(osa[1] if osa[0] > 0.0 else osa[2])
		if n >= 1000:
			out.append("tuhat")
		if n % 1000 > 0:
			out += _luku(n % 1000)
	return out
