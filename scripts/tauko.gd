extends CanvasLayer
## Taukovalikko (Esc harjoituksen aikana): peli pysähtyy ja pelaaja voi jatkaa, aloittaa uuden harjoituksen,
## säätää ääntä, kuvaa ja laatua tai lopettaa pelin. Ilman tätä pelistä ei pääse pois muuten kuin sulkemalla
## ikkunan, eivätkä asetukset olleet säädettävissä mistään.
## Ulkoasu on sama kuin harjoituksen omissa laatikoissa (mg_draw.gd): tumma laatikko, keltainen reunus.

signal valittu(mita: String)  # "jatka", "uusi", "lopeta"

const MG := preload("res://scripts/mg_draw.gd")

## Rivit: tunnus, teksti, tyyppi ("toiminto" tai asetuksen avain).
const RIVIT := [
	["jatka", "JATKA", "toiminto"],
	["uusi", "UUSI HARJOITUS", "toiminto"],
	["vol_master", "ÄÄNI", "liuku"],
	["fullscreen", "KOKO RUUTU", "kytkin"],
	["quality", "GRAFIIKKA", "porras"],
	["ei_maalialuetta", "ÄLÄ NÄYTÄ MAALIALUETTA", "kytkin"],
	["lopeta", "LOPETA PELI", "toiminto"],
]

var kosketus := false  # puhelimella ei näytetä näppäinohjetta
var _rivit: Array = RIVIT
var _sel := 0
var _esc_prev := true  # valikko avattiin Esc:llä: sama painallus ei saa sulkea sitä heti
var _view: Control


func _ready() -> void:
	layer = 20
	if OS.has_feature("web"):  # selaimessa quit vain jäädyttää kuvan: sivu suljetaan selaimesta
		_rivit = RIVIT.filter(func(r: Array) -> bool: return r[0] != "lopeta")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_ui)
	add_child(_view)
	get_tree().paused = true


func _exit_tree() -> void:
	get_tree().paused = false


## Näppäimet luetaan kyselemällä (kuten harjoituksessakin), jotta valikko toimii pysäytetyssä puussa ja testi voi
## painaa näppäimiä Input.action_press:llä.
func _process(_delta: float) -> void:
	var esc := Input.is_key_pressed(KEY_ESCAPE)
	var esc_uusi := esc and not _esc_prev
	_esc_prev = esc
	if esc_uusi:
		_valitse("jatka")
		return
	var ennen := _sel
	if Input.is_action_just_pressed("forward"):
		_sel = (_sel + _rivit.size() - 1) % _rivit.size()
	elif Input.is_action_just_pressed("back"):
		_sel = (_sel + 1) % _rivit.size()
	elif Input.is_action_just_pressed("left"):
		_saada(-1)
	elif Input.is_action_just_pressed("right"):
		_saada(1)
	elif Input.is_action_just_pressed("interact"):
		var rivi: Array = _rivit[_sel]
		if rivi[2] == "toiminto":
			_valitse(String(rivi[0]))
			return
		_saada(1)
	_view.queue_redraw()
	if ennen != _sel:
		_view.queue_redraw()


func _valitse(mita: String) -> void:
	valittu.emit(mita)
	queue_free()


## Asetuksen muutos valitulla rivillä (vasen/oikea tai E kytkimellä).
func _saada(suunta: int) -> void:
	var rivi: Array = _rivit[_sel]
	match String(rivi[2]):
		"liuku":
			Settings.set_v(rivi[0], clampf(float(Settings.get_v(rivi[0])) + 0.1 * suunta, 0.0, 1.0))
		"kytkin":
			Settings.set_v(rivi[0], not bool(Settings.get_v(rivi[0])))
		"porras":
			var q := int(Settings.get_v(rivi[0])) + suunta
			Settings.set_v(rivi[0], wrapi(q, 0, Settings.QUALITY.size()))


func _arvo(rivi: Array) -> String:
	match String(rivi[2]):
		"liuku":
			return "%d %%" % roundi(float(Settings.get_v(rivi[0])) * 100.0)
		"kytkin":
			return "kyllä" if bool(Settings.get_v(rivi[0])) else "ei"
		"porras":
			return String(Settings.QUALITY[clampi(int(Settings.get_v(rivi[0])), 0, Settings.QUALITY.size() - 1)])
	return ""


func _draw_ui() -> void:
	var s := _view.size
	var k: float = clampf(s.y / 720.0, 0.6, 2.0)
	var font := ThemeDB.fallback_font
	_view.draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.05, 0.04, 0.6))
	var lev := 460.0 * k
	var kork := (90.0 + _rivit.size() * 46.0) * k
	var r := Rect2(Vector2((s.x - lev) * 0.5, (s.y - kork) * 0.5), Vector2(lev, kork))
	MG.kentta(_view, r, k)
	_view.draw_string(font, r.position + Vector2(24 * k, 44 * k), "TAUKO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k),
		Color(0.95, 0.85, 0.4))
	for i in _rivit.size():
		var rivi: Array = _rivit[i]
		var y := r.position.y + (82.0 + i * 46.0) * k
		var valittu_rivi := i == _sel
		if valittu_rivi:
			MG.box(_view, Rect2(r.position.x + 12 * k, y - 26 * k, lev - 24 * k, 36 * k), Color(0.95, 0.85, 0.4, 0.22),
				int(8 * k), 0, Color(0.95, 0.85, 0.4), 2)
		var vari := Color(0.97, 0.95, 0.88) if valittu_rivi else Color(0.82, 0.8, 0.74)
		_view.draw_string(font, Vector2(r.position.x + 28 * k, y), String(rivi[1]), HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(21 * k), vari)
		var arvo := _arvo(rivi)
		if arvo != "":
			var leveys := font.get_string_size(arvo, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21 * k)).x
			_view.draw_string(font, Vector2(r.position.x + lev - 28 * k - leveys, y), arvo, HORIZONTAL_ALIGNMENT_LEFT, -1,
				int(21 * k), Color(0.95, 0.85, 0.4) if valittu_rivi else vari)
	if kosketus:
		return
	var ohje := "%s valitse   %s muuta   %s hyväksy   Esc jatka" % [Settings.pair("forward", "back"),
		Settings.pair("left", "right"), Settings.cap("interact")]
	_view.draw_string(font, Vector2(r.position.x + 24 * k, r.position.y + kork - 16 * k), ohje, HORIZONTAL_ALIGNMENT_LEFT,
		-1, int(16 * k), Color(0.75, 0.73, 0.66))
