extends Node
## Trailerin tekstigrafiikat läpinäkyvinä PNG-ruutuina aikajanan mukaan (leikkaa.py kirjoittaa aikajanan):
## `godot --path . res://tools/traileri/grafiikat.tscn -- --aikajana=aikajana.json --ulos=kansio`
## Ilme on MPK:n verkkosivuilta (mpk.fi): tummansininen, oranssi palkki otsikon alla, vaalea viistoreunainen paneeli ja
## Open Sans (Godotin oletusfontti). MPK:n logoa ei käytetä.

const SININEN := Color("2a385f")
const TUMMA := Color("19223c")
const ORANSSI := Color("da7f1d")
const VAALEA := Color("f0f2f7")
const KOKO := Vector2(1920, 1080)
const FPS := 30.0

var _tekstit: Array = []
var _t := 0.0
var _piirto: Control
var _lihava: FontVariation
var _tavallinen: Font


func _ready() -> void:
	var aikajana := ""
	var ulos := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aikajana="):
			aikajana = a.substr(11)
		elif a.begins_with("--ulos="):
			ulos = a.substr(7)
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(aikajana))
	_tekstit = j.tekstit
	DirAccess.make_dir_recursive_absolute(ulos)
	_tavallinen = ThemeDB.fallback_font
	_lihava = FontVariation.new()
	_lihava.base_font = _tavallinen
	_lihava.variation_embolden = 0.7
	var vp := SubViewport.new()
	vp.size = KOKO
	vp.transparent_bg = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_piirto = Control.new()
	_piirto.size = KOKO
	_piirto.draw.connect(_piirra)
	vp.add_child(_piirto)
	var tehtavat: Array = []
	for i in int(ceilf(float(j.kesto) * FPS)):
		_t = i / FPS
		var nimi := ulos.path_join("%05d.png" % i)
		if i > 0 and not _nakyvia():
			DirAccess.copy_absolute(ulos.path_join("tyhja.png"), nimi)
			continue
		_piirto.queue_redraw()
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		var kuva := vp.get_texture().get_image()
		if i == 0:
			var tyhja := Image.create_empty(int(KOKO.x), int(KOKO.y), false, Image.FORMAT_RGBA8)
			tyhja.save_png(ulos.path_join("tyhja.png"))
		kuva.convert(Image.FORMAT_RGBA8)
		tehtavat.append(WorkerThreadPool.add_task(_tallenna.bind(kuva, nimi)))
		if tehtavat.size() > 40:  # ei kasata kuvia muistiin
			WorkerThreadPool.wait_for_task_completion(tehtavat.pop_front())
	for t in tehtavat:
		WorkerThreadPool.wait_for_task_completion(t)
	get_tree().quit()


## Godotin läpinäkyvä näkymä on esikerrottu alfalla: leikkaa.py purkaa kertoman (unpremultiply).
func _tallenna(kuva: Image, nimi: String) -> void:
	kuva.save_png(nimi)


func _nakyvia() -> bool:
	return _tekstit.any(func(x: Dictionary) -> bool: return _t >= x.alku - 0.05 and _t <= x.loppu + 0.05)


func _piirra() -> void:
	for x: Dictionary in _tekstit:
		if _t < x.alku or _t > x.loppu:
			continue
		var sisaan := 1.0 - pow(1.0 - clampf((_t - x.alku) / 0.45, 0.0, 1.0), 3.0)
		var pois := pow(clampf((_t - (x.loppu - 0.3)) / 0.3, 0.0, 1.0), 2.0)
		call("_" + String(x.laji), x, sisaan, pois)


func _teksti(p: Vector2, t: String, koko: int, vari: Color, lihava := true, leveys := -1.0, tasaus := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_piirto.draw_string(_lihava if lihava else _tavallinen, p, t, tasaus, leveys, koko, vari)


func _pituus(t: String, koko: int, lihava := true) -> float:
	return (_lihava if lihava else _tavallinen).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x


## Suunnikas, jonka oikea reuna on viisto kuten mpk.fi:n etusivun paneelissa.
func _viisto(r: Rect2, vino: float, vari: Color, vasen := 0.0) -> void:
	if r.size.x < vino + 2.0:
		return
	_piirto.draw_colored_polygon(PackedVector2Array([r.position + Vector2(vasen, 0), r.position + Vector2(r.size.x, 0),
		r.end - Vector2(vino, 0), r.position + Vector2(0, r.size.y)]), vari)


## Luvun otsikko: vaalea paneeli liukuu vasemmalta, numero ja oranssi palkki.
func _luku(x: Dictionary, sisaan: float, pois: float) -> void:
	var lev := maxf(_pituus(x.otsikko, 76), _pituus(x.ala, 32, false)) + 330.0
	var dx := -(lev + 80.0) * (1.0 - sisaan + pois)
	var y := 748.0
	_viisto(Rect2(dx, y + 12, lev + 44, 220), 80, Color(ORANSSI, 0.95))
	_viisto(Rect2(dx, y, lev + 14, 220), 80, VAALEA)
	_teksti(Vector2(dx + 96, y + 104), x.nro, 76, ORANSSI)
	_teksti(Vector2(dx + 218, y + 104), x.otsikko, 76, SININEN)
	var k := clampf((_t - x.alku - 0.3) / 0.4, 0.0, 1.0)
	_piirto.draw_rect(Rect2(dx + 220, y + 126, 96 * k, 11), ORANSSI)
	_teksti(Vector2(dx + 218, y + 186), x.ala, 32, SININEN, false)


## Selite: pieni tummansininen nauha alhaalla vasemmalla.
func _selite(x: Dictionary, sisaan: float, pois: float) -> void:
	var lev := _pituus(x.otsikko, 38) + 190.0
	var dx := -(lev + 60.0) * (1.0 - sisaan + pois)
	_viisto(Rect2(dx, 930, lev, 78), 30, Color(TUMMA, 0.94))
	_piirto.draw_rect(Rect2(dx + 96, 948, 8, 42), ORANSSI)
	_teksti(Vector2(dx + 124, 983), x.otsikko, 38, Color.WHITE)


## Tulikomento isona: iskeytyy paikalleen, alla sen vaikutus.
func _komento(x: Dictionary, _sisaan: float, pois: float) -> void:
	var u := clampf((_t - x.alku) / 0.16, 0.0, 1.0)
	var a := u * (1.0 - pois)
	var koko := 104
	var lev := _pituus(x.otsikko, koko)
	var alalev := _pituus(x.ala, 38, false)
	_piirto.draw_set_transform(Vector2(96, 870), 0.0, Vector2.ONE * lerpf(1.25, 1.0, 1.0 - pow(1.0 - u, 3.0)))
	_viisto(Rect2(-96, -112, lev + 210, 150), 55, Color(TUMMA, 0.9 * a))
	_piirto.draw_colored_polygon(PackedVector2Array([Vector2(lev + 132, -112), Vector2(lev + 158, -112), Vector2(lev + 103, 38), Vector2(lev + 77, 38)]),
		Color(ORANSSI, a))
	_teksti(Vector2(0, 0), x.otsikko, koko, Color(1, 1, 1, a))
	_viisto(Rect2(-96, 38, alalev + 160, 66), 24, Color(VAALEA, 0.96 * a))
	_teksti(Vector2(0, 85), x.ala, 38, Color(SININEN, a), false)
	_piirto.draw_set_transform(Vector2.ZERO)


## Alun nimiö kuvan päällä.
func _alku(x: Dictionary, sisaan: float, pois: float) -> void:
	var a := sisaan * (1.0 - pois)
	_piirto.draw_rect(Rect2(Vector2.ZERO, KOKO), Color(TUMMA, 0.42 * a))
	_teksti(Vector2(150, 520), x.otsikko, 118, Color(1, 1, 1, a))
	_piirto.draw_rect(Rect2(156, 560, 160 * clampf((_t - x.alku - 0.3) / 0.5, 0.0, 1.0), 16), Color(ORANSSI, a))
	_teksti(Vector2(152, 648), x.ala, 46, Color(1, 1, 1, a), false)


## Loppukuva: vaalea viisto paneeli vasemmalla, peli näkyy oikealla.
func _lopetus(x: Dictionary, sisaan: float, _pois: float) -> void:
	var lev := 1330.0
	var dx := -(lev + 300.0) * (1.0 - sisaan)
	_viisto(Rect2(dx, 0, lev + 215, 1080), 330, ORANSSI)
	_viisto(Rect2(dx, 0, lev + 180, 1080), 330, VAALEA)
	var x0 := dx + 130.0
	_teksti(Vector2(x0, 300), "KEVYT", 104, SININEN)
	_teksti(Vector2(x0, 418), "KRANAATINHEITIN", 104, SININEN)
	_piirto.draw_rect(Rect2(x0 + 4, 458, 160 * clampf((_t - x.alku - 0.4) / 0.5, 0.0, 1.0), 16), ORANSSI)
	_teksti(Vector2(x0, 548), "Koulutussimulaatio MPK:n kurssille", 44, SININEN, false)
	_teksti(Vector2(x0, 636), "Johda. Suuntaa. Laske.", 52, SININEN)
	_teksti(Vector2(x0, 746), "Harjoittele selaimessa", 30, SININEN, false)
	_teksti(Vector2(x0, 790), "santtu-seppanen.github.io/kranaatinheitin", 36, SININEN)
	_teksti(Vector2(x0, 866), "Kurssit", 30, SININEN, false)
	_teksti(Vector2(x0, 910), "koulutuskalenteri.mpk.fi", 36, SININEN)
	_teksti(Vector2(x0, 1010), "Luvut ja komentosanat ovat pelin omia, eivät ampumataulukoita.", 22, Color(SININEN, 0.75), false)
	var u := clampf((_t - (x.loppu - 0.8)) / 0.8, 0.0, 1.0)
	_piirto.draw_rect(Rect2(Vector2.ZERO, KOKO), Color(TUMMA, u))
