extends RefCounted
## Harjoituksen analyysi tulosruutuun: tulitehtävät riveittäin, mikä meni hyvin ja missä on parannettavaa. Kaikki
## havainnot lasketaan mitatuista luvuista (_results, _layings, _series_log), ja parannettavaan liittyy neuvo.

const HAARUKKA_HYVA := 2  # kranaattia maaliin pääsyyn
const KAATUI_HYVA := 0.6
const SUUNTAUS_HYVA := 2.0  # piirua
const OSUMA_HYVA := 5.0  # m käskyn mukaisesta pisteestä


static func tee(peli) -> Dictionary:
	var a := {"tehtavat": [], "hyvaa": [], "parannettavaa": []}
	for i in (peli._results as Array).size():
		a.tehtavat.append(_tehtavarivi(peli, i))
	if peli.role == "suuntaaja":
		_suuntaus(peli, a)
	else:
		_johtaminen(peli, a)
	_vastatuli(peli, a)
	if (a.hyvaa as Array).is_empty():
		a.hyvaa.append("Kaikki tulitehtävät vietiin loppuun ilman turvallisuusrikkeitä.")
	if (a.parannettavaa as Array).is_empty():
		a.parannettavaa.append("Ei huomautettavaa." if peli.vaikea() else "Ei huomautettavaa. Seuraava askel on vaikea taso, jossa on aikarajat.")
	return a


static func _tehtavarivi(peli, i: int) -> String:
	var r: Dictionary = peli._results[i]
	var t := "Tehtävä %d: %d laukausta, kaatui %d/%d, %d s" % [i + 1, r.shots, r.fallen, r.of, int(r.time)]
	if r.has("korsut"):
		t += ", korsuja %d/%d" % [r.korsut.x, r.korsut.y]
	if r.loppu != "":
		t += ", " + String(r.loppu)
	return t + (", %d p" % int(r.pts) if peli.role == "johtaja" else "")


## "tehtävässä 2" tai "tehtävissä 1 ja 3" (nrot alkavat nollasta).
static func _missa(nrot: Array) -> String:
	var t := nrot.map(func(n: int) -> String: return str(n + 1))
	if t.size() == 1:
		return "tehtävässä " + t[0]
	return "tehtävissä %s ja %s" % [", ".join(t.slice(0, -1)), t[-1]]


static func _iso(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


static func _kerralla(n: int) -> String:
	return "kerran" if n == 1 else "%d kertaa" % n


## Tehtävien numerot, jotka täyttävät ehdon.
static func _nrot(tulokset: Array, ehto: Callable) -> Array:
	return range(tulokset.size()).filter(func(i: int) -> bool: return ehto.call(tulokset[i]))


static func _johtaminen(peli, a: Dictionary) -> void:
	var tul: Array = peli._results
	# Haarukointi: montako kranaattia maaliin pääsyyn meni.
	var nopeat := _nrot(tul, func(r: Dictionary) -> bool: return not r.este and r.hit and r.haarukka <= HAARUKKA_HYVA)
	if not nopeat.is_empty():
		a.hyvaa.append("%s tuli oli maalissa viimeistään %d. kranaatilla." % [_iso(_missa(nopeat)), HAARUKKA_HYVA])
	for i: int in _nrot(tul, func(r: Dictionary) -> bool: return not r.este and r.hit and r.haarukka > HAARUKKA_HYVA):
		a.parannettavaa.append("%s maaliin pääsyyn meni %d kranaattia. %s" % [_iso(_missa([i])), tul[i].haarukka,
			"Tarkista neulan paikka ja korjausneliön suunta ennen arvojen lukemista." if peli.laskija else
			"Korjaa havaittu virhe kerralla koko määrältään." if not peli.koord() else "Kirjaa laskijan arvot tarkasti."])
	var ohi := _nrot(tul, func(r: Dictionary) -> bool: return not r.este and not r.hit)
	if not ohi.is_empty():
		a.parannettavaa.append("%s tuli ei päässyt maaliin. %s" % [_iso(_missa(ohi)), "Tarkista perussuunta ja panos ennen sivua ja koroa." if peli.koord()
			else "Mittaa sivuvirhe kiikarilla ja lue koro taulukosta uudella etäisyydellä."])
	# Vaikutus maalissa.
	var kaatui := 0
	var kaikki := 0
	for r: Dictionary in tul:
		kaatui += int(r.fallen)
		kaikki += int(r.of)
	var osuus := float(kaatui) / maxf(1.0, kaikki)
	if osuus >= KAATUI_HYVA:
		a.hyvaa.append("Tuli vaikutti maalissa: %d/%d (%d %%) kaatui." % [kaatui, kaikki, int(osuus * 100.0)])
	else:
		a.parannettavaa.append("Vaikutus maalissa jäi vajaaksi: %d/%d (%d %%) kaatui. Mitä vähemmän kranaatteja menee haarukointiin, sitä enemmän jää tehoammuntaan." % [
			kaatui, kaikki, int(osuus * 100.0)])
	# Esteet.
	for i: int in _nrot(tul, func(r: Dictionary) -> bool: return r.este):
		var r: Dictionary = tul[i]
		if r.loppu == "torjuttu":
			a.hyvaa.append("%s este pysäytti hyökkäyksen %d metrin päähän." % [_iso(_missa([i])), int(r.matka)])
		else:
			a.parannettavaa.append("%s este ei pitänyt (%s)." % [_iso(_missa([i])), r.loppu])
		if int(r.myohassa) > 0:
			a.parannettavaa.append("%s este myöhästyi %s. Aloita neulan siirto heti, kun TJ on ilmoittanut korjauksen." % [_iso(_missa([i])), _kerralla(r.myohassa)])
	# Arvojen kirjaaminen ja merkit (heittimenjohtaja).
	var virheet := 0
	var ajoitus: Array = []
	var hidas := 0.0
	var yli := 0.0
	for r: Dictionary in tul:
		virheet += int(r.virheet)
		ajoitus.append_array(r.ajoitus)
		hidas += float(r.hidas)
		yli += float(r.yli)
	if peli._tm.hj():
		if virheet > 0:
			a.parannettavaa.append("Kirjattu ampuma-arvo poikkesi laskijan ilmoittamasta %s. Vertaa rivi ilmoitukseen ennen komentoa: panos, perussuunta, sivu, koro." % _kerralla(virheet))
		elif peli.koord():
			a.hyvaa.append("Laskijan ampuma-arvot kirjattiin ja komennettiin oikein.")
		if ajoitus.is_empty():
			a.hyvaa.append("HUOMIO ja TULTA annettiin oikeaan aikaan.")
		else:
			a.parannettavaa.append("Merkeissä oli %d ajoitusvirhe%s, esim. \"%s\"" % [ajoitus.size(), "" if ajoitus.size() == 1 else "ttä", ajoitus[0]])
	if peli.vaikea():
		if hidas >= 1.0:
			a.parannettavaa.append("Komennot ylittivät tavoiteajan yhteensä %d s." % int(hidas))
		if yli >= 5.0:
			a.parannettavaa.append("Tulitehtävien aikaraja ylittyi yhteensä %d s." % int(yli))
		if hidas < 1.0 and yli < 5.0 and tul.any(func(r: Dictionary) -> bool: return not r.este):
			a.hyvaa.append("Tehtävät suoritettiin tavoiteajassa.")


static func _suuntaus(peli, a: Dictionary) -> void:
	var l: Array = peli._layings
	if l.is_empty():
		return
	var n := float(l.size())
	var sivu := 0.0
	var koro := 0.0
	var aika := 0.0
	var hylatty := 0
	var kierrokset := 0
	var myohassa := 0
	for x: Dictionary in l:
		sivu += absf(x.ds)
		koro += absf(x.de)
		aika += float(x.t)
		hylatty += int(x.hylatty)
		kierrokset += int(x.kierros)
		myohassa += 1 if float(x.t) > float(x.raja) else 0
	var tarkkuus := "sivuvirhe keskimäärin %s ja korovirhe %s piirua" % [_desi(sivu / n), _desi(koro / n)]
	if sivu / n <= SUUNTAUS_HYVA and koro / n <= SUUNTAUS_HYVA:
		a.hyvaa.append("Suuntaus oli tarkka: %s (%d suuntausta)." % [tarkkuus, l.size()])
	else:
		a.parannettavaa.append("Suuntauksen tarkkuus: %s. %s" % [tarkkuus,
			"Tarkista kumpikin kupla vielä ennen kuittausta." if peli.apu else "Hae puoliväli rauhassa ilman Shiftiä."])
	if hylatty > 0:
		a.parannettavaa.append("Suuntaus hylättiin tarkastuksessa %s. Vertaa rumpujen lukemia käskyyn ennen VALMIS-ilmoitusta." % _kerralla(hylatty))
	else:
		a.hyvaa.append("Jokainen suuntaus läpäisi heittimenjohtajan tarkastuksen.")
	if kierrokset > 0 and not peli.apu:
		a.parannettavaa.append("Suuntaus jouduttiin tasauksen jälkeen toistamaan %s: putki ei ollut puolivälissä." % _kerralla(kierrokset))
	if peli.vaikea():
		if myohassa > 0:
			a.parannettavaa.append("Tavoiteaika ylittyi %d/%d suuntauksessa, keskiaika %d s." % [myohassa, l.size(), int(aika / n)])
		else:
			a.hyvaa.append("Kaikki suuntaukset valmistuivat tavoiteajassa, keskiaika %d s." % int(aika / n))
	var log: Array = peli._series_log
	if not log.is_empty():
		var ohi := 0.0
		for e: Dictionary in log:
			ohi += float(e.cmd_miss)
		ohi /= log.size()
		if ohi <= OSUMA_HYVA:
			a.hyvaa.append("Iskemät olivat keskimäärin %s m käskyn mukaisesta pisteestä." % _desi(ohi))
	var heikoin := 0
	for i in l.size():
		if float(l[i].pts) < float(l[heikoin].pts):
			heikoin = i
	if float(l[heikoin].pts) < 75.0:
		a.parannettavaa.append("Heikoin oli %d. suuntaus: %d p, sivuvirhe %s ja korovirhe %s piirua, %d s." % [heikoin + 1, int(l[heikoin].pts),
			_desi(absf(l[heikoin].ds)), _desi(absf(l[heikoin].de)), int(l[heikoin].t)])


static func _vastatuli(peli, a: Dictionary) -> void:
	if not peli._vasta.kaytossa():
		return
	var iskut: Array = peli._vasta.iskut
	if iskut.is_empty():
		a.hyvaa.append("Tulitehtävät ammuttiin ennen kuin vihollisen vastatykistö ehti vastata.")
		return
	var karsineet := iskut.reduce(func(n: int, js: Array) -> int: return n + js.size(), 0) as int
	a.parannettavaa.append("Vastatykistö ehti vastata %s, ja heittimiä menetettiin %d (−%d p). Ammu nopeammin: asemassa on aikaa %d min ensimmäisestä laukauksesta." % [
		_kerralla(iskut.size()), peli._vasta.tuhotut.size(), int(peli._vasta.sakko()), int(peli._vasta.AIKA / 60.0)])
	if karsineet == iskut.size():
		a.hyvaa.append("Joukkueiden hajautus rajasi vastatulen yhteen joukkueeseen.")
	else:
		a.parannettavaa.append("Vastatuli osui useampaan joukkueeseen. Sijoita 2. ja 3. joukkue yli %d m:n päähän 1. joukkueesta." % int(peli._vasta.SADE))


static func _desi(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")
