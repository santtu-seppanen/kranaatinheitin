extends RefCounted
## Raskaan heittimen maalialueen linnoitteet: hirsikorsut maakumpujen alla, säkkirintasuoja etuhaudassa ja piikkilankaesteet.
## Koordinaatit ovat maalin omia (origo ryhmän keskellä, +Z kohti heitintä). Juoksuhaudat ovat samat kuin muilla maaleilla
## (korpi.gd MAALIN_HAUDAT). Liikkumattomat osat yhdistetään (B.merge); jokainen korsu on oma solmunsa, koska se voi sortua.

const B := preload("res://scripts/build.gd")
const Korpi := preload("res://scripts/korpi.gd")

## Korsut maaleittain: [paikka, koko]. Ensimmäinen on hautojen takana, muut konekivääripesäkkeinä edessä.
const KORSUT := [
	[[Vector3(0, 0, -12.5), 1.25], [Vector3(-9.5, 0, 10.5), 1.0], [Vector3(9.5, 0, 10.5), 1.0]],
	[[Vector3(0, 0, -12.5), 1.1], [Vector3(-9.5, 0, 10.5), 1.0]],
	[[Vector3(0, 0, -12.5), 1.4], [Vector3(-9.5, 0, -14.0), 1.0], [Vector3(-9.5, 0, 10.5), 1.0], [Vector3(9.5, 0, 10.5), 1.0]],
]
const ESTEET_Z := [15.5, 19.5]  # piikkilankaesteet
const ESTEEN_X := Vector2(-24.0, 18.0)  # esteen päät: oikealla jää tie vapaaksi
const SADE := 3.3  # korsun kummun säde (m, koko 1)
const SUORA := 1.5  # iskemä näin lähellä kumpua sorruttaa korsun (m): 120 mm:n täysosuma
const HIRSI := Color(0.36, 0.26, 0.17)
const SAKKI := Color(0.40, 0.36, 0.25)
const LANKA := Color(0.23, 0.22, 0.21)

static var _kumpu: ArrayMesh


## Onko kohta l (maalin koordinaatit) vapaa linnoitteista: puut, kivet ja kasvit väistävät.
static func vapaa(ti: int, l: Vector3, vara: float) -> bool:
	for k: Array in KORSUT[ti]:
		if (k[0] as Vector3).distance_to(l) < SADE * float(k[1]) + vara:
			return false
	if l.x > ESTEEN_X.x - vara and l.x < ESTEEN_X.y + vara:
		for z: float in ESTEET_Z:
			if absf(l.z - z) < 0.8 + vara:
				return false
	return true


## Maakumpu: loiva kupu, edestä (+Z) katkaistu hirsiseinää varten. Sammalta päällä, multaa reunoilla.
static func _kummun_verkko() -> ArrayMesh:
	if _kumpu != null:
		return _kumpu
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 32
	var renkaat := [0.0, 0.25, 0.5, 0.68, 0.82, 0.93, 1.0, 1.12]
	for r: float in renkaat:
		for i in seg + 1:
			var a := TAU * (i % seg) / seg
			var p := Vector2(sin(a), cos(a)) * r * SADE
			p.y = minf(p.y, 1.75)  # suora etureuna
			var kohina := Korpi._mattaat.get_noise_2d(p.x * 3.0 + 40.0, p.y * 3.0)
			var y := 1.75 * (1.0 - pow(minf(r, 1.0), 3.2)) + kohina * 0.22 * (1.0 if r < 1.0 else 0.0) - (0.3 if r > 1.0 else 0.0)
			st.set_color(Korpi.MULTA.lerp(Korpi.SAMMAL.lerp(Korpi.SAMMAL_VAALEA, clampf(0.4 + kohina * 1.5, 0.0, 1.0)),
				(1.0 - smoothstep(0.6, 1.0, r)) * clampf(0.75 + kohina, 0.0, 1.0)))
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, y, p.y))
	for j in renkaat.size() - 1:
		for i in seg:
			var k := j * (seg + 1) + i
			for q in [k, k + seg + 2, k + seg + 1, k, k + 1, k + seg + 2]:
				st.add_index(q)
	st.generate_normals()
	_kumpu = st.commit()
	return _kumpu


static func _korsu(juuri: Node3D, koko: float) -> Node3D:
	var n := Node3D.new()
	juuri.add_child(n)
	n.scale = Vector3.ONE * koko
	var kumpu := MeshInstance3D.new()
	kumpu.mesh = _kummun_verkko()
	kumpu.material_override = Korpi.materiaali("maasto")
	n.add_child(kumpu)
	var puu := Node3D.new()
	n.add_child(puu)
	# Hirsiseinä ja ampuma-aukko: aukon kohdalla hirret ovat katkaistuina sen kummallakin puolella.
	for i in 7:
		var y := 0.1 + i * 0.2
		var savy := HIRSI.darkened(0.12 * (i % 3))
		for osa: Array in ([[0.0, 4.2]] if i < 3 or i > 4 else [[-1.45, 1.3], [1.45, 1.3]]):
			B.mesh(puu, B.cyl(0.105, 0.105, osa[1], 8), Vector3(osa[0], y, 1.95), savy, Vector3(0, 0, 90))
	B.mesh(puu, B.boxm(Vector3(1.7, 0.42, 0.06)), Vector3(0, 0.8, 1.84), Color(0.02, 0.02, 0.018))
	for sx: float in [-2.05, -0.85, 0.85, 2.05]:  # pystytolpat
		B.mesh(puu, B.cyl(0.1, 0.11, 1.6, 8), Vector3(sx, 0.75, 2.1), HIRSI.darkened(0.2))
	for i in 15:  # kattohirsien päät
		B.mesh(puu, B.cyl(0.1, 0.1, 1.5, 7), Vector3(-2.1 + i * 0.3, 1.5, 1.65), HIRSI.lightened(0.06 * (i % 2)), Vector3(90, 0, 0))
	for i in 9:  # turvesäkit katon reunalla
		B.mesh(puu, B.sphere(0.26, 8), Vector3(-1.9 + i * 0.475, 1.68, 1.5), SAKKI.darkened(0.1 * (i % 3))).scale = Vector3(1.0, 0.5, 0.8)
	B.tube(puu, Vector3(0.1, 0.82, 1.7), Vector3(0.1, 0.85, 2.75), 0.045, Color(0.12, 0.13, 0.12))  # konekiväärin vaippa
	B.merge(puu)
	return n


## Linnoitteet maalin juureen. maa(l): maaston korkeus maalin koordinaateissa kohdassa l. Palauttaa korsut: {n, p, sade, rikki}.
static func rakenna(juuri: Node3D, ti: int, maa: Callable) -> Array:
	var korsut: Array = []
	for k: Array in KORSUT[ti]:
		var n := _korsu(juuri, k[1])
		n.position = k[0] + Vector3(0, maa.call(k[0]) - 0.05, 0)
		korsut.append({"n": n, "sade": SADE * float(k[1]), "koko": float(k[1]), "rikki": false})
	var muut := Node3D.new()
	juuri.add_child(muut)
	# Hiekkasäkit etuhaudan rintasuojana.
	var hauta: Array = Korpi.MAALIN_HAUDAT[0]
	for i in hauta.size() - 1:
		var a: Vector2 = hauta[i]
		var b: Vector2 = hauta[i + 1]
		var maara := int(a.distance_to(b) / 0.55)
		for j in maara:
			for kerros in 2:
				var q := a.lerp(b, (j + 0.5 * kerros) / maara) + Vector2(0, 1.25)
				var p := Vector3(q.x, 0, q.y)
				p.y = float(maa.call(p)) + Korpi.kohouma(q) + 0.12 + kerros * 0.2
				B.mesh(muut, B.sphere(0.3, 8), p, SAKKI.darkened(0.08 * ((i + j + kerros) % 4)),
					Vector3(0, rad_to_deg(-(b - a).angle()), 0)).scale = Vector3(1.05, 0.42, 0.62)
	# Piikkilanka: paalut ja niiden välissä ristikkäiset langat.
	for z: float in ESTEET_Z:
		var edellinen := Vector3.INF
		var x := ESTEEN_X.x
		var i := 0
		while x <= ESTEEN_X.y:
			var p := Vector3(x, 0, z + 0.35 * (i % 2))
			p.y = float(maa.call(p)) + Korpi.kohouma(Vector2(p.x, p.z))
			B.mesh(muut, B.cyl(0.035, 0.05, 1.3, 6), p + Vector3(0, 0.6, 0), HIRSI.darkened(0.15), Vector3((i * 37) % 13 - 6, 0, (i * 53) % 11 - 5))
			if edellinen != Vector3.INF:
				for v: Array in [[0.3, 0.3], [0.7, 0.7], [1.1, 1.1], [0.15, 1.1], [1.1, 0.15]]:
					B.tube(muut, edellinen + Vector3(0, v[0], 0), p + Vector3(0, v[1], 0), 0.014, LANKA)
			edellinen = p
			x += 2.1
			i += 1
	B.merge(muut)
	return korsut


## Sortunut korsu saman kummun tilalle: kuoppa ja sikin sokin jääneet hirret.
static func raunio(korsu: Dictionary) -> void:
	var n: Node3D = korsu.n
	for c in n.get_children():
		c.queue_free()
	var kuoppa := MeshInstance3D.new()
	kuoppa.mesh = Korpi.kuoppa()
	kuoppa.material_override = Korpi.materiaali("maasto")
	kuoppa.scale = Vector3(1.75, 2.4, 1.75)
	kuoppa.position.y = 0.1
	n.add_child(kuoppa)
	var puu := Node3D.new()
	n.add_child(puu)
	var r := RandomNumberGenerator.new()
	r.seed = hash(n.position)
	for i in 13:
		var a := r.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.3, 2.2)
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(0.05, 0.75), r.randf_range(-1, 1)).normalized() * r.randf_range(0.8, 1.7)
		B.tube(puu, p + Vector3(0, 0.15, 0), p + d + Vector3(0, 0.15, 0), 0.1, HIRSI.darkened(r.randf_range(0.2, 0.65)))
	B.merge(puu)
