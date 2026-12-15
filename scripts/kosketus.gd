extends CanvasLayer
## Kosketusohjaus puhelimelle: ruudun reunoille piirretyt napit painavat samoja toimintoja kuin näppäimet
## (Input.action_press), joten harjoituksen ja taukovalikon logiikka ei tiedä kosketuksesta mitään.
## Näkyvissä on vain se, mitä vaihe tarvitsee: E ja tauko aina, nuolet valinnoissa ja suuntauksessa, muut
## johtajan komennoissa ja suuntaajan ruuveilla. Napeissa on näppäimen nimi, joten vihjerivi pätee sellaisenaan.
## Näkyy vain kosketusnäytöllä (tai `--kosketus`).

const MG := preload("res://scripts/mg_draw.gd")

var main: Node  # main.gd: game ja _tauko luetaan sieltä
var _view: Control
var _napit: Array = []  # [toiminto, Rect2]; toiminto "esc" = Esc-näppäin
var _sormet := {}  # kosketuksen index -> toiminto
var _vapauta: Array = []  # irrotetaan vasta seuraavassa ruudussa, ettei nopea napautus jää is_action_just_pressedilta


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_piirra)
	add_child(_view)


func _process(_delta: float) -> void:
	for a: String in _vapauta:
		if not a in _sormet.values():
			_irrota(a)
	_vapauta.clear()
	_asettele()
	_view.queue_redraw()


## Napit tämän hetken vaiheen mukaan.
func _asettele() -> void:
	var s := _view.size
	var k := s.y / 720.0
	var game: Node = main.game if is_instance_valid(main.game) else null
	var tauko: bool = main._tauko != null and is_instance_valid(main._tauko)
	var phase := String(game.phase) if game != null else ""
	var johtaja := game != null and String(game.role) == "johtaja"
	var komento := johtaja and phase in ["kasky", "havainto", "ammunta"]
	var ruuvit := not johtaja and phase in ["kasky", "suuntaus"]
	if game != null:
		game.kosketus = true
	if game != null and game.get("_keys") != null:  # vihjerivi napit väliin
		game._keys.left = 280 * k
		game._keys.right = 352 * k
	_napit.clear()
	_napit.append(["esc", Rect2(14 * k, 142 * k, 72 * k, 60 * k)])  # tilanneruudun alla
	_napit.append(["interact", Rect2(s.x - 164 * k, s.y - 164 * k, 150 * k, 150 * k)])
	if tauko or phase == "rooli" or komento or ruuvit:
		var c := Vector2(136 * k, s.y - 136 * k)  # nuoliristi
		var n := 86 * k
		for p: Array in [["forward", Vector2(0, -1)], ["back", Vector2(0, 1)], ["left", Vector2(-1, 0)], ["right", Vector2(1, 0)]]:
			_napit.append([p[0], Rect2(c + p[1] * n - Vector2(n, n) * 0.47, Vector2(n, n) * 0.94)])
	if tauko:
		return
	var pieni := func(sarake: int, rivi: int) -> Rect2:  # 2×2-ruudukko E:n vasemmalla puolella
		return Rect2(s.x - (172 + 86 * (sarake + 1)) * k, s.y - (14 + 76 + 84 * rivi) * k, 80 * k, 76 * k)
	if phase in ["varustus", "pystytys", "havainto_info", "kasky", "havainto", "ammunta"]:
		_napit.append(["bell", pieni.call(0, 0)])
	if (komento and phase == "kasky") or (ruuvit and phase == "suuntaus"):
		_napit.append(["sprint", pieni.call(1, 0)])
		_napit.append(["punch", pieni.call(1, 1)])
		_napit.append(["kick", pieni.call(0, 1)])
	if johtaja and phase in ["kasky", "havainto"]:
		_napit.append(["jump", Rect2(s.x - 164 * k, s.y - 254 * k, 150 * k, 80 * k)])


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
			_vapauta.append(_sormet[t.index])
			_sormet.erase(t.index)
			get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:  # sormi liukuu nuolelta toiselle
		var d := ev as InputEventScreenDrag
		if _sormet.has(d.index):
			var a := _osuma(d.position)
			if a != "" and a != _sormet[d.index]:
				_vapauta.append(_sormet[d.index])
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
		Input.action_press(a)


func _irrota(a: String) -> void:
	if a == "esc":
		_esc(false)
	else:
		Input.action_release(a)


## Harjoitus ja taukovalikko lukevat Escin näppäimenä (Input.is_key_pressed), eivät toimintona.
func _esc(alas: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = alas
	Input.parse_input_event(e)


func _piirra() -> void:
	var k := _view.size.y / 720.0
	var font := ThemeDB.fallback_font
	for n: Array in _napit:
		var a: String = n[0]
		var r: Rect2 = n[1]
		var alhaalla := a in _sormet.values()
		MG.box(_view, r, Color(0.95, 0.85, 0.4, 0.45) if alhaalla else Color(0.07, 0.08, 0.06, 0.55), int(14 * k), 0,
			Color(0.8, 0.75, 0.45, 0.8), 2)
		var teksti: String = {"esc": "II", "forward": "↑", "back": "↓", "left": "←", "right": "→"}.get(a, "")
		if teksti == "":
			teksti = Settings.action_key(a)
		var koko := int((40 if a == "interact" or teksti.length() <= 2 else 18) * k)
		if a != "interact" and teksti.length() > 5:  # "Välilyönti": pienempi, mahtuu nappiin
			koko = int(15 * k)
		var w := font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x
		_view.draw_string(font, r.get_center() + Vector2(-w * 0.5, koko * 0.35), teksti, HORIZONTAL_ALIGNMENT_LEFT, -1,
			koko, Color(0.97, 0.95, 0.88))
