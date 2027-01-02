extends Node
## Kiikarin testi: `godot --headless ./ -- --kiikaritesti`. Nuolet kääntävät kiikaria mutta eivät pöytäkirjaa, vaikean tason
## lukemat pitävät paikkansa, vihjeen arvoilla osuu maaliin ja usean kranaatin sarja hajautuu.

const G := preload("res://scripts/kranaatinheitin_game.gd")

var main: Node
var vikoja := 0


func _ready() -> void:
	_aja()


func _ok(ehto: bool, t: String) -> void:
	if ehto:
		print("OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _paina(a: String, alas: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = alas
	Input.parse_input_event(e)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _aja() -> void:
	await _odota(1.0)
	var peli: Node = main.get("game")
	peli.set("auto", true)
	peli.set("hajonta", 0.0)  # tarkat vertailut ilman satunnaishajontaa (hajonta testataan erikseen)
	peli.set("role", "johtaja")
	peli.set("taso", "vaikea")
	peli.set("tulimuoto_pakotus", ["normaali", "normaali", "normaali"])  # testi ei riipu arvonnasta
	for menetelma: String in ["suora", "koord"]:
		peli.set("menetelma", menetelma)
		for ti in G.TARGETS.size():
			peli.set("target_i", ti)
			peli.call("_start_target")
			_vihje_osuu(peli, ti)
			_lukemat(peli, ti)
	_koordinaatit(peli)
	_perussuunnat(peli)
	_korjaukset(peli)
	_joukkue(peli)
	_komppania(peli)
	await _narulaukaus(peli)
	_hajonta(peli)
	_taulukko(peli)
	_saa(peli)
	peli.set("menetelma", "suora")
	await _kaanto(peli)
	print("TESTI %s: vikoja %d" % ["HYLÄTTY" if vikoja > 0 else "OK", vikoja])
	get_tree().quit(1 if vikoja > 0 else 0)


## Laukaus annetuilla arvoilla; palauttaa iskemän paikan.
func _ammu(peli: Node, arvot: Vector2) -> Vector3:
	peli.set("tube_s", arvot.x)
	peli.set("tube_e", arvot.y)
	peli.set("tilt", 0.0)
	peli.call("_shoot")
	return (peli.get("_series") as Array)[-1][0]


func _vihje_osuu(peli: Node, ti: int) -> void:
	var m: Dictionary = G.TARGETS[ti]
	peli.set("val_p", int(m.p))
	peli.set("_shots", 1)  # ensimmäisen laukauksen satunnaishajonta pois
	peli.set("_rounds", 1)
	peli.set("ordered_p", int(m.p))
	peli.set("ordered_s", 3000.0)
	peli.set("ordered_e", 500.0)
	var a: Vector2 = peli.call("oikeat_arvot", int(m.p))
	var teksti: String = peli.call("vihje_teksti")
	_ok("(%s)" % G.suunta_text(a.x) in teksti and "%+d" % int(a.x - 3000.0) in teksti and "%+d" % int(a.y - 500.0) in teksti, teksti)
	var ohi := _ammu(peli, a).distance_to(G.ground_at(m.s, m.r))
	_ok(ohi < 5.0, "maali %d: vihjeen arvoilla %.1f m maalista" % [ti + 1, ohi])
	peli.set("val_p", 5)
	_ok("panos 5 ei sovi" in String(peli.call("vihje_teksti")), "väärästä panoksesta vihje")
	peli.set("val_p", int(m.p))


## Iskemä 60 piirua oikealla ja 40 m pitkä (tähystäjästä katsottuna): iskemän etäisyys näkyy vasta ristikon ollessa
## kohdalla, samoin maalin TJ:n näkymässä. Suorasuuntauksessa maalin etäisyys näkyy aina.
func _lukemat(peli: Node, ti: int) -> void:
	var m: Dictionary = G.TARGETS[ti]
	var silma: Vector3 = peli.call("_kiikari_silma")
	var d := G.ground_at(m.s, m.r) - silma
	d.y = 0.0
	var at := silma + d.normalized().rotated(Vector3.UP, -60.0 * G.MIL) * (d.length() + 40.0)
	peli.set("_series", [[at, at, true, true, G.OMA_RYHMA]])
	peli.set("_kiikari_sivu", 0.0)
	var l: Dictionary = peli.call("kiikari_lukemat")
	_ok(absf(l.maali - d.length()) <= 2.5 and l.iskema < 0.0 and l.sivu == 0.0 and l.mitattu == l.maali, "ristikko maalissa: %s" % l)
	peli.set("_kiikari_sivu", 60.0)
	l = peli.call("kiikari_lukemat")
	var maali_ok: bool = absf(l.maali - d.length()) <= 2.5 if peli.get("menetelma") == "suora" else l.maali < 0.0
	_ok(maali_ok and absf(l.iskema - d.length() - 40.0) <= 2.5 and l.sivu == -60.0
		and l.mitattu == (l.maali if peli.get("menetelma") == "suora" else l.iskema), "ristikko iskemässä: %s" % l)


## MGRS-luku takaisin tason pisteeksi (m heittimestä).
func _koordista(t: String) -> Vector2:
	var o := t.split(" ")
	var c := Vector2(int(o[2]), int(o[3])) * 10.0
	return c + ((G.HEITIN_KOORD - c) / 100000.0).round() * 100000.0 - G.HEITIN_KOORD


## Ilmoitettu koordinaatti on täsmälleen se piste, joka tasolla on: TJ, maali ja nuolilla siirretty neula.
func _koordinaatit(peli: Node) -> void:
	peli.set("menetelma", "koord")
	for ti in G.TARGETS.size():
		peli.set("target_i", ti)
		peli.call("_start_target")
		for nimi: String in ["_tj", "_tahystys"]:
			var p: Vector2 = peli.get(nimi)
			var ero := _koordista(peli.call("koord_teksti", p)).distance_to(p)
			_ok(ero < 0.05, "maali %d: %s koordinaatti vastaa pistettä (ero %.2f m)" % [ti + 1, nimi, ero])
	var laatikko := "\n".join(peli.call("tietolaatikon_rivit"))
	_ok("35W NM 3456 1930" in laatikko and "Tähystys" in laatikko and "jäljellä 6" in laatikko, "tason tietolaatikko:\n" + laatikko)
	var n := G.koord_ruutuun(Vector2(512.3, 298.7))
	_ok(_koordista(peli.call("koord_teksti", n)).distance_to(n) < 0.05 and n.distance_to(Vector2(512.3, 298.7)) <= 7.1, "neula 10 m:n ruudulla")
	var kt: String = peli.call("koord_teksti", Vector2(9.0, 9.0))  # (34571, 19317): katkaistaan, ei pyöristetä
	_ok(kt.ends_with("3457 1931"), "koordinaatti katkaistaan 10 m:n ruutuun: " + kt)


## Kumpikin perussuunta: maalin koordinaatti on oman perussuuntansa sektorissa, sivu luetaan sen 30-00:sta, ja väärä
## perussuunta samoilla arvoilla vie iskemän perussuuntien eron (8-00) verran sivuun.
func _perussuunnat(peli: Node) -> void:
	for ps in 2:
		peli.set("ps_pakotus", [ps, ps, ps])
		for ti in G.TARGETS.size():
			var m: Dictionary = G.TARGETS[ti]
			peli.set("target_i", ti)
			peli.call("_start_target")
			_ok(int(peli.call("laskijan_ps")) == ps, "maali %d: koordinaatti perussuunnan %d sektorissa" % [ti + 1, ps + 1])
			_ok(G.TASO_ALUE.has_point(peli.get("_tj")) and G.TASO_ALUE.has_point(peli.get("_tahystys")), "maali %d: TJ ja maali tasolla" % (ti + 1))
			peli.set("laskija", true)  # neulasta viivaimelle ja komennoksi
			peli.set("_neula", peli.taso_piste(m.s, m.r))
			peli.set("_varsi", roundf(wrapf(G.kartta_suunta(peli.get("_neula")), -3000.0, 3000.0)))
			var luettu := G.ps_sivu(peli.get("_varsi"), G.suunnan_ps(peli.get("_varsi")))
			peli.set("laskija", false)
			_ok(G.suunnan_ps(peli.get("_varsi")) == ps and absf(luettu - float(m.s)) < 1.0, "maali %d: viivaimelta PS %d sivu %s" % [ti + 1, ps + 1, G.suunta_text(luettu)])
			peli.set("ordered_p", int(m.p))
			peli.set("_rounds", 1)
			var putki: float = float(peli.get("tube_s")) + float(peli.get("_suunnastus"))
			for kasketty in 2:
				peli.call("_kaanna_perussuuntaan", kasketty)
				_ok(is_equal_approx(putki, float(peli.get("tube_s")) + float(peli.get("_suunnastus"))), "perussuunta ei hypäytä putkea")
				var ohi := _ammu(peli, Vector2(m.s, G.e_for(m.r, m.p))).distance_to(G.ground_at(m.s, m.r))
				putki = float(peli.get("tube_s")) + float(peli.get("_suunnastus"))
				_ok(ohi < 1.0 if kasketty == ps else ohi > float(m.r) * 0.7, "PS %d käsketty, tehtävä PS %d: %.0f m maalista" % [kasketty + 1, ps + 1, ohi])
	_ok(peli.call("_part_text", "perus") in ["Yksi!", "Kaksi!"], "perussuunta komennossa")
	_ok(G.ORDER == ["varoitus", "ammus", "perus", "suunta", "korotus", "lataus", "laukaisu"], "tulikomennon järjestys")
	peli.set("ps_pakotus", [])
	peli.set("_flying", [])
	peli.set("_series", [])


## Sivu- ja pituuskorjaus: TJ:n komennon suunta on oikea, sen mukaan korjattu neula osuu maaliin ja havainto on sanottu
## tähystäjän suunnista (suorasuuntauksessa heittimeltä, koordinaattimenetelmässä tulenjohdolta).
func _korjaukset(peli: Node) -> void:
	peli.set("taso", "tutustuminen")  # tulenjohdon tarkka havainto
	for menetelma: String in ["suora", "koord"]:
		peli.set("menetelma", menetelma)
		for ti in G.TARGETS.size():
			peli.set("target_i", ti)
			peli.call("_start_target")
			peli.set("_tuuli", Vector3.ZERO)
			var m: Dictionary = G.TARGETS[ti]
			var tp := G.ground_at(m.s, m.r)
			var o: Vector3 = peli.call("_tahystaja")
			var u := Vector3(tp.x - o.x, 0, tp.z - o.z).normalized()
			for suunta: Vector2 in [Vector2(30, 40), Vector2(-30, -40)]:  # (oikealle, pitkäksi) metreinä
				var at := tp + u.cross(Vector3.UP) * suunta.x + u * suunta.y
				peli.set("_series", [[at, at, true, true, G.OMA_RYHMA]])
				peli.call("_tahysta")
				var t: String = peli.get("_obs_sarja")
				if menetelma == "suora":  # vain pituusvirhe, ei sivua
					_ok(t == "Iskemät 40 m %s." % ("pitkät" if suunta.y > 0.0 else "lyhyet"), "suora maali %d: %s" % [ti + 1, t])
					continue
				_ok(("30 m oikealle" if suunta.x > 0.0 else "30 m vasempaan") in t and ("40 m pitkäksi" if suunta.y > 0.0 else "40 m lyhyeksi") in t, "%s maali %d: %s" % [menetelma, ti + 1, t])
				peli.set("_hit", false)
				peli.call("_tj_korjaa")
				var k: Vector2 = peli.get("_korjaus")
				var ots: float = peli.get("_tahystyssuunta")
				var oikea_s := G.kartta_suunta(peli.taso_piste(m.s, m.r) - (peli.get("_tj") as Vector2))
				_ok(absf(wrapf(ots - oikea_s, -3000.0, 3000.0)) <= 5.0 and fmod(ots, 10.0) == 0.0, "maali %d: tähystyssuunta %s" % [ti + 1, G.suunta_text(ots)])
				_ok(signf(k.x) == -signf(suunta.x) and signf(k.y) == -signf(suunta.y), "maali %d: %s" % [ti + 1, peli.call("korjaus_teksti")])
		if menetelma != "koord":
			continue
		for ti in G.TARGETS.size():  # ilmoituksesta korjauksilla maaliin, tuulessa
			peli.set("target_i", ti)
			peli.call("_start_target")
			var m: Dictionary = G.TARGETS[ti]
			peli.set("ordered_p", int(m.p))
			peli.set("_rounds", 1)
			peli.set("_teho", false)
			var ohi := INF
			for i in 3:
				(peli.get("_series") as Array).clear()
				var a: Vector2 = peli.call("laskijan_arvot")
				peli.set("ordered_s", a.x)
				peli.set("ordered_e", a.y)
				ohi = _ammu(peli, a).distance_to(G.ground_at(m.s, m.r))
				if ohi <= G.HIT_R:
					break
				peli.set("_hit", false)
				peli.call("_tj_korjaa")
			_ok(ohi <= G.HIT_R, "maali %d: korjauksilla maaliin (%.1f m)" % [ti + 1, ohi])
			# Neula jätetty sivuun ammutuista arvoista: korjaus lähtee silti niistä, ja tyynessä yksi korjaus riittää.
			peli.call("_start_target")
			peli.set("_tuuli", Vector3.ZERO)
			peli.set("ordered_s", float(m.s) + 80.0)
			peli.set("ordered_e", roundf(G.e_for(float(m.r) - 70.0, int(m.p))))
			(peli.get("_series") as Array).clear()
			_ammu(peli, Vector2(peli.get("ordered_s"), peli.get("ordered_e")))
			peli.set("_neula", Vector2(123.0, 456.0))
			peli.set("_hit", false)
			peli.call("_tj_korjaa")
			var lahto: Vector2 = peli.taso_piste(peli.get("ordered_s"), G.range_of(peli.get("ordered_e"), int(m.p)))
			_ok((peli.get("_vanha_neula") as Vector2).distance_to(lahto) < 0.1, "maali %d: korjaus lähtee ammutuista arvoista" % (ti + 1))
			var k2: Vector2 = peli.get("_korjaus")
			var suora: Vector2 = peli.call("_tj_siirto", lahto, k2.x, 0.0) - lahto
			var ot := Vector2(sin(float(peli.get("_tahystyssuunta")) * G.MIL), cos(float(peli.get("_tahystyssuunta")) * G.MIL))
			_ok(absf(suora.dot(ot)) < 0.05, "maali %d: sivukorjaus suoraan, kohtisuoraan tähystyslinjaa vastaan" % (ti + 1))
			var uusi: Vector2 = peli.call("_arvot_pisteelle", peli.call("_tj_siirto", lahto, (peli.get("_korjaus") as Vector2).x, (peli.get("_korjaus") as Vector2).y))
			peli.set("ordered_s", uusi.x)
			peli.set("ordered_e", uusi.y)
			ohi = _ammu(peli, uusi).distance_to(G.ground_at(m.s, m.r))
			_ok(ohi <= 9.0, "maali %d: yhdellä korjauksella %.1f m maalista" % [ti + 1, ohi])
	peli.set("_flying", [])
	peli.set("_series", [])
	peli.set("taso", "vaikea")


## Joukkue: muut ryhmät ampuvat käsketyillä arvoilla (oman heittimen suuntausvirhe ei vaikuta niihin), iskemät ovat ryhmien
## paikkojen verran sivussa ja TJ:n korjaus lasketaan keskipisteestä. Aseman kuvakulmissa ryhmien paikat eivät näy.
func _joukkue(peli: Node) -> void:
	var m: Dictionary = G.TARGETS[0]
	peli.set("menetelma", "koord")
	peli.set("target_i", 0)
	peli.call("_start_target")
	peli.set("_tuuli", Vector3.ZERO)
	peli.set("_rounds", 1)
	peli.set("_teho", false)
	peli.set("ordered_p", int(m.p))
	peli.set("ordered_s", float(m.s))
	peli.set("ordered_e", G.e_for(m.r, m.p))
	peli.set("phase", "ammunta")
	(peli.get("_series") as Array).clear()
	var tp := G.ground_at(m.s, m.r)
	for nro: int in G.MUUT_RYHMAT:
		peli.call("_ryhma_ampuu", nro, peli.get("_sarja_id"))
		var sr: Array = (peli.get("_series") as Array)[-1]
		var ero: Vector3 = sr[0] - tp - G.MUUT_RYHMAT[nro]
		_ok(Vector2(ero.x, ero.z).length() < 0.5 and sr[4] == nro, "ryhmä %d ampuu käsketyillä arvoilla (ero %.2f m)" % [nro, Vector2(ero.x, ero.z).length()])
	var oma := _ammu(peli, Vector2(float(m.s) + 20.0, G.e_for(m.r, m.p)))
	_ok(absf(oma.distance_to(tp) - 20.0 * G.MIL * float(m.r)) < 1.0, "oman ryhmän suuntausvirhe vain omassa iskemässä")
	_ok((peli.call("_sarjan_keskipiste") as Vector3).distance_to(tp) < 6.0 and int(peli.call("_sarjan_iskemat")) == 3, "sarjan keskipiste maalissa")
	# Iskemät ja kortit kuvassa, ryhmien paikat asemakuvien ulkopuolella (16:9).
	var cam: Camera3D = peli.get("_cam")
	for kuva: String in ["wide", "johtaja", "maali"]:
		peli.call("_set_cam", kuva)
		cam.fov = peli.get("_cam_fov")
		cam.look_at_from_position(peli.get("_cam_eye"), peli.get("_cam_look"))
		var paikat: Array = G.MUUT_RYHMAT.values()
		if kuva == "maali":
			paikat = (peli.get("_series") as Array).map(func(sr: Array) -> Vector3: return sr[0])
		for p: Vector3 in paikat:
			_ok(_kuvassa(cam, p) == (kuva == "maali"), "%s: %s %s" % [kuva, p.snapped(Vector3.ONE), "iskemä kuvassa" if kuva == "maali" else "ryhmä ei näy"])
	for n: int in [2, 3]:
		var a: Rect2 = peli.call("_kortti_rect", Vector2(1280, 720), 1.0, 0, n)
		var b: Rect2 = peli.call("_kortti_rect", Vector2(1280, 720), 1.0, n - 1, n)
		_ok(a.position.x >= 0.0 and b.end.x <= 1280.0, "%d korttia mahtuu ruudulle" % n)
	peli.set("_flying", [])
	peli.set("_seq", [])


## Raskas komppania: suorasuuntauksessa ampuu vain oma heitin, koordinaattimenetelmässä kaikki yhdeksän. Joukkueilla on omat,
## hieman eri arvot: tuli leviää, mutta sen keskipiste on maalissa.
func _komppania(peli: Node) -> void:
	peli.call("_aseta_ase", true)
	peli.set("menetelma", "suora")
	_ok((peli.call("_muut") as Dictionary).is_empty(), "suorasuuntaus: vain oma heitin ampuu")
	peli.set("menetelma", "koord")
	var su: RefCounted = peli.get("_suunnittelu")
	_ok(su.este(2, Vector2(-93, 28)) == "" and su.este(2, Vector2(-220, 28)) != "" and su.este(2, Vector2(30, 10)) != ""
		and su.este(2, Vector2(-93, -10)) != "", "suunnittelu: väli enintään 300 m ja vähintään 70 m, ei 1. joukkueen eteen")
	# Oletuspaikoilta ja hajallaan 300 m:n rajalla (kauemmas jäävä joukkue voi tarvita toisen panoksen).
	var asemat: Array = [su.paikat, {1: Vector2.ZERO, 2: Vector2(-150, 200), 3: Vector2(100, 260)}]
	for i in asemat.size():
		su.paikat = asemat[i]
		var vanha: Node = peli.get("_komppania")
		if vanha != null:
			vanha.queue_free()
			peli.set("_komppania", null)
		_komppanian_tuli(peli, i == 0)
	peli.set("_flying", [])
	peli.set("_series", [])
	peli.set("_seq", [])
	peli.call("_aseta_ase", false)


## eka: ensimmäinen ajo (oletusasemat) tarkistaa myös maalien korsut, jotka sortuvat vain kerran.
func _komppanian_tuli(peli: Node, eka: bool) -> void:
	for ti in G.TARGETS.size():
		var m: Dictionary = G.TARGETS[ti]
		peli.set("target_i", ti)
		peli.call("_start_target")
		peli.set("_tuuli", Vector3.ZERO)
		peli.set("_rounds", 1)
		peli.set("_teho", false)
		peli.set("ordered_p", int(m.p))
		peli.set("ordered_s", float(m.s) - float(peli.get("_suunnastus")))
		peli.set("ordered_e", G.e_for(m.r, m.p))
		peli.set("phase", "ammunta")
		(peli.get("_series") as Array).clear()
		var tp := G.ground_at(m.s, m.r)
		for nro: int in peli.call("_muut"):
			peli.call("_ryhma_ampuu", nro, peli.get("_sarja_id"))
		_ammu(peli, Vector2(peli.get("ordered_s"), peli.get("ordered_e")))
		var sarja: Array = peli.get("_series")
		_ok(sarja.size() == 9 and int(peli.call("_sarjan_iskemat")) == 9, "maali %d: yhdeksän heitintä ampuu" % (ti + 1))
		var keski: Vector3 = (peli.call("_sarjan_keskipiste") as Vector3) - tp
		_ok(Vector2(keski.x, keski.z).length() < 5.0, "maali %d: komppanian tulen keskipiste %.1f m maalista" % [ti + 1, Vector2(keski.x, keski.z).length()])
		var arvot: Array = [1, 4, 7].map(func(n: int) -> Vector3: return peli.call("heittimen_arvot", n))
		_ok(arvot[0] != arvot[1] and arvot[1] != arvot[2] and arvot[0] != arvot[2], "maali %d: joukkueilla omat arvot %s" % [ti + 1, arvot])
		for j in [2, 3]:
			var p := Vector3.ZERO
			for sr: Array in sarja:
				if (int(sr[4]) - 1) / 3 + 1 == j:
					p += (sr[0] - tp) / 3.0
			var ero := Vector2(p.x, p.z).length()
			_ok(ero > 15.0 and ero < 32.0, "maali %d: %d. joukkueen iskemät %.0f m maalista" % [ti + 1, j, ero])
		if eka:
			_linnoitus(peli, ti)
	# Peite: yhdeksän putken laukaukset tasaisesti koko alalle, keskipiste käsketyssä pisteessä.
	peli.get("_tm").muoto = "peite"
	peli.set("_isku_sarja", true)
	peli.set("_rounds", 4)
	peli.set("_series", [])
	var summa := Vector3.ZERO
	var laajin := 0.0
	for i in 4:
		for nro: int in [G.OMA_RYHMA] + (peli.call("_muut") as Dictionary).keys():
			var siirto: Vector3 = peli.call("_peitteen_siirto", nro)
			summa += siirto / 36.0
			laajin = maxf(laajin, siirto.length())
			(peli.get("_series") as Array).append([siirto, siirto, false, false, nro])
	_ok(summa.length() < 3.0 and laajin > G.PEITE_ALA.x * 0.45 and laajin < G.PEITE_ALA.x * 0.6, "peite leviää koko alalle (keski %.1f m, laajin %.0f m)" % [summa.length(), laajin])
	peli.set("_isku_sarja", false)
	peli.get("_tm").muoto = "normaali"


## Raskaan sarjassa seuraavan kranaatin lataus alkaa samalla hetkellä kuin edellinen laukaistaan narulla: jos lataus ehtii
## ensin, edellisen on silti lähdettävä.
func _narulaukaus(peli: Node) -> void:
	peli.call("_aseta_ase", true)
	peli.call("_pystyta_komppania")
	peli.set("menetelma", "suora")
	peli.set("phase", "ammunta")
	peli.set("_putkessa", true)
	var ennen := int(peli.get("_shots"))
	peli.call("_veda_narusta", false, peli.get("_sarja_id"))
	peli.call("_lataa_kranaatti")
	await _odota(1.0)
	_ok(int(peli.get("_shots")) == ennen + 1, "narulaukaus lähtee, vaikka seuraava lataus on jo alkanut")
	peli.set("_sarja_id", int(peli.get("_sarja_id")) + 1)
	peli.set("phase", "kasky")
	peli.set("_flying", [])
	peli.set("_series", [])
	peli.set("_seq", [])
	peli.call("_aseta_ase", false)


## Raskaan maalit: kaukana, käsketyn panoksen kantamalla, tasolla, ja korsu sortuu vain täysosumasta.
func _linnoitus(peli: Node, ti: int) -> void:
	var m: Dictionary = G.TARGETS[ti]
	_ok(float(m.r) >= 1500.0 and G.range_of(G.E_MAX, m.p) > float(m.r) + G.EST_MATKA and G.range_of(G.E_MIN, m.p) < float(m.r) - G.EST_MATKA,
		"raskas maali %d: %d m panoksella %d" % [ti + 1, int(m.r), int(m.p)])
	_ok(G.TASO_ALUE.has_point(peli.get("_tj")) and G.TASO_ALUE.has_point(peli.get("_tahystys")), "raskas maali %d tasolla" % (ti + 1))
	var silma := Vector3(0, 1.7, 0)
	var maali := G.ground_at(m.s, m.r) + Vector3(0, 1.5, 0)
	_ok(range(1, 60).all(func(i: int) -> bool:
		var p := silma.lerp(maali, i / 60.0)
		return p.y > G._h(p.x, p.z)), "raskas maali %d: maasto ei peitä maalia" % (ti + 1))
	var korsut: Array = peli.get("_props")[ti].korsut
	var eka: Vector3 = (korsut[0].n as Node3D).global_position
	peli.call("_hit_props", eka + Vector3(float(korsut[0].sade) + 4.0, 0, 0), 12.0, 0)
	_ok(peli.call("korsuja", ti).x == 0, "läheltä mennyt ei sorruta korsua")
	peli.call("_hit_props", eka, 2.5, 0)
	_ok(peli.call("korsuja", ti).x == 0, "sirpale ei sorruta korsua")
	peli.call("_hit_props", eka, 12.0, 0)
	_ok(peli.call("korsuja", ti) == Vector2i(1, korsut.size()), "täysosuma sorruttaa korsun")


func _kuvassa(cam: Camera3D, p: Vector3) -> bool:
	var q := cam.global_transform.affine_inverse() * p
	var ty := tan(deg_to_rad(cam.fov) * 0.5)
	return q.z < 0.0 and absf(q.x / q.z) < ty * 16.0 / 9.0 and absf(q.y / q.z) < ty


## Hajonta on vain satunnaishajontaa: ilman sitä samat arvot osuvat samaan kohtaan myös usean kranaatin sarjassa,
## sen kanssa jokainen kranaatti putoaa eri kohtaan.
func _hajonta(peli: Node) -> void:
	var m: Dictionary = G.TARGETS[0]
	peli.set("target_i", 0)
	peli.set("_tuuli", Vector3.ZERO)
	peli.set("_teho", true)
	peli.set("_rounds", 5)
	peli.set("ordered_p", int(m.p))
	for h: float in [0.0, 1.0]:
		peli.set("hajonta", h)
		peli.set("_shots", 1)
		var osumat: Array = []
		for i in 20:
			osumat.append(_ammu(peli, Vector2(m.s, G.e_for(m.r, m.p))))
		var summa := 0.0
		for p: Vector3 in osumat:
			summa += p.distance_squared_to(G.ground_at(m.s, m.r))
		var rms := sqrt(summa / osumat.size())
		if h == 0.0:
			_ok(rms < 0.5, "ilman satunnaishajontaa sarja osuu samaan kohtaan (%.1f m)" % rms)
		else:
			_ok(rms > 3.0 and rms < 16.0, "satunnaishajonta (rms %.1f m)" % rms)
	peli.set("hajonta", 1.0)  # kerta-ammunnassa ei hajontaa: kranaatti putoaa arvojen osoittamaan kohtaan
	peli.set("_rounds", 1)
	var kerta := _ammu(peli, Vector2(m.s, G.e_for(m.r, m.p)))
	_ok(kerta.distance_to(G.ground_at(m.s, m.r)) < 0.5, "kerta-ammunnassa ei hajontaa (%.1f m)" % kerta.distance_to(G.ground_at(m.s, m.r)))
	peli.set("hajonta", 0.0)
	peli.set("_teho", false)


## Panoksella 0 koro = etäisyys; suora-ammunta alkaa peruslukemista, kerta-ammunta on hajonnaton ja
## johtaja saa vain pituushavainnon.
func _taulukko(peli: Node) -> void:
	_ok(G.range_of(320.0, 0) == 320.0 and G.e_for(555.0, 0) == 555.0, "panos 0: koro = etäisyys")
	_ok(G.taulukon_koro(400.0, 0) == "400" and G.taulukon_koro(900.0, 0) == "–" and G.taulukon_koro(600.0, 1) != "–", "korotaulukko")
	peli.set("menetelma", "suora")
	peli.set("role", "johtaja")
	for taso: String in ["tutustuminen", "vaikea"]:
		peli.set("taso", taso)
		for ti in [2, 1, 0]:
			peli.set("target_i", ti)
			var putki: float = float(peli.get("tube_s")) + float(peli.get("_suunnastus"))
			peli.call("_start_target")
			_ok(peli.get("val_s") == 3000.0 and peli.get("val_p") == 0 and peli.get("val_e") == 500.0, "%s suora alkaa peruslukemista" % taso)
			var ohi := float(G.TARGETS[ti].s) - 3000.0 - float(peli.get("_suunnastus"))
			_ok(absf(ohi) <= G.EST_SIVU, "peruslukema 30-00 maalialueella (%.0f piirua)" % ohi)
			_ok(is_equal_approx(putki, float(peli.get("tube_s")) + float(peli.get("_suunnastus"))), "suunnastus ei hypäytä putkea")
			_ok(peli.call("korotaulukko_kaytossa"), "korotaulukko tasolla %s" % taso)
	var ed := {"p": 1, "s": 3000.0, "e": 500.0, "n": 1}
	for rivi: Array in [[3040.0, "OILI"], [2960.0, "VAPO"], [3000.0, "–"]]:
		var solu: String = (peli.call("_kirja_solut", {"p": 1, "s": rivi[0], "e": 480.0, "n": 1}, ed) as Array)[0]
		_ok(solu == rivi[1], "vaikean korjaussarake sivulla %d: %s" % [int(rivi[0]), solu])
	var m: Dictionary = G.TARGETS[0]
	var lyhyt := G.ground_at(m.s, m.r - 110.0)
	peli.set("_series", [[lyhyt, lyhyt, true, true, G.OMA_RYHMA]])
	peli.call("_tahysta")
	_ok(peli.get("_obs_sarja") == "Iskemät noin 100 m lyhyet.", String(peli.get("_obs_sarja")))
	peli.set("hajonta", 1.0)
	peli.set("_tuuli", Vector3.ZERO)
	peli.set("_rounds", 1)
	peli.set("_teho", false)
	peli.set("ordered_p", 1)
	peli.set("_shots", 1)
	var arvot := Vector2(m.s, G.e_for(m.r, 1))
	var a := _ammu(peli, arvot)
	var b := _ammu(peli, arvot)
	_ok(a.distance_to(b) < 0.1, "kerta-ammunta samoilla arvoilla samaan kohtaan (%.1f m)" % a.distance_to(b))
	peli.set("hajonta", 0.0)
	peli.set("_flying", [])
	peli.set("_series", [])


## Sääsanoma: vain laskijalle toisesta tehtävästä alkaen, oikein laskettu korjaus vie ensimmäisen iskemän maalin
## lähelle eikä korjaus tule TJ:n korjauksen jälkeen kahdesti.
func _saa(peli: Node) -> void:
	peli.set("menetelma", "koord")
	peli.set("role", "johtaja")
	peli.set("laskija", true)
	peli.set("target_i", 0)
	peli.call("_start_target")
	_ok((peli.get("_saa") as Dictionary).is_empty(), "ensimmäisessä tehtävässä ei sääsanomaa")
	(peli.get("rng") as RandomNumberGenerator).seed = 21  # sama sää joka ajossa: tyyni sää ei riitä mittaamaan korjausta
	var pahin := 0.0
	var ilman := 0.0
	for i in 20:
		var ti := 1 + i % 2
		var m: Dictionary = G.TARGETS[ti]
		peli.set("target_i", ti)
		peli.call("_start_target")
		if i == 0:
			_ok(int(peli.get("_taso_vaihe")) == G.SAA, "sääsanoma odottaa laskentaa")
		var tp: Vector2 = peli.taso_piste(m.s, m.r)
		peli.set("_tahystys", tp)
		(peli.get("_saa") as Dictionary).ampuma = peli.call("_alue_ampuma")
		var arvot: Array = peli.call("saa_oikeat")
		peli.set("ordered_p", int(m.p))
		peli.set("_rounds", 1)
		var taso := Vector2(m.s, G.e_for(m.r, m.p))
		ilman += _ammu(peli, taso).distance_to(G.ground_at(m.s, m.r))
		var korjattu := Vector2(m.s + arvot[7], G.e_for(m.r + arvot[8], m.p))
		pahin = maxf(pahin, _ammu(peli, korjattu).distance_to(G.ground_at(m.s, m.r)))
	# Tutustumistason opastus: väärällä arvolla ei edetä, oikealla edetään; jokaisella kohdalla on ohje.
	var ennen: String = peli.get("taso")
	peli.set("taso", "tutustuminen")
	peli.set("_saa_kentta", 0)
	var oikeat: Array = peli.call("saa_oikeat")
	(peli.get("_saa_arvot") as Array)[0] = (int(oikeat[0]) + 1) % 7
	peli.call("_saa_enter")
	_ok(int(peli.get("_saa_kentta")) == 0, "väärällä arvolla vaihe ei vaihdu")
	(peli.get("_saa_arvot") as Array)[0] = oikeat[0]
	peli.call("_saa_enter")
	_ok(int(peli.get("_saa_kentta")) == 1, "oikealla arvolla seuraava vaihe")
	for i in G.SAA_KENTAT.size():
		_ok((peli.call("saa_opastus", i) as Array).size() == 3, "ohje vaiheelle %d" % (i + 1))
	peli.set("taso", ennen)
	# Valmis korjaus: seuraavassa tehtävässä ei lasketa uudestaan.
	peli.set("_saakorj", Vector2(5.0, 20.0))
	peli.set("_taso_vaihe", G.NEULA)
	peli.set("target_i", 2)
	var ps: int = peli.get("_ps")
	peli.set("ps_pakotus", [ps, ps, ps])
	peli.call("_start_target")
	_ok(peli.get("_saakorj") == Vector2(5.0, 20.0) and int(peli.get("_taso_vaihe")) != G.SAA, "valmis sääkorjaus seuraavassa tehtävässä")
	peli.set("ps_pakotus", [1 - ps, 1 - ps, 1 - ps])  # toinen perussuunta: tuuli tulee eri kulmasta, korjaus lasketaan uudestaan
	peli.call("_start_target")
	_ok(peli.get("_saakorj") == Vector2.ZERO and int(peli.get("_taso_vaihe")) == G.SAA, "perussuunnan vaihtuessa sääkorjaus lasketaan uudestaan")
	peli.set("ps_pakotus", [])
	peli.set("_taso_vaihe", G.SAA)
	# Taulukosta luettu vaikutus: vastatuuli ja tiheä ilma lyhentävät, standardiarvot eivät vaikuta.
	_ok(String(peli.call("saa_vaikutus", 3, 10)).ends_with("lyhyemmälle") and String(peli.call("saa_vaikutus", 5, 1080)).ends_with("lyhyemmälle")
		and String(peli.call("saa_vaikutus", 4, 1000)) == "ei vaikutusta matkaan", "taulukon vaikutus metreinä")
	_ok(int((peli.get("_saa") as Dictionary).ruuti) > 0, "kesällä ruuti on plussan puolella")
	_ok(pahin < 18.0 and ilman / 20.0 > 10.0, "sääkorjauksella enintään %.1f m, ilman keskimäärin %.1f m" % [pahin, ilman / 20.0])
	peli.set("_saakorj", Vector2(12.0, 30.0))
	peli.set("ordered_s", 3012.0)
	peli.set("ordered_e", G.e_for(630.0, 1))
	peli.set("ordered_p", 1)
	peli.set("_series", [[G.ground_at(3000.0, 600.0), Vector3.ZERO, true, true, G.OMA_RYHMA]])
	peli.call("_tj_korjaa")
	var sm: Vector2 = peli.taso_sivu_matka(peli.get("_neula"))
	_ok(absf(sm.x - 3000.0) < 0.1 and absf(sm.y - 600.0) < 1.5, "tason piste ilman sääkorjausta (%.0f, %.0f m)" % [sm.x, sm.y])
	peli.set("laskija", false)
	peli.set("_saa", {})
	peli.set("_saakorj", Vector2.ZERO)
	peli.set("_flying", [])
	peli.set("_series", [])


func _kaanto(peli: Node) -> void:
	peli.set("target_i", 0)
	peli.call("_start_target")
	peli.set("phase", "kasky")
	peli.set("_annettu", false)
	peli.set("_kentta", 1)
	peli.set("auto", false)
	_paina("jump", true)
	await _odota(0.2)
	var cam: Camera3D = peli.get("_cam")
	var ennen := cam.global_basis
	_paina("right", true)
	await _odota(0.6)
	_paina("right", false)
	await _odota(0.1)
	var sivu: float = peli.get("_kiikari_sivu")
	var kulma := (-cam.global_basis.z).dot(ennen.x)
	_ok(sivu > 5.0 and absf(kulma - sin(sivu * G.MIL)) < 0.002, "→ kääntää kiikaria oikealle (%.0f piirua)" % sivu)
	_ok(int(peli.get("_kentta")) == 1, "pöytäkirjan solu ei vaihdu kiikarissa")
	_paina("hint", true)
	await _odota(0.1)
	_paina("hint", false)
	_ok(peli.get("_vihje"), "H näyttää vihjeen")
	for tapa: int in [1, 2, 0]:
		_paina("fingers", true)
		await _odota(0.1)
		_paina("fingers", false)
		await _odota(0.05)
		var kasi: Node3D = peli.get("_sormimitta")
		_ok(int(peli.get("_mittatapa")) == tapa and peli.call("sormitila") == (tapa > 0) and kasi != null and kasi.visible == (tapa > 0),
			"F vaihtaa mittatavaksi: %s" % G.Sormimitta.TAVAT[tapa].nimi)
	_paina("sprint", true)
	_paina("left", true)
	await _odota(4.0)
	_paina("left", false)
	_paina("sprint", false)
	_ok(float(peli.get("_kiikari_sivu")) == -G.KIIKARI_RAJA, "kääntö pysähtyy rajaan")
	_paina("jump", false)
	await _odota(0.2)
	_ok(not peli.get("_vihje") and not peli.get("_kiikari_hold"), "kiikarin lasku piilottaa vihjeen")
	peli.set("auto", true)
