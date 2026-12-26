extends RefCounted
## Hölkkä ja korkea polviasento laskettuna suoraan luustolle (docs/grafiikka.md, Juoksu). Animaatiopaketin Jog_Fwd on
## loikkaa: etukeno 30°, lantio nousee ja laskee 25 cm ja olkavarsi heilahtaa 80° taakse. Tässä asento lasketaan ihmisen
## juoksun mitoista vauhdin mukaan: askeltiheys pysyy lähes samana ja askel pitenee, ja tukijalka kulkee taaksepäin täsmälleen
## hahmon vauhdilla, joten se ei liu'u.
##
## Koordinaatit ovat hahmon avaruudessa (-Z eteen, vasen = -X). Kaikki hahmon omasta mittakaavasta, metrit ~1,8 m miehelle.

const NILKKA := 0.102  # nilkan ja päkiän korkeus jalkapohja maassa, päkiä nilkan edessä
const PAKIA := 0.041
const PAKIA_EDESSA := 0.134
const RAIDE := 0.075  # jalan sivuetäisyys keskilinjasta juostessa
const LANTIO := 0.945  # lantion keskikorkeus juostessa (seisoessa 1,0)
const LANTIO_LIIKE := 0.04  # pystyliike ± (yhteensä 8 cm)
const ETUKENO := 0.13  # ylävartalo eteen (rad, 7,5°)
const POLVI_Y := 0.085  # maassa olevan polven nivel

const LUUT := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r",
	"lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]


## Askelparia (vasen + oikea) sekunnissa: 2 m/s 158 askelta/min, 3 m/s 166, 4,4 m/s 177.
static func tahti(v: float) -> float:
	return (2.37 + 0.13 * v) * 0.5


## Osuus askelparista, jonka jalka on maassa: alle puolet, joten kahden tuen välissä on lentovaihe.
static func tukiosuus(v: float) -> float:
	return clampf(0.45 - 0.03 * v, 0.3, 0.42)


## Juoksu: vaihe 0..1 (0 = vasen jalka osuu maahan), v = vauhti (m/s), w = paino animaation päällä.
static func juokse(ch: Node3D, vaihe: float, v: float, w: float) -> void:
	var tuki := tukiosuus(v)
	var voima := clampf(v / 3.2, 0.45, 1.25)  # hitaammin pienemmät liikkeet
	# Lantio alimmillaan tukivaiheen keskellä, ylimmillään lennossa: kahdesti askelparissa.
	var y := LANTIO - 0.02 * maxf(v - 3.0, 0.0) - LANTIO_LIIKE * minf(voima, 1.0) * cos(TAU * 2.0 * (vaihe - tuki * 0.5))
	var kierto := sin(TAU * (vaihe - tuki * 0.5 + 0.25)) * voima  # +1: vasen jalka edessä
	var a := {"lantio": Vector3(0, y, 0.03), "lantio_kierto": Basis(Vector3.UP, -0.1 * kierto) * Basis(Vector3.RIGHT, -ETUKENO * 0.5),
		"selka": Basis(Vector3.UP, 0.14 * kierto) * Basis(Vector3.RIGHT, -ETUKENO), "paa": Basis(Vector3.RIGHT, -0.03)}
	for lr: String in ["_l", "_r"]:
		var sd := -1.0 if lr == "_l" else 1.0
		var j := _jalka(fposmod(vaihe + (0.0 if lr == "_l" else 0.5), 1.0), v, tuki)
		a["nilkka" + lr] = Vector3(RAIDE * sd, j.x, j.y)
		a["polvi" + lr] = Vector3(0.04 * sd, 0, -1)
		a["jalka" + lr] = j.z
		a["varpaat" + lr] = clampf(j.z, 0.0, 0.7)
		# Käsi heilahtaa vastakkaisen jalan tahdissa: olkavarsi 45° taakse ja 20° eteen, kyynärpää noin suorassa kulmassa.
		var heilahdus: float = kierto * (1.0 if lr == "_r" else -1.0)
		var olka := -0.2 + 0.56 * heilahdus
		var kyynar := olka + 1.6 + 0.2 * heilahdus
		var rinta: Basis = Basis(Vector3.UP, 0.14 * kierto)
		a["olka" + lr] = rinta * Vector3(sd * 0.24, -cos(olka), -sin(olka)).normalized()
		a["kyynar" + lr] = rinta * Vector3(-sd * (0.2 + 0.16 * heilahdus), -cos(kyynar), -sin(kyynar)).normalized()
	_aseta(ch, a, w)


## Nilkan korkeus ja z sekä jalkaterän kallistus (rad, + = varpaat alas) jalan omassa vaiheessa u (0 = osuu maahan).
static func _jalka(u: float, v: float, tuki: float) -> Vector3:
	var aika := 1.0 / tahti(v)
	var matka := v * tuki * aika  # tukijalan matka taaksepäin
	var z0 := -0.27 * matka
	if u < tuki:
		return _tuki(u / tuki, z0, matka)
	# Heilahdus: irtoamisesta kantapää nousee pakaran suuntaan, polvi vie jalan eteen, ja se laskeutuu ennen maahan osumista
	# jo taaksepäin liikkuen. Hermite-käyrä pisteiden läpi.
	var irti := _tuki(1.0, z0, matka)
	var alas := _tuki(0.0, z0, matka)
	var h := clampf(v / 3.2, 0.5, 1.3)
	var kesto := (1.0 - tuki) * aika
	var ps := [irti, Vector3(0.22 + 0.2 * h, 0.42 * h, 1.15), Vector3(0.2 + 0.15 * h, 0.08 * h, 0.55),
		Vector3(0.15 + 0.05 * h, z0 - 0.05 * h, -0.1), alas]
	var ts := [0.0, 0.3, 0.58, 0.84, 1.0]
	var s := (u - tuki) / (1.0 - tuki)
	for i in 4:
		if s <= ts[i + 1]:
			var dt: float = ts[i + 1] - ts[i]
			var va := Vector3(0.9, v * kesto * 0.25, 1.5) if i == 0 else ((ps[i + 1] - ps[i - 1]) / (ts[i + 1] - ts[i - 1])) as Vector3
			var vb := Vector3(-0.35, v * kesto * 0.7, 0.0) if i == 3 else ((ps[i + 2] - ps[i]) / (ts[i + 2] - ts[i])) as Vector3
			return _hermite(ps[i], va * dt, ps[i + 1], vb * dt, (s - ts[i]) / dt)
	return alas


## Tukivaihe s 0..1: koko jalkapohja maassa, puolivälin jälkeen kantapää nousee päkiän varassa.
static func _tuki(s: float, z0: float, matka: float) -> Vector3:
	var kulma := 0.95 * smoothstep(0.4, 1.15, s)
	var nousu := NILKKA - PAKIA
	var pakia_z := z0 - PAKIA_EDESSA + matka * s
	return Vector3(PAKIA + nousu * cos(kulma) + PAKIA_EDESSA * sin(kulma), pakia_z + PAKIA_EDESSA * cos(kulma) - nousu * sin(kulma), kulma)


static func _hermite(a: Vector3, va: Vector3, b: Vector3, vb: Vector3, k: float) -> Vector3:
	var k2 := k * k
	var k3 := k2 * k
	return a * (2.0 * k3 - 3.0 * k2 + 1.0) + va * (k3 - 2.0 * k2 + k) + b * (3.0 * k2 - 2.0 * k3) + vb * (k3 - k2)


## Korkea polviasento: oikea polvi maassa lantion alla ja reisi pystyssä, vasen jalka edessä koko jalkapohjalla, ylävartalo
## suorana. Kädet riippuvat rentoina; vasemman voi viedä polvelle IK:lla.
static func polvistu(ch: Node3D, w: float) -> void:
	_aseta(ch, {"lantio": Vector3(0, 0.535, 0.03), "lantio_kierto": Basis(), "selka": Basis(Vector3.RIGHT, -0.04), "paa": Basis(),
		"nilkka_l": Vector3(-0.15, NILKKA, -0.41), "polvi_l": Vector3(-0.12, 0, -1), "jalka_l": 0.0, "varpaat_l": 0.0,
		"polvipiste_r": Vector3(0.13, POLVI_Y, 0.04), "nilkka_r": Vector3(0.13, 0.185, 0.47), "jalka_r": 1.15, "varpaat_r": 1.15,
		"olka_l": Vector3(-0.22, -1, -0.25).normalized(), "kyynar_l": Vector3(0.1, -0.45, -1).normalized(),
		"olka_r": Vector3(0.2, -1, 0.05).normalized(), "kyynar_r": Vector3(-0.02, -1, -0.45).normalized()}, w)


## Asento a luustolle painolla w. Luut lasketaan lepoasennosta juuresta alkaen, joten tulos ei riipu animaatiosta.
static func _aseta(ch: Node3D, a: Dictionary, w: float) -> void:
	var sk: Skeleton3D = ch.skeleton
	var m: Transform3D = ch.model.transform * sk.transform
	var mb := m.basis.orthonormalized()
	var inv := m.affine_inverse()
	var ennen := {}
	for luu: String in LUUT:
		var i := sk.find_bone(luu)
		ennen[i] = sk.get_bone_pose_rotation(i)
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
	var lantio := sk.find_bone("pelvis")
	var paikka := sk.get_bone_pose_position(lantio)
	var vanhempi := sk.get_bone_global_pose(sk.get_bone_parent(lantio))
	sk.set_bone_pose_position(lantio, paikka.lerp(vanhempi.affine_inverse() * (inv * (a.lantio as Vector3)), w))
	# Keskivartalo: kierto lepoasennosta hahmon avaruudessa, selkä taipuu nikama kerrallaan.
	var selka := {"pelvis": a.lantio_kierto, "spine_01": (a.lantio_kierto as Basis).slerp(a.selka, 0.33),
		"spine_02": (a.lantio_kierto as Basis).slerp(a.selka, 0.67), "spine_03": a.selka, "neck_01": (a.selka as Basis).slerp(a.paa, 0.6), "Head": a.paa}
	for luu: String in selka:
		var i := sk.find_bone(luu)
		ch._set_global_rot(i, mb.inverse() * (selka[luu] as Basis) * mb * sk.get_bone_global_rest(i).basis)
	for lr: String in ["_l", "_r"]:
		_suuntaa(ch, "upperarm" + lr, "lowerarm" + lr, mb.inverse() * (a["olka" + lr] as Vector3))
		_suuntaa(ch, "lowerarm" + lr, "hand" + lr, mb.inverse() * (a["kyynar" + lr] as Vector3))
		var lonkka: Vector3 = ch.bone_position("thigh" + lr)
		var nilkka: Vector3 = a["nilkka" + lr]
		var polvi: Vector3 = a["polvipiste" + lr] if a.has("polvipiste" + lr) else _polvi(ch, lr, lonkka, nilkka, a["polvi" + lr])
		_suuntaa(ch, "thigh" + lr, "calf" + lr, mb.inverse() * (polvi - lonkka))
		_suuntaa(ch, "calf" + lr, "foot" + lr, mb.inverse() * (nilkka - (ch.bone_position("calf" + lr) as Vector3)))
		var kallistus := Basis(Vector3.RIGHT, -float(a["jalka" + lr]))
		var i_jalka := sk.find_bone("foot" + lr)
		ch._set_global_rot(i_jalka, mb.inverse() * kallistus * mb * sk.get_bone_global_rest(i_jalka).basis)
		var i_varpaat := sk.find_bone("ball" + lr)
		ch._set_global_rot(i_varpaat, mb.inverse() * Basis(Vector3.RIGHT, float(a["varpaat" + lr])) * kallistus * mb * sk.get_bone_global_rest(i_varpaat).basis)
	if w < 1.0:
		for i: int in ennen:
			sk.set_bone_pose_rotation(i, (ennen[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), w))


## Polven paikka lonkan ja nilkan välissä: taipuu suuntaan eteen.
static func _polvi(ch: Node3D, lr: String, lonkka: Vector3, nilkka: Vector3, eteen: Vector3) -> Vector3:
	var reisi := lonkka.distance_to(ch.bone_position("calf" + lr))
	var saari := (ch.bone_position("calf" + lr) as Vector3).distance_to(ch.bone_position("foot" + lr))
	var valis := nilkka - lonkka
	var d := clampf(valis.length(), 0.05, (reisi + saari) * 0.998)
	var suunta := valis.normalized()
	var ulos := (eteen - suunta * eteen.dot(suunta)).normalized()
	var ca := clampf((reisi * reisi + d * d - saari * saari) / (2.0 * reisi * d), -1.0, 1.0)
	return lonkka + (suunta * ca + ulos * sqrt(1.0 - ca * ca)) * reisi


## Kiertää luuta lyhintä kaarta niin, että sen kärki (lapsi) osoittaa suuntaan (luuston avaruudessa).
static func _suuntaa(ch: Node3D, luu: String, lapsi: String, suunta: Vector3) -> void:
	var sk: Skeleton3D = ch.skeleton
	var i := sk.find_bone(luu)
	var g := sk.get_bone_global_pose(i)
	var nyt := sk.get_bone_global_pose(sk.find_bone(lapsi)).origin - g.origin
	ch._set_global_rot(i, Basis(ch._arc(nyt, suunta)) * g.basis)
