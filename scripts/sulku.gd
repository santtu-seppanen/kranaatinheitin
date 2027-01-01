extends RefCounted
## Sulkuammunta (pelimuoto "sulku"): vihollisryhmä nousee juoksuhaudoista ja juoksee syöksyin kohti heitintä.
## Tulenjohto laskee ryhmälle ennakon: se valitsee juoksureitiltä pisteen (sulun), johon ryhmä ehtii ennakkoajan
## kuluttua, ja korjaa tulen viime iskemistä siihen. Vain pelaajan aika ratkaisee: sekuntikello käy tason vieressä, ja kun
## laskijan komento (suuntaajan VALMIS) on annettu, ammutaan heti. Ajoissa annettu sulku osuu ryhmään, myöhästynyt putoaa
## myöhästymisen verran sen taakse. Miehistön vakioajan kello kuljetetaan lähtöhetkeen (askel), joten kukaan ei odota,
## eikä miehistön nopeus vaikuta osumiseen. Tehtävä päättyy, kun riittävän
## moni on kaatunut (torjuttu), ryhmä pääsee RAJA-etäisyydelle (läpimurto) tai kranaatit loppuvat.
## Ryhmän paikka on kellon (kello) funktio, joten TJ:n ennakko ja iskemän hetki lasketaan samasta reitistä. Kello käy
## vain komennon, suuntauksen ja ammunnan aikana: iskemien jälkeen ryhmä makaa suojassa seuraavaan komentoon asti.

const Korpi := preload("res://scripts/korpi.gd")
const Vihollinen := preload("res://scripts/vihollinen.gd")

const N := 3  # kranaattia sulussa
const KRANAATTEJA := 15  # tulitehtävää kohden
const RAJA := 200.0  # läpimurto: ryhmä on näin lähellä heitintä (m)
const VARA := 12.0  # viimeinen sulku on vähintään näin kaukana läpimurtorajasta (m)
const TORJUTTU := 0.75  # hyökkäys tyrehtyy, kun tämä osuus on kaatunut
const LISAMIEHET := 6  # maalin kuuden vakiohahmon lisäksi
const JUOKSU := 3.3  # m/s
const JAKSO := 7.0  # syöksy ja suojautuminen yhteensä (s)
const SYOKSY := {"tutustuminen": 3.0, "vaikea": 4.5}  # juoksun osuus jaksosta (s)
const ENNAKKO := {"laskija": {"tutustuminen": 49.0, "vaikea": 42.0}, "johtaja": {"tutustuminen": 52.0, "vaikea": 45.0},
	"suuntaaja": {"tutustuminen": 70.0, "vaikea": 62.0}}
const KORJAUKSEN_LYHENNYS := 15.0  # vaikealla: korjauskomennon ennakko on enintään näin paljon lyhyempi
const KOMENTOAIKA := 9.0  # laskijan komennosta VALMIIseen (s)
const LOPPUKOMENTO := 4.6  # suuntaajan VALMIISTA laukaisuun (s)
const LISAAIKA := 10.0  # myöhästymisen jälkeen TJ antaa pidemmän ennakon
# Panssarit pysyvät metsässä tiellä ja jalkaväki sen kummallakin puolella: toinen vaunu hieman edellä, toinen rinnalla
# sivustaa suojaamassa, panssaroimaton kuorma-auto perässä. Malli ja paikka ryhmän keskustasta tietä pitkin (m, + edellä).
const VAUNUT := [["panssari", 10.0], ["panssari", -6.0], ["kuormuri", -32.0]]
const TIEVARA := 4.5  # jalkaväki pysyy näin kaukana tien keskeltä (m)
const ARVIO_SIVU := 20.0  # ensimmäisen ilmoituksen suurin virhe: sivu (piirua) ja etäisyys (m)
const ARVIO_MATKA := 40.0

var peli  # kranaatinheitin_game.gd
var kello := 0.0
var sulku_t := 0.0  # kellonaika, jolloin iskemien keskikohta osuu ryhmään
var loppu := ""  # "torjuttu", "läpimurto" tai "ammukset loppu"
var osumat: Array = []  # tämän sarjan iskemien etäisyydet ryhmän keskeltä iskemähetkellä (m)
var kasketty := false  # tässä tehtävässä on annettu komento: seuraava on korjaus
var ammuttu := false  # viimeisin komento ehdittiin ampua: korjataan iskemistä, muuten käsketystä pisteestä
var _vaunut: Array = []  # hyökkäyksen ajoneuvot tiellä: [ajoneuvo (_props), paikka ryhmän keskustasta (m), sivusiirtymä (m)]
var _rungot: Array = []  # puut ja kivet reitin varrella: [Vector2, säde]; jalkaväki kiertää ne
var _tie: Array = []
var _ajo := 0.0  # reitin sivusiirtymä (piirua) koko matkalla
var _lisa := 0.0
var _arvio := Vector2.ZERO
var _perusta := Vector2.ZERO  # tason piste, josta TJ korjaa
var _lahto: Array = []  # lähtöpaikat haudoissa (maalin koordinaatit)
var _paikat: Array = []  # hahmojen paikat ryhmässä: x sivulle, y kohti heitintä (m)
var myohassa := 0.0  # pelaajan myöhästyminen tässä sulussa (s): iskemät tulevat näin paljon ryhmän jälkeen
var sulut: Array = []  # ammutut sulut: [myöhästyminen (s), lähin iskemä ryhmän keskeltä (m)] (testi)
var _myohastyi := false  # jokin tämän tehtävän sulku on myöhästynyt
var _alku := 0.0  # kellonaika, jolloin pelaajan aika alkoi
var _pelaajan_aika := 0.0  # sekuntikellon lukema, kun pelaaja oli valmis
var _pelaaja_valmis := false
var _miehisto := 0.0  # miehistön vakioaikaa jäljellä (s)


func _init(p) -> void:
	peli = p


func _maali() -> Dictionary:
	return peli.TARGETS[peli._maali_i()]


func matka(t: float) -> float:
	var s: float = SYOKSY[peli.vaikeusluokka()]
	return JUOKSU * (floorf(t / JAKSO) * s + minf(fmod(t, JAKSO), s))


## Ryhmän keskikohta ajanhetkellä t: x = sivu (piirua), y = etäisyys heittimestä (m).
func paikka(t: float) -> Vector2:
	var m := _maali()
	var d := maxf(0.0, matka(t))
	return Vector2(float(m.s) + _ajo * d / (float(m.r) - RAJA), float(m.r) - d)


## Sulun piste, johon TJ johtaa tulen.
func sulku_sr() -> Vector2:
	return paikka(sulku_t)


func etaisyys() -> float:
	return paikka(kello).y


## Kranaatin lentoaika ryhmään, kun se on kellonaikana t.
func _lento(t: float) -> float:
	var r := paikka(t).y
	var p: int = peli._panos_matkalle(r)
	return peli.lentoaika(r, peli.e_for(r, p))


## Sarjan ensimmäinen lataus alkaa tästä, jotta keskimmäinen kranaatti putoaa hetkellä sulku_t.
func lahtoaika() -> float:
	var n: int = maxi(1, mini(N, peli.kranaatteja_jaljella()))
	return sulku_t - (peli.PAASTO + peli.VALUU + _lento(sulku_t) + (n - 1) * peli.LATAUS_VALI * 0.5)


## Miehistön vakioaika pelaajan suorituksen jälkeen (s).
func _miehiston_aika() -> float:
	if peli._tm.hj():  # kello pysähtyy TULTA-merkkiin; kranaatti on silloin jo suulla (PAASTO latauksen alusta)
		return -(peli.PAASTO - 0.1)
	return KOMENTOAIKA if peli.laskija else LOPPUKOMENTO


## Aika, jossa pelaajan on oltava valmis (s sekuntikellon alusta).
func aikaraja() -> float:
	return lahtoaika() - _miehiston_aika() - _alku


## Sekuntikellon lukema: pysähtyy, kun pelaaja on valmis.
func pelaajan_aika() -> float:
	return _pelaajan_aika if _pelaaja_valmis else kello - _alku


func valmis() -> bool:
	return _pelaaja_valmis


func tilanne() -> String:
	if _pelaaja_valmis or (peli.phase == "ammunta" and not peli._tm.odottaa()):
		return "Este ajallaan" if myohassa <= 0.0 else "Este myöhässä %d s" % ceili(myohassa)
	var t := aikaraja() - pelaajan_aika()
	return "Aikaa: %d s" % ceili(t) if t > 0.0 else "Myöhässä: %d s" % ceili(-t)


func kaatuneita() -> int:
	return peli.fallen_count(peli._maali_i())


func _tarvitaan() -> int:
	return ceili((peli._jokot[peli._maali_i()] as Array).size() * TORJUTTU - 0.001)


## Uusi tulitehtävä: ryhmä haudoissa, TJ sivulla ja ensimmäisen sulun koordinaatit. Kello lähtee ensimmäisestä komennosta.
func aloita() -> void:
	var rng: RandomNumberGenerator = peli.rng
	kello = 0.0
	loppu = ""
	kasketty = false
	ammuttu = false
	_pelaaja_valmis = false
	myohassa = 0.0
	_myohastyi = false
	_alku = 0.0
	_lisa = 0.0
	_ajo = float(peli.TIE_AJO[peli._maali_i()])  # ryhmän keskilinja on hyökkäystie
	_arvio = Vector2(rng.randf_range(-ARVIO_SIVU, ARVIO_SIVU), rng.randf_range(-ARVIO_MATKA, ARVIO_MATKA))
	peli._lisaa_maalit(peli.target_i, LISAMIEHET)
	_lahto.clear()
	_paikat.clear()
	jarjesta()
	_sijoita_tj()
	_kokoa_maasto()
	ilmoita()


## Ajoneuvot tielle, reitin rungot ja kivet muistiin ja TJ:n näkösektori auki.
func _kokoa_maasto() -> void:
	var ti: int = peli.target_i
	_tie = peli.hyokkaystie(ti)
	_vaunut.clear()
	for v: Array in VAUNUT:
		_vaunut.append([peli._lisaa_vaunu(ti, v[0], Vector3.ZERO, 0.0), v[1], 0.0])
	_aja_vaunut(1000.0)
	var sm: Vector2 = peli.taso_sivu_matka(peli._tj)
	var w: Vector3 = peli.ground_at(sm.x, sm.y)
	peli._raivaa_nako(Vector2(w.x, w.z), _tie.slice(2))
	peli._sulun_metsa(ti)
	_rungot.clear()
	for puu: Dictionary in peli._puut:
		if not puu.poikki:
			_lisaa_runko(Vector2(puu.p.x, puu.p.z), 0.3)
	for laji: String in ["kivi", "kivi2", "kanto"]:
		var b: PackedFloat32Array = peli.maailma.kasvit[laji][1]
		for k in b.size() / 12:
			var xf: Transform3D = peli._puskurista(b, k)
			_lisaa_runko(Vector2(xf.origin.x, xf.origin.z), 0.6 * xf.basis.get_scale().x)


func _lisaa_runko(p: Vector2, r: float) -> void:
	for i in _tie.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, _tie[i], _tie[i + 1]).distance_to(p) < 28.0:
			_rungot.append([p, r])
			return


## Paikka, joka väistää rungot ja kivet sivulle.
func _kierra(w: Vector3) -> Vector3:
	var p := Vector2(w.x, w.z)
	for e: Array in _rungot:
		var c: Vector2 = e[0]
		var raja: float = e[1] + 0.45
		if absf(c.x - p.x) < raja and absf(c.y - p.y) < raja and c.distance_to(p) < raja:
			var ero := p - c
			p = c + (ero.normalized() if ero.length() > 0.01 else Vector2.RIGHT) * raja
	for v: Array in _vaunut:  # keulassa palavaksi jäänyt hylky kierretään
		if v[0].rikki:
			var h: Vector3 = (v[0].n as Node3D).global_position
			var ero := p - Vector2(h.x, h.z)
			if ero.length() < 2.6:
				p += (ero.normalized() if ero.length() > 0.01 else Vector2.RIGHT) * (2.6 - ero.length())
	return Vector3(p.x, w.y, p.y)


## Ajoneuvot ajavat tasaista vauhtia tietä pitkin jalkaväen tahdissa ja kiertävät palavat hylyt tien laitaa.
func _aja_vaunut(delta: float) -> void:
	var s: float = SYOKSY[peli.vaikeusluokka()]
	var edetty := JUOKSU * s / JAKSO * maxf(0.0, kello)
	var alku := (_tie[0] as Vector2).distance_to(_tie[1]) + (_tie[1] as Vector2).distance_to(_tie[2])  # ryhmän lähtöpaikan kohta
	for v: Array in _vaunut:
		var aj: Dictionary = v[0]
		if aj.rikki:
			continue
		var n: Node3D = aj.n
		var x := _tiella(alku + edetty + float(v[1]))
		var hylky := _vaunut.any(func(u: Array) -> bool:
			return u[0].rikki and Vector2((u[0].n as Node3D).global_position.x, (u[0].n as Node3D).global_position.z).distance_to(x[0]) < 11.0)
		v[2] = move_toward(v[2], 2.7 if hylky else 0.0, delta * 1.0)
		var su: Vector2 = x[1]
		var p: Vector2 = x[0] + Vector2(-su.y, su.x) * float(v[2])
		peli._aseta_vaunu(aj, Vector3(p.x, 0, p.y), atan2(su.x, su.y))
		n.visible = true


## Tien kohta ja kulkusuunta matkan m päässä tien alusta; suunta kääntyy mutkissa vähitellen.
func _tiella(m: float) -> Array:
	var jaljella := maxf(0.0, m)
	for i in _tie.size() - 1:
		var a: Vector2 = _tie[i]
		var b: Vector2 = _tie[i + 1]
		var l := a.distance_to(b)
		if jaljella <= l or i == _tie.size() - 2:
			var u := minf(jaljella / l, 1.0)
			var kohta := jaljella / l  # tien päästä keulavaunut jatkavat suoraan eivätkä kasaudu samaan pisteeseen
			var su := (b - a).normalized()
			var ed := (a - (_tie[i - 1] as Vector2)).normalized() if i > 0 else su
			var se := ((_tie[i + 2] as Vector2) - b).normalized() if i + 2 < _tie.size() else su
			var suunta := (ed + su).normalized().lerp(su, u * 2.0) if u < 0.5 else su.lerp((su + se).normalized(), u * 2.0 - 1.0)
			return [a.lerp(b, kohta), suunta.normalized()]
		jaljella -= l
	return [_tie[-1], Vector2.UP]


## TJ on reitin sivulla hieman heittimen puolella ja maalikameran puolella tietä, jolloin se näkee sekä lähdön että lähestymisen. Arvotuista paikoista
## valitaan se, josta puut peittävät reittiä vähiten.
func _sijoita_tj() -> void:
	var rng: RandomNumberGenerator = peli.rng
	var m := _maali()
	var oikea: Vector2 = peli.taso_piste(m.s, m.r)
	var reitti: Array[Vector2] = []
	for i in 5:
		var d: Vector3 = peli.ground_at(float(m.s) + _ajo * i / 4.0, lerpf(m.r, RAJA + 20.0, i / 4.0))
		reitti.append(Vector2(d.x, d.z))
	var puut: Array[Vector2] = []
	for puu: Dictionary in peli._puut:
		var p := Vector2(puu.p.x, puu.p.z)
		if not puu.poikki and p.distance_to(reitti[2]) < 520.0:
			puut.append(p)
	var paras := INF
	for yritys in 10:
		var sivulle := Vector2(oikea.y, -oikea.x).normalized()
		var tj: Vector2 = peli.koord_ruutuun(oikea + sivulle * rng.randf_range(250.0, 330.0) - oikea.normalized() * rng.randf_range(90.0, 220.0))
		var sm: Vector2 = peli.taso_sivu_matka(tj)
		var w: Vector3 = peli.ground_at(sm.x, sm.y)
		var silma := Vector2(w.x, w.z)
		if peli.jarvessa(w.x, w.z):
			continue
		var peitto := 0.0
		for p in puut:
			for r in reitti:
				if Geometry2D.get_closest_point_to_segment(p, silma, r).distance_to(p) < 3.0:
					peitto += 1.0 + 30.0 / maxf(3.0, p.distance_to(silma))  # lähellä silmää oleva puu peittää eniten
		if peitto < paras:
			paras = peitto
			peli._tj = tj
		if paras == 0.0:
			break


## Seuraavan sulun kellonaika täydellä ennakolla.
func _ennakkohetki() -> float:
	var t: float = kello + ENNAKKO["laskija" if peli.laskija else "johtaja" if peli._tm.hj() else "suuntaaja"][peli.vaikeusluokka()] + _lento(kello) + _lisa  # ennakko + lentoaika
	if kasketty and peli.vaikea():  # korjaus: ennakko lyhenee sitä enemmän, mitä pienempi siirto uuteen sulkuun on
		var siirto := Vector2(absf(paikka(t).x - peli._suunnastus - peli.tube_s), 0.0)
		t -= maxf(0.0, KORJAUKSEN_LYHENNYS - peli.siirtolisa(siirto))
	return t


## Valitsee seuraavan sulun ennakkoajan päästä, kuitenkin ennen läpimurtorajaa.
func _valitse() -> void:
	var t := _ennakkohetki()
	while t > kello and paikka(t).y < RAJA + VARA:
		t -= 0.5
	sulku_t = t


## TJ:n ilmoitus: tehtävän alussa sulun koordinaatit, komennon jälkeen korjaus (TUKOM) viime iskemistä uuteen sulkuun.
func ilmoita() -> void:
	_valitse()
	var sr := sulku_sr()
	var sulku: Vector2 = peli.taso_piste(sr.x, sr.y)
	if kasketty or not peli.laskija:  # laskijan ensimmäinen ilmoitus: tj_puhuu
		Sfx.play("sot_radio", -8.0)
	if not kasketty:
		peli._est_s = sr.x + _arvio.x
		peli._est_r = sr.y + _arvio.y
		peli._tahystys = peli.koord_ruutuun(peli.taso_piste(peli._est_s, peli._est_r))
		peli._kohde = peli._tahystys
		_suuntaa(peli._tahystys)
		peli._korjaus = Vector2.ZERO
		peli._on_korjaus = false
		peli._taso_vaihe = peli.NEULA
		return
	peli._neula = peli.taso_piste(peli.ordered_s, peli.range_of(peli.ordered_e, peli.ordered_p), peli.ordered_ps)
	peli._vanha_neula = peli._neula
	_perusta = _iskemien_keskus() if ammuttu else peli._neula
	_suuntaa(sulku)
	peli._tahystys = peli.koord_ruutuun(sulku)
	var u: Vector2 = (sulku - peli._tj).normalized()
	var ero := sulku - _perusta
	peli._korjaus = Vector2(snappedf(ero.dot(Vector2(u.y, -u.x)) / (peli._ot_matka * peli.MIL), 10.0), snappedf(ero.dot(u), 10.0))
	peli._kohde = peli._tj_siirto(peli._vanha_neula, peli._korjaus.x, peli._korjaus.y)
	peli._on_korjaus = true
	peli._ympyra = snappedf(peli.kartta_suunta(peli._vanha_neula - peli._tj), 100.0)
	peli._taso_vaihe = peli.YMPYRA


func _suuntaa(kohde: Vector2) -> void:
	var v: Vector2 = kohde - peli._tj
	peli._tahystyssuunta = fposmod(snappedf(peli.kartta_suunta(v), 10.0), 6000.0)
	peli._ot_matka = snappedf(v.length(), 10.0)


func _iskemien_keskus() -> Vector2:
	var keski := Vector2.ZERO
	for sr: Array in peli._series:
		var at: Vector3 = sr[0]
		keski += peli.taso_piste(peli.BASE_S + atan2(at.x, -at.z) / peli.MIL, Vector2(at.x, at.z).length())
	return keski / maxf(1.0, peli._series.size())


## Komento alkaa: ryhmä järjestyy uudelleen, TJ korjaa, jos tehtävässä on jo käsketty, ja sekuntikello lähtee nollasta.
func komento_alkaa() -> void:
	jarjesta()
	_pelaaja_valmis = false
	myohassa = 0.0
	_alku = kello
	if kasketty:
		ilmoita()


## Komento annettu: laskijan osuus on valmis.
func komento_annettu() -> void:
	kasketty = true
	ammuttu = false
	if peli.laskija:
		pelaaja_valmis()


## Laskijan komento tai suuntaajan VALMIS: sekuntikello pysähtyy, ja loppu on miehistön vakioaikaa.
func pelaaja_valmis() -> void:
	_pelaajan_aika = kello - _alku
	myohassa = maxf(0.0, _pelaajan_aika - aikaraja())
	_pelaaja_valmis = true
	_miehisto = _miehiston_aika()
	if myohassa > 0.0:
		_myohastyi = true
		_lisa = minf(30.0, _lisa + LISAAIKA)


## Laukaus lähtee heti: ryhmä on siinä, missä sen kuuluu tällä pelaajan ajalla olla.
func laukaisu() -> void:
	kello = lahtoaika() + myohassa + (peli.PAASTO - 0.1 if peli._tm.hj() else 0.0)
	_liikuta(1000.0, false)
	ammuttu = true
	osumat.clear()


func askel(delta: float) -> void:
	if not peli.phase in ["havainto_info", "kasky", "suuntaus", "ammunta", "cutscene", "havainto"] or peli.target_i >= peli.TARGETS.size():
		return
	var kay: bool = peli.phase in ["kasky", "suuntaus", "ammunta"]
	var kelaa: bool = _pelaaja_valmis and peli.phase != "ammunta"
	if kelaa:  # miehistön vakioaika: kello lähtöhetkeen tasaisesti, kesti komennon sanominen kuinka kauan tahansa
		var maali := lahtoaika() + myohassa
		kello += maxf(0.0, maali - kello) * minf(1.0, delta / maxf(delta, _miehisto))
		_miehisto -= delta
	elif kay:
		kello += delta
	if kello > 0.0:
		_liikuta(delta * (5.0 if kelaa else 1.0), kay and fmod(kello, JAKSO) < float(SYOKSY[peli.vaikeusluokka()]))
	if not (peli.phase in ["kasky", "suuntaus"] or peli._tm.odottaa()):
		return
	if etaisyys() <= RAJA:
		paata("läpimurto")


## Elossa olevat kahteen harvaan riviin tien molemmin puolin; harvennut ryhmä tiivistyy tien viereen.
func jarjesta() -> void:
	var elossa: Array = []
	var ryhma: Array = peli._jokot[peli.target_i]
	for i in ryhma.size():
		if not ryhma[i][1]:
			elossa.append(i)
	_paikat.resize(ryhma.size())
	var riviin := ceili(elossa.size() / 2.0)
	for j in elossa.size():
		var x: float = (j % riviin - (riviin - 1) * 0.5) * 5.5 + (j / riviin) * 2.5
		var puoli := signf(x) if x != 0.0 else 1.0
		_paikat[elossa[j]] = Vector2(puoli * (TIEVARA + absf(x) * 0.7), 5.0 - (j / riviin) * 10.0 + sin(j * 2.4) * 1.2)


func _liikuta(delta: float, juoksee: bool) -> void:
	var ryhma: Array = peli._jokot[peli.target_i]
	var juuri: Node3D = peli._maalijuuri(peli.target_i)
	if _lahto.is_empty():
		for jk: Array in ryhma:
			_lahto.append((jk[0] as Node3D).position)
	var sr := paikka(kello)
	var eteen: Vector3 = -peli._dir(sr.x)  # kohti heitintä
	var oikea := eteen.cross(Vector3.UP)
	_aja_vaunut(delta)
	var irti := smoothstep(0.0, 6.0, kello)  # haudasta ryhmän muotoon
	for i in ryhma.size():
		var n: Node3D = ryhma[i][0]
		var keho := n.get_child(0) as MeshInstance3D
		if ryhma[i][1]:
			continue
		var p: Vector2 = _paikat[i]
		var w: Vector3 = peli._dir(sr.x) * sr.y + oikea * p.x + eteen * p.y
		var l := juuri.to_local(w)
		var kohde := (_lahto[i] as Vector3).lerp(l, irti)
		var nyt := n.position.move_toward(Vector3(kohde.x, n.position.y, kohde.z), delta * JUOKSU * 1.6)
		w = _kierra(juuri.to_global(nyt))
		nyt = juuri.to_local(w)
		nyt.y = n.position.y
		var kohouma := 0.0
		if irti >= 1.0 and Vector2(nyt.x, nyt.z).length() < Korpi.SADE:
			kohouma = maxf(0.0, Korpi.kohouma(Vector2(nyt.x, nyt.z)))
		nyt.y = move_toward(n.position.y, float(peli._h(w.x, w.z)) - juuri.position.y + kohouma, delta * 6.0)
		n.position = nyt
		n.rotation.y = lerp_angle(n.rotation.y, atan2((juuri.global_basis.inverse() * eteen).x,
			(juuri.global_basis.inverse() * eteen).z), minf(1.0, delta * 6.0))
		Vihollinen.aseta(keho, "juoksee" if juoksee else "maassa", kello + i * 0.13)


## Kranaattien lentoa kelattiin: ryhmä etenee saman ajan.
func kelaa(s: float) -> void:
	kello += s
	_liikuta(1000.0, false)


func iskema(at: Vector3) -> void:
	var sr := paikka(kello)
	var c: Vector3 = peli._dir(sr.x) * sr.y
	osumat.append(Vector2(at.x - c.x, at.z - c.z).length())


## Virheetön suoritus pysäyttää hyökkäyksen, vaikka hajonta olisi säästänyt osan ryhmästä: yksikään sulku ei ole
## myöhästynyt, viimeisin osui ryhmään, eikä seuraavalle ole enää täyttä ennakkoa tai kranaatteja.
func _virheeton_loppu() -> bool:
	if _myohastyi or osumat.is_empty() or float(osumat.min()) > peli.HIT_R:
		return false
	return peli.kranaatteja_jaljella() == 0 or paikka(_ennakkohetki()).y < RAJA + VARA


## Iskemien jälkeen: torjuttu, läpimurto, ammukset loppu tai seuraava korjaus.
func iskemien_jalkeen() -> void:
	sulut.append([myohassa, float(osumat.min()) if not osumat.is_empty() else INF])
	if not osumat.is_empty() and float(osumat.min()) <= peli.HIT_R:
		peli._hit = true
	if kaatuneita() >= _tarvitaan() or _virheeton_loppu():
		paata("torjuttu")
	elif etaisyys() <= RAJA:
		paata("läpimurto")
	elif peli.kranaatteja_jaljella() == 0:
		paata("ammukset loppu")
	else:
		peli._after(1.0, func() -> void:
			if peli.phase == "havainto" and not peli._done:
				peli._cmd_new = false
				peli._begin_command())


func paata(miten: String) -> void:
	loppu = miten
	peli.phase = "havainto"
	_pelaaja_valmis = false
	peli._valmis = false
	peli._fire_wanted = false
	peli._laying = false
	peli._queue.clear()
	peli._queue_tail.clear()
	peli._pending = []
	peli._note_t = 0.0
	peli._set_cam("wide")
	peli._say("valvoja" if peli.role == "johtaja" else "johtaja", "TULI SEIS!", 2.5)
	peli._narrate({"torjuttu": "Hyökkäys torjuttu.", "läpimurto": "Vihollinen pääsi läpi esteestä.",
		"ammukset loppu": "Kranaatit loppuivat, este ei pitänyt."}[miten], 3.0)
	peli._after(3.0, func() -> void:
		for jk: Array in peli._jokot[peli.target_i]:
			if not jk[1]:
				(jk[0] as Node3D).visible = false
		for v: Array in _vaunut:  # ehjät ajoneuvot perääntyvät ryhmän mukana
			if not v[0].rikki:
				(v[0].n as Node3D).visible = false
		peli._end_target(miten != "torjuttu"))


## Laskijan pisteet: torjuttu 70–100 sen mukaan, kuinka kaukana hyökkäys pysähtyi, muuten kaatuneiden osuus.
func pisteet() -> float:
	if loppu == "torjuttu":
		return 70.0 + 30.0 * clampf((etaisyys() - RAJA) / 150.0, 0.0, 1.0)
	return 60.0 * clampf(float(kaatuneita()) / _tarvitaan(), 0.0, 1.0)
