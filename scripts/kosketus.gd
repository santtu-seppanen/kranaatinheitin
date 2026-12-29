extends CanvasLayer
## Kosketusohjaus puhelimelle: ruudun reunoille piirretyt napit painavat samoja toimintoja kuin näppäimet
## (Input.action_press), joten harjoituksen ja taukovalikon logiikka ei tiedä kosketuksesta mitään.
## Näkyvissä on vain se, mitä vaihe tarvitsee: vahvistus (Enter) ja tauko aina, nuolet valinnoissa ja suuntauksessa,
## kiikari johtajalla ja Shift suuntaajan ruuveilla. Näppäinohjerivi on puhelimella piilossa.
## Näkyy vain kosketusnäytöllä (tai `--kosketus`).

var main: Node  # main.gd: game ja _tauko luetaan sieltä
var _view: Control
var _napit: Array = []  # [toiminto, Rect2]; toiminto "esc" = Esc-näppäin
var _sormet := {}  # kosketuksen index -> toiminto
var _vapauta: Array = []  # [toiminto, ruutuja jäljellä]: nopea napautus pidetään pohjassa 2 ruutua, ettei se jää huomaamatta


func _ready() -> void:
	add_to_group("kosketus")  # laskijan hiiriasettelu ohittaa nappien kohdat
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_piirra)
	add_child(_view)


func _process(_delta: float) -> void:
	for i in range(_vapauta.size() - 1, -1, -1):
		var v: Array = _vapauta[i]
		v[1] -= 1
		if v[1] > 0:
			continue
		if not v[0] in _sormet.values():
			_irrota(v[0])
		_vapauta.remove_at(i)
	_asettele()
	_view.queue_redraw()


## Napit tämän hetken vaiheen mukaan. Oikealla iso vahvistusnappi ja sen vieressä pienet: NOPEA (Shift: suuntaajan
## ruuvit ja johtajan lomakkeen luvut) ja johtajalla KIIKARI. Vasemmalla nuoliristi. J/K:ta ei tarvita.
func _asettele() -> void:
	var s := _view.size if _view.size.y > 10.0 else get_viewport().get_visible_rect().size  # ilman ikkunaa koko 0
	var k := s.y / 720.0
	var game: Node = main.game if is_instance_valid(main.game) else null
	var tauko: bool = main._tauko != null and is_instance_valid(main._tauko)
	var phase := String(game.phase) if game != null else ""
	var johtaja := game != null and String(game.role) == "johtaja"
	var komento := johtaja and phase in ["kasky", "havainto", "ammunta"]
	var ruuvit := not johtaja and phase in ["kasky", "suuntaus"]
	if game != null:
		game.kosketus = true
	_napit.clear()
	_napit.append(["esc", Rect2(18 * k, 142 * k, 64 * k, 64 * k)])  # tilanneruudun alla
	var e := Vector2(s.x - 100 * k, s.y - 100 * k)
	var asemaan: bool = game != null and game.call("asematehtava") != null
	_napit.append(["interact", Rect2(e - Vector2(75, 75) * k, Vector2(150, 150) * k)])
	if tauko or phase in ["taso", "menetelma", "rooli"] or komento or ruuvit or asemaan:
		var c := Vector2(150 * k, s.y - 150 * k)  # nuoliristi: palojen kärjet kohti keskustaa
		var n := 92 * k
		for p: Array in [["forward", Vector2(0, -1)], ["back", Vector2(0, 1)], ["left", Vector2(-1, 0)], ["right", Vector2(1, 0)]]:
			_napit.append([p[0], Rect2(c + p[1] * n * 0.56 - Vector2(n, n) * 0.5, Vector2(n, n))])
	if tauko:
		return
	var kaari := func(kulma: float) -> Rect2:
		var p := e + Vector2.from_angle(deg_to_rad(kulma)) * 160 * k
		return Rect2(p - Vector2(40, 40) * k, Vector2(80, 80) * k)
	var lomake: bool = game != null and game.call("kirja_auki")
	var y := maxf(142.0, float(game.get("_status_ala")) + 6.0) if game != null else 142.0  # tilanneruudun alle
	if game != null and game.call("kirjanappi_kaytossa"):
		_napit.append(["poytakirja", Rect2(96 * k, y * k, 64 * k, 64 * k)])  # tauon vieressä
	if game != null and game.call("voi_palata"):
		_napit.append(["takaisin", Rect2(174 * k, y * k, 64 * k, 64 * k)])
	if (ruuvit and phase == "suuntaus") or lomake or asemaan:  # nopeutus: suuntaajan ruuvit, johtajan lomakkeen luvut
		_napit.append(["sprint", kaari.call(240.0)])
	if game != null and game.call("_saa_nakyvissa"):  # laskennan ohjeet
		_napit.append(["hint", kaari.call(280.0)])
	if komento:
		_napit.append(["jump", kaari.call(200.0)])
		if game.get("_kiikari_hold") and game.call("vaikea"):  # lomake on kiinni, joten NOPEA ei ole tässä
			_napit.append(["hint", kaari.call(240.0)])
		if game.get("_kiikari_hold") and not game.call("koord"):
			_napit.append(["fingers", kaari.call(280.0)])


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed:
			var a := _osuma(t.position)
			if a != "":
				_sormet[t.index] = a
				_paina(a)
				get_viewport().set_input_as_handled()
		elif _sormet.has(t.index):
			_vapauta.append([_sormet[t.index], 2])
			_sormet.erase(t.index)
			get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:  # sormi liukuu nuolelta toiselle
		var d := ev as InputEventScreenDrag
		if _sormet.has(d.index):
			var a := _osuma(d.position)
			if a != "" and a != _sormet[d.index]:
				_vapauta.append([_sormet[d.index], 2])
				_sormet[d.index] = a
				_paina(a)
			get_viewport().set_input_as_handled()


func _osuma(p: Vector2) -> String:
	for n: Array in _napit:
		if (n[1] as Rect2).grow(6.0).has_point(p):
			return n[0]
	return ""


func _paina(a: String) -> void:
	if a == "esc":
		_esc(true)
	else:
		_toiminto(a, true)


func _irrota(a: String) -> void:
	if a == "esc":
		_esc(false)
	else:
		_toiminto(a, false)


## Toiminto syötetapahtumana kuten oikea näppäin: Input käsittelee sen ruudun alussa, joten "juuri painettu" osuu
## samaan ruutuun kaikille lukijoille (suora action_press kesken ruudun jäi pelin huomaamatta ilman ikkunaa).
func _toiminto(a: String, alas: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = alas
	Input.parse_input_event(e)


## Harjoitus ja taukovalikko lukevat Escin näppäimenä (Input.is_key_pressed), eivät toimintona.
func _esc(alas: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = alas
	Input.parse_input_event(e)


const KUVAT := {"forward": "dpad_element_north", "back": "dpad_element_south", "left": "dpad_element_west",
	"right": "dpad_element_east"}
var _kuvat := {}


## Kenneyn Mobile Controls -kuvat (assets/kosketus, CC0): nuoliristin palat ja pyöreä nappi korostuksineen.
func _kuva(nimi: String) -> Texture2D:
	if not _kuvat.has(nimi):
		_kuvat[nimi] = load("res://assets/kosketus/%s.png" % nimi)
	return _kuvat[nimi]


func _piirra() -> void:
	var k := maxf(_view.size.y, 10.0) / 720.0
	var font := ThemeDB.fallback_font
	for n: Array in _napit:
		var a: String = n[0]
		var r: Rect2 = n[1]
		var alhaalla := a in _sormet.values()
		var pohja: String = KUVAT.get(a, "button_circle")
		var vari := Color(1.25, 1.25, 1.25, 0.95) if alhaalla else Color(1, 1, 1, 0.8)
		_view.draw_texture_rect(_kuva(pohja), r, false, vari)
		if alhaalla:
			_view.draw_texture_rect(_kuva(pohja + "_highlight"), r, false)
		if KUVAT.has(a):  # kuvan oma nuoli on pieni ja himmeä: selvä valkoinen kolmio päälle
			var suunta: Vector2 = {"forward": Vector2.UP, "back": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[a]
			var c := r.get_center() + suunta * r.size.x * 0.06
			var p := suunta * r.size.x * 0.16
			var q := Vector2(-p.y, p.x)
			_view.draw_colored_polygon(PackedVector2Array([c + p, c - p * 0.6 + q, c - p * 0.6 - q]), Color(0.97, 0.95, 0.88, 0.95))
			continue
		if a == "esc":
			_view.draw_texture_rect(_kuva("icon_pause"), r.grow(-r.size.x * 0.24), false, Color(0.97, 0.95, 0.88))
			continue
		var teksti := _nimi(a)
		var koko := int((30 if a == "interact" else 26) * k)
		var w := font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x
		var mahtuu := r.size.x * 0.78
		if w > mahtuu:  # pitkä nimi pienemmällä, mahtuu ympyrään
			koko = int(koko * mahtuu / w)
			w = font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x
		_view.draw_string(font, r.get_center() + Vector2(-w * 0.5, koko * 0.35), teksti, HORIZONTAL_ALIGNMENT_LEFT, -1,
			koko, Color(0.97, 0.95, 0.88))


## Napin nimi: vahvistus näppäimen mukaan (Enter), muut sen mukaan mitä ne tekevät, koska puhelimella ei ole
## näppäinohjeita.
func _nimi(a: String) -> String:
	match a:
		"jump":
			return "TJ" if is_instance_valid(main.game) and main.game.koord() else "KIIKARI"
		"sprint":
			return "NOPEA"
		"poytakirja":
			return "KIRJA"
		"takaisin":
			return "TAKAISIN"
		"hint":
			return "VIHJE"
		"fingers":
			return main.game.Sormimitta.TAVAT[main.game.seuraava_mittatapa()].napissa if is_instance_valid(main.game) else ""
	return Settings.action_key(a)
