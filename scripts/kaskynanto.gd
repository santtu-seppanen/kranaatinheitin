extends RefCounted
## Harjoituksen johtajan käskynanto roolin valinnan jälkeen: tilanne, tehtävä ja kolme tulitehtävää kartalla. Kertomus sitoo
## tulitehtävät samaan harjoitustilanteeseen: seuraavan alussa kerrotaan, miten edellinen meni (jatko), ja tulosruudussa,
## mihin harjoitus päättyi (lopputulos). Tilanne on pelin oma, ja tulitehtävien järjestys on sama kuin TARGETS.

const Kartta := preload("res://scripts/kartta.gd")
const TEHO := 0.6  # tulitehtävä onnistui, kun tämä osuus hahmomaaleista on kaatunut (kuten pisteytyksessä)

const KEVYT := {
	"tilanne": "Keltaisen osasto on ryhmittynyt metsän reunaan kolmeen paikkaan ja valmistautuu etenemään asemaamme kohti.",
	"tehtava": "Heitin%s tukee omiamme: keltaisen eteneminen on estettävä.",
	"vaiheet": [["Puupino", "pääryhmä rinteen juurella"], ["Tynnyrit", "etummainen ryhmä, lähinnä asemaamme"],
		["Pressutaulu", "johtoryhmä rinteen yläosassa, kiireellinen"]],
}
const RASKAS := {
	"tilanne": "Keltainen on linnoittautunut kolmeen paikkaan ja valmistautuu etenemään asemiamme kohti.",
	"tehtava": "Heitin%s tukee omiamme: keltaisen eteneminen on estettävä.",
	"vaiheet": [["Tukikohta", "keltaisen pääosa korsuissa"], ["Etuvartio", "suojaa tukikohdan tietä"],
		["Komentopaikka", "johtaa etenemistä, kiireellinen"]],
}
const ROOLIT := {"johtaja": "Johdat heittimen tulta ja annat tulikomennot.", "suuntaaja": "Suuntaat heittimen käskettyihin arvoihin.",
	"apusuuntaaja": "Tasaat kuplat suuntaajan parina.", "laskija": "Lasket ampuma-arvot tasolla tulenjohdon ilmoituksista."}

var peli  # kranaatinheitin_game.gd
var rooli := ""  # rooli, joka vahvistetaan käskyn jälkeen


func _init(p) -> void:
	peli = p


func _kasky() -> Dictionary:
	return RASKAS if peli.raskas else KEVYT


func aloita(r: String) -> void:
	rooli = r
	peli.phase = "kaskynanto"


func vahvista() -> void:
	Sfx.play("sot_naksu", -8.0)
	peli.phase = "rooli"
	peli.choose(rooli)


static func onnistui(r: Dictionary) -> bool:
	if r.get("este", false):
		return r.get("loppu", "") == "torjuttu"
	return r.get("hit", false) and float(r.fallen) >= TEHO * float(r.of)


func _nimi(ti: int) -> String:
	return _kasky().vaiheet[ti][0]


## Seuraavan tulitehtävän alkuun: miten edellinen päättyi. Tyhjä, jos edellistä ei ole.
func jatko(ti: int) -> String:
	if ti < 1 or ti > (peli._results as Array).size():
		return ""
	return "%s: %s Tuli siirtyy, seuraavana %s." % [_nimi(ti - 1),
		"tehtävä täytetty." if onnistui(peli._results[ti - 1]) else "maali jäi toimintakykyiseksi.", _nimi(ti).to_lower()]


## Tulosruutuun: mihin harjoitustilanne päättyi.
func lopputulos() -> String:
	var n := (peli._results as Array).filter(onnistui).size()
	return ["Tilanne: keltainen pääsi etenemään, yksikään maali ei lamautunut.", "Tilanne: keltaisen eteneminen hidastui, 1/3 maaleista lamautui.",
		"Tilanne: keltaisen eteneminen pysähtyi, 2/3 maaleista lamautui.", "Tilanne: keltaisen eteneminen estettiin, kaikki kolme maalia lamautuivat."][clampi(n, 0, 3)]


## [teksti, koko, väri, väli ennen]
func _rivit() -> Array:
	var q := _kasky()
	var vaalea := Color(0.95, 0.94, 0.88)
	var otsikko := Color(1.0, 0.88, 0.5)
	var yksikko := "" if not peli.koord() else "komppania" if peli.raskas else "joukkue"
	var rivit := [["KÄSKYNANTO", 24, otsikko, 0], ["TILANNE", 15, otsikko, 8], [q.tilanne, 17, vaalea, 0],
		["TEHTÄVÄ", 15, otsikko, 10], [String(q.tehtava) % yksikko, 17, vaalea, 0], ["TULITEHTÄVÄT", 15, otsikko, 10]]
	for ti in peli.TARGETS.size():
		rivit.append(["%d. %s, %d m: %s" % [ti + 1, q.vaiheet[ti][0], int(peli.TARGETS[ti].r), q.vaiheet[ti][1]], 17, vaalea, 0])
	rivit.append(["SINÄ: %s" % String(peli._role_name(rooli)).to_upper(), 15, otsikko, 10])
	rivit.append([ROOLIT[rooli], 17, vaalea, 0])
	rivit.append(["Punaiset katkoviivat ovat teitä, joita keltainen voi edetä.", 15, Color(0.93, 0.6, 0.52), 10])
	rivit.append(["Enter: %s" % ("tuliasemien suunnitteluun" if peli.raskas and peli.koord() and not peli._suunnittelu.valmis else "asemaan"), 17, otsikko, 10])
	return rivit


func piirra(v: Control, s: Vector2, k: float) -> void:
	v.draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.05, 0.03, 0.85))
	var vasen := (260.0 if peli.kosketus else 24.0) * k  # puhelimella pienet napit ovat vasemmalla
	var korkeus := s.y - 96.0 * k
	var teksti := minf(480.0 * k, (s.x - vasen) * 0.52)
	var kartta := Rect2(vasen, 20.0 * k, minf(s.x - vasen - teksti - 48.0 * k, korkeus * 1.1), korkeus)
	var t := Kartta.yleiskartta(v, peli, kartta, k)
	var oma := t * Vector2.ZERO
	v.draw_circle(oma, 7.0 * k, Color(0.12, 0.25, 0.5))
	v.draw_arc(oma, 7.0 * k, 0.0, TAU, 24, Color.WHITE, 2.0 * k, true)
	peli._lentoteksti(oma + Vector2(44.0, 18.0) * k, "HEITIN", 14, Color(0.8, 0.9, 1.0), k)
	peli._piirra_rivit(_rivit(), Rect2(kartta.end.x + 24.0 * k, 20.0 * k, teksti, korkeus - (70.0 * k if peli.kosketus else 0.0)), k)
