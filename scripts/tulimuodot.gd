extends RefCounted
## Heittimenjohtajan merkit ja tulimuodot. LATAA tulee jo tulikomennossa: johtajan käsi on valmiiksi sivulla ja ryhmä
## vie kranaatin putken suulle. Pelaaja antaa itse käsimerkit HUOMIO ja TULTA (kumpikin Enterillä).
## Komento-osa AMPUKAA: ammutaan niin nopeasti kuin pystytään. Komento-osa LATAA: ladataan ja odotetaan lupaa
## (yhteislaukaus tai tuloaika). Koordinaattimenetelmässä laskija huutaa ampuma-arvot, ja johtaja kirjaa ne
## pöytäkirjaan. Ampumiskomennon ja tulimuodon antaa joukkueenjohtaja, joka on harjoituksen johtaja (valvoja): heittimen
## johtaja ei päätä niitä itse. Muiden roolien pelissä johtaja on tietokone, eikä tätä käytetä.
##
## Johtaja antaa jokaisen laukauksen merkit niin nopeasti kuin ehtii, myös iskussa ja esteessä (ensimmäisen kellon
## mukaan). Yhteislaukaustehtävän ensimmäinen ja iskun viimeinen laukaus tahdistetaan joukkueenjohtajan komentoon: hän
## komentaa HUOMIO, heittimet toistavat, ja TULTA tulee vasta, kun kaikki (pelaajan oma mukaan lukien) ovat huutaneet.

const Komennot := preload("res://scripts/komennot.gd")
const MUODOT := ["normaali", "isku", "sulku", "tuloaika", "yhteislaukaus", "peite", "ryoppy"]
const LATAA_MUODOT := ["tuloaika", "yhteislaukaus"]
const KERRAT := ["KERRAN", "KAKSI KERTAA", "KOLME KERTAA", "NELJÄ KERTAA", "VIISI KERTAA"]
## Sallittu poikkeama (s) vaikeustasoittain.
const VIIVE := {"tutustuminen": 4.0, "vaikea": 2.5}  # AMPUKAA: kranaatti suulla -> TULTA
const TULOAIKAVARA := {"tutustuminen": 4.0, "vaikea": 2.0}  # ensimmäinen iskemä tuloajasta
const YHTEISVARA := {"tutustuminen": 1.0, "vaikea": 0.6}  # oma TULTA joukkueenjohtajan TULTA-sanasta
const TULOAJAN_ENNAKKO := 42.0  # komennon alusta TULTA-hetkeen (s): kirjaaminen, komento, suuntaus ja lataus
const KORJAUKSEN_ENNAKKO := 28.0  # vaikealla korjauskomennossa, tämän päälle siirron suuruus (siirtolisa)

var peli  # kranaatinheitin_game.gd
var muoto := "normaali"  # tämän tulitehtävän tulimuoto
var kello := 0.0  # harjoituksen kello (s), näytetään alkaen 12.00.00
var arvot := {}  # {p, ps, s, e} laskijalta, n = joukkueenjohtajan ampumiskomento
var lento := 0.0  # laskijan ilmoittama lentoaika (s), tuloaikatehtävässä
var tuloaika := 0.0
var odotettu := ""  # merkki, jota laukaus odottaa: "huomio", "tulta" tai "" (ei odota)
var sakko := 0.0  # tämän tehtävän ajoitusvirheiden pisteet
var odotus := 0.0  # tässä tehtävässä luvan odotukseen kulunut aika: ei pelaajan yliaikaa
var botti := 0.0  # testit (auto): TULTA näin paljon (s) myöhässä, negatiivinen = heti kun merkkiin pystyy
var virheet: Array = []  # ajoitusvirheiden selitykset (testi)
var _muodot: Array = []
var _viimeinen := false
var _kutsulla := false  # joukkueenjohtajan yhteislaukauskomento
var _ensimmainen := false  # sarjan ensimmäinen laukaus: tuloajan odotus
var _id := 0
var _lataus_t := 0.0
var _huomio_t := INF
var _tulta_t := INF
var _sanottu := 0  # yhteislaukauskomennon sanat: 1 = huomio sanottu, 2 = tulta sanottu


func _init(p) -> void:
	peli = p


func hj() -> bool:
	return peli.role == "johtaja" and not peli.laskija


## Komento-osa on LATAA: odotetaan lupaa.
func lataa() -> bool:
	return hj() and peli.koord() and muoto in LATAA_MUODOT


## Sanotaanko ampumiskomennossa LATAA: tuloajassa sanotaan TULO ja AMPUKAA, vaikka ensimmäinen laukaus odottaa hetkeä.
func sanotaan_lataa() -> bool:
	return lataa() and muoto != "tuloaika"


func odottaa() -> bool:
	return odotettu != ""


## Sarjasta on vielä omia laukauksia komentamatta.
func kesken() -> bool:
	return hj() and peli.phase == "ammunta" and peli._series.filter(func(sr: Array) -> bool: return sr[4] == peli.OMA_RYHMA).size() < peli._rounds


## Kolmelle tulitehtävälle kolme eri tulimuotoa.
func arvo_muodot() -> void:
	_muodot = MUODOT.filter(func(m: String) -> bool: return m != "sulku" or not peli.raskas)  # raskaan maali on linnoitettu: ei estettä
	for i in range(_muodot.size() - 1, 0, -1):
		var j: int = peli.rng.randi() % (i + 1)
		var v = _muodot[i]
		_muodot[i] = _muodot[j]
		_muodot[j] = v


func muoto_tehtavalle(i: int) -> String:
	return _muodot[i % _muodot.size()]


func aloita_tehtava(m: String) -> void:
	muoto = m
	sakko = 0.0
	odotus = 0.0
	odotettu = ""
	arvot = {}


## Joukkueenjohtajan käsky tulitehtävän alussa.
func kasky() -> String:
	return {"tuloaika": "Tuloaika-ammunta, komento-osa TULO ja kellonaika. Tulenjohto antaa kellonajan, jolloin ensimmäisen kranaatin on osuttava.",
		"yhteislaukaus": "Komento-osa LATAA: ensimmäinen yhteislaukaus minun tahdissani, loput omaan tahtiin.",
		"sulku": "ESTE: vihollinen juoksee kohti heitintä, pysäyttäkää se. Komento-osa AMPUKAA.",
		"isku": "Komento-osa AMPUKAA. Iskun viimeinen yhteislaukauksena.",
		"peite": "PEITE: vihollinen on hajallaan leveällä alalla. Komento-osa AMPUKAA, viimeinen yhteislaukauksena.",
		"ryoppy": "RYÖPPY suojautumatonta vihollista vastaan. Komento-osa AMPUKAA: kaikki niin nopeasti kuin ehditte.",
		}.get(muoto, "Komento-osa AMPUKAA: tuli heti, kun olette valmiit.")


static func kellonaika(t: float) -> String:
	var s := int(t) + 12 * 3600
	return "%02d.%02d.%02d" % [s / 3600 % 24, s / 60 % 60, s % 60]


## Komennon alussa laskija huutaa ampuma-arvot ja joukkueenjohtaja ampumiskomennon (koordinaattimenetelmä).
func laskija_kaskee() -> void:
	var la: Vector2 = peli.laskijan_arvot()
	arvot = {"p": peli._panos_matkalle((peli._kohde as Vector2).length()), "ps": peli.laskijan_ps(), "s": la.x, "e": la.y}
	if peli._hit and not peli._cmd_new and not peli.sulku():  # tehoammunta vanhoilla arvoilla
		arvot = {"p": peli.ordered_p, "ps": peli.ordered_ps, "s": peli.ordered_s, "e": peli.ordered_e}
	arvot["n"] = peli.val_n  # _begin_command on laskenut käskyn koon
	var samat: bool = peli.samat_arvot(arvot.p, arvot.ps, arvot.s, arvot.e)
	peli._say("laskija", "Tulikomentoja!" if samat else _ilmoitetut_arvot() + ".", 6.0)
	if muoto == "tuloaika":
		lento = roundf(peli.lentoaika(peli.range_of(arvot.e, arvot.p), arvot.e))
		var ennakko := TULOAJAN_ENNAKKO
		if peli.vaikea() and peli._shots > 0:
			ennakko = minf(KORJAUKSEN_ENNAKKO + peli.siirtolisa(Vector2(absf(arvot.s - peli.tube_s), absf(arvot.e - peli.tube_e))), TULOAJAN_ENNAKKO)
		tuloaika = ceilf((kello + ennakko + lento) / 5.0) * 5.0
	peli._say("valvoja", "%s!" % kaskyn_muoto(), 6.0)
	# Samana ilmoituksena, jotta ampumiskomento odottaa ampuma-arvojen loppuun.
	var luvut := Komennot.osat_puhujalta(["tulikomentoja"], "laskija/") if samat \
		else Komennot.arvot(arvot.p, arvot.ps, int(roundf(arvot.s)), int(roundf(arvot.e)))
	var kasky_ := Komennot.kasky(kaskyn_muoto())
	peli._ilmoita_aaneen([] if luvut.is_empty() or kasky_.is_empty() else luvut + kasky_, ilmoitus())
	if muoto == "tuloaika":
		peli._narrate("TULENJOHTO: Tuloaika %s!   LASKIJA: lentoaika %d s." % [kellonaika(tuloaika), int(lento)], 12.0)


## Joukkueenjohtajan käskemä tulimuoto ja ampumiskomento, esim. "TULO 12.04.35, KERRAN AMPUKAA" tai "ISKU, AMPUKAA".
func kaskyn_muoto() -> String:
	var nimi: String = {"tuloaika": "TULO %s, " % kellonaika(tuloaika), "yhteislaukaus": "YHTEISLAUKAUS, "}.get(muoto, "")
	return nimi + String(peli.ampumiskomento(arvot.n)).trim_suffix("!")


## Laskijan ilmoitus tulikomennon järjestyksessä: "Ensimmäinen – kaksi – 31-10 – 520".
func _ilmoitetut_arvot() -> String:
	return "%s – %s – %s – %d" % [peli.panos_cmd(arvot.p), String(peli.ps_cmd(arvot.ps)).to_lower(), peli.suunta_text(arvot.s), int(arvot.e)]


## Laskijan ja joukkueenjohtajan ilmoitukset pöytäkirjan alalaitaan.
func ilmoitus() -> String:
	if arvot.is_empty():
		return ""
	var t := "Laskija: %s      Joukkueenjohtaja: %s" % [_ilmoitetut_arvot(), kaskyn_muoto()]
	if muoto == "tuloaika":
		t += "\nTuloaika %s, lentoaika %d s      Kello %s" % [kellonaika(tuloaika), int(lento), kellonaika(kello)]
	return t


## Heitin on suunnattu: ryhmä lataa heti, ja kranaatti odottaa suulla (raskaalla putken pohjalla) johtajan merkkejä.
func aloita_sarja(id: int) -> void:
	_id = id
	_laukaus(peli.yhteis_lopuksi() and peli._rounds == 1, true)  # yhden kranaatin vajaa isku on pelkkä yhteislaukaus


func _laukaus(viimeinen: bool, ensimmainen: bool) -> void:
	_viimeinen = viimeinen
	_ensimmainen = ensimmainen
	_kutsulla = ensimmainen and lataa() and muoto == "yhteislaukaus" or viimeinen and peli.yhteis_lopuksi()
	_huomio_t = INF
	_tulta_t = INF
	_sanottu = 0
	odotettu = "huomio"
	_lataus_t = kello
	_merkki("sivu", "LATAA!")  # jokaiselle kranaatille; HUOMIO ja TULTA ovat pelaajan merkit
	peli._lataa_kranaatti()


## Johtajan seuraava käsimerkki (Enter).
func paina() -> void:
	if peli.phase != "ammunta":
		return
	match odotettu:
		"huomio":
			if kello - _lataus_t < peli.ladattu_t():
				peli._say("lataaja", "Ei vielä!", 1.2)
				return
			if _kutsulla and _sanottu < 1:
				peli._say("lataaja", "Ei vielä!", 1.2)
				return
			odotettu = "tulta"
			_merkki("ylos", "HUOMIO!")
		"tulta":
			if _ensimmainen:
				peli.toiminta_valmis()
			_arvioi()
			odotettu = ""
			_merkki("alas", "TULTA!")
			if _kutsulla:
				peli.ryhmat_huutavat("TULTA!")
			if peli.sulku():
				if _ensimmainen:
					peli._sulku.pelaaja_valmis()
					peli._sulku.laukaisu()
			var yhteis := _kutsulla and _sanottu >= 2
			peli._paasta_kranaatti(_viimeinen, _id)
			if not yhteis:  # muut ryhmät ampuvat omaan tahtiinsa; yhteislaukauksessa ne ovat jo saaneet komennon
				_muut_ampuvat(false)
			_tulta_t = INF
			_jatka()


## Sarjan seuraava laukaus merkin jälkeen: jokainen odottaa johtajaa.
func _jatka() -> void:
	var n: int = peli._rounds
	var id := _id
	var ammuttu: int = peli._series.filter(func(sr: Array) -> bool: return sr[4] == peli.OMA_RYHMA).size() + 1  # juuri päästetty
	if ammuttu < n:  # puoli sekuntia lisää: lähtö ehtii näkyä ennen kameran paluuta
		peli._after(peli.laukaisuviive() + (2.6 if peli.raskas and peli.koord() and not peli.isku() else 0.7), func() -> void:
			if id != peli._sarja_id or peli._done:
				return
			peli._set_cam("johtaja")
			_laukaus(ammuttu == n - 1, false))


func _muut_ampuvat(yhteislaukaus: bool) -> void:
	if not peli.koord():
		return
	for nro: int in peli._muut():
		peli._after(peli.laukaisuviive() + peli.muun_viive(_viimeinen, yhteislaukaus), peli._ryhma_ampuu.bind(nro, _id))


func _merkki(merkki: String, sana: String) -> void:
	peli._merkki = merkki
	peli._say("johtaja", sana, 1.6)


## Kellonaika, jolloin TULTA on oikeaan aikaan (INF = ei vielä tiedossa).
func _oikea_hetki() -> float:
	if _kutsulla:
		return _tulta_t
	if _ensimmainen and lataa() and muoto == "tuloaika":
		return tuloaika - lento - peli.laukaisuviive()
	return _lataus_t + peli.ladattu_t()


func _arvioi() -> void:
	if peli.sulku() and not peli.isku():  # sulun sekuntikello arvioi ajan (sulku.gd)
		return
	var oikea := _oikea_hetki()
	var ero := kello - oikea  # + myöhässä
	var taso: String = peli.vaikeusluokka()
	var virhe := ""
	var p := 0.0
	if _kutsulla:
		if oikea == INF or ero < -YHTEISVARA[taso]:
			virhe = "Ennakkolaukaus! Odota TULTA-komentoa."
			p = 15.0
		elif ero > YHTEISVARA[taso]:
			virhe = "Yhteislaukaus myöhässä %.1f s." % ero
			p = minf(20.0, 5.0 * ero)
	elif _ensimmainen and lataa() and muoto == "tuloaika":
		if absf(ero) > TULOAIKAVARA[taso]:
			virhe = "Iskemä %d s %s tuloajasta." % [int(roundf(absf(ero))), "myöhässä" if ero > 0.0 else "ennen"]
			p = minf(25.0, 3.0 * absf(ero))
	else:
		if ero > VIIVE[taso]:
			virhe = ("Lupa oli jo: tuli %d s myöhässä." if lataa() else "Komento oli AMPUKAA: tuli %d s myöhässä.") % int(ero)
			p = minf(20.0, 2.0 * ero)
	if virhe != "":
		sakko += p
		virheet.append(virhe)
		peli._narrate(virhe, 3.5)


## Sarjan viimeisen laukauksen jälkeen johtaja ilmoittaa joukkueenjohtajalle.
func ilmoita_ammuttu() -> void:
	var n: int = peli._rounds
	peli._say("johtaja", "%s AMPUNUT %s!" % ["TOINEN" if peli.koord() else "ENSIMMÄINEN",
		peli._massatuli()[1] if peli.isku() else KERRAT[clampi(n, 1, 5) - 1]], 3.0)


func askel(delta: float) -> void:
	kello += delta
	if not odottaa():
		return
	if peli.phase != "ammunta":  # tehtävä päättyi kesken (sulun läpimurto)
		odotettu = ""
		return
	if _ensimmainen and lataa() or _kutsulla:
		odotus += delta
	if _kutsulla:
		if _huomio_t == INF and kello >= _lataus_t + peli.ladattu_t():  # kranaatit suulla
			_huomio_t = kello + peli.rng.randf_range(0.8, 1.6)
		if _sanottu == 0 and kello >= _huomio_t:
			_sanottu = 1
			peli._say("valvoja", "HUOMIO!", 2.0)
			var id := _id
			peli._after(0.7, func() -> void:
				if id == peli._sarja_id and not peli._done:
					peli.ryhmat_huutavat("HUOMIO!"))
		# TULTA vasta, kun kaikki heittimet ovat huutaneet HUOMIO, pelaajan oma mukaan lukien.
		if _sanottu == 1 and odotettu == "tulta" and _tulta_t == INF:
			_tulta_t = maxf(kello, _huomio_t + 0.7) + peli.rng.randf_range(0.8, 1.6)
		if _sanottu == 1 and kello >= _tulta_t:
			_sanottu = 2
			peli._say("valvoja", "TULTA!", 1.6)
			_muut_ampuvat(true)
	if peli.auto and _botin_vuoro():
		paina()


## Testit ja kuvaajat (auto): merkki oikeaan aikaan, tai botti-arvon verran ohi.
func _botin_vuoro() -> bool:
	var suulla: bool = kello >= _lataus_t + peli.ladattu_t()
	match odotettu:
		"huomio":
			return suulla and (not _kutsulla or _sanottu >= 1)
		"tulta":
			return suulla and (botti < 0.0 or kello >= _oikea_hetki() + botti)
	return true
