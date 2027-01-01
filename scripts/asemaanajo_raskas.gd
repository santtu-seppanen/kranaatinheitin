extends "res://scripts/asemaanajo.gd"
## Raskaan heittimen asemaanajo: kuorma-auto vetää heittimen kuljetusalustalla poteron taakse ja ryhmä hyppää lavalta.
## 1) Johtaja osoittaa vastimen paikan ja panostaja polvistuu sen kohdalle, kuten kevyellä. 2) Suuntaaja irrottaa alustan
##    vetokoukusta ja auto ajaa pois. 3) Suuntaaja ja lataaja kääntävät alustan ja työntävät sen vastin edellä poteroon
##    apusuuntaajan ohjatessa. 4) Aisa nostetaan ylös, jolloin vastin laskeutuu maahan, ja apusuuntaaja lyö sen paikalleen.
##    5) Apusuuntaaja ja panostaja nostavat putken pystyyn ja eteen. Putkea vasten alaspäin taitetut tuen jalat avataan maahan. 6) Alusta vedetään
##    poteron taakse, johon se jää. Koordinaattimenetelmässä johtaja vie seipään putken noston jälkeen.
##
## Auton ja alustan kulku lasketaan kerran taulukoksi (_laske_ajo): etuakseli ja vetosilmukka seuraavat käyrää ja taka-akseli
## seuraa perässä vakioetäisyydellä, joten perävaunu oikoo mutkissa niin kuin oikeakin. Kaikki on ajan t funktiota.

const Raskas := preload("res://scripts/raskas.gd")
const Korpi := preload("res://scripts/korpi.gd")

const SUUNTAAJA := "suuntaaja"
const LATAAJA := "lataaja"
const KESTO_RASKAS_SUORA := 37.8
const KESTO_RASKAS_KOORD := 40.7
const SEIVAS_VIIVE := 11.3
const DT := 0.05  # ajotaulukon askel

## Etuakselin reitti (x, z): soratietä aseman taakse, seis alusta poteron aukon kohdalla, sitten pois metsän aukkoa pitkin.
const TULO := [Vector2(-11.0, 27.0), Vector2(-10.6, 21.0), Vector2(-9.0, 15.5), Vector2(-5.0, 11.2), Vector2(0.5, 9.5), Vector2(4.5, 9.3), Vector2(8.0, 9.3)]
const LAHTO := [Vector2(8.0, 9.3), Vector2(12.0, 10.0), Vector2(15.6, 13.4), Vector2(17.6, 19.0), Vector2(18.2, 27.0), Vector2(17.0, 37.0)]
## Vetosilmukan reitti, kun alusta vedetään pois heittimeltä.
const POIS := [Vector2(0.0, 3.104), Vector2(0.0, 5.6), Vector2(-1.1, 7.6), Vector2(-3.1, 8.7)]
const URA := 1.9  # puut näin läheltä ajouraa poistetaan (m)

const SEIS := 7.6
const HYPPY := {"johtaja": 7.8, PANOSTAJA: 8.4, APU: 9.0, SUUNTAAJA: 9.5, LATAAJA: 10.0}
const HYPPY_KESTO := 0.5
const IRTI := 10.9  # alusta irti vetokoukusta
const POISTUU := 11.4
const KAANTO_ALKAA := 12.8
const TYONTO := [15.3, 22.0]
const NOSTO := [22.3, 24.1]  # aisa ylös, vastin maahan
const LYONNIT := [24.6, 25.3]
const PUTKI_YLOS := [25.9, 28.1]
const JALAT_AUKI := [26.9, 28.1]  # putken vieressä riippuvat jalat kääntyvät eteen ja levälleen
const JALAT_ALAS := [27.7, 28.6]  # ja korotuspylväs laskee ne maahan
const TUKI_TAITETTU := 0.99  # tuen nivelen kohta putkella (m kuulasta), kun jalat ovat taitettuina putkea vasten
const LASKU := [27.5, 28.6]  # tyhjä alusta takaisin vaakaan
const VETO := [29.2, 34.0]
const OTE_Z := 2.3  # työntäjien paikka alustan avaruudessa: vetokahvan takana
const APU_PAIKKA := Vector3(-0.76, 0, -0.16)  # apusuuntaaja ja panostaja putken kummallakin puolella
const PANOSTAJA_PAIKKA := Vector3(0.76, 0, -0.16)

var _auto: Node3D
var _alusta: Node3D
var _auton_ajo: Array = []  # [Vector3(x, z, suunta), kuljettu matka, ohjauskulma] DT:n välein
var _alustan_ajo: Array = []  # [Vector3(x, z, suunta), vasemman ja oikean pyörän matka (Vector2)]
var _moottori: AudioStreamPlayer
var _putken_loppu := Vector3.UP
var _tuen_loppu: Array = []  # asemassa olevan tuen nivel ja jalat (heittimen avaruus)
var _heittimen_loppu := Transform3D.IDENTITY


func _init() -> void:
	reittitaulu = {"johtaja": [], PANOSTAJA: [], APU: [], SUUNTAAJA: [], LATAAJA: []}  # lasketaan aloitettaessa
	asennot = {"johtaja": [], PANOSTAJA: [], APU: [[24.2, "Crouch_Idle"], [25.5, "Idle"]], SUUNTAAJA: [], LATAAJA: []}
	polvi_kohdalla = [12.3, 15.2]
	polville = {PANOSTAJA: 34.0, APU: 31.6, SUUNTAAJA: 37.2}
	kannettavat = {}
	iskut = LYONNIT
	osoitus = {"johtaja": [11.9, 14.3]}
	seivas_viive = SEIVAS_VIIVE


func aloita(game: Node) -> void:
	peli = game
	_heitin = peli.get("_heitin")
	_heittimen_loppu = _heitin.transform
	_putken_loppu = peli.call("_tube_dir")
	_tuen_loppu = _heitin.get_meta("jalat")
	_laske_ajo()
	_raivaa_ura()
	_auto = Raskas.auto()
	_alusta = Raskas.alusta()
	peli.get("_stage").add_child(_auto)
	peli.get("_stage").add_child(_alusta)
	var vanha: Node3D = peli.get("_kuljetusalusta")
	if vanha != null:
		vanha.queue_free()
	peli.set("_kuljetusalusta", _alusta)
	for osa: String in ["vastin", "tuki", "putki"]:
		(peli.get("_parts")[osa] as Node3D).visible = true
	_kaynnista_moottori()
	_tee_reitit()
	super(game)


func _laske_kesto() -> float:
	return KESTO_RASKAS_KOORD if _kiinnityspiste else KESTO_RASKAS_SUORA


func _tee_tapahtumat() -> Array:
	var ulos := [
		[0.3, _kerro.bind("Kuorma-auto tuo raskaan heittimen asemaan.")],
		[HYPPY["johtaja"] - 0.2, _kerro.bind("Ryhmä hyppää lavalta. Johtaja osoittaa vastimen paikan.")],
		[IRTI, _aani.bind("as_salpa", -6.0, 0.7)],
		[IRTI + 0.1, _kerro.bind("Suuntaaja irrottaa heittimen auton koukusta.")],
		[IRTI + 0.35, _aani.bind("as_tumps", -12.0, 0.8)],
		[TYONTO[0], _kerro.bind("Heitin työnnetään poteroon vastin edellä, ja panostaja väistyy.")],
		[NOSTO[0], _kerro.bind("Vetoaisa nostetaan ylös, ja vastin laskeutuu maahan.")],
		[NOSTO[1] - 0.1, _aani.bind("as_maa", -2.0, 0.75)],
		[NOSTO[1], _aani.bind("as_tumps", -4.0, 0.65)],
		[LYONNIT[0], _iske], [LYONNIT[1], _iske],
		[PUTKI_YLOS[0], _kerro.bind("Apusuuntaaja ja panostaja nostavat putken pystyyn ja avaavat tuen jalat maahan.")],
		[PUTKI_YLOS[0] + 0.1, _aani.bind("as_salpa", -10.0, 0.8)],
		[PUTKI_YLOS[1] - 0.2, _aani.bind("as_putki", -7.0, 0.75)],
		[JALAT_ALAS[1] - 0.1, _aani.bind("as_tumps", -7.0, 0.8)],
		[LASKU[1], _aani.bind("as_salpa", -14.0, 0.75)],
		[VETO[0] + (2.0 if _kiinnityspiste else 0.0), _kerro.bind("Kuljetusalusta vedetään poteron taakse.")],
	]
	for r: String in HYPPY:
		ulos.append([float(HYPPY[r]) + HYPPY_KESTO - 0.03, _aani.bind("as_tumps", -13.0, randf_range(1.1, 1.3))])
	return ulos


## Kuva kääntyy etumaastoon vasta putken noston jälkeen, kun johtaja jo iskee seivästä.
func _seivas_kerronta() -> Array:
	return [28.7, _kerro.bind("Johtaja iskee seipään maahan kiinnityspisteen kohdalle.")]


# --- Auton ja alustan kulku -------------------------------------------------------------------------------------------

static func _kayra(ps: Array) -> Curve2D:
	var c := Curve2D.new()
	c.bake_interval = 0.1
	for i in ps.size():
		var suunta: Vector2 = (ps[mini(i + 1, ps.size() - 1)] as Vector2) - (ps[maxi(i - 1, 0)] as Vector2)
		var ennen: float = (ps[i] as Vector2).distance_to(ps[maxi(i - 1, 0)])
		var jalkeen: float = (ps[i] as Vector2).distance_to(ps[mini(i + 1, ps.size() - 1)])
		c.add_point(ps[i], -suunta.normalized() * ennen / 3.0, suunta.normalized() * jalkeen / 3.0)
	return c


## Osuus matkasta: tasainen vauhti, alussa kiihdytys ja lopussa hidastus osuudet a ja b ajasta.
static func _vauhti(k: float, a: float, b: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var v := 1.0 / (1.0 - (a + b) * 0.5)
	if k < a:
		return v * k * k / (2.0 * a)
	if k > 1.0 - b:
		return 1.0 - v * (1.0 - k) * (1.0 - k) / (2.0 * b)
	return v * (k - a * 0.5)


func _osuus(vali: Array) -> float:
	return smoothstep(float(vali[0]), float(vali[1]), t)


func _laske_ajo() -> void:
	_auton_ajo.clear()
	_alustan_ajo.clear()
	var tulo := _kayra(TULO)
	var lahto := _kayra(LAHTO)
	var pois := _kayra(POIS)
	var menosuunta := ((TULO[1] as Vector2) - (TULO[0] as Vector2)).normalized()
	var taka: Vector2 = TULO[0] - menosuunta * Raskas.AUTO_AKSELIVALI
	var akseli := taka - menosuunta * (Raskas.SILMUKKA.z - Raskas.VETOKOUKKU.z)
	var auton_matka := 0.0
	var pyorat := Vector2.ZERO
	var suunta := 0.0  # alustan suunta
	var kaannon_alku := 0.0
	var seis := Vector2.ZERO
	var n := int(ceilf((KESTO_RASKAS_SUORA + 0.5) / DT))
	for i in n + 1:
		var u := i * DT
		var etu := tulo.sample_baked(tulo.get_baked_length() * _vauhti(u / SEIS, 0.0, 0.55), true)
		if u > POISTUU:
			etu = lahto.sample_baked(minf(0.62 * (u - POISTUU) * (u - POISTUU), lahto.get_baked_length()), true)
		var vanha := taka
		taka = etu - (etu - taka).normalized() * Raskas.AUTO_AKSELIVALI
		var eteen := (etu - taka).normalized()
		auton_matka += (taka - vanha).dot(eteen)
		var ennen := etu if i == 0 else Vector2(_auton_ajo[-1][3], _auton_ajo[-1][4])
		var liike := etu - ennen
		var ohjaus := 0.0 if liike.length() < 0.004 else clampf(wrapf(liike.angle_to(eteen), -PI, PI), -0.6, 0.6)
		if i > 0:
			ohjaus = lerpf(_auton_ajo[-1][2], ohjaus, 0.35) if liike.length() >= 0.004 else float(_auton_ajo[-1][2])
		_auton_ajo.append([Vector3(taka.x, taka.y, atan2(eteen.x, eteen.y)), auton_matka, ohjaus, etu.x, etu.y])
		# Alusta: koukussa auton perässä, sitten käännetään akselinsa ympäri, työnnetään suoraan ja lopuksi vedetään pois.
		var a0 := akseli
		var s0 := suunta
		if u <= SEIS + 0.5:
			var koukku := taka + eteen * Raskas.VETOKOUKKU.z
			akseli = koukku - (koukku - akseli).normalized() * Raskas.SILMUKKA.z
			suunta = atan2(koukku.x - akseli.x, koukku.y - akseli.y)
			seis = akseli
			kaannon_alku = suunta
		elif u <= VETO[0]:
			suunta = lerp_angle(kaannon_alku, 0.0, smoothstep(KAANTO_ALKAA, TYONTO[0], u))
			var k := _vauhti((u - float(TYONTO[0])) / (float(TYONTO[1]) - float(TYONTO[0])), 0.12, 0.2)
			akseli = Vector2(lerpf(seis.x, 0.0, smoothstep(0.0, 0.45, k)), lerpf(seis.y, Raskas.AKSELI_Z, k))
		else:
			var k := _vauhti((u - float(VETO[0])) / (float(VETO[1]) - float(VETO[0])), 0.15, 0.25)
			var silmukka := pois.sample_baked(pois.get_baked_length() * k, true)
			akseli = silmukka - (silmukka - akseli).normalized() * Raskas.SILMUKKA.z
			suunta = atan2(silmukka.x - akseli.x, silmukka.y - akseli.y)
		if i > 0:
			var matka := (akseli - a0).dot(Vector2(sin(suunta), cos(suunta)))
			var kierto := wrapf(suunta - s0, -PI, PI) * Raskas.RAIDE
			pyorat += Vector2(matka + kierto, matka - kierto)  # vasen (-X) ja oikea pyörä
		_alustan_ajo.append([Vector3(akseli.x, akseli.y, suunta), pyorat])


## Maan korkeus: kumpareet ja metsänpohjan mättäät.
func _maa(p: Vector2) -> float:
	return peli._h(p.x, p.y) + Korpi.kohouma_asema(p)


## Taulukon rivi hetkellä u: [paikka ja suunta, loput luvut].
func _rivi(taulu: Array, u: float) -> Array:
	var x := clampf(u / DT, 0.0, taulu.size() - 1.001)
	var i := int(x)
	var a: Array = taulu[i]
	var b: Array = taulu[i + 1]
	var k := x - i
	var p: Vector3 = (a[0] as Vector3).lerp(b[0], k)
	p.z = lerp_angle((a[0] as Vector3).z, (b[0] as Vector3).z, k)
	return [p, lerp(a[1], b[1], k), lerpf(a[2], b[2], k) if a.size() > 2 else 0.0]


## Auto maaston mukaan: akselien korkeudet antavat nousukulman ja pyörien korkeudet kallistuman.
func _auton_paikka(u: float) -> Transform3D:
	var q: Vector3 = _rivi(_auton_ajo, u)[0]
	var eteen := Vector2(sin(q.z), cos(q.z))
	var sivu := Vector2(eteen.y, -eteen.x)
	var taka := Vector2(q.x, q.y)
	var etu := taka + eteen * Raskas.AUTO_AKSELIVALI
	var h := [_maa(taka - sivu), _maa(taka + sivu), _maa(etu - sivu), _maa(etu + sivu)]
	var z := Vector3(eteen.x * Raskas.AUTO_AKSELIVALI, (h[2] + h[3] - h[0] - h[1]) * 0.5, eteen.y * Raskas.AUTO_AKSELIVALI).normalized()
	var x := Vector3(sivu.x * 2.0, (h[1] + h[3] - h[0] - h[2]) * 0.5, sivu.y * 2.0)
	x = (x - z * x.dot(z)).normalized()
	return Transform3D(Basis(x, z.cross(x), z), Vector3(taka.x, (h[0] + h[1]) * 0.5, taka.y))


## Alusta (ilman aisan nostoa): vetosilmukka koukun korkeudella auton perässä, käsissä vakiokorkeudella maasta.
func _alustan_paikka(u: float) -> Transform3D:
	var q: Vector3 = _rivi(_alustan_ajo, u)[0]
	var eteen := Vector2(sin(q.z), cos(q.z))
	var p := Vector2(q.x, q.y)
	var maa := _maa(p)
	var s := p + eteen * Raskas.SILMUKKA.z
	var korkeus := _maa(s) + Raskas.SILMUKKA.y
	if u < IRTI + 0.5:
		var koukku := _auton_paikka(minf(u, IRTI)) * Raskas.VETOKOUKKU
		korkeus = lerpf(koukku.y, korkeus, smoothstep(IRTI, IRTI + 0.5, u))
	var nousu := asin(clampf((korkeus - maa - Raskas.SILMUKKA.y) / Raskas.SILMUKKA.z, -0.5, 0.5))
	return Transform3D(Basis(Vector3.UP, q.z) * Basis(Vector3.RIGHT, -nousu), Vector3(p.x, maa, p.y))


func _aisa(u: float) -> float:
	return smoothstep(float(NOSTO[0]), float(NOSTO[1]), u) * (1.0 - smoothstep(float(LASKU[0]), float(LASKU[1]), u))


## Ajouran ja poteron aukon puut pois: muut pysyvät (paistettu metsä ei muutu, vain tämän pelin esiintymät).
func _raivaa_ura() -> void:
	var ura: Array[Vector2] = []
	for rivi: Array in _auton_ajo + _alustan_ajo:
		var p := Vector2((rivi[0] as Vector3).x, (rivi[0] as Vector3).y)
		if ura.is_empty() or ura[-1].distance_to(p) > 0.5:
			ura.append(p)
	for puu: Dictionary in peli.get("_puut"):
		var p := Vector2(puu.p.x, puu.p.z)
		if puu.poikki or p.length() > 45.0 or not ura.any(func(q: Vector2) -> bool: return q.distance_to(p) < URA):
			continue
		puu.poikki = true  # kranaatti ei enää katkaise
		for o: Array in puu.osat:
			(peli.get("_puu_mm")[o[0]] as MultiMesh).set_instance_transform(o[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(p.x, -5.0, p.y)))


# --- Hahmojen reitit ---------------------------------------------------------------------------------------------------

## Reitit on annettu aikoina [[aika, paikka], ...]; vauhtina annetut (johtajan seiväsmatka) laskee kantaluokka.
func _ajoita(r: Array) -> Array:
	if not r[0] is Array:
		return super(r)
	var ajat: Array[float] = []
	var pisteet: Array[Vector3] = []
	for q: Array in r:
		ajat.append(q[0])
		pisteet.append(q[1])
	return [ajat, pisteet]


func _tee_reitit() -> void:
	var auto := _auton_paikka(SEIS + 0.5)
	var hyppy := func(r: String, sivu: float) -> Array:  # lavan reunalta maahan auton taakse
		var u: float = HYPPY[r]
		var a := auto * Vector3(sivu * 0.6, 0, -1.1)
		var b := auto * Vector3(sivu * 1.05, 0, -2.5)
		return [[u - 0.01, Vector3(a.x, 0, a.z)], [u + HYPPY_KESTO, Vector3(b.x, 0, b.z)]]
	# Auto seisoo nokka oikealle (+X): sen oikea kylki (+X paikallisesti) on poteroon päin.
	reittitaulu["johtaja"] = [hyppy.call("johtaja", 1.0) + [[9.9, Vector3(-0.1, 0, 5.2)], [10.8, Vector3(-0.45, 0, 3.1)], [12.0, Vector3(-0.78, 0, 0.72)]]]
	reittitaulu[PANOSTAJA] = [hyppy.call(PANOSTAJA, 1.0) + [[10.5, Vector3(0.45, 0, 5.0)], [11.3, Vector3(0.25, 0, 3.0)], [12.4, KOHTA]],
		[[15.5, KOHTA], [16.4, Vector3(0.75, 0, -0.1)], [17.2, Vector3(1.1, 0, -0.45)]],
		[[24.9, Vector3(1.1, 0, -0.45)], [25.7, PANOSTAJA_PAIKKA]],
		[[31.6, PANOSTAJA_PAIKKA], [32.6, Vector3(0.82, 0, 0.5)], [33.6, peli._paikat[PANOSTAJA][0]]]]
	reittitaulu[APU] = [hyppy.call(APU, 1.0) + [[10.7, Vector3(-0.1, 0, 7.4)], [11.6, Vector3(-0.95, 0, 6.9)]],
		[[15.2, Vector3(-0.95, 0, 6.9)], [17.9, Vector3(-0.55, 0, 3.4)], [19.3, Vector3(-0.6, 0, 1.4)], [20.6, Vector3(-0.98, 0, -0.1)]],
		[[24.0, Vector3(-0.98, 0, -0.1)], [24.4, APU_PAIKKA]],
		[[29.6, APU_PAIKKA], [30.3, Vector3(-0.95, 0, -0.6)], [31.0, peli._paikat[APU][0]]]]
	reittitaulu[SUUNTAAJA] = [hyppy.call(SUUNTAAJA, -1.0) + [[10.6, auto * Vector3(-0.72, 0, -2.0)]],
		[[11.5, auto * Vector3(-0.72, 0, -2.0)], [12.4, _kahvalla(SUUNTAAJA, 12.4)]],
		[[VETO[1] + 0.1, _kahvalla(SUUNTAAJA, VETO[1])], [35.2, Vector3(-1.5, 0, 6.3)], [36.1, Vector3(-0.35, 0, 3.4)], [37.3, peli._paikat[SUUNTAAJA][0]]]]
	reittitaulu[LATAAJA] = [hyppy.call(LATAAJA, 1.0),
		[[11.6, hyppy.call(LATAAJA, 1.0)[1][1]], [12.4, _kahvalla(LATAAJA, 12.4)]],
		[[VETO[1] + 0.1, _kahvalla(LATAAJA, VETO[1])], [35.1, Vector3(-0.6, 0, 6.6)], [36.1, Vector3(0.35, 0, 3.4)], [37.3, peli._paikat[LATAAJA][0]]]]
	for r: String in [SUUNTAAJA, LATAAJA]:  # maan korkeus lisätään _paikka:ssa
		for osuus: Array in reittitaulu[r]:
			for q: Array in osuus:
				q[1] = Vector3(q[1].x, 0, q[1].z)


## Suuntaajan ja lataajan paikka vetokahvalla, kumpikin omalla puolellaan aisaa. Aisan noustessa he astuvat sen alle.
func _kahvalla(r: String, u: float) -> Vector3:
	var x := Raskas.KAHVA_X * (-1.0 if r == SUUNTAAJA else 1.0)
	return _alustan_paikka(u) * Vector3(x, 0, lerpf(OTE_Z, 1.02, _aisa(u)))


func _paikka(r: String, u: float) -> Vector3:
	var p := super(r, u)
	if (r == SUUNTAAJA or r == LATAAJA) and u >= 12.4 and u < float(VETO[1]) + 0.1:
		p = _kahvalla(r, u)
	p.y = _maa(Vector2(p.x, p.z))
	var k := (u - float(HYPPY[r])) / HYPPY_KESTO
	if k < 1.0:  # lavalta alas: kaari, jonka huippu on vähän lavan yläpuolella
		k = clampf(k, 0.0, 1.0)
		p.y += Raskas.LAVA_Y * (1.0 - k * k) + 0.25 * sin(k * PI) * (1.0 - k)
	return p


func _katse(r: String) -> float:
	if r == SUUNTAAJA or r == LATAAJA:
		var suunta: float = (_rivi(_alustan_ajo, t)[0] as Vector3).z
		if t >= 12.1 and t < float(LASKU[1]):  # työntäessä vastimeen päin
			return suunta
		if t >= float(LASKU[1]) and t < float(VETO[1]) + 0.2:  # vetäessä selkä alustaan
			return suunta + PI
		if t > float(HYPPY[r]) + 1.0 and t < 12.1:
			return _kohti(r, _alustan_paikka(t) * Raskas.SILMUKKA)
	elif r == APU and t > 11.4 and t < 15.0:
		return _kohti(r, _alustan_paikka(t).origin)
	elif r == PANOSTAJA and t > 17.0 and t < 31.6 or r == APU and t > 20.3 and t < 29.6:
		return _kohti(r, Vector3(0, 0, 0.1))
	return NAN


func _kohti(r: String, p: Vector3) -> float:
	var d: Vector3 = (peli.get("_people")[r] as Node3D).position - p
	return atan2(d.x, d.z)


# --- Kalusto -------------------------------------------------------------------------------------------------------------

func _aseta(delta: float) -> void:
	super(delta)
	for r: String in HYPPY:  # ennen hyppyä lavalla pressun alla
		(peli.get("_people")[r] as Node3D).visible = t >= float(HYPPY[r])
	_aseta_auto()
	var paikka := _alustan_paikka(t) * Raskas.nosto(_aisa(t))
	_alusta.transform = paikka
	var pyorat: Array = _alusta.get_meta("pyorat")
	var matkat: Vector2 = _rivi(_alustan_ajo, t)[1]
	for i in 2:
		(pyorat[i] as Node3D).rotation.x = matkat[i] / Raskas.PYORA_R
	_aseta_heitin(paikka)


func _aseta_auto() -> void:
	_auto.visible = t < POISTUU + 7.6
	if not _auto.visible:
		if _moottori != null:
			_moottori.stop()
		return
	_auto.transform = _auton_paikka(t)
	var rivi := _rivi(_auton_ajo, t)
	var pyorat: Array = _auto.get_meta("pyorat")
	for i in 4:
		var p := pyorat[i] as Node3D
		p.rotation = Vector3(fposmod(float(rivi[1]) / Raskas.AUTO_PYORA_R, TAU), float(rivi[2]) if i >= 2 else 0.0, 0)
	if _moottori == null:
		return
	# Kierrokset nousevat vauhdista ja kiihdytyksestä; etäisyys kameraan vaimentaa.
	var v := absf(float(_rivi(_auton_ajo, t + 0.1)[1]) - float(_rivi(_auton_ajo, t - 0.1)[1])) / 0.2 * TEMPO
	var kaasu := smoothstep(POISTUU - 0.5, POISTUU + 0.3, t)
	_moottori.pitch_scale = lerpf(_moottori.pitch_scale, clampf(0.72 + v * 0.055 + kaasu * 0.22, 0.6, 1.5), 0.12)
	var d := _auto.position.distance_to(peli.get("_cam_eye"))
	_moottori.volume_db = -11.0 + kaasu * 2.0 - 0.55 * maxf(d - 8.0, 0.0) - 24.0 * smoothstep(POISTUU + 5.0, POISTUU + 7.5, t)


func _kaynnista_moottori() -> void:
	var aani: AudioStreamWAV = (load("res://assets/sounds/as_moottori.wav") as AudioStreamWAV).duplicate()
	aani.loop_mode = AudioStreamWAV.LOOP_FORWARD
	aani.loop_end = int(aani.get_length() * aani.mix_rate)
	_moottori = AudioStreamPlayer.new()
	_moottori.stream = aani
	_moottori.bus = "SFX"
	_moottori.volume_db = -30.0
	add_child(_moottori)
	_moottori.play()


## Heitin alustan kyydissä, vastin maassa ja lopuksi asemassa (peli piirtää sen _ajossa-tilasta).
func _aseta_heitin(alusta: Transform3D) -> void:
	if t >= float(JALAT_ALAS[1]):
		peli.set("_ajossa", {})
		return
	var xf := alusta * Raskas.kuorma()
	if t >= float(NOSTO[1]):  # vastin pysyy maassa, kun alusta laskee
		xf = Transform3D(Basis(), Vector3.ZERO)
		for isku: float in LYONNIT:
			if t >= isku and t < isku + 0.2:
				xf.origin.y -= 0.025 * sin((t - isku) / 0.2 * PI)
	var k := _osuus(PUTKI_YLOS)
	xf = xf * Transform3D(Basis().slerp(_heittimen_loppu.basis, k), Vector3.ZERO)
	var d := _putken_suunta()
	# Tuki on kuljetuksessa taitettuna putken päälle: pylväs ruuvattuna lyhyeksi ja jalat kauluksesta alas vastinta kohti.
	# Kun putki nousee, jalat riippuvat sen edessä. Ne avataan vasta siitä, ensin vastimen reunan yli ja sitten maahan.
	var auki := _osuus(JALAT_AUKI)
	var paalla := (Vector3.FORWARD - d * Vector3.FORWARD.dot(d)).normalized()
	var nivel: Vector3 = (Raskas.NIVEL + d * TUKI_TAITETTU + paalla * 0.17).lerp(_tuen_loppu[0], _osuus(JALAT_ALAS))
	var jalat: Array[Vector3] = []
	for i in 2:
		var loppu: Vector3 = (_tuen_loppu[i + 1] as Vector3) - (_tuen_loppu[0] as Vector3)
		var alku := (-d + Vector3.RIGHT * (0.1 if i == 1 else -0.1)).normalized()
		var jalka := nivel + alku.slerp(loppu.normalized(), auki) * loppu.length()
		jalka.y = maxf(jalka.y, 0.0)
		jalat.append(jalka)
	peli.set("_ajossa", {"xf": xf, "d": d, "hub": nivel, "jalat": jalat})


func _putken_suunta() -> Vector3:
	return Raskas.kuljetussuunta().slerp(_putken_loppu, _osuus(PUTKI_YLOS))


func _otekohdat() -> Dictionary:
	var nyt := super()
	var alusta := _alustan_paikka(t) * Raskas.nosto(_aisa(t))
	for r: String in [SUUNTAAJA, LATAAJA]:
		var x := Raskas.KAHVA_X * (-1.0 if r == SUUNTAAJA else 1.0)
		var sivu := (peli.get("_people")[r] as Node3D).global_basis.x.normalized()
		if t >= float(HYPPY[r]) + 1.1 and t < 11.4 and r == SUUNTAAJA:  # irrottaa silmukan koukusta
			nyt[r] = [alusta * (Raskas.SILMUKKA + Vector3(0, 0.05, 0)), sivu * 0.1, Vector3.DOWN]
		elif t >= 12.5 and t < float(LASKU[1]):
			# Työntökahva; aisan noustessa kädet siirtyvät aisan runkoon, johon ylettää.
			var k := _aisa(t)
			var kahva := Vector3(x, Raskas.KAHVA.x + 0.02, Raskas.KAHVA.y)
			nyt[r] = [alusta * kahva.lerp(Vector3(x * 0.16, 0.52, 1.28), smoothstep(0.1, 0.7, k)), sivu * lerpf(0.13, 0.07, k),
				(-alusta.basis.z * 0.5 - alusta.basis.y).normalized().lerp(alusta.basis.y, smoothstep(0.1, 0.7, k)).normalized()]
		elif t >= float(VETO[0]) - 0.1 and t < float(VETO[1]):
			nyt[r] = [alusta * Vector3(x, Raskas.KAHVA.x + 0.02, Raskas.KAHVA.y), sivu * 0.2, (alusta.basis.z - alusta.basis.y).normalized()]
	if t >= float(PUTKI_YLOS[0]) - 0.1 and t < float(JALAT_ALAS[1]):
		var d := _heitin.global_basis * _putken_suunta()
		for r: String in [APU, PANOSTAJA]:
			var puoli := -1.0 if r == APU else 1.0
			var keski := _heitin.to_global(Raskas.NIVEL) + d * 1.02 + Vector3(puoli * (Raskas.PUTKI_R + 0.01), 0, 0)
			nyt[r] = [keski, d * 0.13, Vector3(-puoli, 0, 0)]
	return nyt


func _kamera() -> void:
	peli.set("_cam_mode", "asema")
	var k := [Vector3(3.5, 2.2, -2.2), Vector3(0.5, 1.1, 8.0)]  # auto tulee
	if t >= 28.7:
		k = [Vector3(5.5, 5.5, 8.0), Vector3(0, 0.2, -8.0)] if _kiinnityspiste \
			else [Vector3(5.2, 3.5, 5.0), Vector3(-1.5, 0.2, 4.0).lerp(Vector3(-0.4, 0.5, 0.8), smoothstep(32.5, 35.5, t))]
	elif t >= 21.9:  # aisan ja putken nosto sivulta
		k = [Vector3(2.3, 2.5, -3.3), Vector3(0, 0.9, 0.5)]
	elif t >= 11.5:
		k = [Vector3(2.5, 1.9, -2.7), Vector3(-0.1, 0.75, 0.9)]
	peli.set("_cam_eye", k[0])
	peli.set("_cam_look", k[1])
	peli.set("_cam_fov", 52.0)


func valmis() -> void:
	super()
	_auto.queue_free()
	if _moottori != null:
		_moottori.stop()
	for r: String in HYPPY:
		(peli.get("_people")[r] as Node3D).visible = true
