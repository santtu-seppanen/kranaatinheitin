extends Node
## Äänten soitto, autoload "Sfx". Kaikki äänet ovat CC0-äänitteitä (assets/sounds, ks. assets/sounds/LICENSE.md).
## Vain heitinharjoituksen tarvitsemat äänet; soittimet kierrätetään (pooli), ettei jokainen laukaus ja sirpale
## luo omaa AudioStreamPlayeria.

const DIR := "res://assets/sounds/"
## Äänitteet: avain -> tiedostot (satunnainen valinta).
const FILES := {
	"cloth": ["cloth.ogg"],
	"as_askel": ["as_askel_0.wav", "as_askel_1.wav", "as_askel_2.wav", "as_askel_3.wav"],
	"as_kahina": ["as_kahina_0.wav", "as_kahina_1.wav", "as_kahina_2.wav"],
	"as_maa": ["as_maa_0.wav", "as_maa_1.wav"],
	"as_tumps": ["as_tumps_0.wav", "as_tumps_1.wav", "as_tumps_2.wav"],
	"as_seivas": ["as_seivas_0.wav", "as_seivas_1.wav", "as_seivas_2.wav"],
	"as_putki": ["as_putki.wav"],
	"as_salpa": ["as_salpa.wav"],
	"krh_valuu": ["krh_valuu_0.wav", "krh_valuu_1.wav", "krh_valuu_2.wav"],
	"krh_lahto": ["krh_lahto_0.wav", "krh_lahto_1.wav", "krh_lahto_2.wav"],
	"krh_rajahdys": ["krh_rajahdys_0.wav", "krh_rajahdys_1.wav", "krh_rajahdys_2.wav"],
	"rajahdys": ["rajahdys_0.wav", "rajahdys_1.wav", "rajahdys_2.wav"],
	"krh_kaukaa": ["krh_kaukaa_0.wav", "krh_kaukaa_1.wav", "krh_kaukaa_2.wav"],
	"punch_heavy": ["punch_heavy_0.ogg", "punch_heavy_1.ogg", "punch_heavy_2.ogg", "punch_heavy_3.ogg", "punch_heavy_4.ogg"],
	"rattle": ["rattle_0.ogg", "rattle_1.ogg", "rattle_2.ogg", "rattle_3.ogg", "rattle_4.ogg"],
	"sot_ryske": ["sot_ryske_0.wav", "sot_ryske_1.wav", "sot_ryske_2.wav"],
	"sot_naksu": ["sot_naksu_0.wav", "sot_naksu_1.wav"],
	"sot_tikki": ["sot_tikki_0.wav", "sot_tikki_1.wav", "sot_tikki_2.wav"],
	"sot_kolahdus": ["sot_kolahdus_0.wav", "sot_kolahdus_1.wav", "sot_kolahdus_2.wav"],
	"sot_aisanlyonti": ["sot_aisanlyonti_0.wav", "sot_aisanlyonti_1.wav", "sot_aisanlyonti_2.wav"],
	"sot_sarky": ["sot_sarky_0.wav", "sot_sarky_1.wav", "sot_sarky_2.wav"],
	"sot_pilli": ["sot_pilli.wav"],
	"sot_radio": ["sot_radio_0.wav", "sot_radio_1.wav"],
	"sot_virveli": ["sot_virveli.wav"],
	"sot_tappio": ["sot_tappio.wav"],
}
const POOL := 16  # yhtä aikaa soivia ei-sijainnillisia ääniä
const BUS := "SFX"
const VANHENEE_MS := 5000
const MIESAANET := ["Harri", "Reed", "Eddy", "Rocko", "Grandpa", "Onni", "male", "mies"]
var _tts_t := -1.0  # puhesynteesin kesto tähän asti (s); -1 = hiljaa
var _tts_haettu := false
var _tts_aani := ""


## SFX-väylä (Settings luo sen asetuksia varten; tässä varmistus, ettei väylä puutu autoload-järjestyksestä riippuen).
static func _varmista_vayla() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _eka_soitto := false
var _puhe: AudioStreamPlayer
var _huuto: AudioStreamPlayer  # muiden heittimien huuto
var _puhejono: Array = []  # soittamattomat osat: [tiedosto, jonoon-aika ms, repliikin ensimmäinen]
const Komennot := preload("res://scripts/komennot.gd")


## Äänten tila konsoliin. Selaimessa print ei näy devtoolsissa, joten rivit viedään myös window.__aani-taulukkoon,
## josta ne voi lukea (tools/testit/web_aanitesti.mjs ja selaimen konsoli).
func _diag(teksti: String) -> void:
	print("ÄÄNI: " + teksti)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(window.__aani = window.__aani || []).push(%s);" % JSON.stringify("ÄÄNI: " + teksti), true)


func _ready() -> void:
	_varmista_vayla()  # soittimet asetetaan SFX-väylälle: sen on oltava olemassa ennen niiden luontia
	for key: String in FILES:
		var list: Array[AudioStream] = []
		for f: String in FILES[key]:
			var st: AudioStream = load(DIR + f)
			if st != null:
				list.append(st)
		if not list.is_empty():
			_streams[key] = list
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		add_child(p)
		_pool.append(p)
	_puhe = AudioStreamPlayer.new()
	_puhe.bus = BUS
	_puhe.finished.connect(_puhu_seuraava)
	add_child(_puhe)
	_huuto = AudioStreamPlayer.new()
	_huuto.bus = BUS
	_huuto.volume_db = -6.0
	add_child(_huuto)
	# Yksi rivi äänten tilasta konsoliin (selaimessa devtools): ajuri, sekoitustaajuus, väylät ja ladatut äänitteet.
	# Hiljaisuuden syy näkyy tästä: puuttuva väylä, nollattu voimakkuus tai lataamatta jääneet äänitteet.
	_diag("ajuri %s, mix %d Hz, latenssi %.3f s, väyliä %d, SFX #%d %.1f dB (mute %s), Master %.1f dB (mute %s), äänitteitä %d/%d" % [
		AudioServer.get_driver_name(), AudioServer.get_mix_rate(), AudioServer.get_output_latency(), AudioServer.bus_count,
		AudioServer.get_bus_index(BUS), AudioServer.get_bus_volume_db(maxi(0, AudioServer.get_bus_index(BUS))),
		AudioServer.is_bus_mute(maxi(0, AudioServer.get_bus_index(BUS))), AudioServer.get_bus_volume_db(0),
		AudioServer.is_bus_mute(0), _streams.size(), FILES.size()])


## Suljettaessa soimassa olevat äänet pysäytetään ja irrotetaan, muuten äänipalvelin pitää äänitteen varattuna.
func _exit_tree() -> void:
	for p in _pool:
		p.stop()
		p.stream = null
	puhu([])
	_puhe.stream = null
	_huuto.stream = null
	_streams.clear()


func stream(sound: String) -> AudioStream:
	if not _streams.has(sound):
		push_warning("Ääntä ei löydy: " + sound)
		return null
	return (_streams[sound] as Array[AudioStream]).pick_random()


## Kertaääni poolista: vanhin soitin otetaan uudelleen käyttöön, kun kaikki ovat varattuja.
func play(sound: String, volume_db := 0.0, pitch := 1.0, _loop_secs := 1.8) -> void:
	var st := stream(sound)
	if st == null:
		return
	var p := _free_player()
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()
	if not _eka_soitto:  # ensimmäinen soitto: soiko soitin oikeasti ja millä väylällä
		_eka_soitto = true
		_diag("ensimmäinen soitto '%s': soi %s, väylä %s (#%d)" % [sound, p.playing, p.bus, AudioServer.get_bus_index(p.bus)])


## Puhuttu komento: osat peräkkäin. Uusi komento katkaisee edellisen; tyhjä lista vaientaa.
func puhu(avaimet: Array, puhuja := "johtaja") -> void:
	_vaienna()
	_huuto.stop()
	_jonoon(puhuja, avaimet)


## Ryhmän repliikki: odottaa vuoroaan, ettei kukaan puhu toisen päälle. Kiireellinen (HUOMIO, TULTA, TULI SEIS)
## katkaisee muut, ja muiden heittimien huuto ("ryhmat") soi oman ryhmän päällä.
func sano(puhuja: String, avaimet: Array, kiireellinen := false) -> void:
	if puhuja == "ryhmat":
		_huuto.stream = load(Komennot.tiedosto(avaimet[0], puhuja))
		_huuto.play()
		return
	if kiireellinen:
		_vaienna()
	_jonoon(puhuja, avaimet)


## Koneen puhesynteesi (tulikomennon luvut): suomenkielinen järjestelmäääni, miesääni jos on. Ilman suomen ääntä
## luvut näkyvät vain puhekuplassa. Vuorottelee samassa jonossa näyteltyjen repliikkien kanssa.
func synteesi(teksti: String, korkeus := 0.85) -> void:
	_puhejono.append([{"tts": teksti, "korkeus": korkeus}, Time.get_ticks_msec(), true])
	if not _puhuu():
		_puhu_seuraava()


func _puhuu() -> bool:
	return _puhe.playing or _tts_t >= 0.0


func _vaienna() -> void:
	_puhejono.clear()
	_puhe.stop()
	if _tts_t >= 0.0:
		_tts_t = -1.0
		DisplayServer.tts_stop()


## Tauko pysäyttää myös koneen puheen (soittimet pysähtyvät puun mukana).
func tauota(paalla: bool) -> void:
	if _tts_t < 0.0:
		return
	if paalla:
		DisplayServer.tts_pause()
	else:
		DisplayServer.tts_resume()


func _process(delta: float) -> void:
	if _tts_t < 0.0:
		return
	_tts_t += delta
	if _tts_t > 0.4 and not DisplayServer.tts_is_speaking() or _tts_t > 9.0:  # alussa synteesi ei vielä ilmoita puhuvansa
		_tts_t = -1.0
		_puhu_seuraava()


func _puhu_synteesilla(teksti: String, korkeus: float) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return false
	if not _tts_haettu:
		_tts_haettu = true
		_tts_aani = _hae_aani()
	var sfx := AudioServer.get_bus_index(BUS)
	if _tts_aani == "" or AudioServer.is_bus_mute(sfx) or AudioServer.is_bus_mute(0):
		return false
	var taso := db_to_linear(AudioServer.get_bus_volume_db(sfx) + AudioServer.get_bus_volume_db(0))
	DisplayServer.tts_speak(teksti, _tts_aani, clampi(roundi(90.0 * taso), 0, 100), korkeus, 1.35, 0, true)  # matala ja ripeä
	_tts_t = 0.0
	return true


static func _hae_aani() -> String:
	var fi := DisplayServer.tts_get_voices_for_language("fi")
	if fi.is_empty():
		return ""
	var nimet := {}
	for v: Dictionary in DisplayServer.tts_get_voices():
		nimet[String(v.get("id", ""))] = String(v.get("name", ""))
	for mies: String in MIESAANET:
		for id in fi:
			var nimi := String(nimet.get(id, ""))
			if nimi.containsn(mies) and not nimi.containsn("female"):  # "male" löytyisi myös naisäänestä
				return id
	return fi[0]


func _jonoon(puhuja: String, avaimet: Array) -> void:
	var nyt := Time.get_ticks_msec()
	for a: String in avaimet:
		_puhejono.append([Komennot.tiedosto(a, puhuja), nyt, a == avaimet[0]])
	if not _puhuu():
		_puhu_seuraava()


## Liian kauan vuoroaan odottanut repliikki jätetään väliin kokonaan: ääni ei saa jäädä jälkeen tapahtumista.
func _puhu_seuraava() -> void:
	while not _puhejono.is_empty() and _puhejono[0][2] and Time.get_ticks_msec() - int(_puhejono[0][1]) > VANHENEE_MS:
		_puhejono.pop_front()
		while not _puhejono.is_empty() and not _puhejono[0][2]:
			_puhejono.pop_front()
	if _puhejono.is_empty():
		return
	var seuraava: Variant = _puhejono.pop_front()[0]
	if seuraava is Dictionary:
		if not _puhu_synteesilla(seuraava.tts, seuraava.korkeus):
			_puhu_seuraava()
		return
	_puhe.stream = load(seuraava)
	_puhe.play()


## Kertaääni ja sen kesto sekunteina (pitch huomioiden).
func play_len(sound: String, volume_db := 0.0, pitch := 1.0) -> float:
	var st := stream(sound)
	if st == null:
		return 0.0
	play(sound, volume_db, pitch)
	return st.get_length() / maxf(pitch, 0.01)


func _free_player() -> AudioStreamPlayer:
	for i in _pool.size():
		var p := _pool[(_next + i) % _pool.size()]
		if not p.playing:
			_next = (_next + i + 1) % _pool.size()
			return p
	var q := _pool[_next]
	_next = (_next + 1) % _pool.size()
	return q


## Sijainnillinen ääni kiinteään pisteeseen (räjähdykset lavastuksessa).
func play_at(pos: Vector3, sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var st := stream(sound)
	if st == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = BUS
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.unit_size = 12.0
	p.max_distance = 120.0
	var scene := get_tree().current_scene
	if scene == null:
		return
	scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
