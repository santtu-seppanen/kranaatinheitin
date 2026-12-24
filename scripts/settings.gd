extends Node
## Asetukset ja näppäimet, autoload "Settings". Kevennetty versio Normipäivä-pelin asetuksista: tässä pelissä on vain
## heitinharjoitus, joten mukana ovat sen tarvitsemat toiminnot, laatuporras (grafiikka) ja äänenvoimakkuudet.

const PATH := "user://settings.cfg"
const QUALITY := ["Erittäin matala", "Matala", "Keski", "Korkea"]
const SLOTS := 2
## Toiminnot: [toiminnot, nimi asetuksissa, oletusnäppäimet]
const KEY_ROWS := [
	[["forward"], "Eteen", [KEY_UP, KEY_W]],
	[["back"], "Taakse", [KEY_DOWN, KEY_S]],
	[["left"], "Vasemmalle", [KEY_LEFT, KEY_A]],
	[["right"], "Oikealle", [KEY_RIGHT, KEY_D]],
	[["sprint"], "Hienosäätö", [KEY_SHIFT, 0]],
	[["jump"], "Kiikari", [KEY_SPACE, 0]],
	[["hint"], "Vihje (kiikari, sääsanoma)", [KEY_H, 0]],
	[["fingers"], "Piirukiikari / sormet", [KEY_F, 0]],
	[["poytakirja"], "Tulikomentopöytäkirja", [KEY_P, 0]],
	[["interact"], "Toiminto", [KEY_ENTER, KEY_E]],  # Enter vahvistaa; E toimii yhä
	[["takaisin"], "Takaisin edelliseen", [KEY_BACKSPACE, 0]],
	[["punch"], "Valinta ylös", [KEY_J, 0]],
	[["kick"], "Valinta alas", [KEY_K, 0]],
]
const KEY_NAMES := {KEY_SPACE: "Välilyönti", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←",
	KEY_RIGHT: "→", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_ENTER: "Enter", KEY_BACKSPACE: "Askelpalautin"}
## Ohjeteksteissä oletuskirjain hakasulkeissa ([E]) vaihtuu käyttäjän valitsemaan näppäimeen.
const HINT_KEYS := {"E": "interact", "J": "punch", "K": "kick"}

var values := {
	"fullscreen": false,
	"vsync": true,
	"ei_maalialuetta": false,  # true: sarjan iskemiä ei näytetä maalikameralla
	"quality": 3,  # 0 erittäin matala (ei auringon varjoja), 1 matala, 2 keski, 3 korkea
	"render_scale": 1.0,
	"show_fps": false,
	"vol_master": 0.9,
	"vol_sfx": 0.9,
	"keys": {},  # vaihdetut näppäimet: rivin ensimmäinen toiminto -> [näppäin1, näppäin2]
}
var _hint_re := RegEx.create_from_string(r"\[(Shift\+)?([A-Z])\]")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in values:
			values[k] = cfg.get_value("settings", k, values[k])
	apply()
	apply_keys()


func get_v(key: String) -> Variant:
	return values[key]


func set_v(key: String, v: Variant) -> void:
	values[key] = v
	apply()
	save()


func save() -> void:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("settings", k, values[k])
	cfg.save(PATH)


## Rivin näppäimet (fyysiset näppäinkoodit, 0 = tyhjä).
func keys_of(row: int) -> Array:
	var d: Array = KEY_ROWS[row][2]
	var k: Array = (values.keys as Dictionary).get(KEY_ROWS[row][0][0], d)
	var out := []
	for i in SLOTS:
		out.append(int(k[i]) if k.size() > i else int(d[i]))
	return out


## Asettaa rivin paikkaan näppäimen; sama näppäin poistetaan muualta. Palauttaa rivin, jolta näppäin otettiin.
func bind_key(row: int, slot: int, code: int) -> String:
	var table := []
	for r in KEY_ROWS.size():
		table.append(keys_of(r))
	var moved := ""
	if code != 0:
		for r in table.size():
			for s in SLOTS:
				if table[r][s] == code and not (r == row and s == slot):
					table[r][s] = 0
					if r != row:
						moved = KEY_ROWS[r][1]
	table[row][slot] = code
	var d := {}
	for r in table.size():
		d[KEY_ROWS[r][0][0]] = table[r]
	values.keys = d
	apply_keys()
	save()
	return moved


func reset_keys() -> void:
	values.keys = {}
	apply_keys()
	save()


## Luo toiminnot ja asettaa niille valitut näppäimet.
func apply_keys() -> void:
	for r in KEY_ROWS.size():
		var ks := keys_of(r)
		for a: String in KEY_ROWS[r][0]:
			if not InputMap.has_action(a):
				InputMap.add_action(a)
			InputMap.action_erase_events(a)
			for k: int in ks:
				if k != 0:
					var ev := InputEventKey.new()
					ev.physical_keycode = k
					InputMap.action_add_event(a, ev)


func key_name(code: int) -> String:
	if code == 0:
		return "—"
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	if DisplayServer.get_name() in ["headless", "web"]:  # ei näppäimistöasettelua: kutsu antaisi virheen joka ruudulla
		return OS.get_keycode_string(code)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code))


## Ohjeiden näppäinhattu (hint_bar.gd) toiminnolle, esim. "[E]"; extra lisätään perään.
func cap(action: String, extra := "") -> String:
	return "[%s]" % (action_key(action) + (" / " + extra if extra != "" else ""))


## Kahden toiminnon pari samaan hattuun, esim. pair("left", "right") = "[A/D]".
func pair(a: String, b: String) -> String:
	return "[%s/%s]" % [action_key(a), action_key(b)]


func action_key(action: String) -> String:
	for r in KEY_ROWS.size():
		if action in KEY_ROWS[r][0]:
			for k: int in keys_of(r):
				if k != 0:
					return key_name(k)
			return "—"
	return "?"


## Vaihtaa ohjetekstin oletusnäppäimet ([E]) valittuihin.
func key_hint(s: String) -> String:
	if (values.keys as Dictionary).is_empty() or not "[" in s:
		return s
	var out := ""
	var at := 0
	for m in _hint_re.search_all(s):
		var letter := m.get_string(2)
		if HINT_KEYS.has(letter):
			out += s.substr(at, m.get_start() - at) + "[" + m.get_string(1) + action_key(HINT_KEYS[letter]) + "]"
			at = m.get_end()
	return out + s.substr(at)


func apply() -> void:
	var win := get_window()
	if not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	win.scaling_3d_scale = values.render_scale
	win.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if values.render_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(clampf(values.vol_master, 0.0, 1.0)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(clampf(values.vol_sfx, 0.0, 1.0)))
	var q: int = values.quality
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 4096][q], true)
