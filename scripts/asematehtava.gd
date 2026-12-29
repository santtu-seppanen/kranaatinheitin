extends RefCounted
## Asemaanmeno (alkuvalinnan kolmas taso): pelaaja tekee itse oman roolinsa osan asemaanajosta, NPC:t tekevät muun
## kuten asemaanajo.gd:ssä. Aikajana pysähtyy porttiin (portti), kunnes pelaajan vaihe on tehty.
##   johtaja:   käsisuuntakehä perussuuntaan, sitten kiinnityspisteseiväs hiusristikkoon
##   suuntaaja: tuki apusuuntaajalle, suuntain peruslukemiin, suuntain heittimeen
##   apusuuntaaja: vastin panostajan osoittamaan kohtaan, tuki vastaan suuntaajalta
##   laskija:   tason ruutunumerot, heittimen paikka, perussuunta
## Väärää suoritusta ei hyväksytä: vaihe jää päälle ja kertoo, mikä on pielessä. Mitään lukemaa ei lasketa puolesta.

const MG := preload("res://scripts/mg_draw.gd")
const MIL := TAU / 6000.0

const KEHA := "keha"
const SEIVAS := "seivas"
const TUKI := "tuki"
const SUUNTAIN := "suuntain"
const KIINNITYS := "kiinnitys"
const RUUDUT := "ruudut"
const PAIKKA := "paikka"
const PERUS := "perus"
const VASTIN := "vastin"
const VASTAANOTTO := "vastaanotto"
const VAIHEET := {"johtaja": [KEHA, SEIVAS], "suuntaaja": [TUKI, SUUNTAIN, KIINNITYS], "apusuuntaaja": [VASTIN, VASTAANOTTO],
	"laskija": [RUUDUT, PAIKKA, PERUS]}

const KEHA_TARKKUUS := 10.0  # piirua
const SEIVAS_TARKKUUS := 3.0  # piirua
const PAIKKA_TARKKUUS := 10.0  # m
const PERUS_TARKKUUS := 10.0  # piirua
const KAVELY := 1.6  # pelaajan kävely (m/s)
const LUOVUTUS := 0.9  # näin lähelle apusuuntaajaa (m)

var peli: Node
var rooli := ""
var virhe := ""  # viimeisimmän hylätyn suorituksen syy
var _i := 0
var _t := 0.0  # asemaanajon aika

var paikka := Vector3(-0.6, 0, 7.0)  # suuntaaja ja apusuuntaaja: pelaajan hahmon paikka
var vauhti := Vector3.ZERO
var keha := 0.0  # suuntakehän lukema (piirua kartalla)
var seivas := 0.0  # seipään sivupoikkeama suunnasta (piirua, + oikealle)
var sivu := 0.0  # suuntaimen rummut
var koro := 0.0
var ruutu_i := 0  # tason ruudun lounaiskulma satoina metreinä (itä, pohjoinen)
var ruutu_p := 0
var _kentta := 0
var piste := Vector2.ZERO  # merkintä tasolla (m ruudun lounaiskulmasta)
var viiva := 0.0  # piirrettävän perussuunnan suunta (piirua)
var _ruutu := Rect2()  # piirretty karttaruutu (hiiri)


func _init(game: Node, r: String) -> void:
	peli = game
	rooli = r
	if rooli == "apusuuntaaja":
		paikka = peli.Asemaanajo.REITIT[rooli][0][1][0]
	var rng: RandomNumberGenerator = peli.rng
	keha = peli.PERUSSUUNTA + (1.0 if rng.randf() < 0.5 else -1.0) * snappedf(rng.randf_range(250.0, 600.0), 10.0)
	seivas = (1.0 if rng.randf() < 0.5 else -1.0) * roundf(rng.randf_range(40.0, 80.0))
	sivu = peli.BASE_S + (1.0 if rng.randf() < 0.5 else -1.0) * roundf(rng.randf_range(60.0, 300.0))
	koro = peli.PERUSKORO + (1.0 if rng.randf() < 0.5 else -1.0) * snappedf(rng.randf_range(40.0, 200.0), 10.0)
	var oikea := _ruutu_oikea()
	ruutu_i = oikea.x - rng.randi_range(2, 6)
	ruutu_p = oikea.y + rng.randi_range(2, 6)
	piste = Vector2(20.0, 80.0)
	viiva = peli.PERUSSUUNTA + 1200.0


func vaihe() -> String:
	return String(VAIHEET[rooli][_i]) if _i < VAIHEET[rooli].size() else ""


func valmis_kaikki() -> bool:
	return vaihe() == ""


## Aikajanan hetki, jota pidemmälle asemaanajo ei etene ennen kuin vaihe on tehty.
func portti() -> float:
	match vaihe():
		KEHA, SEIVAS:
			return float(peli.Asemaanajo.SEIVASISKUT[0]) - 0.3  # seivästä ei isketä ennen kuin se on suunnassa
		TUKI, SUUNTAIN:
			return float(peli.Asemaanajo.OSAT.tuki[2]) - 0.1  # tuki on vielä suuntaajalla
		VASTIN:
			return float(peli.Asemaanajo.OSAT.vastin[2]) - 0.1  # vastin on vielä käsissä
		VASTAANOTTO:
			return float(peli.Asemaanajo.OSAT.tuki[2]) - 0.1
	return INF


## Onko pelaajan vuoro (muuten NPC:t ovat vasta tulossa siihen kohtaan).
func odottaa() -> bool:
	match vaihe():
		KEHA, SEIVAS:
			return _t >= portti()
		TUKI:
			return _t >= float(peli.Asemaanajo.OSAT.tuki[1])
		SUUNTAIN:
			return true
		VASTIN:
			return _t >= float(peli.Asemaanajo.OSAT.vastin[1])
		VASTAANOTTO:
			return _t >= portti()
		KIINNITYS:
			return _t >= float(peli._asema.kesto())  # muut valmiina: putki on kiinni
		"":
			return false
	return true


func ohjaa_hahmoa(r: String) -> bool:
	if r != rooli:
		return false
	if rooli == "apusuuntaaja":
		return _t >= float(peli.Asemaanajo.OSAT.vastin[1])
	return rooli == "suuntaaja" and _t >= float(peli.Asemaanajo.OSAT.tuki[1])


func _kavelee() -> bool:
	return vaihe() in [TUKI, KIINNITYS, VASTIN] and odottaa() or vaihe() == VASTAANOTTO  # suuntaajaa vastaan jo ennalta


## Näppäimet (peli._process kutsuu, kun ei olla automaattitilassa).
func ohjaa(delta: float) -> void:
	vauhti = Vector3.ZERO
	if not odottaa() and not _kavelee():
		return
	var nopea := Input.is_action_pressed("sprint")
	var lr := Input.get_axis("left", "right")
	var yl := Input.get_axis("back", "forward")
	match vaihe():
		KEHA:
			keha = fposmod(keha + lr * (400.0 if nopea else 60.0) * delta, 6000.0)
		SEIVAS:
			seivas = clampf(seivas + lr * (60.0 if nopea else 8.0) * delta, -100.0, 100.0)
		TUKI, KIINNITYS, VASTIN, VASTAANOTTO:
			vauhti = Vector3(lr, 0, -yl).limit_length() * KAVELY * (1.8 if nopea else 1.0)
			paikka += vauhti * delta
			paikka = Vector3(clampf(paikka.x, -4.0, 4.0), 0, clampf(paikka.z, -3.0, 8.0))
		SUUNTAIN:
			sivu = clampf(sivu + lr * (200.0 if nopea else 20.0) * delta, 2500.0, 3499.0)
			koro = clampf(koro + yl * (200.0 if nopea else 20.0) * delta, peli.E_MIN, peli.E_MAX)
		RUUDUT:  # ←→ kenttä, ↑↓ numero
			if Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right"):
				_kentta = 1 - _kentta
			var d := int(Input.is_action_just_pressed("forward")) - int(Input.is_action_just_pressed("back"))
			if _kentta == 0:
				ruutu_i += d
			else:
				ruutu_p += d
		PAIKKA:
			piste = (piste + Vector2(lr, yl) * (40.0 if nopea else 8.0) * delta).clamp(Vector2.ZERO, Vector2(100, 100))
		PERUS:
			viiva = fposmod(viiva + lr * (600.0 if nopea else 60.0) * delta, 6000.0)
	if Input.is_action_just_pressed("interact"):
		vahvista()


## Kartan napautus tai hiiri: merkinnän paikka tai perussuunnan suunta.
func hiiri(p: Vector2) -> void:
	if not odottaa() or not _ruutu.has_point(p):
		return
	if vaihe() == PAIKKA:
		piste = Vector2((p.x - _ruutu.position.x) / _ruutu.size.x, (_ruutu.end.y - p.y) / _ruutu.size.y) * 100.0
	elif vaihe() == PERUS:
		var v := p - _ruutu.get_center()
		viiva = fposmod(atan2(v.x, -v.y) / MIL, 6000.0)


## Tarkistaa vaiheen. Palauttaa true, jos hyväksyttiin ja siirryttiin eteenpäin.
func vahvista() -> bool:
	if not odottaa():
		return false
	virhe = _syy()
	if virhe != "":
		Sfx.play("sot_naksu", -8.0, 0.6)
		return false
	Sfx.play("sot_naksu", -8.0, 1.2)
	if vaihe() == KIINNITYS:
		(peli._parts["suuntain"] as Node3D).visible = true
		Sfx.play("as_salpa", -10.0, 1.1)
	_i += 1
	return true


func _syy() -> String:
	match vaihe():
		KEHA:
			if absf(wrapf(keha - peli.PERUSSUUNTA, -3000.0, 3000.0)) > KEHA_TARKKUUS:
				return "Suuntakehä ei ole perussuunnassa: lue lukema asteikolta."
		SEIVAS:
			if absf(seivas) > SEIVAS_TARKKUUS:
				return "Seiväs on hiusristikon %s puolella." % ("oikealla" if seivas > 0.0 else "vasemmalla")
		TUKI:
			if paikka.distance_to(_apu()) > LUOVUTUS:
				return "Vie tuki apusuuntaajan luo."
		SUUNTAIN:
			if absf(sivu - peli.BASE_S) >= 1.0:
				return "Sivu ei ole peruslukemassa %s." % peli.suunta_text(peli.BASE_S)
			if absf(koro - peli.PERUSKORO) >= 5.0:
				return "Koro ei ole peruslukemassa %d." % int(peli.PERUSKORO)
		VASTIN:
			if paikka.distance_to(_vastimen_paikka()) > 0.6:
				return "Vie vastin panostajan osoittamaan kohtaan."
		VASTAANOTTO:
			if paikka.distance_to((peli._people["suuntaaja"] as Node3D).position) > LUOVUTUS:
				return "Mene suuntaajan luo ottamaan tuki vastaan."
		KIINNITYS:
			if paikka.distance_to(_kiinnityspaikka()) > 0.6:
				return "Mene heittimen vasemmalle puolelle suuntaimen kiinnityskohtaan."
		RUUDUT:
			var o := _ruutu_oikea()
			if ruutu_i != o.x:
				return "Idän numero ei vastaa heittimen koordinaattia."
			if ruutu_p != o.y:
				return "Pohjoisen numero ei vastaa heittimen koordinaattia."
		PAIKKA:
			if piste.distance_to(_paikka_oikea()) > PAIKKA_TARKKUUS:
				return "Merkintä ei ole heittimen koordinaatissa."
		PERUS:
			if absf(wrapf(viiva - peli.PERUSSUUNTA, -3000.0, 3000.0)) > PERUS_TARKKUUS:
				return "Viiva ei ole perussuunnassa."
	return ""


## Oikea suoritus valmiiksi (testit): vahvistus tehdään silti kuten pelaaja.
func ratkaise() -> void:
	match vaihe():
		KEHA:
			keha = peli.PERUSSUUNTA
		SEIVAS:
			seivas = 0.0
		TUKI:
			paikka = _apu() + Vector3(0, 0, 0.5)
		SUUNTAIN:
			sivu = peli.BASE_S
			koro = peli.PERUSKORO
		KIINNITYS:
			paikka = _kiinnityspaikka()
		VASTIN:
			paikka = _vastimen_paikka()
		VASTAANOTTO:
			paikka = (peli._people["suuntaaja"] as Node3D).position + Vector3(0.6, 0, 0)
		RUUDUT:
			ruutu_i = _ruutu_oikea().x
			ruutu_p = _ruutu_oikea().y
		PAIKKA:
			piste = _paikka_oikea()
		PERUS:
			viiva = peli.PERUSSUUNTA


func _apu() -> Vector3:
	return (peli._people["apusuuntaaja"] as Node3D).position


## Apusuuntaajan ensimmäisen reittiosuuden loppu: siihen vastin lasketaan.
func _vastimen_paikka() -> Vector3:
	return peli.Asemaanajo.REITIT["apusuuntaaja"][0][1][-1][1]


func _kiinnityspaikka() -> Vector3:
	return peli.SPOTS["suuntaaja"][0]


func _ruutu_oikea() -> Vector2i:
	return Vector2i(floori(peli.HEITIN_KOORD.x / 100.0), floori(peli.HEITIN_KOORD.y / 100.0))


func _paikka_oikea() -> Vector2:
	var o: Vector2 = peli.HEITIN_KOORD
	return Vector2(fposmod(o.x, 100.0), fposmod(o.y, 100.0))


## Asemaanajo kutsuu asetettuaan hahmot ja kameran: pelaajan vaiheen näkymä niiden päälle.
func paivita(t: float) -> void:
	_t = t
	if odottaa():
		peli._note_t = 0.0  # muiden vaiheiden selostus ei peitä omaa ohjetta
	var johtaja: Node3D = peli._people["johtaja"]
	if rooli == "johtaja":
		var tahtaa := vaihe() in [KEHA, SEIVAS] and odottaa()
		johtaja.visible = not tahtaa  # suuntakehän läpi: seivästä pitelevä ei peitä kuvaa
		if not tahtaa:
			return
		var silma := Vector3(0, 1.55, 0.5)
		var alku: Vector3 = (peli._laatta as Node3D).position
		var suunta := atan2(-(alku.x - silma.x), -(alku.z - silma.z))  # kameran yaw seipään lopulliseen paikkaan
		var d := Vector2(alku.x - silma.x, alku.z - silma.z).length()
		var keppi := (peli._laatta as Node3D).get_node("seivas") as Node3D
		var a := suunta - seivas * MIL
		var juuri := Vector3(silma.x - sin(a) * d, 0, silma.z - cos(a) * d)
		keppi.global_position = (peli._stage as Node3D).to_global(juuri) - (peli._laatta as Node3D).global_basis * Vector3(0, 0, peli.Asemaanajo.SEIVAS_Z)
		var katse := suunta - wrapf(keha - peli.PERUSSUUNTA, -3000.0, 3000.0) * MIL
		peli._cam_eye = silma
		peli._cam_look = silma + Vector3(-sin(katse), -0.75 / d, -cos(katse)) * d
		peli._cam_fov = 9.0
	elif rooli == "suuntaaja" and odottaa() or rooli == "apusuuntaaja" and not valmis_kaikki() and ohjaa_hahmoa(rooli):
		peli._cam_eye = paikka + Vector3(1.8, 2.8, 3.4)
		peli._cam_look = paikka + Vector3(-0.2, 0.7, -0.8)
		peli._cam_fov = 52.0


func ohje() -> String:
	if not odottaa():
		return ""
	match vaihe():
		KEHA:
			return "Käännä käsisuuntakehä perussuuntaan %s (←→, Shift nopea). Vahvista Enterillä." % peli.suunta_text(peli.PERUSSUUNTA)
		SEIVAS:
			return "Ohjaa kiinnityspisteseiväs hiusristikkoon (←→, Shift nopea). Enter: seiväs maahan."
		TUKI:
			return "Vie tuki apusuuntaajalle (nuolet, Shift juoksu). Enter: anna tuki."
		SUUNTAIN:
			return "Valmistele suuntain peruslukemiin: sivu %s (←→), koro %d (↑↓). Enter: valmis." % [peli.suunta_text(peli.BASE_S), int(peli.PERUSKORO)]
		KIINNITYS:
			return "Kiinnitä suuntain: mene heittimen vasemmalle puolelle (nuolet) ja paina Enter."
		RUUDUT:
			return "Numeroi tason ruutu. Heitin: %s. Lounaiskulman sadat metrit: ←→ kenttä, ↑↓ numero, Enter." % peli.koord_teksti(Vector2.ZERO)
		PAIKKA:
			return "Merkitse heittimen paikka %s (nuolet tai napautus, Shift nopea). Enter: merkitse." % peli.koord_teksti(Vector2.ZERO)
		VASTIN:
			return "Vie vastin panostajan osoittamaan kohtaan (nuolet, Shift juoksu). Enter: laske vastin."
		VASTAANOTTO:
			return "Ota tuki vastaan: mene suuntaajan luo (nuolet) ja paina Enter."
		PERUS:
			return "Piirrä perussuunta %s heittimeltä (←→ tai napautus, Shift nopea). Enter: piirrä." % peli.suunta_text(peli.PERUSSUUNTA)
	return ""


func piirra(v: Control, s: Vector2, k: float) -> void:
	if not odottaa():
		return
	var font := ThemeDB.fallback_font
	match vaihe():
		KEHA, SEIVAS:
			_piirra_keha(v, s, k, font)
		SUUNTAIN:
			_piirra_rummut(v, s, k, font)
		RUUDUT, PAIKKA, PERUS:
			_piirra_taso(v, s, k, font)
	var w := minf(760 * k, s.x - 40 * k)
	var rivit: PackedStringArray = PackedStringArray(peli._wrap_lines(ohje(), w - 30 * k, int(18 * k)))
	if virhe != "":
		rivit.append_array(PackedStringArray(peli._wrap_lines(virhe, w - 30 * k, int(18 * k))))
	var r := Rect2(s.x * 0.5 - w * 0.5, 14 * k, w, (18 + rivit.size() * 24) * k)
	MG.box(v, r, Color(0.07, 0.09, 0.07, 0.92), 0, int(5 * k), Color(1.0, 0.85, 0.35), 2)
	var virheesta: int = rivit.size() - (peli._wrap_lines(virhe, w - 30 * k, int(18 * k)).size() if virhe != "" else 0)
	for i in rivit.size():
		v.draw_string(font, r.position + Vector2(15, 28 + i * 24) * k, rivit[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k),
			Color(1.0, 0.55, 0.45) if i >= virheesta else Color(0.95, 0.93, 0.85))


## Käsisuuntakehä: hiusristikko ja alla lukema-asteikko (100 piirun numerot, 20 piirun jaotus).
func _piirra_keha(v: Control, s: Vector2, k: float, font: Font) -> void:
	var c := s * 0.5
	var musta := Color(0.05, 0.05, 0.05, 0.95)
	v.draw_line(c + Vector2(0, -150 * k), c + Vector2(0, 150 * k), musta, 1.5 * k)
	v.draw_line(c + Vector2(-90 * k, 40 * k), c + Vector2(90 * k, 40 * k), musta, 1.5 * k)
	v.draw_arc(c, 250 * k, 0, TAU, 96, musta, 10 * k)
	if vaihe() != KEHA:
		return
	var r := Rect2(c.x - 210 * k, c.y + 165 * k, 420 * k, 58 * k)
	v.draw_rect(r, Color(0.93, 0.91, 0.82))
	var ppm := r.size.x / 260.0  # pikseliä piirua kohti
	var alku := ceili((keha - 130.0) / 20.0) * 20
	for x in range(alku, alku + 261, 20):
		var px := c.x + (x - keha) * ppm
		if px < r.position.x + 2 or px > r.end.x - 2:
			continue
		var sata := posmod(x, 100) == 0
		v.draw_line(Vector2(px, r.position.y), Vector2(px, r.position.y + (22 if sata else 12) * k), musta, 2.0 if sata else 1.0)
		if sata:
			v.draw_string(font, Vector2(px - 30 * k, r.position.y + 45 * k), "%d-00" % int(posmod(x, 6000) / 100.0),
				HORIZONTAL_ALIGNMENT_CENTER, 60 * k, int(17 * k), musta)
	v.draw_line(Vector2(c.x, r.position.y - 6 * k), Vector2(c.x, r.end.y), Color(0.8, 0.1, 0.08), 2.0 * k)


func _piirra_rummut(v: Control, s: Vector2, k: float, font: Font) -> void:
	var nimet := ["SIVU", "KORO"]
	var arvot := [peli.suunta_text(sivu), "%d" % int(roundf(koro))]
	for i in 2:
		var r := Rect2(s.x * 0.5 + (i * 200 - 190) * k, s.y - 180 * k, 180 * k, 100 * k)
		MG.box(v, r, Color(0.13, 0.16, 0.11, 0.95), 0, int(5 * k), Color(0.42, 0.46, 0.33), 2)
		v.draw_string(font, r.position + Vector2(0, 28 * k), nimet[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(18 * k), Color(0.8, 0.82, 0.7))
		v.draw_string(font, r.position + Vector2(0, 76 * k), arvot[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(38 * k), Color(1.0, 0.95, 0.75))


## Tuliasemataso: 100 m:n ruutu 10 m:n jaotuksella, reunalla piirukehä perussuunnan piirtämiseen.
func _piirra_taso(v: Control, s: Vector2, k: float, font: Font) -> void:
	v.draw_rect(Rect2(Vector2.ZERO, s), Color(0.12, 0.13, 0.1, 0.94))
	var koko := minf(s.y - 220 * k, s.x - 80 * k)
	var r := Rect2(s.x * 0.5 - koko * 0.5, 130 * k, koko, koko)
	_ruutu = r
	var muste := Color(0.12, 0.12, 0.1)
	v.draw_rect(r.grow_individual(100 * k, 40 * k, 40 * k, 40 * k), Color(0.91, 0.89, 0.8))  # paperi, vasemmalla tila numeroille
	for i in 11:
		var x := r.position.x + i * koko / 10.0
		var y := r.end.y - i * koko / 10.0
		var vari := Color(muste, 0.8 if i % 10 == 0 else 0.3 if i == 5 else 0.15)
		v.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), vari, 1.0)
		v.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), vari, 1.0)
		if vaihe() == PAIKKA and i % 2 == 0:
			v.draw_string(font, Vector2(x - 20 * k, r.end.y + 18 * k), "%d" % (i % 10), HORIZONTAL_ALIGNMENT_CENTER, 40 * k, int(14 * k), muste)
			v.draw_string(font, Vector2(r.position.x - 24 * k, y + 5 * k), "%d" % (i % 10), HORIZONTAL_ALIGNMENT_CENTER, 20 * k, int(14 * k), muste)
	var nimet := [str(ruutu_i), str(ruutu_p)]
	var paikat := [Vector2(r.position.x - 34 * k, r.end.y + 36 * k), Vector2(r.position.x - 90 * k, r.end.y - 14 * k)]
	for i in 2:
		var valittu := vaihe() == RUUDUT and _kentta == i
		var teksti := ("I %s" if i == 0 else "P %s") % nimet[i]
		if valittu:
			v.draw_rect(Rect2(paikat[i] - Vector2(6, 20) * k, Vector2(64, 28) * k), Color(1.0, 0.85, 0.35))
		v.draw_string(font, paikat[i], teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), muste)
	if vaihe() == PAIKKA:
		var p := Vector2(r.position.x + piste.x / 100.0 * koko, r.end.y - piste.y / 100.0 * koko)
		v.draw_arc(p, 9 * k, 0, TAU, 32, Color(0.75, 0.1, 0.08), 2.0 * k)
		v.draw_circle(p, 2.0 * k, Color(0.75, 0.1, 0.08))
	elif vaihe() == PERUS:
		var c := r.get_center()
		var sade := koko * 0.42
		v.draw_arc(c, sade, 0, TAU, 120, muste, 1.5 * k)
		for x in range(0, 6000, 100):
			var u := Vector2(sin(x * MIL), -cos(x * MIL))
			v.draw_line(c + u * sade, c + u * (sade - (12 if x % 500 == 0 else 6) * k), muste, 1.0)
			if x % 500 == 0:
				v.draw_string(font, c + u * (sade - 30 * k) + Vector2(-25, 5) * k, "%d-00" % (x / 100),
					HORIZONTAL_ALIGNMENT_CENTER, 50 * k, int(14 * k), muste)
		v.draw_line(c, c + Vector2(sin(viiva * MIL), -cos(viiva * MIL)) * sade, Color(0.1, 0.2, 0.7), 2.0 * k)
		v.draw_circle(c, 5 * k, Color(0.75, 0.1, 0.08))
