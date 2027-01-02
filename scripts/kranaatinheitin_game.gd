extends CanvasLayer
## Kevyen kranaatinheittimen kertausharjoitus (Kainuun prikaati, Hoikankangas): koko peli. Lavastus on omassa
## SubViewportissa (oma maailma, valo ja sumu): heitinasema ampuma-alueella, mäntykangas, avoin rinne 400–900 m
## päässä ja kolme maalia: vihollisryhmä (puna-armeijan jalkamiehiä piippalakeissa, kaatuvat osumasta) maamerkin (romuauto, tynnyrit,
## pressutaulu) edessä. Heitin on 81 KRH 71 -tyyppinen "kevyt heitin" (putki, kaksijalkainen tuki korotus- ja suuntaruuveineen,
## pyöreä vastin, suuntain kollimaattorin ja kahden kuplan kera), takana suuntalaatta (ampumahiihtotaulun kaltainen, viisi
## palloa) ja apukeppi; kranaatit harjoituskranaatteja. Hahmot Looks.make-hahmoja M05-maastopuvussa.
## Kulku: tason, menetelmän ja roolin valinta (heittimenjohtaja tai suuntaaja) -> pystytys -> kolme maalia (haarukointi, toinen suunta,
## kiireellinen) -> tulos. Tulikomento: TULIKOMENTOJA – ensimmäinen N (panos) – sivu sanoin (kaksikymmentäyksi-kaksi-kolme) – koro sanoin – N KERTAA
## LATAA, ja kun kranaatti on suulla, HUOMIO – TULTA. Ryhmä ei toista komentoja. Suuntaaja suuntaa kollimaattorilla: risti ja
## apukeppi yhtä kaukana laatan keskustasta (sight_picture). Jokaisen sarjan (1–3 laukausta) jälkeen cutscene maaliin:
## osumat yksi kerrallaan, kaatuneet hahmot ja suuntauksen tarkkuus.
## Turvallisuusrikkeet (lataus ennen kuin heitin on suunnattu, suunta turvakulman ulkopuolelle) keskeyttävät.
## Komentosanat ja piiruluvut ovat pelin omia (docs/peli.md), eivät ammuntataulukoita.
## Akselit: heitin origossa, -Z = maalin suunta ja kaikkien hahmojen etusuunta, +X oikealle. Suunta piiruina (6000 = täysi ympyrä):
## BASE_S = -Z, suurempi = oikealle. Korotus piiruina, kantama pelin omalla kaavalla range_of (panoksen mukaan).
## finished(r): {quit, rike, role, grade, pass, score}.

signal finished(r: Dictionary)
## Esc harjoituksen aikana, kun esc_tauko on päällä: kutsuja avaa taukovalikon (tauko.gd) eikä harjoitus pääty.
signal tauko

const MG := preload("res://scripts/mg_draw.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")
const Korpi := preload("res://scripts/korpi.gd")
const Rajahdys := preload("res://scripts/rajahdys.gd")
const Asemaanajo := preload("res://scripts/asemaanajo.gd")
const AsemaanajoRaskas := preload("res://scripts/asemaanajo_raskas.gd")
const Raskas := preload("res://scripts/raskas.gd")
const Laukaisunaru := preload("res://scripts/laukaisunaru.gd")
const Suunnittelu := preload("res://scripts/suunnittelu.gd")
const Komppania := preload("res://scripts/komppania.gd")
const Vastatykisto := preload("res://scripts/vastatykisto.gd")
const Suuliekki := preload("res://scripts/suuliekki.gd")
const Pelti := preload("res://scripts/pelti.gd")
const Linnoitus := preload("res://scripts/linnoitus.gd")
const Liivi := preload("res://scripts/liivi.gd")
const Suuntain := preload("res://scripts/suuntain.gd")
const Maastopuku := preload("res://scripts/maastopuku.gd")
const Vihollinen := preload("res://scripts/vihollinen.gd")
const Vaunut := preload("res://scripts/vaunut.gd")
const Sulku := preload("res://scripts/sulku.gd")
const Tulimuodot := preload("res://scripts/tulimuodot.gd")
const Sormimitta := preload("res://scripts/sormimitta.gd")
const Ote := preload("res://scripts/ote.gd")
const Komennot := preload("res://scripts/komennot.gd")
const Suuntain3D := preload("res://scripts/suuntain3d.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Analyysi := preload("res://scripts/analyysi.gd")

const MIL := TAU / 6000.0
const BASE_S := 3000.0
const SECTOR := Vector2(2500.0, 3500.0)  # ampumasektori/turvakulma: käsketty perussuunta (sivu 30-00) ± 500 piirua
const SIVU_RAJAT := Vector2(2300.0, 3700.0)  # vihkon, viivaimen ja putken liikevara: sektorista pääsee ulos, ja siitä tulee rike
## Koro piiruina pystysuorasta (suuntaimen korotusasteikon 0 osoittaa suoraan ylös): pieni koro = putki pystyssä,
## suuri koro = matalampi putki, joka ampuu kauemmas. Piiru on 1/6000 ympyrää: putken kulma vaakatasosta on
## 1500 - koro, koro 750 = 45° (suurin kantama).
const E_MIN := 200.0
const E_MAX := 750.0
const GROUND_LAYER := 16  # terrain.gd COLLISION_LAYER (Asento.solids tarkistaa maan tällä kerroksella)
const HIT_R := 15.0  # maalialue (m): tätä lähempänä tehoammunta (hahmot kaatuvat JOKKO_R:n säteellä)
## Cutscenen rajaukseen otettavan osuman enimmäisetäisyys maalista (m). Normaali ohi (haarukointi) on 20-80 m, joten
## raja on väljä: osumien pitää näkyä, vaikka ryhmä jää silloin kuvassa pienemmäksi. Vain täysin hakoteille mennyt
## laukaus rajataan pois, ettei ryhmä katoa pisteeksi.
const MAALI_KAUKO := 150.0
const MAX_SHOTS := 6  # kranaatteja tulitehtävää kohden, isku mukaan lukien: kaikki ovat ammuslaatikon kannella
## Isku: 4 kranaattia putkea kohti tai niin monta kuin on jäljellä (_iskun_koko). Aikarajaa ei ole: muut ammutaan niin nopeasti kuin pystytään ja viimeinen
## yhteislaukauksena harjoituksen johtajan käskystä.
const ISKU_N := 4
const ISKU := 9  # iskun tunnus ampumiskomennossa (val_n, pöytäkirja): 1–5 ovat tavallisia sarjoja
const LATAUS_VALI := 3.2  # sarjan laukausväli (s): koko latausliike normaalinopeudella, seuraava alkaa edellisen lähdettyä
const LENNON_ALKU := 1.5  # iskun kranaatit odottavat radalla: viimeisen laukauksen jälkeen lentoa on jäljellä kaksi kertaa tämä (s)
const LENTOKOKO := 0.065  # lentonäkymän kranaatin suurennos etäisyyden metriä kohti: juuri sen verran, että se erottuu
const ISKEMAAN := 0.2  # maalialueelle siirrytään näin paljon ennen ensimmäistä iskemää (s): räjähdys ehtii näkyä alusta
const HAJONTA_MATKA := 8.0  # tehoammunnan (2+ kranaattia) satunnaishajonta: etäisyys (m) ja sivu (piirua), keskihajonta
const HAJONTA_SIVU := 3.0
var hajonta := 1.0  # satunnaishajonnan kerroin (testit: 0)
## Heitin (paikallinen, ennen suuntaa): kuulanivel vastimen keskellä, putki sen yläpuolella, tuen jalat edessä.
const PIVOT := Vector3(0, 0.075, 0)
const TUBE_L := 1.2
const TUBE_R := 0.05
const PUTKEN_POHJA := 0.15  # putken sisäpohjan korkeus nivelestä (m)
const COLLAR_AT := 0.76  # kaulus putkea pitkin nivelestä
const HUB := Vector3(0, 0.36, -0.55)  # tuen jalkojen nivel, jonka läpi korotuspylväs kulkee
const FEET := [Vector3(-0.42, 0.0, -0.68), Vector3(0.42, 0.0, -0.68)]
const CRANK_R := 0.06  # ruuvien käsipyörien säde
const APU_KORO_LIIKE := 4.0  # apusuuntaajan lähikuvassa korkokammen liike näkyy putkessa näin moninkertaisena
const APU_KALLISTUS := 0.012  # ja sivukuplan virhe kallistuksena (rad yksikköä kohti)
const APU_SILMA := Vector3(-0.6, 1.12, -1.25)  # apusuuntaajan silmät polvillaan tuen edessä (heittimen avaruus) ja katseen kohde
const APU_KATSE := Vector3(-0.33, 0.4, -0.4)
## Käytössä olevan heittimen mitat ja miehistön paikat (_aseta_ase): kevyt yllä olevista vakioista, raskas raskas.gd:stä.
var raskas := false
var _nivel := PIVOT
var _putki_l := TUBE_L
var _putki_r := TUBE_R
var _putken_pohja := PUTKEN_POHJA
var _kaulus := COLLAR_AT
var _jalkanivel := HUB
var _jalkapaikat: Array = FEET
var _laatta_y := LAATTA_Y
var _paksuus := 1.0  # tuen putkien ja ruuvien paksuus kevyeen verrattuna
var _kr := 1.0  # kranaatin koko kevyeen verrattuna
var _pyrsto := HELD_IN  # suulla pidetyn kranaatin pyrstö putken sisällä (m)
var _tahtayssilma := TAHTAYSSILMA
var _apu_silma := APU_SILMA
var _apu_katse := APU_KATSE
var _luovutus := LUOVUTUS
var _paikat: Dictionary = SPOTS
## Asemaanajo kuljettaa raskasta heitintä alustalla: {"xf": heittimen paikka, "d": putken suunta, "hub": tuen nivel, "jalat": [..]}
## (putken suunta ja tuki heittimen avaruudessa). Tyhjä = heitin on asemassa.
var _ajossa := {}
var _kuljetusalusta: Node3D  # jää poteron taakse asemaanajon jälkeen
## Maalit: suunta ja etäisyys (oikeat), arviot kartalta (havainto johtajalle), aikaraja (s) ja suuntauksen aikaraja.
## toiminta = suorasuuntauksen johtajan aika komennon alusta TULTA-merkkiin (s).
## p = panos (0–4, NPC-johtajan käsky), teho = tehoammunnan sarjan koko (NPC-johtaja). Maalina vihollisryhmä:
## puna-armeijan jalkamiehiä (JOKOT, kaatuvat osumasta) ja maaston esine (puupino, tynnyrit, pressutaulu) maamerkkinä.
const MAALIT := [
	{"id": "puupino", "desc": "vihollisryhmä puupinon luona rinteen juurella", "s": 3150.0, "r": 620.0, "par": 150.0, "p": 1, "teho": 3},
	{"id": "tynnyrit", "desc": "vihollisryhmä tynnyrien takana vasemmalla", "s": 2880.0, "r": 480.0, "par": 120.0, "p": 1, "teho": 2},
	{"id": "taulu", "desc": "KIIREELLINEN: vihollisryhmä pressutaulun luona rinteen yläosassa", "s": 3040.0, "r": 760.0, "par": 90.0, "p": 1, "teho": 3},
]
## Käytössä olevan maailman maalit ja mitat (_maailman_mitat): kevyt ampuu alle kilometrin päähän, raskaalla on oma, kolme
## kilometriä syvä maailmansa (Raskas.MAALIT).
static var kaukana := false
static var TARGETS: Array = MAALIT
static var MAAILMAN_REUNA := 1000.0  # maailma ulottuu näin kauas (m), ja takana on metsänreuna
static var METSAN_REUNA := 950.0
static var KAUKOMETSA_ALKU := 920.0
static var SUMU := 0.00045
static var TASO_ALUE := TASO_LAHI  # tason alue (m heittimestä): kummankin perussuunnan sektori, TJ ja mittarin pohja
static var TASO_MM := 10.0  # millimetripaperin yksi millimetri maastossa (m): kevyellä 1:10 000, raskaalla 1:20 000
static var SEKTORI_SADE := 940.0  # tasolle piirretyn ampumasektorin ja perussuunnan pituus (m)
static var SAA_ALUE_MATKA := 600.0  # sääkorjaus lasketaan koko maalialueelle tällä matkalla ja alueen panoksella
static var SAA_ALUE_PANOS := 1


static func _maailman_mitat(iso: bool) -> void:
	if kaukana != iso:
		maailma = {}  # toinen paistettu tiedosto
		_hyokkaystiet.clear()
	kaukana = iso
	TARGETS = Raskas.MAALIT if iso else MAALIT
	MAAILMAN_REUNA = Raskas.MAAILMAN_REUNA if iso else 1000.0
	METSAN_REUNA = MAAILMAN_REUNA - 50.0
	KAUKOMETSA_ALKU = METSAN_REUNA - 30.0
	SUMU = 0.00009 if iso else 0.00045
	TASO_ALUE = Rect2(TASO_LAHI.position * Raskas.TASO, TASO_LAHI.size * Raskas.TASO) if iso else TASO_LAHI
	TASO_MM = Raskas.MITTAKAAVA / 1000.0 if iso else 10.0
	SEKTORI_SADE = 940.0 * (Raskas.TASO if iso else 1.0)
	SAA_ALUE_MATKA = 2100.0 if iso else 600.0
	SAA_ALUE_PANOS = 3 if iso else 1


## Suorasuuntauksen tähtäyspisteet maaleittain: nimi suuntaimessa ja johtajan ohjeessa. Maamerkki on maalin edessä
## MAAMERKKI_ETEEN m ja sivussa 20 tai 30 piirua, ettei se peitä maalia. Se on maata ja lähimetsää korkeampi, joten se
## näkyy suuntaimesta aina, eikä kranaatti katkaise sitä.
const MAAMERKIT := [["ISO MÄNTY", "ison männyn"], ["ISO KIVI", "ison kiven"], ["KELO", "ison kelopuun"]]
const MAAMERKKI_ETEEN := 60.0
## Panokset 0–5 ja niiden suurin kantama (m, koro 800 = 45°). Kantama = suurin × sin(2 × putken kulma), joten panos
## kattaa 38–100 % suurimmasta (koro 200 = 79°). Arvot on valittu niin, että vierekkäiset panokset limittyvät mutta
## joka toinen ei (saappaassa parilliset vasemmassa, parittomat oikeassa laidassa). 81 KRH 71:n kantama on noin
## 100–5 800 m (julkiset lähteet); panostaulukkoa ei ole julkisesti, luvut ovat pelin omia.
const PANOS_K := [750.0, 840.0, 1500.0, 2200.0, 4000.0, 5800.0]
const PANOS_MAX := 5
static var _kantamat: Array = PANOS_K  # käytössä olevan heittimen (_aseta_ase)
## Vihollisryhmän kokohahmomaalit maalin ympärillä (maalin avaruus: +Z kohti heitintä, +X sivulle) ja kaatosäde (m).
# Lähtöpaikat juoksuhaudoissa (korpi.gd MAALIN_HAUDAT).
const JOKOT := [Vector3(-10.0, 0, 1.76), Vector3(-4.0, 0, 1.0), Vector3(4.0, 0, 0.5), Vector3(10.0, 0, 1.67), Vector3(-6.0, 0, -4.4), Vector3(6.0, 0, -5.1)]
const JOKKO_R := 8.0
const REVIIRI := 2.5  # hahmo liikkuu hautaa pitkin enintään näin kauas paikaltaan (m), ettei ryhmä pakkaudu keskelle
## Koordinaattimenetelmässä jokaisen tulitehtävän tulimuoto arvotaan näistä tasan.
const TULIMUODOT := ["normaali", "isku", "sulku", "peite", "ryoppy"]
## Tulimuodot, joissa osuman jälkeen ammutaan kerralla suuri laukausmäärä: [nimi, genetiivi, laukauksia putkea kohti]. Peitteessä sama
## määrä kuin iskussa leveälle alalle, ryöpyssä vähemmän mutta ilman viimeistä yhteislaukausta (docs/peli.md, Tulimuodot).
const MASSATULI := {"isku": ["ISKU", "ISKUN", ISKU_N], "peite": ["PEITE", "PEITTEEN", ISKU_N], "ryoppy": ["RYÖPPY", "RYÖPYN", 3]}
const PEITE_ALA := Vector2(75.0, 28.0)  # peitteen leveys ja syvyys (m): neljäsosa oikeasta 300 x 100 m:stä, kuten laukausmääräkin
const RASKAAN_MUODOT := ["normaali", "isku", "peite", "ryoppy"]  # raskaalla ei estettä: maali on linnoitettu ja kaukana
const ISKU_LISAMAALIT := 18  # iskutehtävässä maalialueelle arvotaan näin monta hahmomaalia lisää
## Johtajan komento-osat: id, teksti, luokka. Järjestys alkukomennossa: ORDER. Lataus = sarjan koko (1–3 kranaattia).
const PARTS := [
	["varoitus", "TULIKOMENTOJA!", "varoitus"],
	["ammus", "PANOS", "ammus"],
	["perus", "PERUSSUUNTA", "perus"],
	["suunta", "SIVUTTAISSUUNTA", "suunta"],
	["korotus", "KORO", "korotus"],
	["kerta", "KERRAN AMPUKAA!", "lataus"],
	["kaksi", "KAKSI KERTAA AMPUKAA!", "lataus"],
	["kolme", "KOLME KERTAA AMPUKAA!", "lataus"],
	["nelja", "NELJÄ KERTAA AMPUKAA!", "lataus"],
	["viisi", "VIISI KERTAA AMPUKAA!", "lataus"],
	["tuli", "HUOMIO, TULTA!", "laukaisu"],
	["isku", "ISKU, AMPUKAA!", "lataus"],
]
const ORDER := ["varoitus", "ammus", "perus", "suunta", "korotus", "lataus", "laukaisu"]
const ROUNDS_OF := {"kerta": 1, "kaksi": 2, "kolme": 3, "nelja": 4, "viisi": 5}
const LATAUS_IDS := ["kerta", "kaksi", "kolme", "nelja", "viisi"]
## Kiinnityspiste: suuntalaatta (ampumahiihtotaulun kaltainen levy, viisi mustaa palloa) ja apukeppi heittimen edessä (-Z),
## jolloin sivun peruslukema on 30-00 (takana johtaja joutuisi lisäämään sivulukemiin 3000 piirua). Etäisyydet
## suuntaimesta (m).
const LAATTA_D := 20.0
const KEPPI_D := 10.0  # apukeppi 10 m silmästä
const LAATTA_Y := 1.0  # laatan keskikorkeus maasta (kepin nokassa), pallot ylöspäin
const LAATTA_YAW := 0.03  # suuntaimesta laattaan (kameran rotation.y; 0 = eteen -Z)
## Hahmot: nimi, rooli. Pelaajan rooli korvaa NPC:n samassa paikassa.
const NPC_NAMES := {"johtaja": "Juntunen", "laskija": "Heikkinen", "suuntaaja": "Huotari", "lataaja": "Pasanen", "ammusmies": "Korhonen", "apusuuntaaja": "Leinonen",
	"valvoja": "Kyllönen", "ryhmat": "Ryhmät 1 ja 3"}
## Arvomerkki nimen perässä: kulmien määrä (alikersantti 2, korpraali 1) tai vänrikin ruusuke. Heitinmiehellä
## (sotamies) ei ole merkkiä.
const RUUSUKE := -1
const KULMAT := {"johtaja": 2, "laskija": 2, "suuntaaja": 1, "valvoja": RUUSUKE}
const OLIVE := Color(0.27, 0.3, 0.19)
const STEEL := Color(0.2, 0.23, 0.18)
const MUSTA := Color(0.085, 0.09, 0.085)  # heittimen mattamusta pinta
const HOPEA := Color(0.5, 0.52, 0.52)  # paljaat liukupinnat ja kaulus
const RESERVISTS := {
	"johtaja": {"skin": Color(0.95, 0.78, 0.68), "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.82, "belly": 0.35, "beard": false},
	"suuntaaja": {"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.8, 0.65, 0.4), "height": 1.76, "belly": 0.5, "beard": false},
	"lataaja": {"skin": Color(0.93, 0.76, 0.66), "hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.86, "belly": 0.7, "beard": true},
	"ammusmies": {"skin": Color(0.98, 0.82, 0.72), "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.4, 0.25), "height": 1.72, "belly": 0.2, "beard": false},
	"apusuuntaaja": {"skin": Color(0.97, 0.8, 0.7), "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.2, 0.12), "height": 1.78, "belly": 0.3, "beard": false},
	"valvoja": {"skin": Color(0.9, 0.72, 0.62), "hair": "Hair_Buzzed", "hair_color": Color(0.6, 0.6, 0.58), "height": 1.8, "belly": 0.9, "beard": false},
	"laskija": {"skin": Color(0.96, 0.8, 0.7), "hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.32, 0.2), "height": 1.78, "belly": 0.3, "beard": false},
}
## Paikat (heittimen avaruus; -Z = maali) ja asennot. Suuntaaja polvillaan suuntaimen vasemmalla puolella ja
## apusuuntaaja samalla puolella hänen edessään tuen vasemman jalan luona. Lataaja yksin putken oikealla puolella, ammusmies
## (panostaja) hänen takanaan kranaattien luona, johtaja takana kiikari silmillä.
const SPOTS := {
	"suuntaaja": [Vector3(-0.35, 0, 0.1), -0.5],
	"lataaja": [Vector3(0.66, 0, -0.3), 1.45],  # putken oikealla, tiputtaa kranaatin
	"apusuuntaaja": [Vector3(-0.45, 0, -0.68), -PI / 2.0 - 0.5],  # suuntaajan puolella etummaisena, tuen vasemmalla jalalla
	"ammusmies": [Vector3(0.78, 0, 1.05), -0.75],  # laatikon ja lataajan välissä, ojentaa kranaatin lataajalle
	"johtaja": [Vector3(-1.5, 0, 1.4), 0.15],
	"valvoja": [Vector3(-5.0, 0, 3.6), -0.75],  # harjoituksen johtaja laskijan vieressä seuraamassa tilannetta
	"laskija": [Vector3(-5.1, 0, 2.5), -1.09],  # maavallin ulkopuolella huutomatkan päässä, kasvot tasoon ja heittimeen
}
const TASO_POYTA := Vector3(-4.61, 0, 2.25)  # laskijan tuliasemataso (pöytä kartalla) laskijan edessä
const AMMUSLAATIKKO := Vector3(1.27, 0.535, 0.74)  # panostajan viereisen laatikkopinon kansi (_build_pit): kranaatit valmiina
## Maalialueen ajoneuvot: Normipäivän mallit (scripts/vehicles.gd) armeijan väreissä ja mustalla
## sotilasrekisterikilvellä. Malli ja sävy arvotaan maalialueittain, jotta kohteet eivät ole keskenään
## samanlaisia: kalustoa on kuorma-autosta maastoautoon kuten huolletulla tuliasema-alueella.
const AJONEUVO_MALLIT := ["pakettiauto", "maastoauto", "henkiloauto", "kuorma_auto"]
const AJONEUVO_VARIT := [Color(0.26, 0.3, 0.19), Color(0.3, 0.31, 0.24), Color(0.22, 0.26, 0.18), Color(0.33, 0.33, 0.26)]
const KIIKARI_EYE := Vector3(-1.5, 1.72, 1.0)  # johtajan silmien edestä (kamera ei saa olla kypärän sisällä)

var role := ""  # "johtaja" tai "suuntaaja" (valinnan jälkeen)
var apu := false  # pelaaja on apusuuntaaja: suuntaajan tehtävävirta (role), mutta kuplat ja kammet
var laskija := false  # pelaaja on joukkueen laskija: johtajan paikalla, mutta komennot tuliasematasolta (ks. Laskija)
var force_q := 0.0  # testi: suuntalaatan ja apukepin näennäinen väli (piirua), 0 = arvotaan
var auto := false  # testi: ei Input-lukua
var esc_tauko := false  # Esc avaa taukovalikon (main.gd) sen sijaan, että lopettaisi harjoituksen
var kosketus := false  # puhelimen napit (kosketus.gd): ei näppäinohjeita, kupla oikeaan yläkulmaan nuoliristin tieltä
var alone := true  # harjoitus on koko peli: lopetus ja harjoituksen loppu aloittavat sen alusta (main.gd)
var rng := RandomNumberGenerator.new()

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _view: Control
var _suuntain3d: Suuntain3D
var _suuntain_naytetty := false
var _lahto_s := 0.0  # putken suunta, josta tähtäys alkoi
var _tahdattiin := false
var _silma_w := 0.0  # suuntaajan silmä: 0 = koko heitin, 1 = tähtäys
var _keys: Control
var _heitin: Node3D  # suunta (yaw) nivelen ympäri
var _parts := {}  # osien solmut (pystytys näyttää vuorotellen)
var _tube: Node3D
var _people := {}  # rooli -> hahmo
var _earmuffs := {}  # rooli -> kuulosuojaimet
var _held: Node3D  # kranaatti lataajan käsissä
var _flying: Array = []  # [solmu, alku, loppu, t, kesto, s, r, koro]
var _props: Array = []  # per maali: {"barrels": [...], "sheet": [...]}
var _debris: Array = []  # [solmu, nopeus, pyöriminen, ikä, kesto, maassa]
## Tuuli (m/s, vaakatasossa): _tuuli siirtää osumaa ja on voimassa vain sääsanoman kanssa, jolloin sen voi laskea
## ampuma-arvoihin. Muulloin kranaatti putoaa arvojen osoittamaan kohtaan, ja arvottu tuuli vain kuljettaa savua.
var _tuuli := Vector3.ZERO
var _savutuuli := Vector3(0.9, 0, 0.3)
const TUULI_AJO := 2.2  # osuman siirtymä (m) tuulen m/s kohden


var _puffs: Array = []  # [solmu, materiaali, ikä, kesto, kasvu, nopeus, alkukoko, alfa, väri alussa, väri lopussa, vastus, myöhäinen hiipuminen]
var _streaks: Array = []  # kipinäviirut [solmu, materiaali, nopeus, ikä, kesto]
var _flash: OmniLight3D
var _flash_t := 0.0
var _shake := 0.0
var _t := 0.0
var _seq: Array = []  # [aika, Callable]
var _bubbles: Array = []  # [rooli, teksti, aika]
var _note := ""  # kerrontalaatikko
var _note_rivi := 0  # kerrontalaatikon ylin näkyvä rivi (vieritys)
var _note_veto := 0.0  # vierityksen ja vedon murto-osa (rivejä)
var _note_t := 0.0
var phase := "taso"
var _sel := 0  # valikon rivi (rooli / komento)
var _done := false
var _cam_mode := "wide"
var _cam_eye := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 50.0
var _kiikari_hold := false  # kiikari silmillä (johtaja pitää hyppynäppäintä pohjassa)
var _kiikari_sivu := 0.0  # kiikarin kääntö maalista (piirua, + oikealle)
var _vihje := false  # vaikean tason korjausvihje näkyvissä kiikarissa
var _mittatapa := 0  # johtajan mittaväline (F vaihtaa): 0 = piirukiikari, 1 = yksi sormi, 2 = kolme sormea
var _sormimitta: Node3D  # käsi silmien edessä, luodaan ensikäytössä
const PERUSKORO := 500.0  # koron peruslukema (panos 0: 500 m), sivun BASE_S
const TAULUKON_MATKAT := [200, 300, 400, 500, 600, 700, 800, 900, 1000]
const TAULUKON_PANOKSET := [0, 1, 2]  # riittävät maalien etäisyyksille
const KIIKARI_RAJA := 200.0  # kiikari kääntyy enintään näin paljon maalista (piirua)
const KIIKARI_NOPEUS := 30.0  # piirua sekunnissa (Shift nelinkertaistaa)
const MITTARI_KEILA := 10.0  # etäisyysmittari mittaa maalin ja iskemän, joka on näin lähellä ristikkoa (piirua)
var _wear_muffs := false  # pelaajan kuulosuojaimet päässä
var _rike := ""

# Heittimen tila: putken suunta ja korotus, kallistus (sivukupla, piiruvastine) ja korotuskuplan vertailuarvo.
var tube_s := BASE_S
## Suorasuuntaus: heitin suunnataan ennen maalia niin, että peruslukema 30-00 osoittaa maalin lähellä olevaan maamerkkiin.
## Maaston suunta = sivulukema + _suunnastus. Koordinaattimenetelmässä 0, kun on käsketty tehtävän perussuunta; väärä
## perussuunta kääntää heittimen niiden eron verran sivuun (_kaanna_perussuuntaan).
var _suunnastus := 0.0
var _tahtayspiste := Vector3.ZERO  # suorasuuntaus: johtajan osoittama maastonkohta, johon suuntain tähdätään joka kerta
var _maamerkki: Node3D  # iso mänty, kivi tai kelo tähtäyspisteessä (MAAMERKIT)
var _esisuunnattu := false  # suorasuuntaus: suuntaaja on saanut käskyn suunnata peruslukemilla
var _esisuuntaus := false  # se suuntaus on kesken: VALMIIN jälkeen tulee vasta varsinainen tulikomento
var tube_e := 500.0
var tilt := 6.0
var sight_e := 500.0  # suuntaimeen asetettu korotus (korotuskupla keskellä, kun putki on tässä)
var _crank_a := Vector2.ZERO  # käsipyörien kulmat (suunta, korotus)
var _lenkki: TorusMesh  # tuen ketjun yhteinen lenkki
var _crank_t := 0.0  # sivukuplan kammen kulma
var _kampi_nakyva := Vector2.ZERO  # näkyvät kulmat (korkokampi, sivukampi): seuraavat pehmeästi, joten kampi ei pysähdy nykäyksellä
var _apu_ankkuri := NAN  # korko, josta lähikuvan liioiteltu liike lasketaan
var _pari_t := 0.0  # tietokonesuuntaajan tähtäys rumpujen jälkeen (s), ennen kuin heitin liikkuu
## Suuntaaja hiirellä: ampuma-arvot pyöritetään suuntaimen nuppeihin (dial_s, dial_e), suuntain suunnataan laattaan ja
## apukeppiin sivukammella (suuntaruuvi) ja korotus tuodaan korokammella (korotusruuvi); kuplat viimeiseksi.
const JALKA_VARA := 80.0  # piirua: suuntaruuvin liikevara, jota suurempi siirto vaatii tuen jalkojen siirron
const JALKA_NOSTO := 0.05  # jalat näin paljon irti maasta siirrettäessä (m)
var _jalat_s := BASE_S  # suunta, johon tuen jalat on asetettu
var _jalat_siirtyy := false
var _jalkaote := 0.0  # 0 = jalat maassa, 1 = apusuuntaaja ja lataaja kantavat tukea
const CRANK_MIL := 60.0  # piirua käsipyörän kierroksella (Shift: kuudesosa)
var dial_s := BASE_S  # suuntaimeen asetettu sivuttaissuunta (piirua)
var dial_e := 500.0  # suuntaimeen asetettu koro
var manual_dial := false  # testi: dial_s ja dial_e eivät seuraa käskyä automaattisesti (auto-tilassa)

# Maali ja komento.
var target_i := 0
var val_s := BASE_S  # johtajan valikon luvut
var val_e := 500.0
var val_ps := 0  # johtajan valikon perussuunta (PERUSSUUNNAT-indeksi)
var ordered_ps := 0
var ordered_s := BASE_S
var ordered_e := 500.0
var val_p := 1  # johtajan valikon panos
var ordered_p := 2
# Kollimaattorinäkymä: toinen SubViewport samaan maailmaan, kamera suuntaimen kollimaattorissa kohti laattaa ja keppiä.
var _laatta: Node3D
var _keppi: Node3D
var _scope_eye := Vector3.ZERO
var _q := 15.0  # laatan ja kepin näennäinen kulmaväli (piirua) tässä suuntauksessa
# Vihollisryhmät (maalin indeksi -> vihollishahmot) ja sarjan cutscene.
var _jokot: Array = []  # per maali: [solmu, kaatunut, kohde, odotus]
var _series: Array = []  # tämän sarjan osumat [paikka, käsketty piste, maassa, näytetty, heitinryhmä]
var _series_log: Array = []  # kaikki sarjat (testi ja tulos): {target, rounds, fallen, total, cmd_miss, acc}
var _cut_t := 0.0
var _lento_katse := Vector3.INF  # lentonäkymän pehmennetty katsepiste
var _maalissa_nahty := false  # tässä sarjassa on jo siirrytty lentonäkymästä maalialueelle
var _cut_stats := ""
var _acc_now := 100.0  # viimeisimmän suuntauksen tarkkuus (%)
var _samat := false  # komennon arvot samat kuin tulitehtävän edellisessä: sanotaan vain TULIKOMENTOJA ja ampumiskomento
var _cmd: Array = []  # annetut luokat tässä komennossa
var _cmd_new := true  # maalin ensimmäinen (alku)komento
var _laying := false
var _lay_t := 0.0
var _lay_from := Vector3.ZERO  # s, e, tilt
var _lay_to := Vector3.ZERO
var _valmis := false  # suuntaaja ilmoitti VALMIS
var _fire_wanted := false
var _rounds := 1
var _isku_sarja := false  # käsketty sarja on isku
var _teho := false
var _haarukka := 0  # laukauksia ennen ensimmäistä osumaa (pisteytys: tehoammunnan kranaatit eivät ole virhe)
var _hit := false  # maali haarukassa
var _shots := 0
var _isku_tehtava := false  # tulimuoto isku: osuman jälkeen isku eikä tehoammunta
var _sulku_tehtava := false  # tulimuoto sulku: maali juoksee (sulku.gd)
var tulimuoto_pakotus: Array = []  # testit: per tulitehtävä TULIMUODOT-arvo arvonnan sijaan
var ps_pakotus: Array = []  # testit: per tulitehtävä perussuunta (0 tai 1) arvonnan sijaan
var _isku_alku := -1  # laukaukset ennen iskua (-1 = tässä tehtävässä ei ole ammuttu iskua)
var _sarja_id := 0  # ohitettu sarja: sen ajastetut laukaukset eivät enää tapahdu
var _tt := 0.0  # aika maalilla
const SAA_AIKA := 240.0  # sääsanoman laskemiseen varattu lisäaika (s), jota ei lasketa yliajaksi
const LASKIJAN_AIKASAKKO := 20.0  # laskijan suurin pistevähennys yliajasta: hidas mutta tarkka on silti hyvä
var _saa_aika := 0.0  # tässä tehtävässä sääsanomaan käytetty aika
var _order_err := 0
var _impacts: Array = []  # tämän maalin osumat (paikka)
var _last_obs := ""
## Tähystyksen tulos sarjasta: suorasuuntauksessa vain pituusvirhe, koordinaattimenetelmässä osuman paikka metreinä.
## Jää ruudulle seuraavan komennon ajaksi, jotta johtaja voi laskea uudet ampuma-arvot.
var _obs_sarja := ""
var _obs_korjaus := ""
## Kartta-arvio maalista: arvotaan joka maalille (ks. _arvo_kartta), joten ensimmäinen sarja osuu sattumanvaraisesti
## ja voi osua heti; korjaukset vaihtelevat kerrasta toiseen.
var _est_s := 0.0
var _est_r := 0.0
const EST_SIVU := 40.0  # kartta-arvion suurin virhe sivussa (piirua)
const EST_MATKA := 110.0  # ja etäisyydessä (m)
var _results: Array = []  # per maali: {shots, time, pts}
var _layings: Array = []  # suuntaajan suuntaukset: pisteet
# Suuntaaja-roolin kuuntelu: NPC-johtajan komento-osat jonossa, toisto E:llä.
var _queue: Array = []  # [luokka, teksti]
var _pending: Array = []  # suuntaajalle annettu komennon osa, jota ei ole vielä kuitattu
var _npc_bracket := Vector2.ZERO  # NPC-johtajan haarukka: viimeisin etäisyysvirhe
var _flight_cam_t := -1.0
var _esc_prev := false


var _svc: SubViewportContainer  # 3D-kuva; suuntaimen läpi katsottaessa peilattu vaakasuunnassa


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	if rng.seed == 0:
		rng.randomize()
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_svc = svc
	_vp = SubViewport.new()
	_vp.world_3d = World3D.new()  # oma maailma: pelin aurinko, sumu ja maasto eivät näy lavastuksessa
	_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_ui)
	add_child(_view)
	_suuntain3d = Suuntain3D.new()
	add_child(_suuntain3d)
	_taso_leike = Control.new()
	_taso_leike.clip_contents = true
	_taso_leike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_taso_leike.visible = false
	_taso_leike.draw.connect(_draw_taso_leike)
	_view.add_child(_taso_leike)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_aika("alku")
	_maailman_mitat(false)
	_build_world()
	_aika("maailma")
	_kantamat = PANOS_K
	_build_heitin()
	_build_laatta()
	_aika("heitin ja laatta")
	_build_people()
	_aika("hahmot")
	_cam = Camera3D.new()
	_cam.far = 12000.0
	_stage.add_child(_cam)
	_cam.current = true
	_set_cam("wide")
	_esilammita()
	_set_cam("wide")


## Efektien sävyttimet käännetään heti alussa (selaimen Compatibility-renderöijä kääntää ne vasta ensimmäisellä
## näkymisellä, jolloin ensimmäinen räjähdys nyki): savu ja tuli, kipinä, palojälki ja räjähdyksen valo pieninä kameran
## edessä muutaman ruudun ajan.
var _esilammitys := 0  # ruutuja jäljellä: kamera katsoo koko ampuma-alueen yli (metsä, maalit, vesi, tiet, efektit)


func _explosion_valo_valmiiksi() -> void:
	_rajahdysvalo = OmniLight3D.new()
	_rajahdysvalo.omni_range = 45.0
	_rajahdysvalo.light_energy = 0.0
	_stage.add_child(_rajahdysvalo)


func _esilammita() -> void:
	_esilammitys = 3
	# Efektit yleiskameran edessä (30 m), hieman näkyvinä: sävytin käännetään vasta, kun partikkeli oikeasti piirtyy.
	var eteen := Vector3(0, 60, 120) + (ground_at(BASE_S, 450.0) - Vector3(0, 60, 120)).normalized() * 30.0
	# Materiaalipoolit valmiiksi ja piirretyksi (räjähdys tarvitsee ~90 savua ja tulta, ~30 kipinää).
	for i in 150:
		var lisaa := i % 3 == 0
		var col := Color(1, 0.5, 0.1) if lisaa else Color(0.3, 0.3, 0.3)
		_fx(eteen + Vector3(randf_range(-2, 2), randf_range(-1, 1), 0), Color(col, 0.02), Color(col, 0.0), 0.05, 0.25, 0.0, Vector3.ZERO,
			lisaa, 0.0, lisaa, 0.02, i % 5 != 4)
	for i in 30:
		_streak(eteen, Vector3.ZERO, 0.25)
	_streak(eteen, Vector3.ZERO, 0.2)
	Rajahdys.rajayta(_stage, eteen, 0.02)
	Rajahdys.vana(_stage, eteen, 0.02, 0.3)
	Suuliekki.tee(_stage, eteen, Vector3.UP, 0.05, 0.3)
	var dec := Decal.new()
	dec.texture_albedo = _soft_tex()
	dec.modulate = Color(0, 0, 0, 0.001)
	dec.size = Vector3(0.01, 0.01, 0.01)
	dec.position = eteen
	_stage.add_child(dec)
	var nokipala := B.mesh(_stage, B.boxm(Vector3.ONE * 0.05), eteen, Color.BLACK)  # noen sävytin käännetään jo nyt
	nokipala.material_overlay = Pelti.noki(Vector3.ZERO, 1.0)
	_explosion_valo_valmiiksi()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 20, 0)
	lamp.light_energy = 0.0005
	lamp.omni_range = 700.0  # valaisee kaikki materiaalit: niiden pistevaloversiot käännetään nyt
	_stage.add_child(lamp)
	_after(0.3, func() -> void:
		dec.queue_free()
		nokipala.queue_free()
		lamp.queue_free())


# --- Rakennus --------------------------------------------------------------------------------------------------

## Ampuma-alue: taivas, sumu, aurinko, maasto (tasainen kangas heitinasemalla, rinne 330 m:stä alkaen), sekametsä ja
## soratiet (puut eivät ampumasektorissa, jotta johtaja näkee rinteeseen), heitinkuoppa maavalleineen, kumpareet ja lähipuut
## ja maalit. Maan törmäyslaatta (Asento.solids) heitinaseman alla.
const AURINKO := Vector2(40.0, 48.0)  # korkeus ja suunta (astetta, 0 = aseman takaa, + oikealta)


func _build_world() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.20, 0.36, 0.62)
	sm.sky_horizon_color = Color(0.66, 0.73, 0.80)
	sm.sky_curve = 0.12
	sm.sky_cover = load(Korpi.TEKSTUURIT + "pilvet.webp")
	sm.sky_cover_modulate = Color(1, 1, 1, 1)
	sm.ground_horizon_color = sm.sky_horizon_color  # kaukomaan reuna sulautuu utuun
	sm.ground_bottom_color = Color(0.30, 0.32, 0.30)
	sm.ground_curve = 0.10
	sm.sun_angle_max = 6.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 2.3 if RenderingServer.get_current_rendering_method() == "forward_plus" else 1.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.69, 0.76)
	env.fog_density = SUMU
	_ymparisto = env
	env.fog_aerial_perspective = 0.4
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	# Vain Forward+ (työpöytä): kontaktivarjot. Compatibility (selain) ohittaa ne.
	var tarkka: bool = int(Settings.get_v("quality")) >= 2 and RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = tarkka
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.2
	env.ssil_enabled = false
	env.glow_enabled = tarkka
	env.glow_intensity = 0.35
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-AURINKO.x, AURINKO.y, 0)  # takaoikealta, missä metsä on auki: asema on auringossa
	sun.light_energy = 1.9
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 90.0 if tarkka else 40.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.16
	_stage.add_child(sun)
	_aika("  valo")
	var floor_body := StaticBody3D.new()  # heitinaseman maa (läpimenotarkistus: jalat ja polvet)
	floor_body.collision_layer = GROUND_LAYER
	floor_body.collision_mask = 0
	floor_body.add_child(B.box_shape(Vector3(30, 1, 30), Vector3(0, -0.5, 0)))
	_stage.add_child(floor_body)
	_build_pit()
	_aika("  kuoppa")
	_rakenna_maailma()


## Maasto, tiet, maalit ja metsä: kaikki, mikä vaihtuu heittimen mukana (_vaihda_maailma).
func _rakenna_maailma() -> void:
	var ennen := _stage.get_child_count()
	var tarkka: bool = int(Settings.get_v("quality")) >= 2 and RenderingServer.get_current_rendering_method() == "forward_plus"
	_maapala(_haettu("maa", _maan_verkko))
	_maapala(_maan_helma())
	Korpi.maa(_stage, _haettu("korpi_0", Korpi.maan_verkko.bind(_stage, _h, true, KUMPAREET)))
	_aika("  maasto")
	_build_roads()
	_build_water()
	_aika("  tiet ja vesi")
	_build_targets()
	_aika("  maalit")
	_build_forest()  # maalien jälkeen: maalialueen puut väistävät ajoneuvoja
	_aika("  metsä")
	_build_yksityiskohdat()
	if tarkka:
		for mmi: GeometryInstance3D in _varjostavat:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_maailman_solmut = _stage.get_children().slice(ennen)
	_aika("  maalialueen yksityiskohdat")


var _maailman_solmut: Array = []


## Toisen heittimen maailma nykyisen tilalle. Heitinasema, valo ja hahmot jäävät.
func _vaihda_maailma(iso: bool) -> void:
	if kaukana == iso:
		return
	_aika("valikko")
	_maailman_mitat(iso)
	for n: Node in _maailman_solmut:
		n.queue_free()
	if _maamerkki != null:
		_maamerkki.queue_free()
		_maamerkki = null
	if _kaukomaa != null and not _kaukomaa.is_queued_for_deletion():
		_kaukomaa.queue_free()
	_kaukomaa = null
	_kauko_paikka = Vector3.INF
	for lista: Array in [_jokot, _props, _latvat, _kasvit, _kauko, _varjostavat, _esteet]:
		lista.clear()
	_puu_mm.clear()
	_metsa = {}
	_puut = []
	_rakenna_maailma()


## Järvet (x, z, säde m): maasto painuu niiden kohdalla, ja vesi on tasaisena pintana (_build_water). Tasaisella
## maalla, ei ampumasektorissa eikä teiden kohdalla.
const JARVET := [Vector3(-380, 260, 130), Vector3(460, 420, 95), Vector3(-560, -60, 90)]
const JARVI_PINTA := -0.9  # vedenpinta (m)


## Kumpareet heitinaseman ympärillä: (x, z, korkeus, säde). Sivuilla ja takana, ei edessä (-Z) sektorissa.
const KUMPAREET := [Vector4(-15.0, -4.0, 1.4, 7.0), Vector4(-13.0, 9.0, 1.0, 6.0), Vector4(-20.0, 16.0, 1.8, 9.0),
	Vector4(14.0, -6.0, 1.2, 6.5), Vector4(17.0, 6.0, 1.6, 8.0), Vector4(9.0, 20.0, 1.1, 7.0), Vector4(-6.0, 22.0, 1.3, 7.5),
	Vector4(-24.0, -14.0, 2.0, 9.0), Vector4(24.0, -15.0, 1.8, 9.0)]


static func _h(x: float, z: float) -> float:
	var d := -z
	var r := Vector2(x, z).length()
	var near := smoothstep(30.0, 90.0, r)
	var h := 0.0
	if kaukana:  # pitkä, jyrkkenevä rinne: kaukaisetkin maalit näkyvät etumaaston metsän yli
		var nousu := clampf((d - 330.0) / (MAAILMAN_REUNA - 330.0), 0.0, 1.0)
		h = nousu * nousu * Raskas.RINNE + (sin(x * 0.004 + 1.0) * 3.0 * nousu
			+ sin(x * 0.07 + z * 0.05) * 0.35 * (1.0 - smoothstep(250.0, 600.0, r))) * near
	else:
		var rise := clampf((d - 330.0) / 640.0, 0.0, 1.0)
		h = rise * rise * 40.0 + (sin(x * 0.011 + 1.0) * 2.0 * rise + sin(x * 0.07 + z * 0.05) * 0.35) * near
	# Mäkiä ja notkoja aseman takana ja sivuilla (ei ampumasektorissa eikä tulenjohdon näkölinjoilla maalien tasalla).
	var maki := smoothstep(150.0, 320.0, r) * smoothstep(-120.0, 60.0, z)
	h += (sin(x * 0.0085 + 0.7) * cos(z * 0.0072 - 0.4) * 7.0 + sin(x * 0.019 + z * 0.013) * 2.5) * maki
	for j: Vector3 in JARVET:
		var dj := Vector2(x - j.x, z - j.y).length()
		h = lerpf(h, JARVI_PINTA - 2.0, smoothstep(j.z * 1.25, j.z * 0.75, dj))
	# Kumpareet aseman ympärillä (10–30 m): ei ampumasektorissa, laatan näkölinjalla, ruodussa eikä laskijan luona.
	if r < 40.0:
		for k: Vector4 in KUMPAREET:
			var dk := Vector2(x - k.x, z - k.y).length()
			if dk < k.w:
				var t := 1.0 - dk / k.w
				h += k.z * t * t * (3.0 - 2.0 * t)
	return h


## Kantama (m) korosta (piirua pystysuorasta): putken kulma vaakatasosta on 1500 - koro, kantama suurin ×
## sin(2 × kulma). Suurempi koro = matalampi putki = pidempi (koro 750 = 45° = suurin kantama).
static func range_of(e: float, p := 1) -> float:
	if p <= 0:  # panoksella 0 koro on sama kuin ampumaetäisyys metreinä
		return clampf(e, 0.0, E_MAX)
	var kulma := (1500.0 - clampf(e, 0.0, 750.0)) * MIL
	return float(_kantamat[clampi(p, 0, PANOS_MAX)]) * sin(2.0 * kulma)


## Lentoradan lakikorkeus (m): paraabeli, joka lähtee putken kulmassa, on matkalla r korkeimmillaan r × tan(kulma) / 4.
## Pieni koro (putki pystyssä) lentää korkealta ja putoaa jyrkästi, suuri matalammalta.
static func lakikorkeus(r: float, koro: float) -> float:
	return r * tan((1500.0 - clampf(koro, E_MIN, E_MAX)) * MIL) / 4.0


## Lentävän kranaatin (_flying) radan piste osuudella k = 0…1.
static func _ratapiste(fl: Array, k: float) -> Vector3:
	var a: Vector3 = fl[1]
	var b: Vector3 = fl[2]
	return a.lerp(b, k) + Vector3.UP * lakikorkeus(a.distance_to(b), fl[7]) * 4.0 * k * (1.0 - k)


## Lentoaika (s) samalla paraabelilla ilman ilmanvastusta: nousu lakikorkeudelle ja pudotus, t = √(8h / g).
static func lentoaika(r: float, koro: float) -> float:
	return sqrt(8.0 * lakikorkeus(r, koro) / 9.81)


## Koro kantamalle (yläkulma): kulma = 90° - asin(r / suurin) / 2.
static func e_for(r: float, p := 1) -> float:
	if p <= 0:
		return clampf(r, 0.0, E_MAX)
	var suhde := clampf(r / float(_kantamat[clampi(p, 0, PANOS_MAX)]), 0.0, 1.0)
	var kulma := PI * 0.5 - asin(suhde) * 0.5
	return 1500.0 - kulma / MIL


## Koron muutos, joka siirtää osumaa dr metriä lähemmäs (panoksella p) nykyisestä korosta e: lähemmäs = pienempi koro.
static func de_for(dr: float, p := 1, e := 500.0) -> float:
	return e_for(range_of(e, p) - dr, p) - e


# --- Suunnan ja koron merkintä ------------------------------------------------------------------------
# Sivuttaissuunta kirjoitetaan kahtena lukuna väliviivalla "31-50" (= 3150 piirua: satojen osa 31 ja loppuosa 50) ja
# sanotaan "kolmekymmentäyksi-viisi-nolla" (satojen osa lukuna, loppuosa numero kerrallaan). Väliviiva on osa merkintää:
# "3150" ilman väliviivaa ei kelpaa (parse_suunta). Koro on yksi kokonaisluku ja sanotaan kokonaan ("viisisataakymmenen").

## Suunta piiruina -> "31-50" (satojen osa ja kaksinumeroinen loppuosa väliviivalla).
static func suunta_text(s: float) -> String:
	var v := int(roundf(s))
	return "%d-%02d" % [v / 100, v % 100]


## "31-50" -> 3150; ilman väliviivaa, väärä loppuosa (ei kaksi numeroa) tai satojen osa yli 59 -> -1 (ei kelpaa).
static func parse_suunta(t: String) -> int:
	var parts := t.strip_edges().split("-")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or parts[1].length() != 2 or parts[0].length() > 2:
		return -1
	var a := parts[0].to_int()
	if a < 0 or a > 59:
		return -1
	return a * 100 + parts[1].to_int()


static func _dir(s: float) -> Vector3:
	var a := (s - BASE_S) * MIL
	return Vector3(sin(a), 0, -cos(a))


static func ground_at(s: float, r: float) -> Vector3:
	var p := _dir(s) * r
	p.y = _h(p.x, p.z)
	return p


static func _axis(v: float, n: int, near: float, far: float) -> float:
	var t := float(v) / n
	return signf(t) * (absf(t) * near + pow(absf(t), 3.0) * far)


## Kuusikoiden keskipisteet (x, z): heitinasema ja maalit.
static func _korpien_keskukset() -> Array:
	return [Vector2.ZERO] + TARGETS.map(func(m: Dictionary) -> Vector2:
		var d := _dir(m.s) * float(m.r)
		return Vector2(d.x, d.z))


## Maasto yhtenä indeksoituna verkkona: ruudukon kärjet lasketaan kerran (129 x 129) ja kolmiot viittaavat niihin.
## Ennen jokainen ruutu lisäsi kuusi omaa kärkeä SurfaceToolilla (98 000 kärkeä, 135 ms); nyt 16 600 kärkeä ja 40 ms.
func _maan_verkko() -> Mesh:
	var n := 80 if kaukana else 52
	var xs: Array[float] = []
	var zs: Array[float] = []
	for i in range(-n, n + 1):
		xs.append(_axis(i, n, 130.0, MAAILMAN_REUNA - 100.0))
		zs.append(_axis(i, n, 130.0, MAAILMAN_REUNA) if i < 0 else _axis(i, n, 120.0, 400.0))
	# Maalialueilla rivit tiheämmässä (muuten ~36 m välein): verkko seuraa korkeutta _h, jolloin kuopat, kivet ja heinät
	# istuvat pintaan eivätkä uppoa tai leiju.
	if kaukana:
		for t: Dictionary in TARGETS:
			var keski := _dir(t.s) * float(t.r)
			for i in range(-3, 4):
				xs.append(keski.x + i * 22.0)
				zs.append(keski.z + i * 22.0)
	for i in 0 if kaukana else 34:
		zs.append(-430.0 - i * 11.0)
	for i in 0 if kaukana else 28:  # hyökkäysreitit (heittimen ja maalien välissä): metsätie, ajoneuvot ja jalkaväki istuvat pintaan
		zs.append(-420.0 + i * 10.0)
		xs.append(-128.0 + i * 9.5)
	xs.sort()
	zs.sort()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var w := xs.size()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(w * zs.size())
	norms.resize(w * zs.size())
	cols.resize(w * zs.size())
	var hs := PackedFloat32Array()  # korkeus kerran per kärki; normaalit naapureista (ennen 4 lisäkutsua per kärki)
	hs.resize(w * zs.size())
	for zi in zs.size():
		for xi in w:
			hs[zi * w + xi] = _h(xs[xi], zs[zi])
	for zi in zs.size():
		for xi in w:
			var p := Vector2(xs[xi], zs[zi])
			var x0 := maxi(xi - 1, 0)
			var x1 := mini(xi + 1, w - 1)
			var z0 := maxi(zi - 1, 0)
			var z1 := mini(zi + 1, zs.size() - 1)
			var nx := (hs[zi * w + x1] - hs[zi * w + x0]) / maxf(xs[x1] - xs[x0], 0.01) * 2.0
			var nz := (hs[z1 * w + xi] - hs[z0 * w + xi]) / maxf(zs[z1] - zs[z0], 0.01) * 2.0
			var g := noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5
			var heath := clampf((-p.y - 300.0) / 300.0, 0.0, 1.0)
			var col := Color(0.36, 0.44, 0.2).lerp(Color(0.48, 0.47, 0.25), g)
			col = col.lerp(Color(0.42, 0.36, 0.24).lerp(Color(0.3, 0.38, 0.18), g), heath * 0.7)  # kanerva ja varvikko rinteessä
			col = col.lerp(Color(0.58, 0.5, 0.36), clampf((6.0 - p.length()) / 3.0, 0.0, 1.0))  # tallattu hiekka kuopassa
			for c: Vector2 in _korpien_keskukset():
				col = col.lerp(Korpi.REUNA, 1.0 - smoothstep(METSA_R - 30.0, METSA_R + 40.0, p.distance_to(c)))
			# Ampumasektorissa sama metsänpohja kuin maalialueilla, laikkuina.
			var sektori := smoothstep(35.0, 90.0, -p.y) * (1.0 - smoothstep(0.45, 0.6, absf(atan2(p.x, -p.y))))
			col = col.lerp(Korpi.REUNA.lerp(Korpi.KARIKE, smoothstep(0.35, 0.75, g)), sektori * 0.85)
			# Sektorin sivuilla metsän alla tumma varvikko ja sammal, ei vaaleaa nurmea.
			var metsaa := smoothstep(0.30, 0.42, absf(atan2(p.x, -p.y))) * smoothstep(45.0, 110.0, p.length())
			metsaa = maxf(metsaa, smoothstep(METSAN_REUNA - 130.0, METSAN_REUNA - 40.0, p.length()))  # maalien takainen metsä
			col = col.lerp(METSANPOHJA.lerp(Korpi.KARIKE, smoothstep(0.5, 0.9, g)), metsaa * 0.9)
			var k := zi * w + xi
			verts[k] = Vector3(p.x, hs[k], p.y)
			norms[k] = Vector3(-nx, 2.0, -nz).normalized()
			cols[k] = col
	var idx := PackedInt32Array()
	idx.resize((w - 1) * (zs.size() - 1) * 6)
	var at := 0
	for zi in zs.size() - 1:
		for xi in w - 1:
			var k := zi * w + xi
			for o in [0, 1, w + 1, 0, w + 1, w]:
				idx[at] = k + o
				at += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## Maailman reunalta ulospäin jatkuva harva helma (metsän väriä utuun asti): ilmasta reunaa ei näe.
func _maan_helma() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var reuna := Rect2(20.0 - MAAILMAN_REUNA, -MAAILMAN_REUNA - 80.0, 2.0 * MAAILMAN_REUNA - 40.0, MAAILMAN_REUNA + 540.0)  # hieman maaston alla
	var keski := reuna.get_center()
	var pisteet: Array[Vector2] = []
	for i in 16:
		var f := i / 16.0
		pisteet.append(Vector2(lerpf(reuna.position.x, reuna.end.x, f), reuna.position.y))
	for i in 16:
		pisteet.append(Vector2(reuna.end.x, lerpf(reuna.position.y, reuna.end.y, i / 16.0)))
	for i in 16:
		pisteet.append(Vector2(lerpf(reuna.end.x, reuna.position.x, i / 16.0), reuna.end.y))
	for i in 16:
		pisteet.append(Vector2(reuna.position.x, lerpf(reuna.end.y, reuna.position.y, i / 16.0)))
	for p in pisteet:
		for kerroin: float in [1.0, 1.35, 4.0]:
			var q := keski + (p - keski) * kerroin
			st.set_color(METSANPOHJA.darkened(0.25 if kerroin > 1.0 else 0.0))
			st.add_vertex(Vector3(q.x, _h(q.x, q.y) - (0.6 if kerroin == 1.0 else 0.0), q.y))
	var n := pisteet.size()
	for i in n:
		for j in 2:
			var a := i * 3 + j
			var b := ((i + 1) % n) * 3 + j
			for q in [a, a + 1, b, b, a + 1, b + 1]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()


const METSANPOHJA := Color(0.17, 0.185, 0.095)


func _maapala(verkko: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = verkko
	mi.material_override = Korpi.materiaali("maasto")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("draped", true)  # maasto: läpimenotarkistus tunnistaa maan
	_stage.add_child(mi)
	return mi


var _ymparisto: Environment
const SIVUMETSA := 0.85  # suunta edestä (rad): tätä sivummalla ja takana on metsää vain SIVUMETSA_R:iin, kamera ei näe kauemmas
const SIVUMETSA_R := 180.0


## Kaukomaa: väärällä panoksella (2–5) kranaatti lentää jopa 5,8 km. Maa lasketaan silloin lennon aikana maailman reunalta
## iskemän taakse: harva verkko, joka tihenee iskemän kohdalla, jotta puut ja iskemä istuvat maahan.
func _kaukomaan_verkko(at: Vector3) -> Mesh:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.0021
	var xs: Array[float] = []
	var zs: Array[float] = []
	for i in 23:
		xs.append(at.x + (i - 11) * 180.0)
	for i in 32:
		zs.append(lerpf(-MAAILMAN_REUNA + 60.0, at.z - 1800.0, i / 31.0))
	for i in range(-4, 5):
		xs.append(at.x + i * 22.0 + 7.0)
		zs.append(at.z + i * 22.0 + 7.0)
	xs.sort()
	zs.sort()
	zs.reverse()
	var w := xs.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in zs:
		for x in xs:
			var g := noise.get_noise_2d(x, z) + 0.5 * noise.get_noise_2d(x * 3.7, z * 3.7)
			var col := Color(0.17, 0.165, 0.10).lerp(Color(0.18, 0.205, 0.11), clampf(0.5 + g, 0.0, 1.0))
			st.set_color(col.lerp(Color(0.34, 0.31, 0.19), smoothstep(0.32, 0.45, g)))  # hakkuuaukot ja suo
			st.add_vertex(Vector3(x, _h(x, z) - 0.25, z))
	for j in zs.size() - 1:
		for i in w - 1:
			var k := j * w + i
			for q in [k, k + w, k + w + 1, k, k + w + 1, k + 1]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()


# --- Valmiiksi laskettu maailma ----------------------------------------------------------------------------------
# Maasto, metsä ja aluskasvit ovat aina samat, joten ne luetaan valmiina tiedostosta (tools/paista_maailma.gd) eikä niitä
# lasketa käynnistyksessä. Jos tiedostoa ei ole, sama koodi laskee ne. Ajoneuvot arvotaan, joten niiden kohdalle osuvat
# puut ja kasvit piilotetaan latauksen jälkeen (_vaista_ajoneuvoja).
const MAAILMA := "res://assets/maasto/maailma.res"
const MAAILMA_RASKAS := "res://assets/maasto/maailma_raskas.res"
static var paistaa := false  # työkalu: laske kaikki uudelleen
static var maailma := {}


func _haettu(nimi: String, tee: Callable) -> Variant:
	var tiedosto := MAAILMA_RASKAS if kaukana else MAAILMA
	if maailma.is_empty() and not paistaa and ResourceLoader.exists(tiedosto):
		maailma = load(tiedosto).get_meta("maailma")
	if not maailma.has(nimi):
		maailma[nimi] = tee.call()
	return maailma[nimi]


## MultiMeshin puskuri (3 x 4 lukua esiintymää kohden) asennoista.
static func _puskuri(paikat: Array) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(paikat.size() * 12)
	for i in paikat.size():
		var x: Transform3D = paikat[i]
		for j in 3:
			b[i * 12 + j * 4] = x.basis.x[j]
			b[i * 12 + j * 4 + 1] = x.basis.y[j]
			b[i * 12 + j * 4 + 2] = x.basis.z[j]
			b[i * 12 + j * 4 + 3] = x.origin[j]
	return b


static func _puskurista(b: PackedFloat32Array, i: int) -> Transform3D:
	var k := i * 12
	return Transform3D(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10]),
		Vector3(b[k + 3], b[k + 7], b[k + 11]))


## Kopio puskurista, josta ajoneuvojen kohdalle osuvat esiintymät on kutistettu näkymättömiin.
func _vaista_ajoneuvoja(b: PackedFloat32Array, vara: float) -> PackedFloat32Array:
	var ulos := b.duplicate()
	if paistaa:
		return ulos
	for ti in _props.size():
		for aj: Dictionary in _props[ti].ajoneuvot:
			var n := aj.n as Node3D
			var o := n.global_position
			var sade: float = (aj.laatikko as AABB).size.length() * 0.5 + (aj.laatikko as AABB).get_center().length() + vara
			for k in range(0, b.size(), 12):
				if absf(b[k + 3] - o.x) < sade and absf(b[k + 11] - o.z) < sade \
						and _ajoneuvon_etaisyys(aj, Vector3(b[k + 3], o.y, b[k + 11])) < vara:
					for q in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
						ulos[k + q] *= 0.001
	return ulos



## Heitinkuoppa: matala hiekkapohja, maavalli renkaana (takana kulkuaukko) ja ammuslaatikot.
func _build_pit() -> void:
	# Laatikot ovat liikkumattomia ja yksivärisiä, joten ne yhdistetään yhdeksi verkoksi (B.merge).
	var pit := Node3D.new()
	_stage.add_child(pit)
	_rakenna_valli()
	# Ammuslaatikot ammusmiehen vieressä.
	_ammuslaatikko(pit, Vector3(AMMUSLAATIKKO.x, 0.13, AMMUSLAATIKKO.z), 0.0)
	_ammuslaatikko(pit, Vector3(AMMUSLAATIKKO.x, 0.39, AMMUSLAATIKKO.z), 0.1)
	_ammuslaatikko(pit, Vector3(AMMUSLAATIKKO.x + 0.48, 0.13, AMMUSLAATIKKO.z + 0.1), 0.25)
	B.merge(pit)


## Oliivinvihreä puinen ammuslaatikko, kahvat ja valkoinen merkintä.
func _ammuslaatikko(parent: Node3D, pos: Vector3, kulma: float) -> void:
	var bx := Node3D.new()
	bx.position = pos
	bx.rotation.y = kulma
	parent.add_child(bx)
	B.mesh(bx, B.boxm(Vector3(0.36, 0.26, 0.46)), Vector3.ZERO, OLIVE)
	B.mesh(bx, B.boxm(Vector3(0.37, 0.03, 0.47)), Vector3(0, 0.12, 0), OLIVE.darkened(0.25))
	B.mesh(bx, B.boxm(Vector3(0.2, 0.06, 0.005)), Vector3(0, 0.02, 0.233), Color(0.9, 0.88, 0.8))
	for sx in [-1.0, 1.0]:
		B.mesh(bx, B.boxm(Vector3(0.012, 0.03, 0.12)), Vector3(sx * 0.186, 0.05, 0), Color(0.15, 0.15, 0.14))


## Maavalli heitinkuopan ympärillä: poikkileikkaus sisäjalasta (hiekka) harjalle (nurmi) ja loivasti ulos (nurmi),
## korkeus vaihtelee hieman, takana (+Z) kulkuaukko loivin päin. Matala (noin 0,55 m), jotta suuntaimen näkölinja laattaan
## (noin 1 m korkeudella) ja johtajan näkymä maaliin pysyvät vapaina; edessä (putken kääntöalue ±500 piirua) valli on vain
## noin 8 cm, jottei se peitä kapeaa suuntaimen kuvaa. Yksi verkko verteksiväreillä.
const VALLI_R := 3.3  # harjan keskisäde (m)
const VALLI_AUKKO := 0.5  # kulkuaukon puolikulma takana (rad)
const MAAMERKKI_Z := -11.8  # maamerkki juoksuhautojen takana


## Sama maavalli omalle heitinasemalle ja maalien poteroille. juuri = maalin solmu (null = oma asema), jolloin valli
## seuraa rinteen maastoa ja aukko on maalin takana (-Z, heittimestä poispäin).
func _rakenna_valli(juuri: Node3D = null, sade := VALLI_R) -> void:
	# Poikkileikkaus: [säteen siirtymä harjasta, korkeuskerroin, väri]
	# Poikkileikkaus: [etäisyys harjan keskisäteestä, korkeus osuutena]. Väri tulee maastosta (korpi.gd), sama kuin ympärillä.
	var prof := [[-0.55, 0.0], [-0.42, 0.32], [-0.28, 0.62], [-0.1, 0.95], [0.12, 1.0], [0.45, 0.7], [0.75, 0.25], [1.1, 0.0]]
	var seg := 160
	var takakulma := PI * 0.5 if juuri == null else -PI * 0.5
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var inds := PackedInt32Array()
	var rivit := 0
	for i in seg + 1:
		var a := TAU * i / seg
		var taka := absf(wrapf(a - takakulma, -PI, PI))  # kulma takasuunnasta
		if taka < VALLI_AUKKO - 0.18:
			continue
		var paa := smoothstep(VALLI_AUKKO - 0.18, VALLI_AUKKO + 0.12, taka)  # päät loivenevat aukkoa kohti
		var eteen := absf(wrapf(a + PI * 0.5, -PI, PI))  # kulma etusuunnasta (-Z): laatta ja apukeppi
		var notko := lerpf(0.15, 1.0, smoothstep(0.55, 0.85, eteen)) if juuri == null else 1.0  # edessä matala: suuntaimen näkölinja vapaa
		var korkeus := (0.55 + 0.05 * sin(a * 5.0 + 0.7) + 0.03 * sin(a * 13.0)) * paa * notko
		for pr: Array in prof:
			var r: float = sade + pr[0] + 0.06 * sin(a * 7.0 + 1.3)
			var p := Vector3(cos(a) * r, float(pr[1]) * korkeus + 0.005, sin(a) * r)
			if juuri != null:
				var w := juuri.to_global(p)
				p.y += _h(w.x, w.z) - juuri.position.y
			verts.append(p)
			cols.append(Korpi.vari(Vector2(p.x, p.z), float(pr[1]) * korkeus, juuri == null))
		rivit += 1
	var n := prof.size()
	for i in rivit - 1:
		for j in n - 1:
			var v0 := i * n + j
			var v1 := v0 + n
			inds.append_array([v0, v0 + 1, v1, v1, v0 + 1, v1 + 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in verts.size():
		st.set_color(cols[i])
		st.add_vertex(verts[i])
	for ix in inds:
		st.add_index(ix)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Korpi.materiaali("maasto")
	(_stage if juuri == null else juuri).add_child(mi)


## Mäntykangas: rungot ja latvukset MultiMeshinä (halpa). Ampumasektori (±22°) ja heitinasema jäävät avoimiksi.
## Tiet: soratie heitinasemalta taaksepäin, metsätie ampuma-alueen poikki ja tie vasemmalla rinteeseen (pisteet x, z).
const TIET := [
	[Vector2(-9, 9), Vector2(-11, 30), Vector2(-24, 90), Vector2(-60, 200), Vector2(-120, 330)],
	[Vector2(-1000, -200), Vector2(-700, -230), Vector2(-300, -190), Vector2(0, -210), Vector2(350, -260), Vector2(800, -220), Vector2(1000, -240)],
	[Vector2(-700, -225), Vector2(-640, -420), Vector2(-560, -640), Vector2(-520, -900), Vector2(-530, -980)],
]


## Vihollisen hyökkäystiet: maalialueen takaa sen ohi (Korpi.TIE) ja ryhmän reittiä (sulku.gd paikka) pitkin poikittaiselle
## metsätielle asti. Ajoneuvot kulkevat tietä, jalkaväki sen kummallakin puolella metsässä.
const TIE_AJO := [-30.0, -36.0, 32.0]  # reitin sivusiirtymä (piirua) koko matkalla maaleittain
const TIE_LOPPU := 200.0  # tie päättyy tälle etäisyydelle heittimestä (m), sulun läpimurtorajalle
static var _hyokkaystiet: Array = []


static func hyokkaystie(ti: int) -> Array:
	if _hyokkaystiet.is_empty():
		for k in TARGETS.size():
			var m: Dictionary = TARGETS[k]
			var keski := _dir(m.s) * float(m.r)
			var eteen := -keski.normalized()  # maalin +Z
			var sivu := Vector3.UP.cross(eteen)  # maalin +X
			var tie: Array = []
			for q: Vector2 in Korpi.TIE:
				var p := keski + sivu * q.x + eteen * q.y
				tie.append(Vector2(p.x, p.z))
			var matka: float = float(m.r) - TIE_LOPPU
			var n := ceili((matka - 80.0) / (48.0 if kaukana else 24.0))
			for i in n + 1:
				var d := lerpf(80.0, matka, float(i) / n)
				var c := _dir(float(m.s) + float(TIE_AJO[k]) * d / matka)
				var p := c * (float(m.r) - d) + c.cross(Vector3.UP) * sin(d * 0.04) * 3.0
				tie.append(Vector2(p.x, p.z))
			_hyokkaystiet.append(tie)
	return _hyokkaystiet[ti]


## Muut kuin hyökkäystiet: raskaan isommassa maailmassa samat tiet jatkuvat sen reunoille.
static func _perustiet() -> Array:
	if not kaukana:
		return TIET
	return [TIET[0], [Vector2(-2950, -330), Vector2(-1900, -120)] + TIET[1] + [Vector2(1900, -380), Vector2(2950, -250)],
		TIET[2] + [Vector2(-640, -1500), Vector2(-900, -2100), Vector2(-820, -2950)]]


static func _tiet() -> Array:
	return _perustiet() + range(TARGETS.size()).map(func(ti: int) -> Array: return hyokkaystie(ti))


static func _hyokkaystien_etaisyys(p: Vector2) -> float:
	var d := INF
	for ti in TARGETS.size():
		var tie := hyokkaystie(ti)
		for i in tie.size() - 1:
			d = minf(d, Geometry2D.get_closest_point_to_segment(p, tie[i], tie[i + 1]).distance_to(p))
	return d


static func _tien_etaisyys(p: Vector2) -> float:
	var d := _hyokkaystien_etaisyys(p)
	for tie: Array in _perustiet():
		for i in tie.size() - 1:
			d = minf(d, Geometry2D.get_closest_point_to_segment(p, tie[i], tie[i + 1]).distance_to(p))
	return d


const TIE_NOSTO := 0.16  # hyökkäystien pinta maaston yläpuolella (m)


## Järvien vesi: tasainen tummansininen pinta (yksi verkko kaikille).
func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: Vector3 in JARVET:
		var n := 40
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			for v: Vector3 in [Vector3(j.x, JARVI_PINTA, j.y), Vector3(j.x + cos(a1) * j.z * 1.05, JARVI_PINTA, j.y + sin(a1) * j.z * 1.05),
					Vector3(j.x + cos(a0) * j.z * 1.05, JARVI_PINTA, j.y + sin(a0) * j.z * 1.05)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.27, 0.34)
	m.roughness = 0.08
	m.metallic_specular = 0.9
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(mi)


static func jarvessa(x: float, z: float, vara := 6.0) -> bool:
	for j: Vector3 in JARVET:
		if Vector2(x - j.x, z - j.y).length() < j.z * 1.1 + vara:
			return true
	return false


## Kapeat metsätiet maaston pinnassa, kaikki yhtenä verkkona. Pinnan (ajourat, heinä, sulautuva reuna) piirtää
## shaders/tie.gdshader: UV.x = etäisyys tien keskeltä (m), UV.y = matka tietä pitkin (m).
const TIEN_PUOLIKAS := 2.25  # verkon puolikas leveys (m); ajourat ovat noin 2,4 m leveät


func _build_roads() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiet := _tiet()
	for tie: Array in tiet:
		var metsatie := tiet.find(tie) >= TIET.size()  # hyökkäystie: maasto on sen kohdalla tiheä, joten pinta on lähellä maata
		var pisteet: Array[Vector2] = []
		for i in tie.size() - 1:
			var a: Vector2 = tie[i]
			var b: Vector2 = tie[i + 1]
			# Mutkat pyöristyvät: Catmull-Rom naapuripisteiden kautta.
			var ennen: Vector2 = tie[maxi(i - 1, 0)]
			var jalkeen: Vector2 = tie[mini(i + 2, tie.size() - 1)]
			var n := maxi(1, int(a.distance_to(b) / 4.0))
			for j in n:
				pisteet.append(a.cubic_interpolate(b, ennen, jalkeen, float(j) / n) if metsatie else a.lerp(b, float(j) / n))
		pisteet.append(tie[-1])
		var matka := 0.0
		for i in pisteet.size():
			var su := (pisteet[mini(i + 1, pisteet.size() - 1)] - pisteet[maxi(i - 1, 0)]).normalized()
			if i > 0:
				matka += pisteet[i].distance_to(pisteet[i - 1])
			for x: float in [-TIEN_PUOLIKAS, 0.0, TIEN_PUOLIKAS]:
				var c := pisteet[i] + Vector2(-su.y, su.x) * x
				st.set_uv(Vector2(x, matka))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(c.x, _h(c.x, c.y) + (TIE_NOSTO + (0.14 if kaukana else 0.0) if metsatie else 0.06 + minf(c.length() * 0.0012, 0.35 if kaukana else INF)), c.y))  # karkea kaukomaasto ei peitä
		var alku := _tien_karkia
		_tien_karkia += pisteet.size() * 3
		for i in pisteet.size() - 1:
			for x in 2:
				var k := alku + i * 3 + x
				for q in [k, k + 4, k + 1, k, k + 3, k + 4]:  # etupuoli ylöspäin
					st.add_index(q)
	_tien_karkia = 0
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Korpi.materiaali("tie")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(mi)


var _tien_karkia := 0


## Suomalainen sekametsä: mänty (pitkä runko, latvus ylhäällä), kuusi (tumma kartio maasta asti) ja koivu (valkoinen
## runko, vaalea latvus). Ei ampumasektorissa eikä teillä; heitinaseman reunoilla puita, mutta ei kameroiden,
## laskijan eikä suuntalaatan näkölinjalla. Jokainen puulaji on MultiMesh (yksi piirtokutsu per osa).
const PUU_VARIT := {"manty_runko": Color(0.38, 0.25, 0.17), "koivu_runko": Color(0.74, 0.73, 0.69)}
const MAALIN_PUITA := 150  # puita maalialuetta kohden
# _puut: {"p", "laji", "h", "lev", "osat": [[avain, indeksi, asento]], "poikki"}
var _latvat: Array = []  # katkenneiden puiden kaatuneet latvat (Node3D)
var _puu_mm := {}  # avain -> MultiMesh
var _kasvit: Array = []  # heinä, varvut ja risut: [MultiMesh, puskuri]


func _build_forest() -> void:
	for ti in TARGETS.size():
		var juuri := _maalijuuri(ti)
		Korpi.maa(juuri, _haettu("korpi_%d" % (ti + 1), Korpi.maan_verkko.bind(juuri, _h)))
	_metsa = _haettu("metsa", _laske_metsa)
	for avain: String in _metsa.puskurit:
		var mat: Material
		if avain.begins_with("honka"):
			mat = Korpi.materiaali("kuusenoksa" if avain.ends_with("oksat") else "kuori")
		elif avain.ends_with("oksat"):
			mat = Korpi.materiaali("puu_" + avain.trim_suffix("_oksat"))
		else:
			mat = _runkomat(PUU_VARIT[avain])
		var b: PackedFloat32Array = _metsa.puskurit[avain]
		if avain.begins_with("honka") and avain.substr(7, 1) != "0":
			b = _vaista_ajoneuvoja(b, 1.7)
		_puu_mm[avain] = _monista(_metsa.verkot[avain], b, mat)
		if avain.begins_with("honka"):
			_varjostavat.append(_stage.get_child(-1))  # lähimetsä varjostaa asemaa ja maalialuetta
	_rakenna_kaukometsa()


## Puut (kranaatti voi katkaista ne) puretaan tiiviistä muodosta vasta, kun niitä kysytään: käynnistys ei odota sitä.
var _metsa := {}
var _puut: Array = []:
	get:
		if _puut.is_empty() and _metsa.has("puut"):
			var lajit := ["manty", "kuusi", "koivu", "honka"]
			var avaimet: Array = _metsa.puskurit.keys()
			var luvut: PackedFloat32Array = _metsa.puut
			for k in range(0, luvut.size(), 10):
				var osat: Array = []
				for q in [6, 8]:
					if luvut[k + q] >= 0.0:
						var avain: String = avaimet[int(luvut[k + q])]
						osat.append([avain, int(luvut[k + q + 1]), _puskurista(_metsa.puskurit[avain], int(luvut[k + q + 1]))])
				_puut.append({"p": Vector3(luvut[k], luvut[k + 1], luvut[k + 2]), "laji": lajit[int(luvut[k + 3])], "h": luvut[k + 4],
					"lev": luvut[k + 5], "osat": osat, "poikki": false})
		return _puut
var _lasketut_puut: Array = []


## Puu pois tästä pelistä (ajoura, asemat): paistettu metsä ei muutu, vain sen esiintymä siirtyy maan alle.
func poista_puu(puu: Dictionary) -> void:
	puu.poikki = true  # kranaatti ei enää katkaise
	for o: Array in puu.osat:
		(_puu_mm[o[0]] as MultiMesh).set_instance_transform(o[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(puu.p.x, -5.0, puu.p.z)))




func _laske_metsa() -> Dictionary:
	var osat := {"manty_runko": [], "manty_oksat": [], "kuusi_oksat": [], "koivu_runko": [], "koivu_oksat": []}
	for i in 3:  # lähimetsä alueittain (0 = asema, 1–3 maalit): vain näkyvä alue piirtyy ja varjostaa
		for ala in TARGETS.size() + 1:
			osat["honka%d_%d_runko" % [i, ala]] = []
			osat["honka%d_%d_oksat" % [i, ala]] = []
	var r := RandomNumberGenerator.new()
	r.seed = 9171
	var tries := 0
	var puita := 0
	while puita < (1800 if kaukana else 900) and tries < 32000:
		tries += 1
		var lahi := tries % 5 == 0  # osa puista heitinaseman lähelle
		var a := r.randf() * TAU
		var d := r.randf_range(9.0, 32.0) if lahi else lerpf(14.0, METSAN_REUNA, pow(r.randf(), 1.5))
		var p := Vector3(sin(a) * d, 0, -cos(a) * d)
		if not _puulle_tilaa(a, p) or (d > SIVUMETSA_R and absf(wrapf(a, -PI, PI)) > SIVUMETSA):
			continue
		if _tien_etaisyys(Vector2(p.x, p.z)) < 5.0 or jarvessa(p.x, p.z):
			continue
		if TARGETS.any(func(m: Dictionary) -> bool: return p.distance_to(_dir(m.s) * float(m.r)) < Korpi.SADE):
			continue
		if range(TARGETS.size()).any(func(ti: int) -> bool:
				var l := _maalijuuri(ti).to_local(p)
				return absf(l.x) < 370.0 and l.z > -30.0 and l.z < 100.0 and absf(l.x) > 20.0):  # tulenjohtajan katselinjat
			continue
		p.y = _h(p.x, p.z)
		puita += 1
		if Vector2(p.x, p.z).length() < Korpi.SADE:
			_lisaa_honka(osat, r, p + Vector3(0, Korpi.kohouma_asema(Vector2(p.x, p.z)), 0), false)
		else:
			_lisaa_puu(osat, r, r.randf(), p)
	_aseman_puut(osat)
	_maalien_puut(osat)
	_maalien_metsa(osat)
	_sektorin_metsa(osat)
	var runko := ArrayMesh.new()
	runko.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B.cyl(0.11, 0.17, 1.0, 7).get_mesh_arrays())
	var rungot: Array = range(3).map(func(i: int) -> Mesh: return Korpi.runko(100 + i))
	var oksistot: Array = range(3).map(func(i: int) -> Mesh: return Korpi.oksisto(200 + i))
	var puskurit := {}
	var verkot := {}
	for avain: String in osat:
		puskurit[avain] = _puskuri(osat[avain])
		if avain.begins_with("honka"):
			verkot[avain] = (oksistot if avain.ends_with("oksat") else rungot)[avain.substr(5, 1).to_int()]
		else:
			verkot[avain] = Korpi.levypuu(avain == "kuusi_oksat") if avain.ends_with("oksat") else runko
	var avaimet: Array = osat.keys()
	var luvut := PackedFloat32Array()  # puuta kohden: x, y, z, laji, korkeus, leveys, 2 x (osan avain, indeksi)
	for puu: Dictionary in _lasketut_puut:
		if kaukana and Vector2(puu.p.x, puu.p.z).length() > 800.0 \
				and not _korpien_keskukset().any(func(c: Vector2) -> bool: return c.distance_to(Vector2(puu.p.x, puu.p.z)) < 350.0):
			continue  # kaukana asemasta ja maaleista: kranaatti ei katkaise näitä
		luvut.append_array([puu.p.x, puu.p.y, puu.p.z, ["manty", "kuusi", "koivu", "honka"].find(puu.laji), puu.h, puu.lev])
		for q in 2:
			var o: Array = puu.osat[q] if q < (puu.osat as Array).size() else []
			luvut.append_array([avaimet.find(o[0]), o[1]] if not o.is_empty() else [-1.0, -1.0])
	_lasketut_puut.clear()
	return {"puskurit": puskurit, "verkot": verkot, "puut": luvut}


## Tämän maalin tähtäyspisteen maamerkki maastoon suuntaan _est_s; edellisen maalin maamerkki poistuu.
func _tee_maamerkki() -> void:
	if _maamerkki != null:
		_maamerkki.queue_free()
	_maamerkki = Node3D.new()
	_stage.add_child(_maamerkki)
	_maamerkki.position = ground_at(_est_s, Raskas.MAAMERKKI_MATKA if kaukana else float(TARGETS[target_i].r) - MAAMERKKI_ETEEN)
	if kaukana:  # merkki on metsäisen etumaaston keskellä: näkölinja siihen auki
		var merkki := Vector2(_maamerkki.position.x, _maamerkki.position.z)
		for puu: Dictionary in _puut:
			var q := Vector2(puu.p.x, puu.p.z)
			if not puu.poikki and q.length() > 60.0 and Geometry2D.get_closest_point_to_segment(q, Vector2.ZERO, merkki * 1.02).distance_to(q) < 9.0:
				poista_puu(puu)
	var korkeus := 0.0  # tähtäyskorkeus maasta
	match target_i:
		0:
			korkeus = 11.0
			var runko := B.mesh(_maamerkki, B.cyl(0.35, 0.7, 24.0, 10), Vector3(0, 12, 0), Color.WHITE)
			runko.material_override = _runkomat(PUU_VARIT.manty_runko)
			for i in 2:  # kaksi oksistoa ristikkäin: tuuheampi kuin metsän männyt
				var oksat := MeshInstance3D.new()
				oksat.mesh = _metsa.verkot["manty_oksat"]
				oksat.material_override = Korpi.materiaali("puu_manty")
				oksat.transform = Transform3D(Basis(Vector3.UP, i * 0.9) * Basis().scaled(Vector3(6.5 - i, 11.0 - 2.0 * i, 6.5 - i)), Vector3(0, 20.0 + i, 0))
				_maamerkki.add_child(oksat)
		1:
			korkeus = 3.5
			var kivi := MeshInstance3D.new()
			kivi.mesh = Korpi.lohkare(9)
			kivi.material_override = Korpi.materiaali("kivi")
			kivi.transform = Transform3D(Basis().scaled(Vector3(10, 13, 10) * (0.6 if kaukana else 1.0)), Vector3(0, 2.0, 0))
			_maamerkki.add_child(kivi)
		_:
			korkeus = 9.0
			var harmaa := Color(0.74, 0.72, 0.68)
			B.mesh(_maamerkki, B.cyl(0.25, 0.75, 20.0, 9), Vector3(0, 10, 0), harmaa)
			for i in 9:  # paljaat oksantyngät
				var oksa := B.mesh(_maamerkki, B.cyl(0.05, 0.16, 4.2 - i * 0.3, 5), Vector3.ZERO, harmaa)
				var suunta := Vector3(cos(i * 2.4), 0.45, sin(i * 2.4)).normalized()
				oksa.basis = Basis(Quaternion(Vector3.UP, suunta))
				oksa.position = Vector3(0, 7.5 + i * 1.3, 0) + suunta * (2.1 - i * 0.15)
			B.merge(_maamerkki)
	_tahtayspiste = _maamerkki.position + Vector3(0, korkeus, 0)


# --- Kaukometsä: iskemän ympäristö sektorin takana ---------------------------------------------------------------
# Metsää ei rakenneta kilometrien päähän valmiiksi. Kun kranaatti lähtee yli KAUKOMETSA_ALKU:n päähän, iskemän ympärille
# siirretään lentoajan aikana samat puut ja kasvit. Paikka arpoo aina saman metsikön.
const KAUKO_LAHI := 130  # tarkkoja kuusia
const KAUKO_LEVY := 1500  # levypuita
const KAUKO_KASVI := 420
var _kauko: Array = []  # MultiMeshit: rungot, oksat, levykuuset, kasvit
var _kauko_paikka := Vector3.INF
var _kaukomaa: MeshInstance3D


func _rakenna_kaukometsa() -> void:
	var tyhja := PackedFloat32Array()
	for q: Array in [["honka0_0_runko", "kuori"], ["honka0_0_oksat", "kuusenoksa"], ["kuusi_oksat", "puu_kuusi"], ["", "kasvit"]]:
		_kauko.append(_monista(_metsa.verkot[q[0]] if q[0] != "" else _haettu("verkko_heina", Korpi.levykasvi.bind(0)), tyhja, Korpi.materiaali(q[1])))


func _siirra_kaukometsa(at: Vector3) -> void:
	if Vector2(at.x, at.z).length() < KAUKOMETSA_ALKU or at.distance_to(_kauko_paikka) < 45.0:
		return
	if _kaukomaa == null:
		_kaukomaa = _maapala(null)
	if _kauko_paikka == Vector3.INF or at.distance_to(_kauko_paikka) > 300.0 or _kaukomaa.mesh == null:
		_kaukomaa.mesh = _kaukomaan_verkko(at)
	_kauko_paikka = at
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(roundi(at.x / 50.0), roundi(at.z / 50.0)))
	var kamera := atan2(-at.x, -at.z) + 0.55  # maalikameran suunta (_set_cam "maali") jää auki
	var listat: Array = [[], [], [], []]
	for laji in 3:  # lähikuuset, levykuuset, kasvit
		var n: int = [KAUKO_LAHI, KAUKO_LEVY, KAUKO_KASVI][laji]
		while n > 0:
			n -= 1
			var a := r.randf() * TAU
			var d := sqrt(lerpf([14.0, 60.0, 1.5][laji] ** 2.0, [64.0, 250.0, 34.0][laji] ** 2.0, r.randf()))
			if laji < 2 and d < 75.0 and absf(angle_difference(a, kamera)) < 0.75:
				continue
			var p := Vector3(at.x + sin(a) * d, 0, at.z + cos(a) * d)
			p.y = _h(p.x, p.z)
			var kaanto := Basis(Vector3.UP, r.randf() * TAU)
			if laji == 0:
				var h := r.randf_range(9.0, 17.0)
				var paks := r.randf_range(0.7, 1.4)
				listat[0].append(Transform3D(kaanto.scaled_local(Vector3(paks, h, paks)), p + Vector3(0, h * 0.5 - 0.1, 0)))
				listat[1].append(Transform3D(kaanto.scaled_local(Vector3(1, h, 1)), p + Vector3(0, h * 0.5 - 0.1, 0)))
			elif laji == 1:
				var h := r.randf_range(9.0, 18.0)
				listat[2].append(Transform3D(kaanto.scaled_local(Vector3(h * 0.23, h, h * 0.23)), p + Vector3(0, h * 0.49, 0)))
			else:
				listat[3].append(Transform3D(kaanto.scaled_local(Vector3.ONE * r.randf_range(0.3, 0.65)), p))
	for i in 4:
		var mm: MultiMesh = _kauko[i]
		mm.instance_count = 0
		mm.instance_count = listat[i].size()
		mm.buffer = _puskuri(listat[i])


## Kauempien mäntyjen ja koivujen rungot: kaarnatekstuuri puulajin värillä.
var _varjostavat: Array = []


func _runkomat(vari: Color) -> StandardMaterial3D:
	var m := Korpi.materiaali("kuori").duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = false
	m.albedo_color = Color(vari.r * 1.45, vari.g * 1.45, vari.b * 1.45)
	m.uv1_scale = Vector3(3, 12, 1)
	return m


## Saako kohtaan p (suunta a edestä) puun heitinaseman puolesta: sektori, kamerat, ruotu, laskija ja näkölinja vapaina.
func _puulle_tilaa(a: float, p: Vector3) -> bool:
	var d := Vector2(p.x, p.z).length()
	var ang := absf(wrapf(a, -PI, PI))
	if ang < 0.42 and d > 6.0:
		return false  # ampumasektori ja avoin rinne
	if d < 60.0:  # heitinaseman puut sivuilla ja takana, ei kameroiden edessä eikä takaa oikealta katsovien kameroiden tiellä
		var kulma := rad_to_deg(atan2(p.x, p.z))
		var taakse_ok := p.z >= 4.0 and absf(kulma - 25.0) >= 45.0 and d >= 8.0  # ei takaa oikealta katsovien kameroiden kuvassa
		var eteen_ok := d >= 18.0 and ang > 0.75  # aseman reunat edessä sivuilla, kaukana sektorista
		var sivu_ok := d >= 10.0 and ang > 0.9 and ang < 2.3 and absf(p.x) >= 9.0  # aseman sivuilla
		if not (taakse_ok or eteen_ok or sivu_ok):
			return false
	var au := deg_to_rad(AURINKO.y)
	var auriin := p.x * sin(au) + p.z * cos(au)
	if auriin > 0.0 and auriin < 26.0 and absf(p.x * cos(au) - p.z * sin(au)) < 7.0:
		return false  # auringon ja aseman välissä: ryhmä jäisi metsän varjoon
	if p.distance_to(Vector3(-5.5, 0, 3.0)) < 4.5:
		return false  # laskijan ja harjoituksen johtajan paikka
	if absf(p.x) < 6.0 and p.z > 3.0 and p.z < 11.0:
		return false  # ruotu aseman takana
	if p.z < 0.0 and absf(p.x - p.z * 0.03) < 3.5 and -p.z < LAATTA_D + 8.0:
		return false  # kollimaattorin näkölinja suuntalaattaan (edessä)
	return true


## Heitinaseman kuusikko: tiheämpää kuin yleismetsä, ohuita riukuja joukossa.
func _aseman_puut(osat: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5201
	var paikat: Array = []
	for yritys in 1400:
		if paikat.size() >= MAALIN_PUITA:
			break
		var a := r.randf() * TAU
		var d := r.randf_range(9.0, Korpi.SADE)
		var p := Vector3(sin(a) * d, 0, -cos(a) * d)
		if not _puulle_tilaa(a, p) or paikat.any(func(q: Vector3) -> bool: return q.distance_to(p) < 2.4):
			continue
		paikat.append(p)
		p.y = _h(p.x, p.z) + Korpi.kohouma_asema(Vector2(p.x, p.z))
		_lisaa_honka(osat, r, p, r.randf() < 0.25)


## Sama verkko monessa paikassa yhtenä piirtokutsuna (MultiMesh), lavastukseen lisättynä.
func _monista(m: Mesh, puskuri: PackedFloat32Array, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = puskuri.size() / 12
	if not puskuri.is_empty():
		mm.buffer = puskuri
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mm.set_meta("mat", mat)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(mmi)
	return mm


## Puu: osat MultiMeshien listoihin ja puu muistiin (_puut), jotta kranaatti voi katkaista sen (_katko_puut).
## laji 0–1: mänty, kuusi tai koivu; koko pienentää maalialueen puut.
func _lisaa_puu(osat: Dictionary, r: RandomNumberGenerator, laji: float, p: Vector3, koko := 1.0) -> void:
	var puu := {"p": p, "laji": "koivu", "h": 0.0, "lev": 0.0, "osat": [], "poikki": false}
	var lisaa := func(avain: String, basis: Basis, ero: Vector3) -> void:
		var xf := Transform3D(basis, p + ero)
		(puu.osat as Array).append([avain, (osat[avain] as Array).size(), xf])
		(osat[avain] as Array).append(xf)
	if laji < 0.45:  # mänty
		var h := r.randf_range(13.0, 19.0) * koko
		puu.laji = "manty"
		puu.h = h
		var paks := r.randf_range(0.8, 1.1) * minf(1.0, koko * 1.6)
		lisaa.call("manty_runko", Basis().scaled(Vector3(paks, h, paks)), Vector3(0, h * 0.5, 0))
		var cw := r.randf_range(2.3, 3.2) * koko
		var ck := h * r.randf_range(0.42, 0.55)
		lisaa.call("manty_oksat", Basis(Vector3.UP, r.randf() * TAU) * Basis().scaled(Vector3(cw, ck, cw * r.randf_range(0.85, 1.0))), Vector3(0, h * 1.04 - ck * 0.5, 0))
	elif laji < 0.8:  # kuusi: runko on lehvistön kuvassa
		var h := r.randf_range(10.0, 17.0) * koko
		var lev := h * r.randf_range(0.2, 0.26)
		puu.laji = "kuusi"
		puu.h = h
		puu.lev = lev
		lisaa.call("kuusi_oksat", Basis(Vector3.UP, r.randf() * TAU) * Basis().scaled(Vector3(lev, h, lev)), Vector3(0, h * 0.49, 0))
	else:  # koivu
		var h := r.randf_range(9.0, 14.0) * koko
		puu.h = h
		lisaa.call("koivu_runko", Basis().scaled(Vector3(0.7 * minf(1.0, koko * 1.6), h * 0.9, 0.7 * minf(1.0, koko * 1.6))), Vector3(0, h * 0.45, 0))
		var cw := r.randf_range(2.0, 2.8) * koko
		var ck := h * r.randf_range(0.72, 0.85)
		lisaa.call("koivu_oksat", Basis(Vector3.UP, r.randf() * TAU) * Basis().scaled(Vector3(cw, ck, cw)), Vector3(0, h * 1.05 - ck * 0.5, 0))
	_lasketut_puut.append(puu)


## Maalialueiden korpikuusikko (korpi.gd): maa ja paljasrunkoiset kuuset. Tiheintä takana ja sivuilla; poterossa ei ole
## puita, edustalla (kiikarin näkölinja) vain muutama riuku ja maalikameran suunta (etuoikealla) on auki.
func _maalien_puut(osat: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4417
	for ti in TARGETS.size():
		var juuri := _maalijuuri(ti)
		var paikat: Array = []
		for yritys in 1500:
			if paikat.size() >= MAALIN_PUITA:
				break
			var l := Vector3(r.randf_range(-40.0, 40.0), 0, r.randf_range(-44.0, 34.0))
			if paikat.size() % 4 == 0:  # osa lähelle ryhmää: tehoammunta katkoo ne
				var a := r.randf() * TAU
				l = Vector3(cos(a), 0, sin(a)) * r.randf_range(13.0, 18.0)
			var d := Vector2(l.x, l.z).length()
			var kulma := atan2(l.x, l.z)  # 0 = heittimen suunta
			if d < 13.0 or d > Korpi.SADE or Korpi.tj_linjalla(Vector2(l.x, l.z)):
				continue
			if absf(kulma) < 0.75 and (l.z > 30.0 or r.randf() < 0.9):
				continue
			if kulma > -0.05 and kulma < 1.15:  # maalikameran suunta: ei oksia linssin eteen
				continue
			if not _maalissa_vapaa(ti, l, 1.2) or paikat.any(func(q: Vector3) -> bool: return q.distance_to(l) < 2.4):
				continue
			paikat.append(l)
			var w := juuri.to_global(l)
			_lisaa_honka(osat, r, Vector3(w.x, _h(w.x, w.z) + Korpi.kohouma(Vector2(l.x, l.z)), w.z),
				absf(kulma) < 0.75 or r.randf() < 0.18)


const METSA_R := 170.0  # maalien ympärille kuusikko tälle säteelle (korven ulkopuolella kevyitä kuusia)
const METSA_PUITA := 1100  # maalia kohden
const TAUSTA_PUITA := 1300  # maalien takana sektorin pohjalla
const RASKAAN_SIVUPUITA := 15000
const RASKAAN_SEKTORIPUITA := 17000  # yrityksiä
const SIVUMETSAN_PUITA := 7800  # sektorin molemmin puolin: kranaatin lento näkyy ilmasta
const TAIMIA := 3400  # ampumasektorin taimikko


## Kuusikko korven takana ja sivuilla, ettei maalialueen ympärillä näy paljasta kenttää. Minkään maalin edusta (näkölinja
## heittimelle) jää auki, ja tulenjohtajan sivulinjoilla kasvaa vain matalaa taimikkoa.
func _maalien_metsa(osat: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7331
	var juuret: Array = range(TARGETS.size()).map(func(ti: int) -> Node3D: return _maalijuuri(ti))
	var istuta := func(p: Vector3) -> void:
		var koko := r.randf_range(0.6, 1.1)
		for juuri: Node3D in juuret:
			var l := juuri.to_local(p)
			var d := Vector2(l.x, l.z).length()
			if d < Korpi.SADE or (d < 170.0 and l.z > 0.0 and absf(atan2(l.x, l.z)) < 0.6):
				return
			# Näkölinja heittimeltä maaliin: iso puu ei saa osua kiikarin kuvan keskelle.
			var maali := Vector2(juuri.global_position.x, juuri.global_position.z)
			var q := Vector2(p.x, p.z)
			if Geometry2D.get_closest_point_to_segment(q, Vector2.ZERO, maali).distance_to(q) < 25.0 + q.length() * (0.03 if kaukana else 0.08):
				return
			if absf(l.x) < 370.0 and l.z > -30.0 and l.z < 100.0 and absf(l.x) > 20.0:
				koko = r.randf_range(0.07, 0.11)
		if _tien_etaisyys(Vector2(p.x, p.z)) < 5.0 or jarvessa(p.x, p.z):
			return
		p.y = _h(p.x, p.z)
		_lisaa_puu(osat, r, 0.6 if r.randf() < 0.85 else 0.2, p, koko)
		if koko < 0.2:  # taimi on pelkkää koristetta: metrin vesa ei katkea eikä kaadu
			_lasketut_puut.pop_back()
	for juuri: Node3D in juuret:
		for i in METSA_PUITA:
			var a := r.randf() * TAU
			var d := sqrt(r.randf_range(Korpi.SADE * Korpi.SADE, METSA_R * METSA_R))
			istuta.call(juuri.global_position + Vector3(cos(a) * d, 0, sin(a) * d))
	# Sektori heittimen ja maalien välillä: metrin taimikkoa, ettei siihen jää tasaista kenttää.
	for i in TAIMIA:
		var a := r.randf_range(-0.45, 0.45)
		var d := sqrt(r.randf_range(50.0 * 50.0, 800.0 * 800.0))
		var p := Vector3(sin(a) * d, 0, -cos(a) * d)
		if _tien_etaisyys(Vector2(p.x, p.z)) < 5.0 or jarvessa(p.x, p.z) \
				or juuret.any(func(juuri: Node3D) -> bool: return juuri.global_position.distance_to(p) < Korpi.SADE):
			continue
		p.y = _h(p.x, p.z)
		_lisaa_puu(osat, r, 0.6, p, r.randf_range(0.05, 0.1))
		_lasketut_puut.pop_back()
	for i in RASKAAN_SIVUPUITA if kaukana else SIVUMETSAN_PUITA:
		var a := r.randf_range(0.30, 1.45) * (1.0 if r.randf() < 0.5 else -1.0)
		var d := lerpf(70.0, METSAN_REUNA, pow(r.randf(), 0.8)) if kaukana else sqrt(r.randf_range(70.0 * 70.0, METSAN_REUNA * METSAN_REUNA))
		var ennen := _lasketut_puut.size()
		istuta.call(Vector3(sin(a) * d, 0, -cos(a) * d))
		if _lasketut_puut.size() > ennen:  # taustaa: kranaatti ei osu sektorin ulkopuolelle, joten näitä ei katkota
			_lasketut_puut.pop_back()
	for i in TAUSTA_PUITA * (2 if kaukana else 1):
		var a := r.randf_range(-0.5, 0.5)
		var d := r.randf_range(METSAN_REUNA - 150.0, METSAN_REUNA)
		istuta.call(Vector3(sin(a) * d, 0, -cos(a) * d))


const SEKTORIN_PUITA := 5200  # yrityksiä
const TIEN_PUITA := 1500  # yrityksiä hyökkäystietä kohden


## Suurin puun korkeus (m) ampumasektorin kohdassa p, jotta maalit näkyvät: heittimeltä maaliin vievän näkölinjan alla,
## (runko = true: korkea mänty saa olla lähempänä linjaa) ja hyökkäystien maalikameran puolella (tien +X-puoli) puu saa olla enintään puolet etäisyydestään tiehen.
func _puun_katto(p: Vector2, runko := false) -> float:
	var katto := 20.0
	var maa := _h(p.x, p.y)
	for t: Dictionary in TARGETS:
		var maali := _dir(t.s) * float(t.r)
		var m := Vector2(maali.x, maali.z)
		var u := clampf(p.dot(m) / m.length_squared(), 0.0, 1.0)
		if p.distance_to(m * u) < (4.0 + 11.0 * u if runko else 7.0 + 16.0 * u):
			katto = minf(katto, lerpf(1.6, _h(m.x, m.y) + 0.3, u) - maa)
	for ti in TARGETS.size():
		var tie := hyokkaystie(ti)
		for i in tie.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, tie[i], tie[i + 1])
			var d := q.distance_to(p)
			if d < 3.9:
				return 0.0
			var kulku: Vector2 = tie[i + 1] - tie[i]
			if d < 60.0 and Vector2(kulku.y, -kulku.x).dot(p - q) > 0.0:
				katto = minf(katto, 1.0 + 0.5 * d)
	return katto


## Hyökkäysmaasto heittimen ja maalien välissä: metsää, tiheikköjä ja aukkoja. Vihollinen etenee puiden suojassa, mutta
## maalit näkyvät yhä kiikarilla (_puun_katto).
func _sektorin_metsa(osat: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5521
	var tiheys := Korpi._kohina(0.012, 8)
	var sektoriin := RASKAAN_SEKTORIPUITA if kaukana else SEKTORIN_PUITA
	for i in sektoriin + TIEN_PUITA * TARGETS.size():
		var a := r.randf_range(-0.42, 0.42)
		var d := lerpf(75.0, METSAN_REUNA - 100.0, pow(r.randf(), 0.8)) if kaukana else sqrt(r.randf_range(75.0 * 75.0, 820.0 * 820.0))
		var p := Vector3(sin(a) * d, 0, -cos(a) * d)
		if i >= sektoriin:  # tiheämpää hyökkäysteiden varsilla
			var tie := hyokkaystie(i % TARGETS.size())
			var j := r.randi_range(Korpi.TIE.size() - 1, tie.size() - 2)
			var kohta: Vector2 = (tie[j] as Vector2).lerp(tie[j + 1], r.randf()) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(3.9, 34.0)
			p = Vector3(kohta.x, 0, kohta.y)
		var q := Vector2(p.x, p.z)
		if tiheys.get_noise_2d(p.x, p.z) < r.randf_range(-0.5, -0.1) or _tien_etaisyys(q) < 3.9:
			continue
		var laji := 0.6 if r.randf() < 0.55 else r.randf()
		var korkeus := minf(_puun_katto(q) * r.randf_range(0.6, 1.0), r.randf_range(7.0, 17.0))
		var sivulla := false
		for ti in TARGETS.size():
			var l := _maalijuuri(ti).to_local(p)
			if Vector2(l.x, l.z).length() < Korpi.SADE:
				korkeus = 0.0  # korpi.gd:n metsä
			elif absf(l.x) < 370.0 and l.z > -30.0 and l.z < 100.0 and absf(l.x) > 20.0:
				sivulla = true  # tulenjohtajan katselinja
		if sivulla:
			korkeus = minf(korkeus, 1.4)
		if korkeus < 0.7:
			continue
		p.y = _h(p.x, p.z)
		# Näkölinjalle sopii harvakseen täysikasvuinen mänty: latvus on linjan yläpuolella ja runko kapea.
		if korkeus < 8.0 and not sivulla and d > 200.0 and r.randf() < 0.09 and _puun_katto(q, true) > 15.0:
			korkeus = r.randf_range(14.0, 18.0)
			laji = 0.1
		_lisaa_puu(osat, r, 0.6 if korkeus < 5.0 else laji, p, korkeus / 17.0)
		if korkeus < 3.0:
			_lasketut_puut.pop_back()


## Tulenjohdon näkösektori sulussa: puut TJ:n ja hyökkäysreitin välistä piiloon, muuten lähin kuusi peittää kiikarin kuvan.
## Tien takana (heittimen toisella puolella) metsä jää paikalleen.
func _raivaa_nako(silma: Vector2, reitti: Array) -> void:
	var alue := PackedVector2Array([silma])
	for q: Vector2 in reitti:
		alue.append(q + (silma - q).normalized() * 4.0)
	var raja := Rect2(silma, Vector2.ZERO)
	for q in alue:
		raja = raja.expand(q)
	for avain: String in _metsa.puskurit:
		var b: PackedFloat32Array = _metsa.puskurit[avain]
		for k in range(0, b.size(), 12):
			var p := Vector2(b[k + 3], b[k + 11])
			if absf(b[k + 5]) > 1.8 and raja.grow(22.0).has_point(p) and _peittaa(p, silma, alue, avain.substr(0, 5) in ["manty", "koivu"]):
				(_puu_mm[avain] as MultiMesh).set_instance_transform(k / 12, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(p.x, -50.0, p.y)))
	for puu: Dictionary in _puut:
		var p := Vector2(puu.p.x, puu.p.z)
		if float(puu.h) > 1.8 and _peittaa(p, silma, alue, puu.laji in ["manty", "koivu"]):
			puu.poikki = true


## Sulun hyökkäysreitille täysikasvuista metsää: sulussa ei tähystetä heittimeltä, joten puut saavat olla näkölinjalla.
## Tiheämpää TJ:hin nähden tien takana; TJ:n ja maalikameran puolella vain harvassa mäntyjä ja koivuja.
const SULUN_PUITA := 240


func _sulun_metsa(ti: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 300 + ti
	var osat := {"manty_runko": [], "manty_oksat": [], "kuusi_oksat": [], "koivu_runko": [], "koivu_oksat": []}
	var tie := hyokkaystie(ti)
	_lasketut_puut.clear()
	for i in SULUN_PUITA:
		var j := r.randi_range(Korpi.TIE.size() - 1, tie.size() - 2)
		var kulku := ((tie[j + 1] as Vector2) - (tie[j] as Vector2)).normalized()
		var edessa := i % 6 == 0
		var d := r.randf_range(15.0, 30.0) if edessa else r.randf_range(4.0, 32.0)
		var q := (tie[j] as Vector2).lerp(tie[j + 1], r.randf()) + Vector2(kulku.y, -kulku.x) * (d if edessa else -d)
		if _tien_etaisyys(q) < 3.9 or _lasketut_puut.any(func(p: Dictionary) -> bool: return Vector2(p.p.x, p.p.z).distance_to(q) < 2.6):
			continue
		var laji: float = [0.2, 0.9][r.randi() % 2] if edessa else [0.2, 0.6, 0.6, 0.9][r.randi() % 4]
		_lisaa_puu(osat, r, laji, Vector3(q.x, _h(q.x, q.y), q.y), minf(1.0, (0.5 * d + 1.0) / 14.0) if edessa else r.randf_range(0.6, 1.0))
	for avain: String in osat:
		_puu_mm["sulku%d_%s" % [ti, avain]] = _monista(_metsa.verkot[avain], _puskuri(osat[avain]),
			Korpi.materiaali("puu_" + avain.trim_suffix("_oksat")) if avain.ends_with("oksat") else _runkomat(PUU_VARIT[avain]))
	for puu: Dictionary in _lasketut_puut:
		for o: Array in puu.osat:
			o[0] = "sulku%d_%s" % [ti, o[0]]
		_puut.append(puu)
	_lasketut_puut.clear()


## Osa kauempana olevista männyistä ja koivuista jätetään (paikan mukaan aina samat): niiden runko ei peitä kuvaa.
static func _peittaa(p: Vector2, silma: Vector2, alue: PackedVector2Array, runkopuu: bool) -> bool:
	var d := p.distance_to(silma)
	return d < 22.0 or (Geometry2D.is_point_in_polygon(p, alue) and (not runkopuu or d < 110.0 or posmod(int(p.x * 7.3) + int(p.y * 5.1), 3) != 0))


## Korpikuusi: runko ja oksisto samassa asennossa. riuku = ohut nuori puu ilman havua näkyvissä korkeuksissa.
func _lisaa_honka(osat: Dictionary, r: RandomNumberGenerator, p: Vector3, riuku: bool) -> void:
	var h := r.randf_range(11.0, 17.0)
	var paks := r.randf_range(0.75, 1.5)
	if riuku:
		h = r.randf_range(6.0, 10.0)
		paks = r.randf_range(0.3, 0.55)
	var puu := {"p": p, "laji": "honka", "h": h, "lev": 0.0, "osat": [], "poikki": false}
	var kaanto := Basis(Vector3.UP, r.randf() * TAU)
	var versio := r.randi() % 3
	var ala := 0
	var lahin := Vector2(p.x, p.z).length()
	for ti in TARGETS.size():
		var d := p.distance_to(_dir(TARGETS[ti].s) * float(TARGETS[ti].r))
		if d < lahin:
			lahin = d
			ala = ti + 1
	for o: Array in [["honka%d_%d_runko" % [versio, ala], paks], ["honka%d_%d_oksat" % [versio, ala], 0.55 if riuku else 1.0]]:
		var xf := Transform3D(kaanto.scaled_local(Vector3(o[1], h, o[1])), p + Vector3(0, h * 0.5 - 0.1, 0))
		(puu.osat as Array).append([o[0], (osat[o[0]] as Array).size(), xf])
		(osat[o[0]] as Array).append(xf)
	_lasketut_puut.append(puu)


func _maalijuuri(ti: int) -> Node3D:
	return (_jokot[ti][0][0] as Node3D).get_parent() as Node3D


## Onko maalialueen kohta l (ryhmän keskeltä) vapaa: ei maamerkin eikä hahmojen lähtöpaikkojen päällä.
## Arvottuja ajoneuvoja väistetään vasta latauksen jälkeen (_vaista_ajoneuvoja).
func _maalissa_vapaa(ti: int, l: Vector3, vara: float) -> bool:
	if kaukana and not Linnoitus.vapaa(ti, l, vara):
		return false
	if absf(l.x) < 3.2 + vara and absf(l.z - MAAMERKKI_Z) < 2.0 + vara:
		return false
	for j: Vector3 in JOKOT:
		if j.distance_to(l) < 0.8 + vara:
			return false
	for v: Array in VAUNUPAIKAT:
		if (v[1] as Vector3).distance_to(l) < 2.6 + vara:
			return false
	return Korpi.tien_etaisyys(Vector2(l.x, l.z)) > 1.9 + vara


## Iskutehtävän ajoneuvot valmiina hyökkäykseen: malli, paikka maalin koordinaateissa ja suunta (0 = kohti heitintä).
const VAUNUPAIKAT := [["panssari", Vector3(15.5, 0, 9.0), 0.25], ["panssari", Vector3(-16.0, 0, 7.5), -0.15], ["kuormuri", Vector3(25.2, 0, 7.0), 0.1]]


func _lisaa_vaunu(ti: int, malli: String, l: Vector3, suunta: float) -> Dictionary:
	var n := Node3D.new()
	_maalijuuri(ti).add_child(n)
	var keho := Vaunut.tee(n, malli)
	var aj := {"n": n, "pyorat": [], "laatikko": keho.get_aabb(), "tankki": Vaunut.TANKKI[malli], "vari": Vaunut.VIHREA, "rikki": false,
		"vaunu": true, "panssari": malli == "panssari"}
	_aseta_vaunu(aj, _maalijuuri(ti).to_global(l), _maalijuuri(ti).rotation.y + suunta)
	(_props[ti].ajoneuvot as Array).append(aj)
	return aj


## Ajoneuvo maan pinnalle rinteen kaltevuuden mukaan; tiellä tien pinnan tasoon.
func _aseta_vaunu(aj: Dictionary, w: Vector3, yaw: float) -> void:
	var xf := _maahan(w, yaw, 1.0)
	xf.origin.y += TIE_NOSTO if _hyokkaystien_etaisyys(Vector2(w.x, w.z)) < 2.5 else 0.08
	(aj.n as Node3D).global_transform = xf


## Maalialueiden pienet yksityiskohdat: heinätuppaat, kanerva, pensaat, kivet, kannot, kaatuneet rungot, vanhat
## kranaattikuopat. Jokainen laji on yksi yhdistetty verkko ja yksi MultiMesh kaikille maaleille.
const PIKKUKASVIT := ["heina", "risu", "varpu", "kanerva", "saniainen"]


## Esiintymiä hyökkäystien varrella tietä kohden.
const TIEN_VARSI := {"heina": 260, "varpu": 420, "saniainen": 60, "risu": 60, "kanerva": 160, "kivi": 26, "kivi2": 24, "kanto": 18,
	"maapuu": 9, "kuoppa": 5}


func _build_yksityiskohdat() -> void:
	var kasvit: Dictionary = _haettu("kasvit", _laske_yksityiskohdat)
	for laji: String in kasvit:
		var t: Array = kasvit[laji]  # [verkko, puskuri, vara, lakoaa]
		var b := _vaista_ajoneuvoja(t[1], float(t[2]) + 0.5)
		var mm := _monista(t[0], b, Korpi.materiaali("kasvit") if laji in ["heina", "varpu", "saniainen", "kanerva"]
			else Korpi.materiaali("maasto") if laji == "kuoppa" else Korpi.materiaali("kivi") if laji != "risu" else B.vcol_srgb_mat())
		if laji in ["kivi", "kivi2", "kanto", "maapuu"]:
			_varjostavat.append(_stage.get_child(-1))
		if t[3]:
			_kasvit.append([mm, b])


func _laske_yksityiskohdat() -> Dictionary:
	var ulos := {}
	var r := RandomNumberGenerator.new()
	r.seed = 2608
	# laji: [verkko, määrä maalia kohden, säde ryhmän keskeltä, vara muihin, pienin ja suurin koko, kasvi (lakoaa osumasta)]
	var lajit := {
		"heina": [Korpi.levykasvi(0), 260, 36.0, 0.0, 0.28, 0.62, true],
		"varpu": [Korpi.levykasvi(1), 620, 38.0, 0.0, 0.16, 0.34, true],
		"saniainen": [Korpi.levykasvi(3), 40, 34.0, 0.3, 0.4, 0.75, true],
		"risu": [Korpi.risu(), 90, 36.0, 0.3, 0.6, 1.4, true],
		"kanerva": [Korpi.levykasvi(2), 260, 36.0, 0.0, 0.2, 0.42, true],
		"kivi": [Korpi.lohkare(9), 16, 32.0, 0.6, 0.4, 1.7, false],
		"kivi2": [Korpi.lohkare(23), 14, 32.0, 0.6, 0.3, 1.3, false],
		"kanto": [_yhdista(func(n: Node3D) -> void:
			B.mesh(n, B.cyl(0.19, 0.27, 0.5, 9), Vector3(0, 0.2, 0), Color(0.33, 0.24, 0.17))
			B.mesh(n, B.cyl(0.175, 0.175, 0.02, 9), Vector3(0, 0.455, 0), Color(0.74, 0.6, 0.4))
			for k in 4:  # juurenniskat
				B.mesh(n, B.cyl(0.04, 0.09, 0.4, 5), Vector3(cos(k * 1.6) * 0.27, 0.03, sin(k * 1.6) * 0.27), Color(0.3, 0.22, 0.16),
					Vector3(sin(k * 1.6) * 65.0, 0, -cos(k * 1.6) * 65.0))),
			7, 28.0, 0.5, 0.8, 1.3, false],
		"maapuu": [_yhdista(func(n: Node3D) -> void:
			B.mesh(n, B.cyl(0.11, 0.2, 5.0, 8), Vector3(0, 0.16, 0), Color(0.4, 0.36, 0.31), Vector3(90, 0, 0))
			for k in 5:  # oksantyngät
				B.mesh(n, B.cyl(0.012, 0.035, 0.7, 4), Vector3((k % 2 - 0.5) * 0.35, 0.36, 0.2 + k * 0.5), Color(0.36, 0.32, 0.27),
					Vector3(0, 0, -45.0 if k % 2 == 1 else 45.0))),
			3, 26.0, 2.6, 0.7, 1.1, false],
		"kuoppa": [Korpi.kuoppa(), 5, 26.0, 1.4, 0.7, 1.3, false],
	}
	for laji: String in lajit:
		var t: Array = lajit[laji]
		var paikat: Array = []
		for ti in TARGETS.size():
			var juuri := _maalijuuri(ti)
			var n := 0
			for yritys in int(t[1]) * 6:
				if n >= int(t[1]):
					break
				var a := r.randf() * TAU
				var l := Vector3(cos(a), 0, sin(a)) * float(t[2]) * sqrt(r.randf())
				# Potero ja sen ympärys pidetään siistinä; vain heinää saa kasvaa vallin ulkopuolella.
				if laji in ["kivi", "kivi2"] and Korpi.tj_linjalla(Vector2(l.x, l.z)):
					continue
				if Korpi.maalin_etaisyys(Vector2(l.x, l.z)) < (1.3 if laji in PIKKUKASVIT else 2.6) or not _maalissa_vapaa(ti, l, t[3]):
					continue
				n += 1
				var xf := _maahan(juuri.to_global(l), r.randf() * TAU, r.randf_range(t[4], t[5]))
				xf.origin.y += Korpi.kohouma(Vector2(l.x, l.z)) + Korpi.NOSTO
				paikat.append(xf)
		for ti in TARGETS.size():  # hyökkäystien varsi: samaa aluskasvillisuutta, kiviä, kantoja ja maapuita
			var tie := hyokkaystie(ti)
			for i in int(TIEN_VARSI[laji]):
				var j := r.randi_range(Korpi.TIE.size() - 1, mini(tie.size() - 2, Korpi.TIE.size() + 20))
				var kohta: Vector2 = (tie[j] as Vector2).lerp(tie[j + 1], r.randf())
				var kulku := ((tie[j + 1] as Vector2) - (tie[j] as Vector2)).normalized()
				kohta += Vector2(-kulku.y, kulku.x) * r.randf_range(1.7 + float(t[3]), 22.0) * (1.0 if r.randf() < 0.5 else -1.0)
				if _tien_etaisyys(kohta) < 1.7 + float(t[3]) or range(TARGETS.size()).any(func(q: int) -> bool:
						return Vector2(_maalijuuri(q).position.x, _maalijuuri(q).position.z).distance_to(kohta) < Korpi.SADE):
					continue
				paikat.append(_maahan(Vector3(kohta.x, 0, kohta.y), r.randf() * TAU, r.randf_range(t[4], t[5]) * (1.4 if laji in PIKKUKASVIT else 1.0)))
		var asemalle := int(t[1]) if laji != "kuoppa" else 0  # ei vanhoja kuoppia omaan asemaan
		for yritys in asemalle * 6:
			if asemalle <= 0:
				break
			var a := r.randf() * TAU
			var p := Vector3(cos(a), 0, sin(a)) * float(t[2]) * sqrt(r.randf())
			var d := Vector2(p.x, p.z).length()
			# Lähellä asemaa vain heinää ja risua vallin ulkopuolella; muu pysyy kauempana eikä näkölinjoilla.
			if d < (5.5 if laji in PIKKUKASVIT else 13.0) or (absf(atan2(p.x, -p.z)) < 0.42 and not laji in PIKKUKASVIT) \
					or (absf(p.x) < 7.0 and p.z > 2.0 and p.z < 12.0) or p.distance_to(Vector3(-5.2, 0, 2.6)) < 2.0:
				continue
			if laji != "risu" and p.z < 0.0 and absf(atan2(p.x, -p.z)) < 0.14:  # suuntaimen näkölinja laattaan
				continue
			asemalle -= 1
			var xf := _maahan(p, r.randf() * TAU, r.randf_range(t[4], t[5]))
			xf.origin.y += Korpi.kohouma_asema(Vector2(p.x, p.z)) + 0.012
			paikat.append(xf)
		ulos[laji] = [t[0], _puskuri(paikat), t[3], t[6]]
	return ulos


## Maalialueen esteet: puut, kivet, kannot, maamerkki ja ajoneuvo (ympyröinä korin matkalla). Juoksuhaudat pidetään
## niistä vapaina (testi).
var _esteet: Array = []  # maaleittain: [Vector2 (ryhmän koordinaateissa x, z), säde]


func _kokoa_esteet() -> void:
	for ti in TARGETS.size():
		var juuri := _maalijuuri(ti)
		var lista: Array = [[Vector2(-1.5, MAAMERKKI_Z), 1.4], [Vector2(0, MAAMERKKI_Z), 1.6], [Vector2(1.5, MAAMERKKI_Z), 1.4],
			[Vector2(-9.5, -2.85), 0.7], [Vector2(9.5, -2.85), 0.7]]  # maamerkki ja ammuslaatikot
		var ehdokkaat: Array = []
		for laji: String in ["kivi", "kivi2", "kanto"]:
			var b: PackedFloat32Array = maailma.kasvit[laji][1]
			for k in b.size() / 12:
				var xf := _puskurista(b, k)
				ehdokkaat.append([xf.origin, 0.6 * xf.basis.get_scale().x])
		for puu: Dictionary in _puut:
			ehdokkaat.append([puu.p, 0.9 if puu.laji == "kuusi" else 0.3])
		for aj: Dictionary in _props[ti].ajoneuvot:
			var ab: AABB = aj.laatikko
			var r := ab.size.x * 0.5 + 0.2
			var n := maxi(2, ceili(ab.size.z / 0.8))
			for i in n:
				ehdokkaat.append([(aj.n as Node3D).to_global(Vector3(0, 0, lerpf(ab.position.z + r, ab.end.z - r, float(i) / (n - 1)))), r])
		for e: Array in ehdokkaat:
			var l := juuri.to_local(e[0])
			if Vector2(l.x, l.z).length() < 24.0:
				lista.append([Vector2(l.x, l.z), e[1]])
		_esteet.append(lista)


func _este_kohdalla(ti: int, l: Vector3, vara: float) -> bool:
	if _esteet.is_empty():
		_kokoa_esteet()
	for e: Array in _esteet[ti]:
		if Vector2(l.x, l.z).distance_to(e[0]) < float(e[1]) + vara:
			return true
	return false


## Asento maan pinnalla rinteen kaltevuuden mukaan.
static func _maahan(w: Vector3, yaw: float, koko: float) -> Transform3D:
	var ylos := Vector3(_h(w.x - 1.0, w.z) - _h(w.x + 1.0, w.z), 2.0, _h(w.x, w.z - 1.0) - _h(w.x, w.z + 1.0)).normalized()
	var b := Basis(Quaternion(Vector3.UP, ylos)) * Basis(Vector3.UP, yaw)
	return Transform3D(b.scaled_local(Vector3.ONE * koko), Vector3(w.x, _h(w.x, w.z), w.z))


## Rakentajan tekemät palat yhdeksi verkoksi (väri verteksivärinä, B.merge).
static func _yhdista(rakenna: Callable) -> Mesh:
	var n := Node3D.new()
	rakenna.call(n)
	B.merge(n)
	var m: Mesh = (n.get_child(n.get_child_count() - 1) as MeshInstance3D).mesh
	n.free()
	return m


## Maalit rinteessä: vihollisryhmä (kuusi hahmomaalia JOKOT, liikkuvat maastossa ja kaatuvat osumasta) ja maamerkki
## ryhmän takana: puupino, tynnyriryhmä tai pressutaulu renkaineen kohti asemaa.
func _build_targets() -> void:
	for t: Dictionary in TARGETS:
		var root := Node3D.new()
		root.position = ground_at(t.s, t.r)
		root.rotation.y = atan2(-root.position.x, -root.position.z)  # +Z kohti heitintä (kierto a vie +Z:n suuntaan (sin a, cos a))
		_stage.add_child(root)
		var group: Array = []
		for i in JOKOT.size():
			var off: Vector3 = JOKOT[i]
			var j := _build_jokko(root, i)
			var w := root.to_global(off)
			j.position = off + Vector3(0, _h(w.x, w.z) - root.position.y, 0)
			j.set_meta("koti", Vector2(off.x, off.z))
			j.rotation.y = (i % 3 - 1) * 0.12
			group.append([j, false, off, rng.randf_range(0.0, 3.0), 0.0, 0.0])  # [solmu, kaatunut, kohde (paikallinen), odotus, juoksu, matkalla (s)]
		_jokot.append(group)
		var laatikot := Node3D.new()  # ammuslaatikot kahdessa siistissä pinossa hautojen päissä
		root.add_child(laatikot)
		for sivu: float in [-1.0, 1.0]:
			for i in 5:
				var p := Vector3(sivu * (9.5 + (i % 3) * 0.02), 0, -3.4 + (i % 3) * 0.55)
				var w := root.to_global(p)
				p.y = _h(w.x, w.z) - root.position.y + 0.13 + (i / 3) * 0.26
				_ammuslaatikko(laatikot, p, 0.0)
		B.merge(laatikot)
		var prop := Node3D.new()
		prop.position = Vector3(0, 0, MAAMERKKI_Z)
		prop.position.y = _h(root.to_global(prop.position).x, root.to_global(prop.position).z) - root.position.y
		root.add_child(prop)
		var parent := root
		var barrels: Array = []
		var sheet: Array = []
		var palat: Array = []  # kaikki särkyvät osat: osuma pirstaloi niistä lähimmät (_hit_props)
		root = prop
		var korsut: Array = []
		if kaukana:
			korsut = Linnoitus.rakenna(parent, _jokot.size() - 1, func(l: Vector3) -> float:
				var w := parent.to_global(l)
				return _h(w.x, w.z) - parent.position.y)
			for bp4: Vector3 in [Vector3(-5.6, 0, 0.9), Vector3(5.8, 0, 0.5)]:  # polttoainetta komentokorsun kummallakin puolella
				palat.append(_bensatynnyri(root, bp4))
		match String(t.id):
			"puupino":  # halkopino: kolme kerrosta pölkkyjä, päädyt vaaleina
				for row in 3:
					for k in (4 - row):
						var x := (k - (3 - row) * 0.5) * 0.46 - 0.0
						# Pölkyn akseli on Z (pituus 3 m), pino levenee X-suuntaan: vierekkäiset pölkyt 0,46 m välein.
						var lg := B.mesh(root, B.cyl(0.21, 0.21, 3.0, 12), Vector3(x, 0.2 + row * 0.38, 0), Color(0.5, 0.35, 0.2).darkened(0.05 * ((k + row) % 3)))
						lg.rotation = Vector3(PI / 2.0, 0, 0)
						palat.append(lg)
						for ez: float in [-1.505, 1.505]:  # vaaleat päädyt kummassakin päässä
							var pd := B.mesh(root, B.cyl(0.18, 0.18, 0.02, 12), Vector3(x, 0.2 + row * 0.38, ez), Color(0.82, 0.68, 0.45))
							pd.rotation = Vector3(PI / 2.0, 0, 0)
							pd.set_meta("isanta", lg)  # pölkyn pääty katoaa pölkyn mukana
				for bp: Vector3 in [Vector3(-1.5, 0, 0.9), Vector3(1.6, 0, 1.1)]:  # bensatynnyrit pinon päissä
					palat.append(_bensatynnyri(root, bp, bp.x > 0.0))
			"tynnyrit":
				var cols := [Color(0.12, 0.3, 0.6), Color(0.62, 0.12, 0.08), Color(0.45, 0.28, 0.14), Color(0.12, 0.3, 0.6), Color(0.8, 0.6, 0.1)]
				var at := [Vector3(-1.0, 0, 0), Vector3(-0.35, 0, 0.3), Vector3(0.3, 0, -0.2), Vector3(1.0, 0, 0.2), Vector3(0.2, 0, 1.0)]
				for i in 5:
					var mi := B.mesh(root, B.cyl(0.3, 0.3, 0.9, 14), at[i] + Vector3(0, 0.45, 0), cols[i])
					B.mesh(mi, B.cyl(0.31, 0.31, 0.04, 14), Vector3(0, 0.2, 0), cols[i].darkened(0.3))  # vannerenkaat
					B.mesh(mi, B.cyl(0.31, 0.31, 0.04, 14), Vector3(0, -0.2, 0), cols[i].darkened(0.3))
					if i == 4:
						mi.rotation = Vector3(PI / 2.0, 0.6, 0)
						mi.position.y = 0.3
					mi.set_meta("bensa", 0.6)  # jäänteitä polttoainetta: pienempi roihu kuin täydessä tynnyrissä
					barrels.append(mi)
					palat.append(mi)
				for bp2: Vector3 in [Vector3(-1.8, 0, 0.8), Vector3(1.7, 0, -0.7)]:  # kaksi täyttä bensatynnyriä
					var bt := _bensatynnyri(root, bp2)
					barrels.append(bt)
					palat.append(bt)
			"taulu":  # pressutaulu: 3 x 3 paloista, revinnät osumista
				for sx in [-1.7, 1.7]:
					var tolppa := B.mesh(root, B.boxm(Vector3(0.14, 2.6, 0.14)), Vector3(sx, 1.3, 0), Color(0.45, 0.33, 0.2))
					tolppa.set_meta("tolppa", true)
					palat.append(tolppa)
				for cx in 3:
					for cy2 in 3:
						var pc := B.mesh(root, B.boxm(Vector3(1.2, 0.77, 0.05)), Vector3((cx - 1) * 1.2, 0.74 + cy2 * 0.77, 0), Color(0.92, 0.92, 0.88))
						sheet.append(pc)
						palat.append(pc)
						if cx == 1 and cy2 == 1:  # keskipalaan maalirenkaat
							for k in 3:
								var ring := B.mesh(pc, B.cyl(0.95 - k * 0.32, 0.95 - k * 0.32, 0.02, 24), Vector3(0, 0, 0.03 + k * 0.01),
									Color(0.08, 0.08, 0.08) if k % 2 == 0 else Color(0.92, 0.92, 0.88))
								ring.rotation.x = PI / 2.0
		if String(t.id) == "taulu":
			for bp3: Vector3 in [Vector3(-2.6, 0, 1.0), Vector3(2.4, 0, 1.2)]:  # bensatynnyrit taulun kummallakin puolella
				palat.append(_bensatynnyri(root, bp3))
		# Sotilasajoneuvo ryhmän sivulla (paikka ryhmän keskeltä), malli arvotaan. Vaurioituu lähiosumasta (_osu_ajoneuvoon).
		var malli: String = AJONEUVO_MALLIT[rng.randi() % AJONEUVO_MALLIT.size()]
		var paikka: Vector3 = {"puupino": Vector3(13.0, 0, -6.0), "tynnyrit": Vector3(-13.0, 0, -6.0), "taulu": Vector3(13.0, 0, -3.0)}.get(String(t.id), Vector3(13, 0, -6))
		if malli == "kuorma_auto":  # yli 15 m pitkä: kauemmas, muuten kori jäisi hautojen päälle
			paikka = Vector3(-17.0, 0, -3.0) if String(t.id) == "taulu" else paikka * 1.5
		var ajoneuvo := _lisaa_ajoneuvo(parent, paikka, 0.0, malli)  # suorassa rivissä hautojen vieressä
		_props.append({"barrels": barrels, "sheet": sheet, "palat": palat, "ajoneuvot": [ajoneuvo], "korsut": korsut})
		root = parent


## Iskutehtävän lisämaalit: arvotut paikat juoksuhaudoissa, ei toistensa päällä. Peitteessä ne makaavat hajallaan PEITE_ALA:lla,
## ryöpyssä seisovat hautojen ulkopuolella ja juoksevat hautoihin vasta ensimmäisestä räjähdyksestä.
func _lisaa_maalit(ti: int, maara := ISKU_LISAMAALIT, muoto := "isku") -> void:
	var group: Array = _jokot[ti]
	if group.size() > JOKOT.size():
		return
	var root := _maalijuuri(ti)
	for i in maara:
		var off := Vector3.ZERO
		for yritys in 60:  # ahtaassa haudassa viimeinen arvaus kelpaa
			var k := Korpi.haudan_kohta(rng)
			off = Vector3(k.x, 0, k.y)
			if muoto == "peite":
				off = Vector3(rng.randf_range(-0.5, 0.5) * PEITE_ALA.x, 0, rng.randf_range(-0.5, 0.5) * PEITE_ALA.y)
			elif muoto == "ryoppy":
				off = Vector3(rng.randf_range(-15.0, 15.0), 0, rng.randf_range(4.5, 9.0) if rng.randf() < 0.6 else rng.randf_range(-10.0, -7.5))
			if muoto != "isku" and _este_kohdalla(ti, off, 0.5):
				continue
			if not group.any(func(jk: Array) -> bool: return (jk[0] as Node3D).position.distance_to(off) < 1.2):
				break
		var j := _build_jokko(root, i)
		var w := root.to_global(off)
		j.position = off + Vector3(0, _h(w.x, w.z) - root.position.y, 0)
		j.set_meta("koti", Vector2(off.x, off.z))
		j.rotation.y = rng.randf_range(-0.4, 0.4)
		group.append([j, false, off, rng.randf_range(0.0, 3.0) if muoto != "ryoppy" else INF, 0.0, 0.0])
		if muoto == "peite":
			j.set_meta("makaa", true)
			Vihollinen.aseta(j.get_child(0), "maassa")


## Maalialueen vihollissotilas: talvisodan puna-armeijan jalkamies Säkylän talvi- ja jatkosotamuseon mallinukkea 10168
## mukaillen — sarkamantteli, huopikkaat, vyö patruunataskuineen, reppu, pitkä kivääri M 1891 pistimineen ja piippalakki
## (budjonovka) punaisella tähdellä, josta maali tunnistetaan kiikarissa. Verkko ja animaatioruudut: vihollinen.gd.
## Solmun origo maassa, +Z = hahmon etupuoli (kohti heitintä).
func _build_jokko(parent: Node3D, i: int) -> Node3D:
	var j := Node3D.new()
	parent.add_child(j)
	Vihollinen.tee(j, i).scale = Vector3.ONE * 1.05  # hieman oikeaa isompi: näkyy kiikarissa
	return j


## Sotilasajoneuvo maalialueella. Palauttaa tiedot räjäytystä varten: solmu, pyörät, korin laatikko (etäisyys iskemään
## mitataan siitä, joten myös pitkän kuorma-auton päähän osunut kranaatti räjäyttää sen), tankin paikka ja maalin väri.
func _lisaa_ajoneuvo(root: Node3D, pos: Vector3, yaw: float, malli := "pakettiauto") -> Dictionary:
	var car := Node3D.new()
	car.position = pos
	car.position.y = _h(root.to_global(pos).x, root.to_global(pos).z) - root.position.y
	car.rotation.y = yaw
	root.add_child(car)
	Vehicles.sotilasmaali = true  # himmeä sotilasmaali ja musta sotilaskilpi, ei kiiltävää siviiliautoa
	# Kori Normipäivän ajoneuvomalleista (Vehicles), maalattuna armeijan väreihin. Malli yhdistää osansa yhdeksi
	# verkoksi, joten auto on yksi piirtokutsu. Pyörät palautuvat erikseen ja irtoavat räjähdyksessä.
	var vari: Color = AJONEUVO_VARIT[rng.randi() % AJONEUVO_VARIT.size()]
	var rek := "CA-%d" % rng.randi_range(1000, 9999)  # puolustusvoimien rekisteritunnus
	var pyorat_uudet: Array = []
	match malli:
		"kuorma_auto":
			pyorat_uudet = Vehicles.truck(car, vari, rek)
		"maastoauto":
			pyorat_uudet = Vehicles.henkiloauto(car, "volvo_farmari", vari, rek)
		"henkiloauto":
			pyorat_uudet = Vehicles.henkiloauto(car, ["lada", "saab", "volvo"][rng.randi() % 3], vari, rek)
		_:
			pyorat_uudet = Vehicles.van(car, vari, rek)
	var laatikko := AABB()
	for c in car.get_children():
		if c is MeshInstance3D:
			var osa: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).get_aabb()
			laatikko = osa if laatikko.size == Vector3.ZERO else laatikko.merge(osa)
	var tankki := Vector3(0, 1.0, -4.6) if malli == "kuorma_auto" else Vector3(0, 0.6, 0.2)
	return {"n": car, "pyorat": pyorat_uudet, "laatikko": laatikko, "tankki": tankki, "vari": vari, "rikki": false}


## Etäisyys pisteestä ajoneuvon korin laatikkoon (m), 0 = korin kohdalla.
static func _ajoneuvon_etaisyys(aj: Dictionary, at: Vector3) -> float:
	var l: Vector3 = (aj.n as Node3D).to_local(at)
	var ab: AABB = aj.laatikko
	return l.distance_to(l.clamp(ab.position, ab.end))


## Putken ulkopinta ilman kantta: suu on auki.
func _avoin_lierio(sade: float, ala: float, yla: float, vari: Color) -> void:
	var c := CylinderMesh.new()
	c.top_radius = sade
	c.bottom_radius = sade
	c.height = yla - ala
	c.radial_segments = 24
	c.rings = 0
	c.cap_top = false
	B.mesh(_tube, c, Vector3(0, (ala + yla) * 0.5, 0), vari)


## Ontto putki: suun reuna (seinämän paksuus) ja sisäpinta, joka tummuu mustaksi alaspäin. Kranaatti mahtuu sisään ja katoaa
## pimeään. Valaisematon, koska varjokartta ei erottele 8 cm:n putkea.
func _putken_sisus() -> void:
	var sade := 0.0425 * _kr  # kranaatin runko 0,0412
	var reuna := OLIVE.darkened(0.45)
	var kehat := [[_putki_r + 0.008 * _paksuus, _putki_l, reuna], [sade, _putki_l, reuna], [sade, _putki_l, Color(0.1, 0.105, 0.09)],
		[sade, _putki_l - 0.1, Color(0.035, 0.037, 0.033)], [sade, _putki_l - 0.3, Color(0.004, 0.004, 0.004)],
		[sade, _putken_pohja, Color.BLACK], [0.0, _putken_pohja, Color.BLACK]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in kehat.size() - 1:
		for k in 24:
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var keha: Array = kehat[q[0]]
				var a: float = TAU * q[1] / 24.0
				st.set_color(keha[2])
				st.add_vertex(Vector3(sin(a) * keha[0], keha[1], cos(a) * keha[0]))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tube.add_child(mi)


## 81 KRH 71 -tyyppinen heitin umpinaisista paloista (putki on ontto). Suunta = _heitin.rotation.y (nivelen ympäri), korotus = putken kulma.
## Putken, kauluksen, tuen ja ruuvien paikat lasketaan yhdestä vektorista (_tube_dir) _apply_heitin:ssä.
func _build_heitin() -> void:
	_heitin = Node3D.new()
	_stage.add_child(_heitin)
	# Vastin. Kevyt: matala teräsvati, leveä reunus, keskellä kuulakuppi, kantokahvan aukko ja tyyppikilpi.
	var base := Node3D.new()
	_heitin.add_child(base)
	if raskas:
		Raskas.vastin(base)
	else:
		B.mesh(base, B.cyl(0.29, 0.24, 0.035, 32), Vector3(0, 0.018, 0), MUSTA)
		var reunus := TorusMesh.new()
		reunus.inner_radius = 0.19
		reunus.outer_radius = 0.31
		var r := B.mesh(base, reunus, Vector3(0, 0.035, 0), MUSTA.lightened(0.06))
		r.scale.y = 0.35
		var huuli := TorusMesh.new()
		huuli.inner_radius = 0.292
		huuli.outer_radius = 0.315
		B.mesh(base, huuli, Vector3(0, 0.046, 0), MUSTA.lightened(0.12))
		B.mesh(base, B.cyl(0.09, 0.13, 0.03, 24), Vector3(0, 0.048, 0), MUSTA.lightened(0.03))
		B.mesh(base, B.cyl(0.065, 0.08, 0.025, 20), Vector3(0, 0.065, 0), MUSTA.lightened(0.1))
		B.mesh(base, B.boxm(Vector3(0.11, 0.006, 0.03)), Vector3(0.17, 0.058, -0.19), Color.BLACK, Vector3(0, 40, 0))
		B.mesh(base, B.boxm(Vector3(0.07, 0.006, 0.028)), Vector3(-0.1, 0.058, -0.23), Color(0.62, 0.5, 0.2), Vector3(0, -22, 0))
		B.merge(base)
	_parts["vastin"] = base
	# Putki: oma solmu nivelessä, paikallinen +Y putken suuntaan. Peräkappale, sileä putki ja suun vahvike.
	_tube = Node3D.new()
	_tube.position = _nivel
	_heitin.add_child(_tube)
	if raskas:
		Raskas.putki(_tube)
		_avoin_lierio(_putki_r, 0.12, _putki_l, MUSTA)
		_avoin_lierio(_putki_r + 0.012, _putki_l - 0.045, _putki_l, MUSTA.lightened(0.07))
	else:
		B.mesh(_tube, B.sphere(0.055, 14), Vector3.ZERO, MUSTA)
		B.mesh(_tube, B.cyl(TUBE_R + 0.004, 0.05, 0.13, 18), Vector3(0, 0.07, 0), MUSTA)
		B.mesh(_tube, B.cyl(TUBE_R + 0.012, TUBE_R + 0.012, 0.045, 20), Vector3(0, 0.14, 0), MUSTA.lightened(0.08))
		_avoin_lierio(TUBE_R, 0.12, TUBE_L, MUSTA)
		_avoin_lierio(TUBE_R + 0.008, TUBE_L - 0.11, TUBE_L, MUSTA.lightened(0.05))
		B.mesh(_tube, B.boxm(Vector3(0.16, 0.03, 0.025)), Vector3(0, 0.55, TUBE_R + 0.01), Color(0.9, 0.88, 0.75))  # valkoinen suuntausviiva
	_putken_sisus()
	_parts["putki"] = _tube
	# Tuki: kaulus, poikittainen suuntakoneisto, korotuskoneiston putki ja kaksi jalkaa. Rakennetaan _apply_heitin:ssä.
	var tuki := Node3D.new()
	_heitin.add_child(tuki)
	_parts["tuki"] = tuki
	var suuntain := Node3D.new()
	_heitin.add_child(suuntain)
	_parts["suuntain"] = suuntain
	_apply_heitin()


## Suuntalaatta ja apukeppi heittimen edessä (kiinnityspiste, -Z): laatta on ampumahiihtotaulun kaltainen
## valkoinen levy, jossa viisi mustaa palloa rivissä (keskimmäinen = laatan keskusta, punainen merkki yllä), apukeppi
## puna-valkoinen seiväs heittimen ja laatan välissä. Kollimaattorin silmä _scope_eye on suuntaimessa (hieman edempänä,
## jotta heittimen osat ja kädet eivät ole kuvassa). Laatan suunta silmästä on LAATTA_YAW (kameran rotation.y).
func _build_laatta() -> void:
	_scope_eye = _heitin.to_global(_tahtayssilma)
	var root := Node3D.new()
	_stage.add_child(root)
	_parts["laatta"] = root
	_laatta = Node3D.new()
	root.add_child(_laatta)
	var at := _scope_eye + _yaw_dir(LAATTA_YAW) * LAATTA_D
	_laatta.position = Vector3(at.x, 0, at.z)
	_laatta.rotation.y = LAATTA_YAW  # levyn etupuoli (+Z) kohti heitintä
	var cy := _laatta_y
	var levy := Node3D.new()  # kiinnitetään seipääseen asemaanajossa
	levy.name = "levy"
	_laatta.add_child(levy)
	B.mesh(levy, B.boxm(Vector3(1.42, 0.5, 0.04)), Vector3(0, cy, -0.03), Color(0.1, 0.11, 0.1))  # kehys
	B.mesh(levy, B.boxm(Vector3(1.32, 0.4, 0.03)), Vector3(0, cy, -0.01), Color(0.95, 0.95, 0.92))
	B.mesh(levy, B.boxm(Vector3(1.32, 0.05, 0.032)), Vector3(0, cy + 0.175, -0.008), Color(1.0, 1.0, 0.98))  # vaalea yläreuna
	B.mesh(levy, B.boxm(Vector3(1.32, 0.05, 0.032)), Vector3(0, cy - 0.175, -0.008), Color(0.78, 0.78, 0.74))  # tumma alareuna
	for i in 5:
		var x := (i - 2) * 0.25
		var ball := B.mesh(levy, B.cyl(0.09, 0.09, 0.012, 24), Vector3(x, cy, 0.01), Color(0.04, 0.04, 0.04))
		ball.rotation.x = PI / 2.0
		var glint := B.mesh(levy, B.cyl(0.02, 0.02, 0.004, 10), Vector3(x - 0.035, cy + 0.04, 0.018), Color(0.3, 0.3, 0.3))
		glint.rotation.x = PI / 2.0
	B.mesh(levy, B.boxm(Vector3(0.03, 0.1, 0.034)), Vector3(0, cy + 0.27, -0.008), Color(0.85, 0.1, 0.08))  # keskusta-merkki
	B.mesh(levy, B.boxm(Vector3(0.03, 0.06, 0.034)), Vector3(0, cy - 0.26, -0.008), Color(0.85, 0.1, 0.08))
	var seivas := Node3D.new()  # kiinnityspisteseiväs
	seivas.name = "seivas"
	_laatta.add_child(seivas)
	_raitaseivas(seivas, cy, -0.07)
	_keppi = Node3D.new()
	root.add_child(_keppi)
	_raitaseivas(_keppi, _laatta_y + 1.0, 0.0)
	_place_keppi(15.0)
	# Alussa potero on tyhjä: asemaanajo tuo keppinsä ja heittimen osat, _nayta_suuntain loput.
	_laatta.visible = false
	_keppi.visible = false
	for osa: String in ["vastin", "putki", "tuki", "suuntain"]:
		(_parts[osa] as Node3D).visible = false


## Puna-valkoraidallinen seiväs (20 cm raidat, nuppi päässä ja teräskärki maan sisällä) yhtenä verkkona.
static func _raitaseivas(parent: Node3D, korkeus: float, z: float) -> void:
	var osat := Node3D.new()
	parent.add_child(osat)
	for k in roundi(korkeus / 0.2):
		B.mesh(osat, B.cyl(0.022, 0.022, 0.2, 10), Vector3(0, 0.1 + k * 0.2, z), Color(0.86, 0.1, 0.08) if k % 2 == 0 else Color(0.96, 0.95, 0.92))
	B.mesh(osat, B.sphere(0.03, 8), Vector3(0, korkeus, z), Color(0.86, 0.1, 0.08))
	B.mesh(osat, B.cyl(0.022, 0.003, 0.1, 10), Vector3(0, -0.05, z), STEEL)
	B.merge(osat)


static func _yaw_dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


## Apukeppi niin, että se näkyy kollimaattorista q piirua laatan keskustan vieressä (vastin painuu laukauksissa: väli muuttuu).
func _place_keppi(q: float) -> void:
	_q = q
	var p := _scope_eye + _yaw_dir(LAATTA_YAW - q * MIL) * KEPPI_D
	_keppi.position = Vector3(p.x, 0, p.z)


## Kollimaattorikameran suunta: oikea kuva (risti ja apukeppi yhtä kaukana laatan keskustasta eri puolilla) kun putki on
## käskettyyn suuntaan; putken kääntö kääntää kuvaa saman verran. Kuvan vaakapaikat piiruina rististä (+ = oikealla):
## laatta L = q - e ja apukeppi A = 2q - e, kun e = putken suunta - käsky; ehto risti - L = L - A pätee vain, kun e = 0.
## Suorasuuntauksessa laatan ja kepin sijaan risti tuodaan johtajan osoittamaan maastonkohtaan (_tahtayspiste).
func scope_yaw() -> float:
	var psi_c := LAATTA_YAW + _q * MIL if koord() else _tahtays_yaw()  # 2 * aL - aA
	var ref := dial_s if role == "suuntaaja" else ordered_s  # suuntaaja: suuntaimen oma asteikkoluku
	return psi_c - (tube_s - ref) * MIL


## Suuntaimen silmä: suorasuuntauksessa korkeammalla, jotta maamerkki näkyy maavallin yli.
func _suuntaimen_silma() -> Vector3:
	return _scope_eye + Vector3(0, 0.0 if koord() else 0.25, 0)


func _tahtays_yaw() -> float:
	var d := _tahtayspiste - _suuntaimen_silma()
	return atan2(-d.x, -d.z)


## Kollimaattorin kuva (piirua): risti–laatta, laatta–keppi (näkyvät etäisyydet) ja tarkkuus 0–100 % niiden erosta.
func sight_picture() -> Dictionary:
	var psi := scope_yaw()
	if not koord():
		var ohi := wrapf(psi - _tahtays_yaw(), -PI, PI) / MIL
		return {"c_l": -ohi, "l_a": 0.0, "asym": -ohi, "acc": clampf(100.0 - 4.0 * absf(ohi), 0.0, 100.0), "L": ohi, "A": 0.0}
	var l := wrapf(psi - LAATTA_YAW, -PI, PI) / MIL
	var kp := Vector2(_keppi.position.x - _scope_eye.x, _keppi.position.z - _scope_eye.z)
	var a := wrapf(psi - atan2(-kp.x, -kp.y), -PI, PI) / MIL
	var c_l := 0.0 - l  # rististä laattaan (merkki: + = laatta vasemmalla)
	var l_a := l - a
	var asym := c_l - l_a
	return {"c_l": c_l, "l_a": l_a, "asym": asym, "acc": clampf(100.0 - 4.0 * absf(asym), 0.0, 100.0), "L": l, "A": a}


func _tube_dir() -> Vector3:
	var th := (1500.0 - tube_e) * MIL  # koro pystysuorasta -> kulma vaakatasosta (6000 piirua)
	return Vector3(0, sin(th), -cos(th))


## Heittimen osat yhdestä suuntavektorista: putki, kaulus, suuntakoneisto (vaaka), korotuskoneisto (kauluksesta jalkojen
## niveleen), jalat ja ruuvien käsipyörät. Suuntain kuplineen suuntakoneiston vasemmassa päässä.
var _built_key := ""


func _apply_heitin() -> void:
	# Apusuuntaajan lähikuvassa kampien vaikutus näytetään liioiteltuna: muutaman piirun korjaus ei muuten erottuisi.
	var lahikuva := apu and _sight_view()
	if not lahikuva:
		_apu_ankkuri = NAN
	elif is_nan(_apu_ankkuri):
		_apu_ankkuri = tube_e
	var kulmat := Vector2(_crank_a.y, _crank_t)
	_kampi_nakyva = _kampi_nakyva.lerp(kulmat, 1.0 - exp(-9.0 * get_process_delta_time())) if lahikuva and _kampi_nakyva.distance_to(kulmat) > 0.005 else kulmat
	var vuorossa := _vuorossa_kampi()
	var key := "%.2f/%.2f/%.2f/%.2f/%.2f/%.2f/%.2f/%.2f/%.3f/%.0f/%s" % [tube_s, tube_e, tilt, sight_e, _crank_a.x, _kampi_nakyva.x, _kampi_nakyva.y,
		_jalat_s, _jalkaote, _suunnastus, lahikuva] + "/%.0f/%.0f/%s" % [dial_s, dial_e, vuorossa]
	if not _ajossa.is_empty():  # kuljetuksessa heitin liikkuu alustan mukana
		_heitin.transform = _ajossa.xf
		key += "%s%s%s" % [_ajossa.d, _ajossa.hub, _ajossa.jalat]
	if key == _built_key:
		return
	_built_key = key
	if _ajossa.is_empty():
		_heitin.transform = Transform3D(Basis(Vector3.UP, -(tube_s + _suunnastus - BASE_S) * MIL), Vector3.ZERO)
	var d: Vector3 = _tube_dir() if _ajossa.is_empty() else _ajossa.d
	var kallistus := Basis.IDENTITY
	if lahikuva:
		d = d.rotated(Vector3.RIGHT, -clampf((tube_e - _apu_ankkuri) * APU_KORO_LIIKE, -80.0, 80.0) * MIL)
		kallistus = Basis(Vector3.BACK, -clampf(tilt, -12.0, 12.0) * APU_KALLISTUS)
	_tube.basis = kallistus * Basis(Vector3.RIGHT, atan2(d.z, d.y))  # paikallinen +Y putken suuntaan d
	d = kallistus * d
	var tuki: Node3D = _parts["tuki"]
	for c in tuki.get_children():
		if c.name != "jalusta":
			c.free()
	var p := _paksuus
	var collar := _nivel + d * _kaulus
	var trav := collar + Vector3(0, 0, -0.092)  # poikkiputki putken etupuolella
	if raskas:  # kohtisuoraan putkesta: asento on sama myös kuljetuksessa, kun putki osoittaa taakse
		trav = collar + (Vector3.FORWARD - d * Vector3.FORWARD.dot(d)).normalized() * 0.14
	var vaaka := kallistus * Vector3.RIGHT
	# Kaulus ja sen alla kaksi iskunvaimenninta putken suuntaisina (raskaassa pitkät).
	var cm := B.mesh(tuki, B.cyl(_putki_r + 0.02, _putki_r + 0.02, 0.09 * p, 18), collar, MUSTA.lightened(0.07) if raskas else HOPEA)
	cm.basis = _tube.basis
	B.mesh(tuki, B.boxm(Vector3(0.1, 0.07, 0.07) * p), collar.lerp(trav, 0.6), MUSTA.lightened(0.03) if raskas else HOPEA.darkened(0.1)).basis = _tube.basis
	var vaimennin := 2.4 if raskas else 1.0
	for sx: float in [-0.034 * p, 0.034 * p]:
		var yla := trav + vaaka * sx + Vector3(0, -0.02, 0)
		B.tube(tuki, yla, yla - d * 0.13 * vaimennin, 0.021 * p, MUSTA.lightened(0.02) if raskas else HOPEA)
		B.tube(tuki, yla - d * 0.085 * vaimennin, yla - d * 0.105 * vaimennin, 0.023 * p, MUSTA)
		B.tube(tuki, yla - d * 0.13 * vaimennin, yla - d * 0.17 * vaimennin, 0.017 * p, HOPEA.darkened(0.2))
	# Poikkiputki (suuntakoneisto): oikeassa päässä suuntaajan sivupyörä, vasemmassa suuntain.
	B.tube(tuki, trav - vaaka * 0.21 * p, trav + vaaka * 0.23 * p, 0.026 * p, MUSTA)
	for sx: float in [-0.075 * p, 0.075 * p]:
		B.tube(tuki, trav + vaaka * (sx - 0.028 * p), trav + vaaka * (sx + 0.028 * p), (0.022 if sx > 0.0 else 0.029) * p, HOPEA)
	var pyora := trav + vaaka * (0.365 if raskas else 0.255)
	if raskas:
		B.tube(tuki, trav - vaaka * 0.29, trav - vaaka * 0.42, 0.016, HOPEA)  # suuntaimen varsi
	_sivupyora(tuki, pyora, _crank_a.x, kallistus)
	# Jalat pysyvät maassa, kun putki kääntyy suuntaruuvilla; ne kääntyvät vasta siirrettäessä (_siirra_jalkoja).
	var jalkakulma := (tube_s - _jalat_s) * MIL
	var nosto := Vector3(0, JALKA_NOSTO * smoothstep(0.7, 1.0, _jalkaote), 0)
	var hub := _jalkanivel.rotated(Vector3.UP, jalkakulma) + nosto
	var jalat: Array[Vector3] = []
	for f: Vector3 in _jalkapaikat:
		jalat.append(f.rotated(Vector3.UP, jalkakulma) + nosto)
	if not _ajossa.is_empty():
		hub = _ajossa.hub
		jalat.assign(_ajossa.jalat)
	_heitin.set_meta("jalat", [hub, jalat[0], jalat[1]])
	_heitin.set_meta("poikkiputki", trav)
	_jalusta(tuki, hub, jalat)
	# Korotuspylväs: kirkas sisäputki poikkiputkesta mustaan ulkoputkeen, joka jatkuu nivelen läpi alas.
	var u := (hub - trav).normalized()
	var ala := hub + u * 0.21 * p
	B.tube(tuki, trav, trav.lerp(hub, 0.55), 0.022 * p, HOPEA)
	B.tube(tuki, trav.lerp(hub, 0.55), ala, 0.031 * p, MUSTA)
	B.tube(tuki, trav.lerp(hub, 0.55), trav.lerp(hub, 0.6), 0.034 * p, Color(0.45, 0.33, 0.18))
	# Korotusvaihde ja apusuuntaajan korkokampi.
	var vaihde := hub + u * 0.085 * p
	B.tube(tuki, vaihde - u * 0.038 * p, vaihde + u * 0.038 * p, 0.047 * p, MUSTA.lightened(0.05))
	B.mesh(tuki, B.boxm(Vector3(0.045, 0.012, 0.004)), vaihde + Vector3(0, 0, -0.047 * p), Color(0.75, 0.6, 0.2))
	_kahvakampi(tuki, vaihde + Vector3(-0.062, 0, -0.012) * p, _kampi_nakyva.x, "korotusruuvi", vuorossa)
	# Sivukuplan säätötanko pylvään alapäästä vasempaan jalkaan, kampi jalan ulkopuolella.
	var liitos := ala - u * 0.035 * p
	var jalalla := hub.lerp(jalat[0], (hub.y - liitos.y) / (hub.y - jalat[0].y))
	var suunta := (jalalla - liitos).normalized()
	var paa := jalalla + suunta * 0.11 * p
	B.tube(tuki, liitos, liitos.lerp(paa, 0.42), 0.015 * p, HOPEA)
	B.tube(tuki, liitos.lerp(paa, 0.42), paa, 0.023 * p, MUSTA)
	B.tube(tuki, jalalla - suunta * 0.022 * p, jalalla + suunta * 0.022 * p, 0.031 * p, MUSTA.lightened(0.08))
	B.tube(tuki, liitos - suunta * 0.03 * p, liitos + suunta * 0.045 * p, 0.027 * p, MUSTA.lightened(0.08))
	_kahvakampi(tuki, paa + suunta * 0.012 * p, _kampi_nakyva.y, "sivuruuvi", vuorossa)
	# Suuntain (suuntain.gd) poikkiputken vasemmassa päässä.
	var sn: Node3D = _parts["suuntain"]
	for c in sn.get_children():
		if not c.name.begins_with("laite"):
			c.free()
	sn.transform = Transform3D(kallistus, trav - kallistus * trav)
	var laite: Node3D = sn.get_node_or_null("laite")
	if laite == null:
		laite = Suuntain.tee()
		laite.name = "laite"
		sn.add_child(laite)
	laite.position = trav + Vector3(-0.44 if raskas else -0.3, 0, 0)
	Suuntain.aseta(laite, dial_s, dial_e)
	_heitin.set_meta("tahtain", sn.transform * (laite.position + Vector3(0, 0.03, 0)))


## Tuen jalat, nivelen ike, jalkalevyt ja ketju yhdeksi verkoksi; rakennetaan uudelleen vain, kun jalat liikkuvat.
func _jalusta(tuki: Node3D, hub: Vector3, jalat: Array[Vector3]) -> void:
	var avain := "%s%s%s" % [hub, jalat[0], jalat[1]]
	var n: Node3D = tuki.get_node_or_null("jalusta")
	if n != null and n.get_meta("avain") == avain:
		return
	if n != null:
		n.free()
	n = Node3D.new()
	n.name = "jalusta"
	n.set_meta("avain", avain)
	tuki.add_child(n)
	var p := _paksuus
	# Kuljetuksessa jalat ovat putken vieressä: jalkalevy kääntyy jalan suuntaan. Asemassa se on maata vasten.
	var ylos := Vector3.UP
	if not _ajossa.is_empty():
		ylos = ((hub - jalat[0]).normalized()).lerp(Vector3.UP, clampf(1.0 - jalat[0].y * 4.0, 0.0, 1.0)).normalized()
	var kanta := Basis(Quaternion(Vector3.UP, ylos))
	var vaaka := (jalat[1] - jalat[0]).normalized()
	B.tube(n, hub - vaaka * 0.062 * p, hub + vaaka * 0.062 * p, 0.034 * p, MUSTA.lightened(0.05))
	var tappi := B.mesh(n, B.cyl(0.028 * p, 0.028 * p, 0.085 * p, 16), hub, MUSTA.lightened(0.12))
	tappi.rotation.x = PI / 2.0
	B.mesh(n, B.cyl(0.012 * p, 0.012 * p, 0.09 * p, 10), hub, Color.BLACK, Vector3(90, 0, 0))
	for i in 2:
		var alku := hub + vaaka * (0.05 if i == 1 else -0.05) * p
		B.tube(n, alku, jalat[i] + ylos * 0.03, 0.019 * p, MUSTA)
		B.mesh(n, B.cyl(0.062 * p, 0.068 * p, 0.014, 18), jalat[i] + ylos * 0.007, MUSTA.lightened(0.08)).basis = kanta
		B.mesh(n, B.cyl(0.026 * p, 0.04 * p, 0.025, 12), jalat[i] + ylos * 0.026, MUSTA).basis = kanta
	if _lenkki == null:
		_lenkki = TorusMesh.new()
		_lenkki.inner_radius = 0.008
		_lenkki.outer_radius = 0.014
		_lenkki.rings = 8
		_lenkki.ring_segments = 5
	var a := hub.lerp(jalat[0], 0.86)
	var b := hub.lerp(jalat[1], 0.86)
	var x := (b - a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var lenkkeja := int(a.distance_to(b) / 0.021)
	for i in lenkkeja:
		var t := (i + 0.5) / lenkkeja
		var l := B.mesh(n, _lenkki, a.lerp(b, t) + Vector3(0, -0.025 * sin(t * PI), 0), HOPEA.darkened(0.15))
		l.basis = Basis(x, z.cross(x), z) * Basis(Vector3.RIGHT, PI / 2.0 * (i % 2)) * Basis.from_scale(Vector3(1.4, 1.0, 1.0))
	B.merge(n)


## Suuntaajan sivupyörä poikkiputken päässä: uritettu kiekko ja sen ulkopinnassa kampitappi kulmassa a.
func _sivupyora(parent: Node3D, c: Vector3, a: float, kallistus: Basis) -> void:
	var w := Node3D.new()
	w.transform = Transform3D(kallistus * Basis(Vector3.RIGHT, a), c)
	parent.add_child(w)
	B.mesh(w, B.cyl(0.047, 0.047, 0.035, 24), Vector3.ZERO, MUSTA, Vector3(0, 0, 90))
	B.mesh(w, B.cyl(0.03, 0.03, 0.042, 20), Vector3.ZERO, MUSTA.lightened(0.12), Vector3(0, 0, 90))
	for i in 12:
		var u := i * TAU / 12.0
		B.mesh(w, B.boxm(Vector3(0.036, 0.007, 0.007)), Vector3(0, cos(u), sin(u)) * 0.048, MUSTA.lightened(0.15), Vector3(rad_to_deg(u), 0, 0))
	B.mesh(w, B.cyl(0.008, 0.009, 0.03, 10), Vector3(0.033, 0.028, 0), HOPEA, Vector3(0, 0, 90))
	_heitin.set_meta("suuntaruuvi", c)


static var _hehku: StandardMaterial3D  # vuorossa olevan kammen yhteinen materiaali


## Apusuuntaajan vuorossa oleva kampi ("" = ei korostusta). Korkoa voi korjata heti, sivua vasta kun suuntaaja on saanut
## kollimaattorin puoliväliin ja kysyy "Onko?"; silloin sivukampi on ensin vuorossa. Vaikealla kuplat luetaan
## itse, joten siellä korostuu vain kampi, jota käännetään.
func _vuorossa_kampi() -> String:
	if not (apu and _sight_view() and phase == "suuntaus"):
		return ""
	if vaikea():
		return "sivuruuvi" if absf(_kampi_nakyva.y - _crank_t) > 0.02 else "korotusruuvi" if absf(_kampi_nakyva.x - _crank_a.y) > 0.02 else ""
	return "sivuruuvi" if _onko_kysytty and absf(tilt / 8.0) >= Suuntain3D.KESKELLA else "korotusruuvi" if absf((tube_e - sight_e) / 12.0) >= Suuntain3D.KESKELLA else ""


## Kampi (akseli X, ulospäin -X): napa, varsi kulmassa a ja kirkas nuppi.
func _kahvakampi(parent: Node3D, c: Vector3, a: float, id: String, vuorossa: String) -> void:
	var w := Node3D.new()
	w.position = c
	w.rotation.x = a
	parent.add_child(w)
	var osat := [B.mesh(w, B.cyl(0.021, 0.025, 0.03, 16), Vector3(0.008, 0, 0), MUSTA.lightened(0.08), Vector3(0, 0, 90)),
		B.tube(w, Vector3(-0.008, 0, 0), Vector3(-0.022, 0.066, 0), 0.009, MUSTA.lightened(0.18)),
		B.tube(w, Vector3(-0.022, 0.066, 0), Vector3(-0.072, 0.066, 0), 0.006, HOPEA),
		B.mesh(w, B.cyl(0.013, 0.013, 0.038, 12), Vector3(-0.062, 0.066, 0), HOPEA.lightened(0.25), Vector3(0, 0, 90))]
	if id == vuorossa:
		if _hehku == null:
			_hehku = StandardMaterial3D.new()
			_hehku.albedo_color = Color(1.0, 0.78, 0.25)
			_hehku.emission_enabled = true
			_hehku.emission = Color(1.0, 0.7, 0.15)
		for o: MeshInstance3D in osat:
			o.material_override = _hehku
	_heitin.set_meta(id, c)  # akselin kohta (heittimen avaruus)


## Harjoituskranaatti umpinaisista pyörähdyspaloista (akseli +Y, pyrstö alas): profiilin [säde, korkeus] jokainen väli on oma
## katkaistu kartio (CylinderMesh: umpinainen, läpimenotarkistus mittaa sen tarkasti). Sytytin kärjessä, pisaramainen sininen
## runko, pyrstöputki ja lisäpanosrenkaat; siivekkeet erillisinä levyinä.
const ROUND_PROF := [[0.012, 0.0], [0.014, 0.02], [0.016, 0.16], [0.03, 0.17], [0.03, 0.2], [0.016, 0.205], [0.032, 0.215],
	[0.041, 0.26], [0.0405, 0.31], [0.034, 0.35], [0.022, 0.38], [0.02, 0.385], [0.016, 0.41], [0.005, 0.43]]
const ROUND_COLS := {0: Color(0.3, 0.3, 0.28), 2: Color(0.78, 0.72, 0.5), 5: Color(0.18, 0.36, 0.68), 10: Color(0.75, 0.62, 0.3)}


func _round() -> Node3D:
	var n := Node3D.new()
	var col: Color = ROUND_COLS[0]
	for i in ROUND_PROF.size() - 1:
		if ROUND_COLS.has(i):
			col = ROUND_COLS[i]
		var a: Array = ROUND_PROF[i]
		var b2: Array = ROUND_PROF[i + 1]
		var h: float = b2[1] - a[1]
		B.mesh(n, B.cyl(b2[0] * _kr, a[0] * _kr, h * _kr, 18), Vector3(0, a[1] + h * 0.5, 0) * _kr, col.lightened(0.08) if i % 2 == 0 else col)
	for i in 6:  # pyrstösiivekkeet
		var f := B.mesh(n, B.boxm(Vector3(0.004, 0.06, 0.03) * _kr), Vector3.ZERO, Color(0.35, 0.35, 0.32))
		f.rotation.y = i * TAU / 6.0
		f.position = Vector3(sin(i * TAU / 6.0), 0, cos(i * TAU / 6.0)) * 0.026 * _kr + Vector3(0, 0.04, 0) * _kr
	# Valkoinen merkintärengas runkoon (harjoitus).
	var band := B.mesh(n, B.cyl(0.0412 * _kr, 0.0412 * _kr, 0.012 * _kr, 18), Vector3(0, 0.285, 0) * _kr, Color(0.95, 0.95, 0.92))
	band.set_meta("round_band", true)
	return n


# --- Hahmot ----------------------------------------------------------------------------------------------------

func _look(r: String) -> Dictionary:
	var me := r == _pelihahmo() or r == "pelaaja"
	var base: Dictionary = RESERVISTS.get(r, RESERVISTS.suuntaaja).duplicate()
	if me:
		base = {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75,
			"sag": 1.0, "beard": true}
	base.merge({"shirt": Looks.M05[0], "pants": Looks.M05[0], "shoes": Color(0.06, 0.05, 0.05), "shoe": "saapas",
		"mpfb_shirt": "long", "mpfb_pants": "long", "cloth_mat": Looks.camo_material()}, true)
	if r == "valvoja":  # harjoituksen johtaja erottuu oranssista huomiotakista (maastohousut ennallaan)
		base["shirt_mat"] = Looks.huomiotakki_material()
	return base


func _build_people() -> void:
	for r: String in ["suuntaaja", "apusuuntaaja", "lataaja", "ammusmies", "johtaja", "valvoja", "laskija"]:  # pelaaja tulee roolinsa paikalle
		_spawn(r)
	for r: String in Asemaanajo.REITIT.keys() + ["johtaja"]:  # alkuvalikossa tuliasema on tyhjä
		(_people[r] as Node3D).visible = false
	_rakenna_taso_poyta()
	_rakenna_ammuspoyta()


## Panostajan valmiiksi panostamat MAX_SHOTS kranaattia ammuslaatikon kannella (laatikkopino panostajan vieressä, _build_pit).
## Kranaatti katoaa laatikolta, kun panostaja ottaa sen; uusi tulitehtävä täyttää rivin.
var _poydan_kranaatit: Array[Node3D] = []


func _rakenna_ammuspoyta() -> void:
	var t := Node3D.new()
	_stage.add_child(t)
	t.position = AMMUSLAATIKKO
	t.rotation.y = 0.1
	_ammuspoyta = t
	for i in MAX_SHOTS:
		var k := _round()
		t.add_child(k)
		k.rotation.x = PI / 2.0  # kyljellään laatikon kannella, kärki poispäin heittimestä
		# Pino: neljä vierekkäin ja kaksi niiden väleissä päällä. Viimeinen (ensin otettava) on päällä lähimpänä panostajaa.
		k.position = Vector3(0.123 - i * 0.082, 0.041, -0.215) if i < 4 else Vector3(-(i - 4) * 0.082, 0.112, -0.215)
		if raskas:  # isommat eivät mahdu neljää vierekkäin: kolme, kaksi ja yksi
			var rivi := 0 if i < 3 else 1 if i < 5 else 2
			k.position = Vector3(0.124 - (i - [0, 3, 5][rivi]) * 0.124 - rivi * 0.062, 0.062 + rivi * 0.107, -0.3)
		_poydan_kranaatit.append(k)


var _ammuspoyta: Node3D
var _poydalla := 0  # kranaatteja laatikon kannella


## Kansi täyteen: kaikki tehtävässä vielä ampumatta olevat (esteessä kerralla enintään kannellinen).
func _tayta_ammuspoyta() -> void:
	_poydalla = mini(_poydan_kranaatit.size(), kranaatteja_jaljella())
	_paivita_ammuspoyta()


func _paivita_ammuspoyta() -> void:
	for i in _poydan_kranaatit.size():
		_poydan_kranaatit[i].visible = i < _poydalla


## Laskijan tuliasemataso: jalallinen pöytä ja kartta päällä, yhdeksi verkoksi.
func _rakenna_taso_poyta() -> void:
	var t := Node3D.new()
	_stage.add_child(t)
	t.position = TASO_POYTA
	t.rotation.y = -1.09
	var puu := Color(0.42, 0.33, 0.2)
	for x in [-0.32, 0.32]:
		for z in [-0.24, 0.24]:
			B.mesh(t, B.boxm(Vector3(0.04, 0.84, 0.04)), Vector3(x, 0.42, z), puu)
	B.mesh(t, B.boxm(Vector3(0.74, 0.03, 0.56)), Vector3(0, 0.855, 0), puu.lightened(0.1))
	_rakenna_tasolaatikko(t, 0.87)
	B.merge(t)


## Avattu, vihreäksi maalattu vanerikotelo pöydällä (y = pöydän pinta): pohjalla taso, millimetripaperi, mittari ja neula, kansi pystyssä
## takana. Laskija seisoo +Z-puolella. Sama rakenne kuin tason 2D-näkymässä (_draw_rasia).
func _rakenna_tasolaatikko(t: Node3D, y: float) -> void:
	var seina := Color(0.29, 0.33, 0.2)
	var puu := Color(0.76, 0.59, 0.36)
	var teras := Color(0.45, 0.46, 0.44)
	var viiva := Color(0.6, 0.6, 0.57)
	var musta := Color(0.12, 0.12, 0.12)
	B.mesh(t, B.boxm(Vector3(0.66, 0.014, 0.5)), Vector3(0, y + 0.007, 0), puu)  # pohja = vaneritaso
	for z: float in [-0.243, 0.243]:
		B.mesh(t, B.boxm(Vector3(0.66, 0.06, 0.016)), Vector3(0, y + 0.03, z), seina)
	for x: float in [-0.322, 0.322]:
		B.mesh(t, B.boxm(Vector3(0.016, 0.06, 0.47)), Vector3(x, y + 0.03, 0), seina)
	var pinta := y + 0.016
	B.mesh(t, B.boxm(Vector3(0.58, 0.003, 0.43)), Vector3(0, pinta, 0), Color(0.96, 0.96, 0.93))  # millimetripaperi
	for i in 11:
		B.mesh(t, B.boxm(Vector3(0.0018, 0.001, 0.43)), Vector3(-0.25 + i * 0.05, pinta + 0.002, 0), viiva)
	for i in 8:
		B.mesh(t, B.boxm(Vector3(0.58, 0.001, 0.0018)), Vector3(0, pinta + 0.002, -0.175 + i * 0.05), viiva)
	var heitin := Vector3(-0.17, pinta + 0.004, 0.11)
	var suunta := Vector3(sin(PI / 3.0), 0, -cos(PI / 3.0))  # perussuunta 10-00
	B.tube(t, heitin, heitin + suunta * 0.4, 0.0022, musta)
	var viivain := B.mesh(t, B.boxm(Vector3(0.04, 0.003, 0.34)), heitin + suunta * 0.17 + Vector3(0.012, 0, 0.02), Color(0.9, 0.9, 0.86))
	viivain.rotation.y = atan2(suunta.x, suunta.z)
	B.mesh(t, B.cyl(0.07, 0.07, 0.003, 20), heitin, Color(0.88, 0.89, 0.85))  # mittarin pohja
	B.mesh(t, B.cyl(0.008, 0.008, 0.02, 8), heitin + Vector3(0, 0.008, 0), teras)  # keskitappi
	var neula := heitin + suunta * 0.3
	B.tube(t, neula, neula + Vector3(0.004, 0.035, 0), 0.0016, teras)
	B.mesh(t, B.sphere(0.009, 8), neula + Vector3(0.004, 0.038, 0), Color(0.8, 0.1, 0.1))
	# Kansi saranoilla takareunassa, hieman taakse kallellaan.
	var kansi := Node3D.new()
	kansi.position = Vector3(0, y + 0.06, -0.25)
	kansi.rotation.x = -0.22
	t.add_child(kansi)
	B.mesh(kansi, B.boxm(Vector3(0.66, 0.5, 0.012)), Vector3(0, 0.25, -0.022), seina.darkened(0.12))
	for yy: float in [0.008, 0.492]:
		B.mesh(kansi, B.boxm(Vector3(0.66, 0.016, 0.045)), Vector3(0, yy, 0), seina)
	for x: float in [-0.322, 0.322]:
		B.mesh(kansi, B.boxm(Vector3(0.016, 0.5, 0.045)), Vector3(x, 0.25, 0), seina)
	for x: float in [-0.21, 0.21]:
		B.mesh(kansi, B.boxm(Vector3(0.05, 0.47, 0.012)), Vector3(x, 0.25, -0.01), seina)  # tukirimat
		B.mesh(t, B.boxm(Vector3(0.09, 0.016, 0.016)), Vector3(x, y + 0.06, -0.253), teras)  # saranat
		B.mesh(t, B.boxm(Vector3(0.04, 0.035, 0.006)), Vector3(x, y + 0.04, 0.254), teras)  # salvat
	B.mesh(t, B.boxm(Vector3(0.2, 0.022, 0.003)), Vector3(0, y + 0.043, 0.252), Color(0.88, 0.86, 0.66))  # sapluunamerkintä
	for x: float in [-0.322, 0.322]:  # kulmaraudat
		for z: float in [-0.243, 0.243]:
			B.mesh(t, B.boxm(Vector3(0.026, 0.066, 0.026)), Vector3(x, y + 0.032, z), teras)
	B.mesh(t, B.boxm(Vector3(0.22, 0.016, 0.018)), Vector3(0, y + 0.022, 0.268), Color(0.3, 0.22, 0.14))  # kahva


func _spawn(r: String) -> void:
	if _people.has(r):
		_people[r].queue_free()
	var ch: Node3D = Looks.make(_stage, _look(r))
	ch.name = r
	ch.set_meta("rooli", r)
	for lr in ["_l", "_r"]:
		hand_goal.erase(r + lr)
	var sp: Array = _paikat[r]
	ch.position = sp[0]
	ch.rotation.y = sp[1]
	_people[r] = ch
	_dress(ch, r)
	if r == "lataaja":
		_kneel.call_deferred(ch)
	else:
		ch.play.call_deferred(_idle_anim(r), 0.0)


## Lataajan lepoasento: raskaalla seisoo, kevyellä on polvillaan. Polviasento on Fixing_Kneeling pysäytettynä kohtaan,
## jossa toinen polvi on maassa ja yläkroppa pystyimmillään (pää korkeimmalla, ei kumarassa putken päällä); kohta haetaan
## animaatiosta näytteistämällä (_kneel_t, kerran). Malli nostetaan KNEEL_LIFT verran, jotta polvi ja varpaat ovat maan
## pinnalla eivätkä sen sisällä. Kädet kranaatissa IK:lla.
static var _kneel_t := -1.0
const KNEEL_LIFT := 0.05
const HELD_IN := 0.14  # lataajan pitämän kranaatin pyrstö putken suun sisällä (m): polvillaan oleva lataaja ylettyy runkoon


func _kneel(ch: Node3D) -> void:
	ch.play("Fixing_Kneeling", 0.0, 0.0)
	if _kneel_t < 0.0:
		var best := -INF
		var n := int(ch.anim_length("Fixing_Kneeling") / 0.05)
		for i in n:
			ch.anim.seek(i * 0.05, true)
			var knee := minf(ch.bone_position("calf_l").y, ch.bone_position("calf_r").y)
			var head: float = ch.bone_position("Head").y
			var fwd: float = -ch.bone_position("Head").z  # pään eteneminen lantion edelle (kumara)
			var score := head - fwd * 0.8 - maxf(0.0, knee - 0.08) * 10.0
			if score > best:
				best = score
				_kneel_t = i * 0.05
		_diag("KRH lataajan polviasento: Fixing_Kneeling %.2f s" % _kneel_t)
	_lataajan_kadet.clear()
	if raskas:  # raskaan putken suu on pään korkeudella: hän lataa seisaaltaan
		ch.play("Idle", 0.0)
		ch.position.y = 0.0
		_lataajan_asento = "seisoo"
		return
	ch.anim.seek(_kneel_t, true)
	ch.position.y = KNEEL_LIFT
	_lataajan_asento = "polvi"


func _idle_anim(r: String) -> String:
	match r:
		"suuntaaja", "apusuuntaaja", "lataaja", "ammusmies":
			return "Crouch_Idle"
	return "Idle"


## Armeijan varusteet: kypärä ja kuulosuojaimet. Maastopuvun kangas tulee hahmon luonnissa jaettuna materiaalina
## (Looks.camo_material, _look "cloth_mat"), joten täällä ei enää kosketa vaatteisiin.
## Komposiittikypärä maastokankaisella suojuksella: laki, loiva otsalippa ja korvien kohdalla alemmas ulottuva reuna.
static var _kypara: Mesh


static func _kyparan_verkko() -> Mesh:
	if _kypara != null:
		return _kypara
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	var renk := 14
	for j in renk + 1:
		var t := float(j) / renk
		for i in seg + 1:
			var a := TAU * i / seg
			var kork := lerpf(0.118, -0.012 - 0.030 * pow(absf(sin(a)), 3.0) - 0.022 * maxf(0.0, -cos(a)), t * t)  # sin = sivu, cos = otsa
			var s := pow(sin(minf(t * 1.06, 1.0) * PI * 0.5), 0.86)
			var lippa := smoothstep(0.88, 1.0, t) * (0.010 + 0.016 * maxf(0.0, cos(a)))
			st.set_uv(Vector2(float(i) / seg * 1.0, t * 0.42))
			st.add_vertex(Vector3(sin(a) * (0.128 * s + lippa), kork, -cos(a) * (0.147 * s + lippa) + 0.004))
	for j in renk:
		for i in seg:
			var k := j * (seg + 1) + i
			for q in [k, k + 1, k + seg + 1, k + 1, k + seg + 2, k + seg + 1]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_kypara = st.commit()
	return _kypara


func _dress(ch: Node3D, r: String) -> void:
	Maastopuku.viimeistele(ch, r != "valvoja")
	if r in ["suuntaaja", "apusuuntaaja", "lataaja", "ammusmies"]:
		Liivi.pue(ch)
	elif r in ["johtaja", "laskija"]:
		Liivi.pue(ch, true)
	var helmet := Node3D.new()
	var kuori := MeshInstance3D.new()
	kuori.mesh = _kyparan_verkko()
	kuori.material_override = Looks.kypara_material()
	kuori.position.y = -0.035
	helmet.add_child(kuori)
	for sx: float in [-1.0, 1.0]:  # leukahihna
		B.tube(helmet, Vector3(sx * 0.108, -0.045, -0.005), Vector3(sx * 0.082, -0.135, -0.045), 0.006, Color(0.09, 0.10, 0.07))
		B.tube(helmet, Vector3(sx * 0.082, -0.135, -0.045), Vector3(sx * 0.02, -0.185, -0.085), 0.006, Color(0.09, 0.10, 0.07))
	B.tube(helmet, Vector3(-0.02, -0.185, -0.085), Vector3(0.02, -0.185, -0.085), 0.007, Color(0.09, 0.10, 0.07))
	Looks.attach_head(ch, helmet, Vector3(0, 0.155, 0.0))
	var muffs := Node3D.new()
	for sx in [-1.0, 1.0]:
		var cup := B.mesh(muffs, B.cyl(0.045, 0.045, 0.04, 14), Vector3(sx * 0.093, 0, 0), Color(0.16, 0.19, 0.12))
		cup.rotation.z = PI / 2.0
		var pad := B.mesh(muffs, B.cyl(0.04, 0.04, 0.012, 14), Vector3(sx * 0.071, 0, 0), Color(0.06, 0.06, 0.06))
		pad.rotation.z = PI / 2.0
	Looks.attach_head(ch, muffs, Vector3(0, 0.075, 0.01))
	_earmuffs[r] = muffs
	if r == _pelihahmo() or r == "pelaaja":
		muffs.visible = _wear_muffs

## Kädet joka ruutu: suuntaajan kämmenet käsipyörien ulkopinnalla (kämmen kohti heitintä, sormet kyynärvarren jatkeena),
## lataajan kämmenet kranaatin kyljillä (kyljet hahmon oikealla ja vasemmalla) ja johtajan kämmenet kiikarin kyljillä silmien
## edessä. Tavoitteet talteen (hand_goal: ranteen paikka ja sormien suunta maailmassa) testin rakomittausta varten.
var hand_goal := {}
var _ote_nyt := {}  # rooli + käsi -> kämmenen asento hahmon avaruudessa
var _ote_alku := {}  # sama otteen vaihtuessa (vain lataaja)


## Kämmen pintaa vasten: contact = kämmenen keskikohta pinnalla, into = kämmenestä pintaan. Sormet kyynärvarren jatkeena:
## suunta otetaan hahmon nykyisestä kyynärvarresta (kyynärpää -> ranne) pinnan tasoon projisoituna, joten ranne pysyy
## suorana (IK hakee asennon muutamassa ruudussa). fallback = alkuarvaus sormille.
## paino < 1: käsi on matkalla lepoasennosta (lepo, hahmon avaruudessa) otteeseen. kiintea: sormet aina fallback-suuntaan,
## kun kyynärvarren mukaan haettu suunta näkyisi nykimisenä.
func _hand(ch: Node3D, lr: String, contact: Vector3, into: Vector3, pole_side: float, fallback: Vector3, gap := PALM_GAP,
		paino := 1.0, lepo := Vector3.ZERO, kiintea := false) -> void:
	var inv := ch.global_basis.inverse()
	var f := ch.to_global(ch.bone_position("hand" + lr)) - ch.to_global(ch.bone_position("lowerarm" + lr))
	var key := String(ch.get_meta("rooli", ch.name)) + lr
	if kiintea or f.length() < 0.02 or not hand_goal.has(key):
		f = fallback - into * fallback.dot(into)
	f = f.normalized()
	# Kämmenen normaali kohtisuoraan kyynärvarteen nähden (ranne suora); kämmen kallistuu pinnalla sen verran.
	var n := into - f * into.dot(f)
	into = n.normalized() if n.length() > 0.3 else into
	var wrist := contact - f * PALM_FWD - into * gap
	var kohde := ch.to_local(wrist)
	if paino < 1.0:
		kohde = lepo.lerp(kohde, paino)
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde,
		ch.bone_position("upperarm" + lr) + Vector3(pole_side * 0.45, -0.45, 0.1))
	var asento := Pose.palm_on(inv * f, inv * into, lr == "_l")
	if _ote_alku.has(key):  # otteesta toiseen: myös kämmen kääntyy pehmeästi
		asento = (_ote_alku[key] as Basis).slerp(asento, paino)
	ch.set_ik_orient("arm" + lr, asento, 1.0 if _ote_alku.has(key) else paino)
	ch.set_open_hand(lr, paino)
	_ote_nyt[key] = asento
	hand_goal[key] = [wrist, f]


func _pose_hands() -> void:
	var asemaan: bool = _asema != null and _asema.kaynnissa()
	if asemaan:
		_asema.kadet()
	else:
		_miehisto_heittimella()
	var sj: Node3D = null if asemaan else _people.get("suuntaaja")
	if sj != null and sj.skeleton != null:
		# Suuntaaja on aina kumarassa suuntaimella: pää on vasemman käsivarren vieressä, ja läpimenokorjaus viskoisi kättä
		# ruudusta toiseen.
		sj.lapimenot = false
		var face := _heitin.global_basis * Vector3(-1, 0, 0)  # kiekkojen ulkopinta (heittimestä vasemmalle, suuntaajaa kohti)
		var nupit := _heitin.to_global(_heitin.get_meta("tahtain", Vector3.ZERO)) + face * 0.05  # suuntaimen kylki
		# Ranteiden suunnat ovat kiinteät heittimeen nähden: edellisen ruudun kädestä tai olkapäästä laskettu suunta heiluisi
		# tai kääntyisi ympäri, kun kohde on lähellä olkapäätä.
		var sormet := _heitin.global_basis * Vector3(0, 0.6, -0.8)
		if apu and _sight_view():  # rummut on käännetty: käsi polvelle, ettei se peitä suuntainta apusuuntaajalta
			var polvi: Vector3 = sj.bone_position("calf_l").lerp(sj.bone_position("thigh_l"), 0.15) + Vector3(0, 0.08, 0)
			_hand(sj, "_l", sj.to_global(polvi), Vector3.DOWN, -1.0, -sj.global_basis.z, PALM_GAP, 1.0, Vector3.ZERO, true)
		else:
			_hand(sj, "_l", nupit, -face, -1.0, sormet, PALM_GAP, 1.0, Vector3.ZERO, true)
		var pyora := _heitin.to_global(_heitin.get_meta("suuntaruuvi", Vector3.ZERO) + Vector3(0, 0.055, 0))  # sivupyörän päältä
		_hand(sj, "_r", pyora, Vector3.DOWN, 1.0, _heitin.global_basis * Vector3(0.9, 0, -0.44), PALM_GAP, 1.0, Vector3.ZERO, true)
	if not asemaan:
		_suojautuminen(get_process_delta_time())
		_ojenna_kranaatti(get_process_delta_time())
		_apusuuntaajan_kadet()
	var jo: Node3D = _people.get("johtaja")
	if asemaan:
		jo = null
	if jo != null and jo.has_meta("kiikari"):
		var bino: Node3D = jo.get_meta("kiikari")
		if _johtaja_polvillaan() or (_merkki != "" and phase != "ammunta"):
			_johtajan_merkki(jo, bino, get_process_delta_time())
			_kiikari_t = 0.0
			for lr: String in ["_l", "_r"]:
				_kiikari_lepo[lr] = jo.bone_position("hand" + lr)
			return
		_merkki_kulma = 0.0
		_kiikari_t += get_process_delta_time()
		var nosto := smoothstep(0.0, 0.5, _kiikari_t)  # kiikari ja kädet nousevat silmille samalla kun hän nousee seisomaan
		var at: Vector3 = (jo.bone_position("spine_03") + KIIKARI_RINNALLA).lerp(jo.bone_position("Head") + BINO_AT, nosto)
		bino.position = at
		for lr in ["_r", "_l"]:
			var sd := 1.0 if lr == "_r" else -1.0
			var out := jo.global_basis.x * sd
			_hand(jo, lr, jo.to_global(at) + out * 0.064, -out, sd, Vector3.UP, PALM_GAP, nosto, _kiikari_lepo.get(lr, Vector3.ZERO))


## Kranaatin matka laatikolta putken suulle: panostaja nostaa sen ja ojentaa, lataaja ottaa vastaan ja vie putken suulle.
## Ajat laukauksen latauksen alusta (s); lataaja päästää kranaatin hetkellä PAASTO.
const OJENNETTU := 0.8  # panostaja on kääntynyt ja kranaatti on lataajan ulottuvilla
const LATAAJA_KURKOTTAA := 0.35  # lataaja on noussut ja ojentaa kätensä valmiiksi
const PANOSTAJA_IRTI := 1.15
const RINNALLA := 1.4  # lataaja on vetänyt kranaatin rintaansa vasten, kyynärpäät koukussa
const PUNNERRUS := 1.47  # ja alkaa punnertaa sitä ylös
const SUULLA := 2.0  # kranaatti putken suun yläpuolella, kädet ojentuneet
const SUUSSA := 2.25  # pyrstö suun sisällä
const PAASTO := 2.8
## Raskas ladataan pudottamalla kranaatti heti putkeen, ja laukaus lähtee vasta, kun johtaja vetää laukaisunarusta. Laukauksen
## hetki latauksen alusta on sama kuin kevyellä (PAASTO + VALUU), joten sarjojen tahti ei muutu.
const PUDOTUS := 2.3
const POHJASSA := PUDOTUS + VALUU
const NARUN_VETO := 0.2  # TULTA-merkistä laukaukseen (s)
const LUOVUTUS := Vector3(0.68, 0.9, 0.4)  # kranaatin rungon keskikohta luovutuksessa: panostajan ja lataajan välissä
const SUUN_YLLA := 0.13  # kranaatti tuodaan suulle näin paljon ylempää: pyrstö mahtuu reunan yli
const PANOSTAJA_OJENTAA := 0.15  # panostajan suunta luovutuksessa (rotation.y, kohti lataajaa); laatikolla _paikat.ammusmies
const PANOSTAJAN_SELKA := -0.5  # kyykyssä selkä suorana (_kumarra)
const PANOSTAJAN_KURKOTUS := -0.15  # kumarrus laatikolle: suorana kädet eivät ylety kranaattiin
const PANOSTAJAN_ASKEL := Vector3(-0.03, 0, -0.18)  # panostaja astuu lataajaa kohti
const LATAAJA_SUULLA := 0.44  # lataaja on suulle vietäessä polvillaan näin paljon putken oikealla puolella (m)
const LATAAJA_LAUKAUKSESSA := 0.8  # laukauksessa kumartuneena tukeen nojaten: kypärä mahtuu putken viereen
const LATAAJA_EDESSA := -0.38  # ei tätä edemmäs (z heittimen avaruudessa): tuen oikea jalka on siinä
## Raskaan heittimen lataaja seisoo: paikka suulla ja laukauksessa (m putkesta oikealle), eturaja ja kumarrus polvillaan suun alla.
const RASKAS_LATAAJA := {"suulla": 0.31, "laukaus": 0.74, "edessa": -0.74, "kumarrus": 0.2}
const RASKAS_NOJA := {"suuntaaja": 0.1, "apusuuntaaja": 0.75}  # polvillaan: suuntain ja kammet ovat korkeammalla kuin kevyessä
## Kumarrus (rad), jolla kypärä jää laukauksessa selvästi suun alapuolelle myös matalimmalla putkella (suu 0,92 m).
const SUOJA_KUMARRUS := {"lataaja": 0.7, "johtaja": 0.65, "suuntaaja": 0.28, "apusuuntaaja": 0.28, "ammusmies": 0.28}
const LATAAJA_KUMARRUS_YLHAALLA := 0.5  # lataajalle riittää vähempi, kun putki on pystymmässä (suu 1,1 m)
const LATAAJA_SELKA_SUORANA := -0.6  # vastaanotossa pää pysyy kranaatin takana; suun yläpuolella saa olla ennen pudotusta
const APU_NOJA := -0.15  # apusuuntaaja nojaa jalalle
const TAHTAYS_S := 1.0  # tietokonesuuntaaja merkitsee rummut ja tähtää näin kauan ennen kuin heitin liikkuu
var _noja := {}  # rooli -> nykyinen kumarrus polvillaan
const POLVELLA := ["suuntaaja", "apusuuntaaja", "ammusmies"]  # lataajalla on oma polviasentonsa
const POLVI_NOJA := {"suuntaaja": 0.9, "apusuuntaaja": 1.3}  # polvillaan kumartuneena suuntaimelle ja kammelle (rad)
const OTTEEN_AIKA := 0.3  # s levosta otteeseen
var _ojennus_t := INF
var _ojennus_alku := Transform3D()  # kranaatin paikka laatikolla
var _ote_irti := false  # kranaatti päästetty valumaan
var _laukaus_t := INF  # s edellisestä laukauksesta
var _putkessa := false  # raskas: kranaatti on putken pohjalla ja odottaa laukaisua
var _veto_t := INF  # s siitä, kun johtaja alkoi vetää laukaisunarusta
var _naru: Node3D
var _narun_ote := 0.0  # 1 = naru on johtajan kädessä, 0 = maassa (kiikari tarvitsee kummankin käden)
var _narun_kireys := 0.0
var _suoja := 0.0  # 1 = miehistö on kumartunut suun alapuolelle
var _lataajan_kumarrus := 0.0
var _hartiat := 0.0  # raskaan lataajan hartioiden nosto (rad)
## Johtajan käsimerkki: "" = kiikari, "sivu" = LATAA, "ylos" = HUOMIO (kranaatti on suulla), "alas" = TULTA.
var _merkki := ""
var _johtajan_kumarrus := 0.0
var _merkki_kulma := 0.0  # oikea käsi hartian tasosta (rad, + ylös)
var _johtajan_polvi_t := -1.0  # s polvistumisesta; alle 0 = seisoo
var _kiikari_t := INF  # s siitä, kun johtaja alkoi nostaa kiikaria silmille
var _kiikari_lepo := {}  # johtajan ranteet hahmon avaruudessa kiikarin noston alkaessa
const KIIKARI_RINNALLA := Vector3(0, -0.05, -0.2)  # roikkuvan kiikarin paikka ylimmästä nikamasta
var _lataajan_asento := "polvi"  # "polvi" tai "kyykky" (siirtää jalkoja), raskaalla "seisoo" ja laukauksessa "polvi"
var _lataajan_asento_t := 0.0
var _lataajan_kadet := {}  # käsi -> "polvi", "kranaatti", "tuki" (vakauttaa heitintä) tai "jalka" (siirtää jalkoja)
var _lataajan_kadet_t := {}  # käsi -> s otteen vaihtumisesta
var _lataajan_lepo := {}  # ranteet hahmon avaruudessa otteen vaihtuessa
## rooli -> {"w": 0 = lepo, 1 = kädet kranaatissa, "kohta": kranaatin asento otteessa, "lepo": ranteet hahmon avaruudessa}
var _kranaattiotteet := {}


## Laatikolta seuraavaksi otettava kranaatti (viimeinen näkyvissä oleva).
func _seuraava_kranaatti() -> Transform3D:
	for i in range(_poydan_kranaatit.size() - 1, -1, -1):
		if _poydan_kranaatit[i].visible:
			return _poydan_kranaatit[i].global_transform
	return _poydan_kranaatit[0].global_transform


## Kranaatti putken suulla, pyrstö ylos metriä pudotuskohdan yläpuolella.
func _suulla(ylos: float) -> Transform3D:
	var d := _heitin.global_basis * _tube_dir()
	return Transform3D(Basis(_perp(d), d, _perp(d).cross(d)).orthonormalized(), _muzzle() + d * (ylos - _pyrsto))


## Kranaatti matkalla a:sta b:hen hahmon paikan r ympäri samaa tahtia kuin hän kääntyy, jolloin se pysyy hänen edessään
## eikä kulje kyljen tai selän takaa.
func _hahmon_edessa(r: String, a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	var xf := a.interpolate_with(b, k)
	var keski: Vector3 = (_people[r] as Node3D).position
	var pa := a * Vector3(0, 0.27 * _kr, 0) - keski  # rungon keskikohta
	var pb := b * Vector3(0, 0.27 * _kr, 0) - keski
	var ka := atan2(-pa.x, -pa.z)
	var kulma := ka + wrapf(atan2(-pb.x, -pb.z) - ka, -PI, PI) * k
	var sade := lerpf(Vector2(pa.x, pa.z).length(), Vector2(pb.x, pb.z).length(), k)
	xf.origin = keski + _yaw_dir(kulma) * sade + Vector3(0, lerpf(pa.y, pb.y, k), 0) - xf.basis.y * 0.27 * _kr
	return xf


## Kranaatin asento, jossa panostaja antaa sen lataajalle.
func _luovutuskohta() -> Transform3D:
	var d := (_heitin.global_basis * _tube_dir() + Vector3(0, 0.6, 0)).normalized()
	return Transform3D(Basis(_perp(d), d, _perp(d).cross(d)).orthonormalized(), _luovutus - d * 0.27 * _kr)


## Kranaatti lataajan rintaa vasten putken suuntaisena: siitä se punnerretaan suulle.
func _rinnalla() -> Transform3D:
	var ch: Node3D = _people.lataaja
	var d := (_heitin.global_basis * _tube_dir() + Vector3(0, 0.8, 0)).normalized()
	var keski := ch.to_global(ch.bone_position("spine_03")) - ch.global_basis.z.normalized() * (0.27 + 0.05 * _kr) + Vector3(0, -0.02, 0)
	return Transform3D(Basis(_perp(d), d, _perp(d).cross(d)).orthonormalized(), keski - d * 0.3 * _kr)


func _ojenna_kranaatti(delta: float) -> void:
	_ojennus_t += delta
	if _odottaa_lupaa() and not raskas:  # suulla, kunnes TULTA
		_ojennus_t = minf(_ojennus_t, SUUSSA + 0.05)
	var ilmassa := _held != null and is_instance_valid(_held) and not _ote_irti
	if ilmassa:
		var luovutus := _luovutuskohta()
		var n := smoothstep(0.0, OJENNETTU, _ojennus_t)
		var xf := _hahmon_edessa("ammusmies", _ojennus_alku, luovutus, n)
		if _ojennus_t > PANOSTAJA_IRTI:
			xf = luovutus.interpolate_with(_rinnalla(), smoothstep(PANOSTAJA_IRTI, RINNALLA, _ojennus_t))
			if _ojennus_t > PUNNERRUS:  # suoraan rinnalta ylös ja vasta sitten suun päälle
				var k := smoothstep(PUNNERRUS, SUULLA, _ojennus_t)
				var ylos := _suulla(SUUN_YLLA * _kr)
				var y := lerpf(xf.origin.y, ylos.origin.y, k)
				xf = xf.interpolate_with(ylos, k * k)
				xf.origin.y = y
		if _ojennus_t > SUULLA:
			xf = _suulla(SUUN_YLLA * _kr * (1.0 - smoothstep(SUULLA, SUUSSA, _ojennus_t)))
		_held.global_transform = xf
	_lataaja_toimii(delta, _held.global_transform if ilmassa else Transform3D(), ilmassa)
	# Panostaja: kädet seuraavassa kranaatissa, kunnes se ojennetaan.
	var ojentaa := ilmassa and _ojennus_t < PANOSTAJA_IRTI
	var pn: Node3D = _people.ammusmies
	# Hän kääntyy lataajaan päin kyykyssä: kukaan ei nouse seisomaan heittimellä.
	var ojennus := smoothstep(0.0, OJENNETTU, _ojennus_t) * (1.0 - smoothstep(PANOSTAJA_IRTI, SUULLA, _ojennus_t))
	pn.rotation.y = lerpf(_paikat.ammusmies[1], PANOSTAJA_OJENTAA, ojennus)
	pn.position = _paikat.ammusmies[0] + PANOSTAJAN_ASKEL * ojennus
	pn.play(_idle_anim("ammusmies"), 0.4)
	# Kumartuu kurottamaan laatikolle, ojentaessaan selkä suorana ja katse lataajassa; muuten kumartuu vain laukaukseen.
	var suoja := smoothstep(0.0, 1.0, _suoja)
	_kumarra(pn, lerpf(lerpf(PANOSTAJAN_KURKOTUS, PANOSTAJAN_SELKA, ojennus), SUOJA_KUMARRUS.ammusmies, suoja))
	var lat: Vector3 = _people.lataaja.position - pn.position
	var katse := clampf(wrapf(atan2(-lat.x, -lat.z) - pn.rotation.y, -PI, PI), -1.1, 1.1) * (1.0 - suoja)
	for luu: String in ["neck_01", "Head"]:
		pn.set_override(luu, Vector3.UP, katse * 0.5)
	_kranaattiote("ammusmies", ojentaa or _poydan_kranaatit.any(func(q: Node3D) -> bool: return q.visible),
		_held.global_transform if ojentaa else _seuraava_kranaatti(), INF if ojentaa else 5.0)


## Kämmenet kranaatin kyljillä. Ote syntyy ja irtoaa pehmeästi; irrotessa kranaattia ei seurata putkeen. nopeus = kuinka
## nopeasti ote siirtyy uuteen kohtaan (INF = kädet kulkevat kranaatin mukana). Palauttaa otteen painon.
func _kranaattiote(r: String, kiinni: bool, kohta: Transform3D, nopeus: float) -> float:
	var ch: Node3D = _people[r]
	if not _kranaattiotteet.has(r):
		if not kiinni:
			return 0.0
		_kranaattiotteet[r] = {"w": 0.0, "kohta": kohta, "lepo": {"_r": ch.bone_position("hand_r"), "_l": ch.bone_position("hand_l")}}
	var o: Dictionary = _kranaattiotteet[r]
	var delta := get_process_delta_time()
	if kiinni:
		o.kohta = kohta if nopeus == INF else (o.kohta as Transform3D).interpolate_with(kohta, 1.0 - exp(-nopeus * delta))
	o.w = move_toward(o.w, 1.0 if kiinni else 0.0, delta / OTTEEN_AIKA)
	if o.w == 0.0:
		ch.clear_ik()
		for lr: String in ["_r", "_l"]:
			ch.clear_grip(lr)
		_kranaattiotteet.erase(r)
		return 0.0
	_kammenet_kranaatilla(ch, o.kohta, 0.28 * _kr, smoothstep(0.0, 1.0, o.w), o.lepo)
	return o.w


## Kädet kranaatin kummallakin kyljellä sylinteriotteessa (ote.gd): sormet kiertyvät rungon ympärille. kohta = etäisyys
## pyrstöstä akselia pitkin (rungon paksuin kohta), paino = matka lepoasennosta (lepo) täyteen otteeseen.
const KRANAATTI_R := 0.041
const OTTEIDEN_PORRAS := 0.038  # oikea käsi näin paljon ylempänä ja vasen alempana, etteivät sormet mene ristiin
const OTTEIDEN_VALI := 0.075  # makaavalla kranaatilla kummankin käden etäisyys otekohdasta (m)
const KRANAATTI_OTE := {"oblique": 0.12, "sivuava": true}

func _kammenet_kranaatilla(ch: Node3D, xf: Transform3D, kohta: float, paino: float, lepo: Dictionary, kadet := ["_r", "_l"]) -> void:
	var axis := xf.basis.y.normalized()
	var mid := xf.origin + axis * kohta
	var right := ch.global_basis.x.normalized()
	# Laatikolla makaava kranaatti on hahmoon nähden poikittain: sivuilta otettava ote ei siihen käy (kämmenten suunta
	# häviäisi), joten kämmenet tulevat ylhäältä, kumpikin omalle puolelleen. Pystyyn käännettäessä ote vaihtuu liukuen.
	var poikittain := axis.dot(right)
	var vaaka := smoothstep(0.5, 0.85, absf(poikittain))
	right = (right - axis * right.dot(axis)).normalized()
	var inv := ch.global_transform.affine_inverse()
	for lr: String in kadet:
		var sd := 1.0 if lr == "_r" else -1.0
		var meta := "kranaattiote" + lr
		if not ch.has_meta(meta):
			ch.set_meta(meta, Ote.solve(ch, lr, KRANAATTI_R * _kr, KRANAATTI_OTE, Ote.fit(ch, lr, KRANAATTI_R * _kr, KRANAATTI_OTE)))
		var g: Dictionary = ch.get_meta(meta)
		if g.is_empty():
			continue
		var olka: Vector3 = ch.to_global(ch.bone_position("upperarm" + lr))
		var vali := lerpf(OTTEIDEN_PORRAS, OTTEIDEN_VALI * signf(poikittain), vaaka)
		var sisaan := (-right * sd).lerp(Vector3.DOWN, vaaka)
		var k := Ote.kasi(g, inv * (mid + axis * vali * sd), inv.basis * axis, inv.basis * sisaan, inv.basis * (mid - olka).normalized())
		var key := String(ch.get_meta("rooli", ch.name)) + lr
		var asento := k.basis
		if _ote_alku.has(key):  # otteesta toiseen: myös kämmen kääntyy pehmeästi
			asento = (_ote_alku[key] as Basis).slerp(asento, paino)
		var kohde: Vector3 = (lepo[lr] as Vector3).lerp(k.origin, paino)
		ch.set_grip(lr, Ote.osittain(ch, g.rots, paino))
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde,
			ch.bone_position("upperarm" + lr) + Vector3(sd * 0.45, -0.45, 0.1))
		ch.set_ik_orient("arm" + lr, asento, 1.0 if _ote_alku.has(key) else paino)
		_ote_nyt[key] = asento
		hand_goal[key] = [ch.to_global(kohde), (ch.global_basis * (asento * (g.f as Vector3))).normalized()]


## Hahmon paikka heittimellä: suuntaaja, apusuuntaaja ja lataaja kiertävät tuen jalkojen mukana.
func _paikka(r: String) -> Vector3:
	return (_paikat[r][0] as Vector3).rotated(Vector3.UP, _jalkojen_kulma())


func _jalkojen_kulma() -> float:
	return -(_jalat_s + _suunnastus - BASE_S) * MIL


func _miehisto_heittimella() -> void:
	for r: String in POLVELLA:  # korkea polviasento heittimen ympärillä
		_people[r].liiku(0.0, true)
	for r: String in ["suuntaaja", "apusuuntaaja"]:
		var ch: Node3D = _people[r]
		ch.position = _paikka(r)
		ch.rotation.y = _paikat[r][1] + _jalkojen_kulma()
	if _sight_view() and not apu:  # suuntaimelta katsottaessa apusuuntaaja näkyy vasemmalla eikä suuntaimen alla
		_people.apusuuntaaja.position = APU_VASEMMALLA.rotated(Vector3.UP, _jalkojen_kulma())


## Suuntaruuvin liikevara on JALKA_VARA piirua. Suuremmassa siirrossa apusuuntaaja ja lataaja nostavat tuen jalat ja
## kääntävät ne putken mukana uuteen suuntaan; suuntaaja viimeistelee ruuvilla.
func _siirra_jalkoja(delta: float) -> void:
	if not phase in ["kasky", "suuntaus"]:
		_jalat_siirtyy = false
		if absf(tube_s - _jalat_s) > JALKA_VARA:
			_jalat_s = tube_s
	else:
		# Suuntaaja käskee jalat jo kampea kääntäessään sen mukaan, mihin putki päätyy suoristettuna, ei kesken tasauksen.
		var kohde := _lay_to.x if _laying and _lay_t > 0.0 else suoristettu_s() if role == "suuntaaja" else tube_s
		if not _jalat_siirtyy and absf(kohde - _jalat_s) > JALKA_VARA:
			_jalat_siirtyy = true
			_say("suuntaaja", "Jalat %s!" % ("oikealle" if kohde > _jalat_s else "vasemmalle"), 2.0)
			Sfx.play("rattle", -12.0, 1.1)
		if _jalat_siirtyy and _jalkaote >= 1.0:
			_jalat_s = lerpf(_jalat_s, kohde, 1.0 - exp(-8.0 * delta))
			if absf(kohde - _jalat_s) < 6.0:
				_jalat_siirtyy = false
	_jalkaote = move_toward(_jalkaote, 1.0 if _jalat_siirtyy else 0.0, delta / 0.45)


## Tuen jalan kohta u (0 = nivel, 1 = maa); i = 0 vasen, 1 oikea.
func _jalan_kohta(i: int, u: float) -> Vector3:
	var j: Array = _heitin.get_meta("jalat")
	return _heitin.to_global((j[0] as Vector3).lerp(j[1 + i], u))


## Lataaja on kevyellä heittimellä koko ajan polvillaan, raskaalla hän seisoo ja polvistuu laukaukseen. Hän ottaa kranaatin panostajalta ja pitää sitä suulla molemmin käsin.
## HUOMIO (siihen asti molemmat kädet kranaatissa): vasen käsi laskeutuu kranaatilta tuelle. TULTA: oikea päästää kranaatin ja laskeutuu myös tuelle, ja hän
## vakauttaa heitintä laukauksen ajan kumartuneena suun alapuolelle, kasvot yhä heittimeen. Panostajaan päin hän kääntyy
## vasta seuraavaa kranaattia ottaessaan. Jalkoja siirrettäessä hän kyykistyy oikealle jalalle.
func _lataaja_toimii(delta: float, kranaatti: Transform3D, ilmassa: bool) -> void:
	var ch: Node3D = _people.lataaja
	var jalka := _jalkaote > 0.0 and not ilmassa
	var suoja := _lataaja_suojassa()
	if raskas:
		_lataaja_asentoon("kyykky" if jalka and _jalat_siirtyy else "polvi" if suoja else "seisoo", delta)
	else:
		_lataaja_asentoon("kyykky" if jalka and _jalat_siirtyy else "polvi", delta)
	var paikka := _paikka("lataaja")
	var suunta: float = _paikat.lataaja[1] + _jalkojen_kulma()
	var kumarrus := 0.0
	# Raskaalla hän seisoo vielä hetken kädet auki, kun kranaatti lähtee valumaan, ja painuu vasta sitten alas.
	var paasti := raskas and _ote_irti and _held != null and not suoja
	if paasti:
		kranaatti = _suulla(0.0)
	var heittimella := suoja or paasti or (ilmassa and _ojennus_t > PANOSTAJA_IRTI)
	if heittimella:
		var suu := _suulla(0.0) * Vector3(0, 0.27 * _kr, 0)
		var p := _heitin.to_local(suu)
		paikka = _heitin.to_global(Vector3(LATAAJA_LAUKAUKSESSA if suoja else LATAAJA_SUULLA, 0, maxf(p.z + 0.12, LATAAJA_EDESSA)))
		if raskas:
			paikka = _heitin.to_global(Vector3(RASKAS_LATAAJA.laukaus if suoja else RASKAS_LATAAJA.suulla, 0, maxf(p.z + 0.05, RASKAS_LATAAJA.edessa)))
		var kohti := _heitin.to_global(_heitin.get_meta("poikkiputki")) if suoja else suu
		suunta = atan2(ch.position.x - kohti.x, ch.position.z - kohti.z)
		kumarrus = lerpf(SUOJA_KUMARRUS.lataaja, LATAAJA_KUMARRUS_YLHAALLA, clampf(inverse_lerp(0.92, 1.1, _muzzle().y), 0.0, 1.0)) if suoja \
			else clampf((Vector2(paikka.x - suu.x, paikka.z - suu.z).length() - 0.5) * 2.0 - 0.45, -0.45, 0.3)  # selkä pystyssä, jotta pää ei ole käsivarsien tiellä
		if raskas:
			kumarrus = RASKAS_LATAAJA.kumarrus if suoja else 0.0
		if ilmassa and _ojennus_t < PUNNERRUS:  # kuorma rinnalla: hieman kyyryssä ennen ponnistusta
			kumarrus += 0.12
	elif ilmassa:  # panostajaan päin ottamaan kranaatti
		paikka = Vector3(_luovutus.x - 0.06, 0, _luovutus.z - (0.42 if raskas else 0.55))
		suunta = atan2(paikka.x - _luovutus.x, paikka.z - _luovutus.z)
		kumarrus = 0.1 if raskas else LATAAJA_SELKA_SUORANA
	var ero := wrapf(suunta - ch.rotation.y, -PI, PI)
	ch.rotation.y += ero * (1.0 - exp(-(18.0 if heittimella else 9.0) * delta))
	ch.rotation.x = 0.0
	var askel := 1.0 - exp(-7.0 * delta)
	ch.position.x = lerpf(ch.position.x, paikka.x, askel)
	ch.position.z = lerpf(ch.position.z, paikka.z, askel)
	ch.position.y = move_toward(ch.position.y, KNEEL_LIFT if _lataajan_asento == "polvi" else 0.0, delta * 0.15)
	_lataajan_kumarrus = lerpf(_lataajan_kumarrus, kumarrus, 1.0 - exp(-11.0 * delta))
	_kumarra(ch, _lataajan_kumarrus)
	if raskas:  # suulle kurkottaessa hartiat nousevat
		_hartiat = lerpf(_hartiat, 0.45 if heittimella and not suoja and _ojennus_t > PUNNERRUS else 0.0, 1.0 - exp(-9.0 * delta))
		ch.set_override("clavicle_r", Vector3.BACK, _hartiat)
		ch.set_override("clavicle_l", Vector3.BACK, -_hartiat)
	ch.lapimenot = false
	for lr: String in ["_l", "_r"]:
		_lataajan_kasi(ch, lr, _lataajan_ote(lr, ilmassa, jalka and _jalat_siirtyy), kranaatti, delta)


## Missä lataajan käsi lr on nyt. Tuella vasen on HUOMIO-komennosta, oikea vasta kranaatin päästöstä (TULTA).
func _lataajan_ote(lr: String, ilmassa: bool, jalka: bool) -> String:
	var ennen_huomiota := _tm.odotettu == "huomio" or _yhteis == 1
	if _lataaja_suojassa() and not ilmassa or lr == "_l" and ilmassa and _ojennus_t > SUUSSA and not ennen_huomiota and not raskas:
		return "tuki"
	if ilmassa and _ojennus_t > LATAAJA_KURKOTTAA:
		return "kranaatti"
	return "jalka" if jalka else "polvi"


## Lataajan yksi käsi otteessaan; ote vaihtuu pehmeästi edellisestä.
func _lataajan_kasi(ch: Node3D, lr: String, ote: String, kranaatti: Transform3D, delta: float) -> void:
	if ote != _lataajan_kadet.get(lr, ""):
		_lataajan_kadet[lr] = ote
		_lataajan_kadet_t[lr] = 0.0
		_lataajan_lepo[lr] = ch.bone_position("hand" + lr)
		ch.clear_grip(lr)
		if _ote_nyt.has("lataaja" + lr):
			_ote_alku["lataaja" + lr] = _ote_nyt["lataaja" + lr]
	_lataajan_kadet_t[lr] += delta
	if ote != "polvi":  # kämmenet lepäävät tarkoituksella reidellä: korjaus nostaisi ne ilmaan
		ch.lapimenot = true
	var paino := smoothstep(0.0, 0.28 if _lataaja_suojassa() else 0.45, _lataajan_kadet_t[lr])
	var sd := 1.0 if lr == "_r" else -1.0
	match ote:
		"kranaatti":  # ennen luovutusta kädet odottavat siinä, mihin panostaja kranaatin ojentaa
			_kammenet_kranaatilla(ch, kranaatti if _ojennus_t > OJENNETTU else _luovutuskohta(), Raskas.OTE if raskas else 0.29, paino, _lataajan_lepo, [lr])
		"tuki":
			if lr == "_l":  # poikkiputken oikea pää, kämmen päällä
				var putki: Vector3 = _heitin.get_meta("poikkiputki")
				_hand(ch, lr, _heitin.to_global(putki + Vector3(0.15, 0.024, 0) * _paksuus), Vector3.DOWN, sd, -ch.global_basis.z, PALM_GAP,
					paino, _lataajan_lepo[lr], true)
				ch.set_open_hand(lr, 0.5 * paino)
			else:
				_kasi_jalalla(ch, 1, lr, 0.4, paino, _lataajan_lepo[lr])
		"jalka":
			_kasi_jalalla(ch, 1, lr, JALKA_ETUKASI if lr == "_r" else JALKA_TAKAKASI, paino, _lataajan_lepo[lr])
		_ when raskas:  # seisoo: kädet alhaalla reisien vieressä
			var reisi: Vector3 = ch.bone_position("thigh" + lr)
			_hand(ch, lr, ch.to_global(reisi + Vector3(sd * 0.13, -0.12, -0.07)), ch.global_basis.x * -sd, sd, Vector3.DOWN, PALM_GAP, paino,
				_lataajan_lepo[lr], true)
			ch.set_open_hand(lr, 0.4 * paino)
		_:
			var etu := "_l" if ch.bone_position("calf_l").y > ch.bone_position("calf_r").y else "_r"
			var polvi: Vector3 = ch.to_global(ch.bone_position("calf" + etu))
			var lonkka: Vector3 = ch.to_global(ch.bone_position("thigh" + etu))
			var reisi := (polvi - lonkka).normalized()
			var p := polvi - reisi * (0.04 if lr == etu else 0.2) + ch.global_basis.x * 0.02 * sd + Vector3(0, 0.09, 0)
			_hand(ch, lr, p, Vector3.DOWN, sd, reisi, PALM_GAP, paino, _lataajan_lepo[lr], true)
			ch.set_open_hand(lr, 0.6 * paino)


func _lataaja_asentoon(a: String, delta: float) -> void:
	var ch: Node3D = _people.lataaja
	_lataajan_asento_t += delta
	if a != _lataajan_asento:
		_lataajan_asento = a
		_lataajan_asento_t = 0.0
		if a == "polvi":  # nopeasti alas ennen laukausta
			ch.play("Fixing_Kneeling", 0.4 if raskas else 0.25, 1.0)
			ch.anim.seek(_kneel_t)
		else:
			ch.play("Idle" if a == "seisoo" else "Crouch_Idle", 0.2 if raskas else 0.35)
	elif a == "polvi":  # vaihto etenee vain animaation kulkiessa: pidetään se silti polviasennon kohdassa
		if _lataajan_asento_t > (0.45 if raskas else 0.3):
			ch.play("Fixing_Kneeling", 0.0, 0.0)
		ch.anim.seek(_kneel_t)


## Selkä eteen kulman verran (rad), jaettuna selkärangan kolmelle nikamalle.
func _kumarra(ch: Node3D, kulma: float) -> void:
	for luu: String in ["spine_01", "spine_02", "spine_03"]:
		ch.set_override(luu, Vector3.RIGHT, -kulma / 3.0)


## Kranaatti on valumassa tai juuri lähtenyt: kukaan ei saa olla putken suun yläpuolella.
func suojassa() -> bool:
	if raskas:
		return _laukaus_t < 0.5 or _veto_t < NARUN_VETO + 0.1
	return _laukaus_t < 0.5 or (_ojennus_t > PAASTO - 0.05 and _ojennus_t < PAASTO + VALUU + 0.1)


## Lataaja pysyy raskaalla suun alapuolella siitä asti, kun on pudottanut kranaatin putkeen.
func _lataaja_suojassa() -> bool:
	return suojassa() or raskas and phase == "ammunta" and (_putkessa or _ote_irti and _held != null and _ojennus_t > PUDOTUS + 0.15)


## Johtajan käsimerkit videon mukaan: oikea käsi sivulla (lataa), ylhäällä (huomio) ja alas (tulta). Kiikari roikkuu
## sillä aikaa rinnalla.
func _johtajan_merkki(jo: Node3D, bino: Node3D, delta: float) -> void:
	bino.position = jo.bone_position("spine_03") + KIIKARI_RINNALLA
	var kohde: float = {"sivu": 0.05, "ylos": 1.35}.get(_merkki, -1.1)
	_merkki_kulma = lerpf(_merkki_kulma, kohde, 1.0 - exp(-(14.0 if _merkki == "alas" else 9.0) * delta))
	var oikea := jo.global_basis.x
	var eteen := -jo.global_basis.z
	var suunta := (oikea * cos(_merkki_kulma) + Vector3.UP * sin(_merkki_kulma) + eteen * 0.2).normalized()
	var kammen := (oikea * -sin(_merkki_kulma) + Vector3.UP * cos(_merkki_kulma)) * -1.0  # sivulla alaspäin
	_hand(jo, "_r", jo.to_global(jo.bone_position("upperarm_r")) + suunta * 0.58, kammen, 1.0, suunta, PALM_GAP, 1.0, Vector3.ZERO, true)
	jo.set_open_hand("_r", 0.8)
	if raskas:
		_narukasi(jo)
		return
	var reisi_a: Vector3 = jo.to_global(jo.bone_position("thigh_l"))
	var reisi := jo.to_global(jo.bone_position("calf_l")) - reisi_a
	var ulos := Vector3.UP if absf(reisi.normalized().y) < 0.7 else -oikea  # polvillaan reiden päällä, seistessä sivulla
	_hand(jo, "_l", reisi_a + reisi * (0.75 if ulos == Vector3.UP else 0.35) + ulos * 0.09, -ulos, -1.0, reisi.normalized(), PALM_GAP, 1.0,
		Vector3.ZERO, true)
	jo.set_open_hand("_l", 0.6)


## Koordinaattimenetelmässä tulenjohto tähystää, joten johtaja pysyy polvillaan. Suorasuuntauksessa hän tähystää itse
## seisaaltaan ja on polvillaan vain sarjan ajan: viimeisen laukauksen lähdettyä hän nousee katsomaan iskemiä.
func _johtaja_polvillaan() -> bool:
	return koord() or (phase == "ammunta" and (_series.size() < _rounds or suojassa()))


## Muu miehistö laukauksessa: johtaja on silloin polvillaan, ja kaikki kumartuvat suun alapuolelle.
func _suojautuminen(delta: float) -> void:
	_laukaus_t += delta
	_veto_t += delta
	if not phase in ["kasky", "ammunta"]:
		_merkki = ""
	# Muut painuvat alas jo, kun kranaatti on suulla. Komentoa odotettaessa ei: pitkään kumarassa suuntaajan pää työntyy
	# käsien väliin, ja kädet alkavat heittelehtiä.
	var alas := suojassa() or (_ojennus_t > SUUSSA and _ojennus_t < PAASTO and not _odottaa_lupaa()) \
		or raskas and _putkessa and phase == "ammunta" and not _odottaa_lupaa() or phase == "vasta"
	_suoja = move_toward(_suoja, 1.0 if alas else 0.0, delta / 0.4)
	for r: String in ["suuntaaja", "apusuuntaaja"]:
		var noja: float = APU_VASEMMALLA_NOJA if r == "apusuuntaaja" and _sight_view() and not apu else RASKAS_NOJA[r] if raskas else POLVI_NOJA[r]
		if r == "suuntaaja" and not raskas:  # matalalla putkella sivupyörä on alempana ja edempänä, pystyssä suuntain nousee lähelle olkapäätä
			noja += 0.5 * clampf((tube_e - 500.0) / 200.0, 0.0, 1.25) - 0.4 * clampf((480.0 - tube_e) / 200.0, 0.0, 1.2)
		_noja[r] = move_toward(_noja.get(r, 0.0), noja, 2.0 * delta)  # ei nykäystä asemaanajon päättyessä
		noja = _noja[r]
		_kumarra(_people[r], noja + smoothstep(0.0, 1.0, _suoja) * SUOJA_KUMARRUS[r])
	var jo: Node3D = _people.johtaja
	# Johtaja katsoo miehistöä selkä suorana, kunnes on antanut TULTA-merkin.
	var kumarrus: float = (NARUN_KUMARRUS if raskas else SUOJA_KUMARRUS.johtaja) if suojassa() else -0.35 if _johtajan_polvi_t >= 0.0 else 0.0
	_johtajan_kumarrus = lerpf(_johtajan_kumarrus, kumarrus, 1.0 - exp(-12.0 * delta))
	_kumarra(jo, _johtajan_kumarrus)
	if _johtaja_polvillaan():
		if _johtajan_polvi_t < 0.0:
			_johtajan_polvi_t = 0.0
			jo.play("Fixing_Kneeling", 0.4, 1.0)
		_johtajan_polvi_t += delta
		if _johtajan_polvi_t > 0.45:
			jo.play("Fixing_Kneeling", 0.0, 0.0)
		jo.anim.seek(_kneel_t)
	elif _johtajan_polvi_t >= 0.0:
		_johtajan_polvi_t = -1.0
		jo.play("Idle", 0.4)
	jo.position.y = move_toward(jo.position.y, KNEEL_LIFT if _johtajan_polvi_t >= 0.0 else 0.0, delta * 0.15)


const NARUN_KUMARRUS := -0.55  # johtaja nojaa vetäessään taakse
const NARUN_SUUNTA := -0.5  # johtajan suunta (rotation.y) laukaistessa: heittimen perään päin
const NARU_MAASSA := Vector3(0.34, 0.02, -0.3)  # kapulan paikka johtajan vieressä, kun hän tähystää


## Johtajan vasen käsi laukaisunarun kapulassa: levossa löysällä, HUOMIO-merkillä löysät pois, TULTA-merkillä nykäisy.
func _narukasi(jo: Node3D) -> void:
	var meta := "naruote"
	if not jo.has_meta(meta):
		jo.set_meta(meta, Ote.solve(jo, "_l", Laukaisunaru.KAPULA_R, KRANAATTI_OTE, Ote.fit(jo, "_l", Laukaisunaru.KAPULA_R, KRANAATTI_OTE)))
	var g: Dictionary = jo.get_meta(meta)
	if g.is_empty():
		return
	var olka: Vector3 = jo.bone_position("upperarm_l")
	var inv := jo.global_transform.affine_inverse()
	var peraan := (inv * _laukaisin() - olka).normalized()
	var lepo := olka + Vector3(0.06, -0.3, -0.34)
	var kirea := olka + peraan * 0.42 + Vector3(0, -0.04, 0)
	var vedetty := olka - peraan * 0.1 + Vector3(-0.1, -0.24, 0)
	var veto := smoothstep(0.0, NARUN_VETO, _veto_t) * (1.0 - smoothstep(0.55, 1.0, _veto_t))
	var kohde := lepo.lerp(kirea, _narun_kireys).lerp(vedetty, veto)
	var k := Ote.kasi(g, kohde, Vector3.UP, Vector3.RIGHT, peraan)
	jo.set_grip("_l", g.rots)
	jo.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", k.origin, olka + Vector3(-0.35, -0.5, 0.35))
	jo.set_ik_orient("arm_l", k.basis, 1.0)
	_narun_paa = jo.to_global(kohde)


var _narun_paa := Vector3.ZERO  # kapulan paikka kädessä


func _laukaisin() -> Vector3:
	return _tube.to_global(Laukaisunaru.LAUKAISIN)


## Laukaisunaru johtajan käden ja putken perän välissä. Piilossa kevyellä ja asemaanajossa.
func _paivita_naru(delta: float) -> void:
	var nakyy: bool = raskas and _ajossa.is_empty() and _tube.visible and not (_asema != null and _asema.kaynnissa())
	if _naru == null:
		if not nakyy:
			return
		_naru = Laukaisunaru.new()
		_stage.add_child(_naru)
	_naru.visible = nakyy
	if not nakyy:
		return
	var jo: Node3D = _people.johtaja
	var polvella := _johtajan_polvi_t >= 0.0
	if not polvella:
		jo.clear_grip("_l")
	jo.rotation.y = lerp_angle(jo.rotation.y, NARUN_SUUNTA if polvella else float(_paikat.johtaja[1]), 1.0 - exp(-6.0 * delta))
	_narun_ote = move_toward(_narun_ote, 1.0 if polvella else 0.0, delta / 0.4)
	var kirealla := 1.0 if _veto_t < 0.5 else 0.75 if _merkki == "ylos" else 0.0
	_narun_kireys = move_toward(_narun_kireys, kirealla, delta / (0.12 if _veto_t < 0.5 else 0.45))
	var maassa: Vector3 = _paikat.johtaja[0] + NARU_MAASSA
	var paa := maassa.lerp(_narun_paa, smoothstep(0.0, 1.0, _narun_ote)) if _narun_paa != Vector3.ZERO else maassa
	_naru.aseta(_laukaisin(), paa, _narun_kireys * _narun_ote, _heitin.global_position, 0.0, Vector3.UP.lerp(Vector3(0.8, 0, 0.6), 1.0 - _narun_ote))


const JALKA_ETUKASI := 0.36  # käsien kohdat tuen jalalla (_jalan_kohta u)
const JALKA_TAKAKASI := 0.08


## Käsi lr tuen jalan i ulkokyljellä kohdassa u.
func _kasi_jalalla(ch: Node3D, i: int, lr: String, u: float, paino := 1.0, lepo := Vector3.ZERO) -> void:
	var ulos := _heitin.global_basis.x * (1.0 if i == 1 else -1.0)
	_hand(ch, lr, _jalan_kohta(i, u) + ulos * 0.02, -ulos, 1.0 if lr == "_r" else -1.0, -ch.global_basis.z, PALM_GAP, paino, lepo)
	ch.set_open_hand(lr, 0.5 * paino)


## Apusuuntaaja pitää tuen vasemmasta jalasta molemmin käsin (suuntaimen näkölinjan alapuolelta), siirtää sitä lataajan
## kanssa.
func _apusuuntaajan_kadet() -> void:
	var ap: Node3D = _people.apusuuntaaja
	ap.rotation.x = APU_NOJA
	ap.lapimenot = false  # korjaus siirtäisi käden polven ohi irti jalasta
	if _sight_view() and not apu:  # suuntaimelta katsottaessa hän on sivummalla: kädet etupolvella
		var polvi: Vector3 = ap.bone_position("calf_l")
		var reisi: Vector3 = ap.bone_position("thigh_l")
		_hand(ap, "_l", ap.to_global(polvi.lerp(reisi, 0.12) + Vector3(-0.03, 0.075, 0)), Vector3.DOWN, -1.0, -ap.global_basis.z)
		_hand(ap, "_r", ap.to_global(polvi.lerp(reisi, 0.3) + Vector3(0.05, 0.085, 0)), Vector3.DOWN, 1.0, -ap.global_basis.z)
		return
	_kasi_jalalla(ap, 0, "_l", JALKA_ETUKASI)
	# Oikea käsi sivukuplan kammella, päältä.
	var kampi := _heitin.to_global(_heitin.get_meta("sivuruuvi") + Vector3(-0.03, 0.03, 0))
	_hand(ap, "_r", kampi, Vector3.DOWN, 1.0, -ap.global_basis.z)


## Kämmenen keskikohta ranteen edessä ja kämmenen pinta luun yläpuolella (avoin käsi kosketuksessa).
const PALM_FWD := 0.06
const PALM_GAP := 0.024
const BINO_AT := Vector3(0, 0.045, -0.15)  # kiikarin keskikohta pääluusta (silmien edessä)


func _give_binoculars() -> void:
	var jo: Node3D = _people.get("johtaja")
	if jo == null or jo.has_meta("kiikari"):
		return
	var bino := _tee_kiikari()
	jo.add_child(bino)
	jo.set_meta("kiikari", bino)


func _tee_kiikari() -> Node3D:
	var bino := Node3D.new()
	for sx in [-0.035, 0.035]:
		var tube := B.mesh(bino, B.cyl(0.024, 0.028, 0.12, 12), Vector3(sx, 0, 0), Color(0.1, 0.1, 0.09))
		tube.rotation.x = PI / 2.0
		var lens := B.mesh(bino, B.cyl(0.02, 0.02, 0.004, 12), Vector3(sx, 0, -0.061), Color(0.35, 0.5, 0.55))
		lens.rotation.x = PI / 2.0
	B.mesh(bino, B.boxm(Vector3(0.05, 0.03, 0.05)), Vector3(0, 0.005, 0.01), Color(0.14, 0.14, 0.12))
	return bino


# --- Kulku ---------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 2.2)
	_note_t -= delta
	for i in range(_bubbles.size() - 1, -1, -1):
		_bubbles[i][2] -= delta
		if _bubbles[i][2] <= 0.0:
			_bubbles.remove_at(i)
	var qi := 0
	while qi < _seq.size():
		_seq[qi][0] -= delta
		if _seq[qi][0] <= 0.0:
			var f: Callable = _seq[qi][1]
			_seq.remove_at(qi)
			f.call()
			if _done:
				return
		else:
			qi += 1
	_step_world(delta)
	_tm.askel(delta)
	_vasta.askel()
	_step_palot(delta)
	_step_renkaat(delta)
	if not auto and not _done:
		_read_input(delta)
	_vaista_nakolinja()
	if _done:
		return
	_kaanna_mittari(delta)
	_siirra_jalkoja(delta)
	_apply_heitin()
	_pose_hands()
	_paivita_naru(delta)
	_update_cam(delta)
	_update_hint()
	_view.queue_redraw()


## Maali, jota laukaukset ja viiveelliset efektit (palon leviäminen) koskevat: viimeisen tulitehtävän jälkeen target_i on
## jo listan ohi, mutta myöhässä laskeutuva kranaatti tai leviävä palo kuuluu yhä viimeiseen maaliin.
func _maali_i() -> int:
	return mini(target_i, TARGETS.size() - 1)


func _after(t: float, f: Callable) -> void:
	_seq.append([t, f])


## Diagnostiikkatuloste vain testiajoissa (B.diag: peli käynnistetty omilla argumenteilla, esim. --lapipeli):
## pelaajalle konsoli pysyy hiljaisena.
## Latausajan mittaus (diagnostiikka): aika edellisestä kutsusta.
var _aika_us := 0


func _aika(vaihe: String) -> void:
	var nyt := Time.get_ticks_usec()
	if _aika_us > 0:
		_diag("LATAUS %-18s %6.1f ms" % [vaihe, (nyt - _aika_us) / 1000.0])
	_aika_us = nyt


func _diag(teksti: String) -> void:
	if B.diag():
		print(teksti)


## Vain heittimenjohtajan komento-osat (tulikomentoja, panos, perussuunta, sivu, koro, komento) ja jokaisen kranaatin
## LATAA, HUOMIO ja TULTA, harjoituksen johtajan käskyt asemaan ja kuulon suojaamisesta sekä pelaajalle tulevat ilmoitukset (_ilmoita_aaneen)
## kuuluvat ääneen (komennot.gd); muut repliikit ovat vain puhekuplia.
const PUHEVAIHEET := ["havainto_info", "kasky", "suuntaus", "ammunta", "havainto"]


func _speak(r: String, text: String) -> void:
	if text in [Komennot.ASEMAAN, Komennot.SUOJATKAA]:
		var aani := Komennot.osat_puhujalta([Komennot.avain(text)], "valvoja/")
		if aani.is_empty():
			_diag("PUHE puuttuu %s: %s" % [r, text])
		elif not auto:
			Sfx.sano(aani)
		return
	if r != "johtaja" or not (phase in PUHEVAIHEET) or not Komennot.komento_osa(text):
		return
	var osat := Komennot.osat(text)
	if osat.is_empty():
		_diag("PUHE puuttuu %s: %s" % [r, text])
	elif not auto:
		Sfx.sano(osat)


## Ilmoitus pelaajalle äänitteinä: ampuma-arvot heittimenjohtajalle, koordinaatit ja korjaukset laskijalle.
func _ilmoita_aaneen(osat: Array, teksti: String) -> void:
	if osat.is_empty():
		_diag("PUHE puuttuu ilmoitus: %s" % teksti)
	elif not auto:
		Sfx.sano(osat, true)


## Tulenjohdon tulikomento laskijalle, kun taso aukeaa: TULIKOMENTOJA, maalin koordinaatit tai korjaus (ei kumpaakaan,
## jos arvot eivät muutu) ja ampumiskomento.
func tj_puhuu() -> void:
	if not _on_korjaus:
		Sfx.play("sot_radio", -8.0)
	_ilmoita_aaneen(Komennot.tulenjohto(Komennot.korjaus(_korjaus) if _on_korjaus else Komennot.koordinaatti(koord_teksti(_tahystys)),
		ampumiskomento(val_n)), korjaus_teksti() if _on_korjaus else koord_teksti(_tahystys))


func _exit_tree() -> void:
	Sfx.vaienna()


func _say(r: String, text: String, t := 3.2) -> void:
	_speak(r, text)
	for b in _bubbles:
		if b[0] == r:
			_bubbles.erase(b)
			break
	_bubbles.append([r, text, t])
	if _bubbles.size() > 3:
		_bubbles.remove_at(0)
	var ch: Node3D = _people.get(r)
	if ch != null and r in ["johtaja", "valvoja"] and not ch.has_meta("kiikari"):
		ch.play("Idle_Talking", 0.2)


func _narrate(text: String, t := 4.0) -> void:
	if text == "":
		_note_t = 0.0
		return
	if text != _note:
		_note_rivi = 0
	_note = text
	_note_t = t


## Palautetta (iskemät, tulosruutu, rike) ja iskun katselua ei ohita napautus, joka oli tarkoitettu edelliseen vaiheeseen
## (TULTA, VALMIS): Enteriä pidetään pohjassa, ja painallus alkaa vasta tässä vaiheessa.
const OHITUS_PITO := 0.8  # s
var _pito := -1.0  # s painalluksen alusta, alle 0 = ei painettu tässä vaiheessa


func pitovaihe() -> bool:
	return phase in ["cutscene", "tulos", "rike"] or phase == "ammunta" and isku() and not _tm.hj() and not _tm.odottaa() \
		or lento_ohitettavissa()


## Kaikki sarjan kranaatit ovat lähteneet ja ensimmäinen on vielä matkalla.
func lento_ohitettavissa() -> bool:
	return phase == "ammunta" and not _tm.odottaa() and not _maalissa_nahty and not _flying.is_empty() \
		and _series.size() >= _sarjan_iskemat() and _flying.all(func(fl: Array) -> bool: return fl[4] - fl[3] > ISKEMAAN)


## Kelaa lentoa niin, että ensimmäinen kranaatti on kohteessa; iskemien välit säilyvät. Esteessä vihollinen etenee saman ajan.
func ohita_lento() -> void:
	if not lento_ohitettavissa():
		return
	var hyppy := INF
	for fl: Array in _flying:
		hyppy = minf(hyppy, fl[4] - fl[3] - ISKEMAAN)
	for fl: Array in _flying:
		fl[3] += hyppy
	if sulku():
		_sulku.kelaa(hyppy)


func _enter_pidetty(delta: float) -> bool:
	if Input.is_action_just_pressed("interact"):
		_pito = 0.0
	elif not Input.is_action_pressed("interact"):
		_pito = -1.0
	elif _pito >= 0.0:
		_pito += delta
	if _pito < OHITUS_PITO:
		return false
	_pito = -1.0
	return true


func _read_input(delta: float) -> void:
	var esc := Input.is_key_pressed(KEY_ESCAPE)
	var esc_new := esc and not _esc_prev
	_esc_prev = esc
	if esc_new and esc_tauko:
		tauko.emit()
		return
	if esc_new:
		_finish(true)
		return
	if phase == "cutscene":
		if _enter_pidetty(delta):
			skip_cutscene()
		return
	# Kiikari (koordinaattimenetelmässä tulenjohdon näkymä) on johtajan ja laskijan käytettävissä koko tulitehtävän
	# ajan: komennon aikana, ammuttaessa ja iskemiä katsottaessa. Ennen nappi ei tehnyt mitään juuri silloin, kun
	# kranaatti lensi — vaikka ohjerivi lupasi kiikarin. Kiikarinäkymä korvaa kranaatin seurantakameran.
	_kiikari_hold = Input.is_action_pressed("jump") and role == "johtaja" and phase in [
		"havainto_info", "kasky", "ammunta", "cutscene", "havainto"]
	if _kiikari_hold:
		_kiikari_sivu = clampf(_kiikari_sivu + Input.get_axis("left", "right") * KIIKARI_NOPEUS
			* (4.0 if Input.is_action_pressed("sprint") else 1.0) * delta, -KIIKARI_RAJA, KIIKARI_RAJA)
		if Input.is_action_just_pressed("hint") and vaikea():
			_vihje = not _vihje
			Sfx.play("sot_naksu", -12.0)
		if Input.is_action_just_pressed("fingers") and not koord():  # tulenjohdon näkymässä ei ole sormia
			_mittatapa = seuraava_mittatapa()
			Sfx.play("sot_naksu", -12.0)
	else:
		_vihje = false
	if Input.is_action_just_pressed("takaisin") and voi_palata():
		palaa()
		return
	if kirjanappi_kaytossa():
		if Input.is_action_just_pressed("poytakirja"):
			vaihda_kirja()
		if _kirja_nakyvissa:  # avoin pöytäkirja: Enter sulkee, muu ohjaus odottaa
			if Input.is_action_just_pressed("interact"):
				vaihda_kirja()
			return
	match phase:
		"pystytys", "havainto_info":
			if not _kiikari_hold:
				for a: String in ["forward", "back"]:
					if Input.is_action_just_pressed(a):
						vierita_kerrontaa(1 if a == "back" else -1)
			if Input.is_action_just_pressed("interact"):
				advance()
		"tulos", "rike":
			if _enter_pidetty(delta):
				advance()
		# Valinnat ovat vierekkäin ruudulla, joten niitä selataan ←/→ ja vahvistetaan Enterillä.
		"taso":
			_siirra_valinta(TASOT.size())
			if Input.is_action_just_pressed("interact"):
				valitse_taso(TASOT[_sel])
		"menetelma":
			_siirra_valinta(MENETELMAT.size())
			if Input.is_action_just_pressed("interact"):
				valitse_menetelma(MENETELMAT[_sel])
		"suunnittelu":
			_suunnittelu.syote(delta)
		"rooli":
			_siirra_valinta(_roolit().size())
			if Input.is_action_just_pressed("interact"):
				choose(_roolit()[_sel])
		"kasky":
			if role == "johtaja":
				_kirja_input(delta)
			elif not apu:
				_turn_dials(delta)  # suuntaaja: rummut käyvät jo käskyn kuuluessa
				if Input.is_action_just_pressed("interact"):
					kuittaa()
		"ammunta":
			if _tm.odottaa():
				if Input.is_action_just_pressed("interact"):
					_tm.paina()
			elif _enter_pidetty(delta):
				if isku() and not _tm.hj():
					ohita_isku()
				else:
					ohita_lento()
		"suuntaus":
			if role == "suuntaaja":
				# Ilman Shiftiä tarkka liike, Shift rullaa nopeasti.
				var fine := 2.0 if Input.is_action_pressed("sprint") else 0.2
				if apu:  # korkokampi ↑↓ ja sivukampi ←→
					var el := Input.get_axis("back", "forward") * 30.0 * fine * delta
					var cl := Input.get_axis("left", "right") * 6.0 * fine * delta
					turn_screws(0.0, el, cl)
				elif _lay_step == 0:
					_turn_dials(delta)
				elif _lay_step == 1:
					# → kääntää putkea ja kollimaattorin viivaa oikealle.
					turn_screws(Input.get_axis("left", "right") * 34.0 * fine * delta, 0.0, 0.0)
				if Input.is_action_just_pressed("interact"):
					lay_confirm()


## Vierekkäisten valintakorttien selaus ←/→.
## Voiko edelliseen valintaan tai vaiheeseen palata: alkuvalinnat (roolin valintaan vielä ennen ensimmäistä komentoa),
## laskijan tason vaiheet, johtajan pöytäkirjan solut ja suuntaajan ruuvivaiheet. Annettua komentoa ei voi perua.
func voi_palata() -> bool:
	match phase:
		"menetelma", "rooli", "suunnittelu":
			return true
		"pystytys", "havainto_info":
			return alone and target_i == 0 and _shots == 0
		"kasky":
			if not kirja_auki():
				return false
			if _kirja_nakyvissa:
				return true
			if not laskija:
				return _kentta > 0
			match _taso_vaihe:
				SAA:
					return _saa_ohje or _saa_kentta > 0
				NEULA:
					return _on_korjaus or _saa_laskettu
			return _taso_vaihe == MITTARI
		"suuntaus":
			return role == "suuntaaja" and not apu and _lay_step == 1 and not _rummut_oikein()  # tasauksen aikana odotetaan apusuuntaajaa
	return false


func palaa() -> void:
	Sfx.play("sot_naksu", -8.0, 0.8)
	match phase:
		"menetelma":
			phase = "taso"
			_sel = TASOT.find(taso)
		"rooli":
			phase = "menetelma"
			_sel = MENETELMAT.find(menetelma)
		"suunnittelu":
			_suunnittelu.palaa()
		"pystytys", "havainto_info":  # ryhmä on jo asemassa: uusi harjoitus, joka alkaa roolin valinnasta (main.gd)
			_done = true
			finished.emit({"quit": true, "palaa": {"taso": taso, "menetelma": menetelma, "rooli": _oma(), "paikat": _suunnittelu.paikat}})
			queue_free()
		"kasky":
			if _kirja_nakyvissa:
				vaihda_kirja()
			elif not laskija:
				_kentta -= 1
			elif _taso_vaihe == SAA:
				if _saa_ohje:
					_saa_ohje = false
				else:
					_saa_kentta -= 1
					_saa_virhe = []
			elif _taso_vaihe == MITTARI:
				_taso_vaihe = NEULA
			else:
				_taso_vaihe = YMPYRA if _on_korjaus else SAA
		"suuntaus":
			_lay_step -= 1
			_narrate(_step_text(), 6.0)


## Harjoitus suoraan roolin valintaan aiemmilla valinnoilla (palaa).
func aloita_roolista(v: Dictionary) -> void:
	taso = v.taso
	_aseta_ase(taso == "raskas")
	menetelma = v.menetelma
	_suunnittelu.paikat = v.get("paikat", _suunnittelu.paikat)
	phase = "rooli"
	_sel = maxi(0, _roolit().find(v.rooli))
	_bubbles.clear()
	_set_cam("wide")


func _siirra_valinta(n: int) -> void:
	if Input.is_action_just_pressed("left"):
		_sel = (_sel + n - 1) % n
	if Input.is_action_just_pressed("right"):
		_sel = (_sel + 1) % n


## Suuntaimen asteikko: satojen osa (esim. 31) ja loppuosa (00–99) ovat omat nuppinsa; loppuosan ylitys ei vaihda satoja.
func _set_dial_s(v: float) -> void:
	var hundreds := floorf(clampf(v, 2500.0, 3499.0) / 100.0)
	var tail := fposmod(v, 100.0)
	dial_s = clampf(hundreds * 100.0 + tail, 2500.0, 3499.0)


func _unhandled_key_input(ev: InputEvent) -> void:
	if auto or _done or not (ev is InputEventKey) or not ev.pressed:
		return
	var k: int = (ev as InputEventKey).keycode
	if (ev as InputEventKey).echo:
		return
## E pystytyksessä, havainnossa ja lopussa.
func advance() -> void:
	match phase:
		"suunnittelu":
			_suunnittelu.vahvista()
		"pystytys":
			_pystytys_valmis()  # asemaanajon ohitus
		"havainto_info":
			_begin_command()
		"tulos", "rike":
			_finish(false)


## Vänrikki komentaa suojaimet päähän ensimmäisen maalin alussa (kovapanosammunta alkaa); pelaaja ei pue niitä itse.
func muffs_on() -> void:
	if _wear_muffs:
		return
	_wear_muffs = true
	for r in [_pelihahmo(), "pelaaja"]:
		if _earmuffs.has(r) and is_instance_valid(_earmuffs[r]):
			_earmuffs[r].visible = _wear_muffs


var _asema: Node  # asemaanajo pystytysvaiheessa (asemaanajo.gd)


## Menetelmä valitaan ennen roolia: suorasuuntaus (johtaja tähystää kiikarilla) tai koordinaattimenetelmä (tulenjohto
## ilmoittaa paikkansa ja maalin koordinaatit, laskija laskee ampuma-arvot tasolla; laskija on silloin valittavissa).
## Koordinaattimenetelmässä laskijan arvoilla ampuu joukkue, kolme heitinryhmää.
## Koordinaattimenetelmässä tulimuoto (TULIMUODOT) arvotaan tulitehtävän alussa.
var menetelma := "suora"  # "suora" tai "koord"
const MENETELMAT := ["suora", "koord"]
var _sulku := Sulku.new(self)
var _suunnittelu := Suunnittelu.new(self)  # raskaan komppanian tuliasemat
var _vasta := Vastatykisto.new(self)  # vihollisen vastatuli ja vaihtoasema (raskas komppania)
var _tm := Tulimuodot.new(self)  # heittimenjohtajan merkit ja tulimuodot (pelaaja johtajana)


## Koordinaattimenetelmä: tulenjohto, laskija ja kolme heitinryhmää käytössä.
func koord() -> bool:
	return menetelma == "koord"


## Sulkuammunta: maali juoksee kohti heitintä ja TJ korjaa tulta ennakolla (sulku.gd).
func sulku() -> bool:
	return _sulku_tehtava


## Maalin paikka nyt (x = sivu, y = etäisyys): sulussa juoksevan ryhmän keskikohta.
func _maali_sr() -> Vector2:
	if sulku():
		return _sulku.paikka(_sulku.kello)
	return Vector2(TARGETS[_maali_i()].s, TARGETS[_maali_i()].r)


## Piste, johon tuli johdetaan: sulussa ryhmän ennakkopiste, muuten maali.
func _tahtays_sr() -> Vector2:
	return _sulku.sulku_sr() if sulku() else _maali_sr()


## Panos, jolla matka r on kantama-alueella (NPC-laskija): sulussa ryhmä juoksee panoksen 1 alueen ali.
func _panos_matkalle(r: float) -> int:
	if sulku():
		return 1 if r >= range_of(E_MIN, 1) + 5.0 else 0
	return int(TARGETS[target_i].p)


## Vaikeustaso valitaan ennen menetelmää. Tutustumistasolla ovat pelin helpotukset mukana: pöytäkirjan metriset
## korjaukset, iskemien näyttö välinäytöksessä, suuntauksen tarkkuusprosentti ja vaiheiden neuvot. Vaikealla ne ovat
## pois — iskemät nähdään vain kiikarista (koordinaattimenetelmässä TJ:n ilmoituksesta), suuntauksen symmetria
## arvioidaan silmällä kollimaattorikuvasta, ja suuntaus ja tasaus toistetaan, kunnes heitin on suunnattu.
## Vaikeassa valitaan samalla heitin: "vaikea" on kevyt (81 mm) ja "raskas" perässä vedettävä raskas (120 mm). Säännöt ovat samat.
var taso := "tutustuminen"  # TASOT
const TASOT := ["tutustuminen", "vaikea", "raskas"]


func maalialue_piilossa() -> bool:
	return bool(Settings.get_v("ei_maalialuetta"))


func vaikea() -> bool:
	return taso != "tutustuminen"


## Avain tasokohtaisiin lukuihin (sulku.gd, tulimuodot.gd): raskaalla samat kuin muutenkin vaikealla.
func vaikeusluokka() -> String:
	return "vaikea" if vaikea() else "tutustuminen"


func _heittimen_nimi() -> String:
	return "120 KRH 92" if raskas else "81 KRH 71"


## Heitin vaihtuu vaikeustason mukana: mitat, miehistön paikat ja kantamat, sitten heitin ja kranaatit rakennetaan uudelleen.
## Kiinnityspiste mitataan suuntaajan silmästä, joten laatta ja apukeppi siirtyvät myös.
func _aseta_ase(iso: bool) -> void:
	if raskas == iso:
		return
	raskas = iso
	_vaihda_maailma(iso)
	_kantamat = Raskas.KANTAMAT if iso else PANOS_K
	_nivel = Raskas.NIVEL if iso else PIVOT
	_putki_l = Raskas.PUTKI_L if iso else TUBE_L
	_putki_r = Raskas.PUTKI_R if iso else TUBE_R
	_putken_pohja = Raskas.PUTKEN_POHJA if iso else PUTKEN_POHJA
	_kaulus = Raskas.KAULUS if iso else COLLAR_AT
	_jalkanivel = Raskas.JALKANIVEL if iso else HUB
	_jalkapaikat = Raskas.JALAT if iso else FEET
	_paksuus = Raskas.PAKSUUS if iso else 1.0
	_laatta_y = Raskas.LAATTA_Y if iso else LAATTA_Y
	_kr = Raskas.KRANAATTI if iso else 1.0
	_pyrsto = Raskas.PITO if iso else HELD_IN
	_tahtayssilma = Raskas.TAHTAYSSILMA if iso else TAHTAYSSILMA
	_apu_silma = Raskas.APU_SILMA if iso else APU_SILMA
	_apu_katse = Raskas.APU_KATSE if iso else APU_KATSE
	_luovutus = Raskas.LUOVUTUS if iso else LUOVUTUS
	_paikat = SPOTS.merged(Raskas.PAIKAT, true) if iso else SPOTS
	_heitin.queue_free()
	(_parts["laatta"] as Node3D).queue_free()
	_ammuspoyta.queue_free()
	_poydan_kranaatit.clear()
	_built_key = ""
	_build_heitin()
	_build_laatta()
	_rakenna_ammuspoyta()
	for r: String in _paikat:
		if _people.has(r):
			(_people[r] as Node3D).position = _paikat[r][0]
			(_people[r] as Node3D).rotation.y = _paikat[r][1]
	if _people.has("lataaja"):
		_kneel.call_deferred(_people.lataaja)
	if _komppania != null:  # metsä vaihtui, joten asemat pystytetään ja raivataan uudestaan (_pystyta_komppania)
		_komppania.queue_free()
		_komppania = null


var _komppania: Node3D  # raskaalla muut kahdeksan heitintä asemissaan


## Komppanian muut heittimet asemiinsa: kerran, kun paikat on päätetty (roolin valinnassa).
func _pystyta_komppania() -> void:
	if not raskas or _komppania != null:
		return
	_komppania = Komppania.new()
	_stage.add_child(_komppania)
	_komppania.rakenna(self, _suunnittelu.paikat)


func _roolit() -> Array:
	return ["johtaja", "suuntaaja", "apusuuntaaja", "laskija"] if koord() else ["johtaja", "suuntaaja", "apusuuntaaja"]  # koord: laskija korjaa tulen


func valitse_taso(v: String) -> void:
	if phase != "taso":
		return
	taso = v
	_aseta_ase(v == "raskas")
	phase = "menetelma"
	_sel = 0


func valitse_menetelma(m: String) -> void:
	if phase == "taso":  # testit ja kuvatila valitsevat menetelmän suoraan: tutustumistaso oletuksena
		valitse_taso(taso)
	if phase != "menetelma":
		return
	menetelma = m
	phase = "rooli"
	_sel = 0


func choose(r: String) -> void:
	if phase != "rooli":
		return
	if raskas and koord() and not _suunnittelu.valmis:  # ensin tuliasemat kartalla
		_suunnittelu.rooli = r
		_suunnittelu.valittu = 2
		phase = "suunnittelu"
		return
	_pystyta_komppania()
	laskija = r == "laskija"
	if laskija:
		r = "johtaja"  # laskija on johtajan paikalla; komennot tulevat tasolta
	apu = r == "apusuuntaaja"
	if apu:
		r = "suuntaaja"
	role = r
	_sel = 0
	_tm.arvo_muodot()
	_ps_jono = [rng.randi() % 2, rng.randi() % 2, rng.randi() % 2]
	if _ps_jono[0] == _ps_jono[1] and _ps_jono[1] == _ps_jono[2]:
		_ps_jono[1 + rng.randi() % 2] = 1 - int(_ps_jono[0])
	if _people.has("pelaaja"):
		_people["pelaaja"].queue_free()  # pelaaja siirtyy roolinsa paikalle
		_people.erase("pelaaja")
		_earmuffs.erase("pelaaja")
	_note_t = 0.0
	_spawn(_pelihahmo())  # pelaajan hahmo maastopuvussa NPC:n paikalle
	_give_binoculars()
	phase = "pystytys"
	_asema = AsemaanajoRaskas.new() if raskas else Asemaanajo.new()
	add_child(_asema)
	_asema.aloita(self)
	_say("valvoja", Komennot.ASEMAAN, 4.0)
	_set_cam("wide")


## Pystytys valmis (asemaanajo päättyi tai ohitettiin): kuplat tasataan ja ensimmäinen tulitehtävä alkaa.
func _pystytys_valmis() -> void:
	if phase != "pystytys":
		return
	tilt = 0.0
	if _vasta.siirtymassa:  # vaihtoasemassa tulitehtävä jatkuu siitä, mihin jäi
		_asemaan_valmiiksi()
		_kiinnityspiste_esiin()
		_to_posts()
		_vasta.perilla()
		return
	_start_target()


## Kesken oleva asemaanajo loppuasentoon ja ryhmä paikoilleen heittimelle.
func _asemaan_valmiiksi() -> void:
	if _asema == null or not _asema.kaynnissa():
		return
	_asema.valmis()
	_kneel(_people.lataaja)
	for r: String in ["suuntaaja", "apusuuntaaja", "ammusmies"]:
		_people[r].play(_idle_anim(r), 0.2)
		_people[r].position = _paikat[r][0]
		_people[r].rotation.y = _paikat[r][1]
	_people.lataaja.position = Vector3(_paikat.lataaja[0].x, 0.0 if raskas else KNEEL_LIFT, _paikat.lataaja[0].z)
	_people.lataaja.rotation.y = _paikat.lataaja[1]
	_people.johtaja.position = _paikat.johtaja[0]
	_people.johtaja.rotation.y = _paikat.johtaja[1]
	_people.johtaja.play("Idle", 0.2)
	_johtajan_polvi_t = -1.0


func _kiinnityspiste_esiin() -> void:
	(_laatta.get_node("levy") as Node3D).visible = true  # kiinnityspisteen laatta ja apukeppi tulitehtävän alkaessa
	_laatta.visible = koord()  # suorasuuntauksessa tähdätään suoraan maastoon: kiinnityspistettä ei ole
	_keppi.visible = koord()


func _role_name(r: String) -> String:
	return {"johtaja": "Heittimenjohtaja", "suuntaaja": "Suuntaaja", "apusuuntaaja": "Apusuuntaaja", "laskija": "Laskija"}.get(r, r)


const TASO_AUKEAA := 4.0  # s tulitehtävän kuvauksesta tulenjohdon tulikomentoon (laskija)


func _start_target() -> void:
	var t: Dictionary = TARGETS[target_i]
	_asemaan_valmiiksi()
	_kiinnityspiste_esiin()
	_tayta_ammuspoyta.call_deferred()
	phase = "havainto_info"
	_kiikari_sivu = 0.0
	_obs_sarja = ""
	_obs_korjaus = ""
	_kirja.clear()
	_komento_n = 0
	_kirja_nakyvissa = false
	_impacts.clear()
	_shots = 0
	_isku_alku = -1
	var muoto := "normaali"
	if koord():
		muoto = String(tulimuoto_pakotus[target_i]) if target_i < tulimuoto_pakotus.size() \
			else _tm.muoto_tehtavalle(target_i) if _tm.hj() else String((RASKAAN_MUODOT if raskas else TULIMUODOT)[rng.randi() % (4 if raskas else 5)])
	if raskas and muoto == "sulku":
		muoto = "normaali"
	_tm.aloita_tehtava(muoto)
	_isku_tehtava = MASSATULI.has(muoto)
	_sulku_tehtava = muoto == "sulku"
	if _isku_tehtava:
		_lisaa_maalit(target_i, ISKU_LISAMAALIT, muoto)
		for v: Array in VAUNUPAIKAT:
			_lisaa_vaunu(target_i, v[0], v[1], v[2])
	_ps = 0
	if koord():
		_ps = int(ps_pakotus[target_i]) if target_i < ps_pakotus.size() else int(_ps_jono[target_i]) if target_i < _ps_jono.size() \
			else rng.randi() % PERUSSUUNNAT.size()
	ordered_ps = _ps  # heitin on käännetty tehtävän perussuuntaan ennen komentoa
	_sulut_alku = _sulku.sulut.size()
	_ajoitus_alku = _tm.virheet.size()
	_rounds = 1
	_isku_sarja = false
	_tt = 0.0
	_saa_aika = 0.0
	_hidas_s = 0.0
	_order_err = 0
	_hit = false
	_teho = false
	_haarukka = 0
	_cmd_new = true
	_npc_bracket = Vector2.ZERO
	_est_s = t.s + snappedf(rng.randf_range(-EST_SIVU, EST_SIVU), 10.0)
	_est_r = t.r + snappedf(rng.randf_range(-EST_MATKA, EST_MATKA), 10.0)
	_savutuuli = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.0, 7.0)
	_tuuli = Vector3.ZERO
	if sulku():
		_sulku.aloita()
	elif koord():
		_ilmoita_tahystys()
	_saa_uusi()
	val_s = _est_s
	val_ps = _ps
	val_p = t.p
	val_e = roundf(e_for(_est_r, val_p) / 10.0) * 10.0
	_esisuunnattu = false
	_esisuuntaus = false
	if not koord():  # johtajan osoittama kohta: maamerkki maalin lähellä, etäisyys 50 m:n tarkkuudella
		_est_r = snappedf(t.r, 50.0)
		_est_s = t.s + (20.0 if rng.randf() < 0.5 else 30.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		_tee_maamerkki()
	var suunnastus := 0.0 if koord() else _est_s - BASE_S
	tube_s += _suunnastus - suunnastus  # putki ja jalat jäävät paikoilleen: miehistö kääntää ne uusiin lukemiin
	_jalat_s += _suunnastus - suunnastus
	_suunnastus = suunnastus
	if not koord():  # suorasuuntaus alkaa aina peruslukemista, ja arvot korjataan iskemistä ja korotaulukosta
		val_s = BASE_S
		val_p = int(t.p) if raskas else 0  # raskaan maalit ovat panoksen 0 kantaman ulkopuolella
		val_e = PERUSKORO
	if not _wear_muffs:  # ensimmäinen maali: vänrikki komentaa suojaimet päähän koko ryhmälle
		_say("valvoja", Komennot.SUOJATKAA, 4.0)
		muffs_on()
	if not koord():
		_narrate("Maali %d/3: %s. Heitin suunnataan sinne peruslukemilla: sivu %s, koro %d." % [
			target_i + 1, t.desc, suunta_text(BASE_S), int(PERUSKORO)], 99.0)
		_say("johtaja", "Vihollinen %s kohdalla, %d m!" % [MAAMERKIT[target_i][1], int(_est_r)], 5.0)
		if role == "johtaja":  # ryhmä suuntaa peruslukemilla jo ennen tulikomentoa
			ordered_s = BASE_S
			ordered_e = PERUSKORO
			_start_lay(1.5)
	else:
		_narrate(("Maali %d/3: %s. " % [target_i + 1, t.desc]) + ("Perussuunta selviää maalin koordinaateista tasolla." if laskija else
			"Kartalta perussuunta %d, sivu n. %s, etäisyys n. %d m." % [_ps + 1, suunta_text(_est_s), int(_est_r)])
			+ ({"isku": " ISKUTEHTÄVÄ: jalkaväkeä ja panssareita ryhmittyy hyökkäykseen.",
				"peite": " PEITE: vihollinen on hajallaan leveällä alalla.",
				"ryoppy": " RYÖPPY: vihollinen on suojautumatta hautojen ulkopuolella."}[muoto] if _isku_tehtava else ""), 99.0)
	if sulku():
		_narrate("Maali %d/3, ESTE: vihollinen lähtee %d m:n päästä juoksemaan kohti heitintä. TJ johtaa tulen sen eteen. Pysäytä hyökkäys ennen %d metriä, kranaatteja on %d." % [
			target_i + 1, int(t.r), int(Sulku.RAJA), Sulku.KRANAATTEJA], 99.0)
	if _tm.hj() and koord():  # pöytäkirjaan laskijan arvot: lomake alkaa peruslukemista
		val_s = BASE_S
		val_ps = 0
		val_p = 0
		val_e = PERUSKORO
		_narrate("Maali %d/3: %s. JOUKKUEENJOHTAJA: %s" % [target_i + 1, t.desc, _tm.kasky()], 99.0)
	_set_cam("komppania" if raskas and target_i == 0 else "wide")  # raskaalla ensin koko komppania asemissaan
	if laskija:  # taso aukeaa itsestään, kun tulenjohto aloittaa tulikomennon; Enter avaa sen heti
		var tehtava := target_i
		_after(TASO_AUKEAA, func() -> void:
			if phase == "havainto_info" and target_i == tehtava:
				_begin_command())


func _begin_command() -> void:
	phase = "kasky"
	_note_t = 0.0
	_cmd.clear()
	_valmis = false
	_fire_wanted = false
	_annettu = false
	_kirja_nakyvissa = false
	_sarja_kesken = false
	_kentta = 0
	_komento_t = _tm.kello
	_komento_n += 1
	_toiminta_t = -1.0
	_valmis_aika = -1.0
	_lay_clock = 0.0
	_yhteis = 0
	if sulku():
		_sulku.komento_alkaa()
	elif koord() and _shots > 0:  # tulitehtävässä jo ammuttu: TJ korjaa
		_tj_korjaa()
	val_n = _kaskyn_koko(int(TARGETS[target_i].teho))  # haarukointi kerran, maalissa teho (joukkueella isku)
	if _tm.hj() and koord():
		_tm.laskija_kaskee()
	if laskija:
		tj_puhuu()
	# Vastin painuu laukauksissa: apukeppi ja laatta näkyvät kollimaattorista eri välein joka suuntauksessa.
	var q := force_q if force_q != 0.0 else rng.randf_range(12.0, 20.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	_place_keppi(q)
	_set_cam("johtaja" if role == "johtaja" else "suuntaaja")
	if role == "suuntaaja":
		_npc_command()


# --- Johtaja: tulikomentopöytäkirja --------------------------------------------------------------------------------
# Tulikomentopöytäkirja on A4-lomake (taulukko: tuli/muoto, panos, perussuunta, sivu, koro, sivu- ja korokorjaus,
# valmius- ja ampumiskomento, huom/a-kulutus). Ensimmäinen komento on kirjattu valmiiksi kartta-arviosta ja odottaa
# vahvistusta Enterillä. Seuraava on edellisen kopio, ja se korjataan kenttä kerrallaan: ↑/↓ muuttaa (Shift nopeuttaa), Enter siirtää seuraavaan (panos, sivu, koro,
# ampumiskomento 1–5 kertaa ampukaa); viimeinen Enter antaa komennon. Komento on "suuntaa, lataa, ampukaa": heitin
# ampuu, kun suuntaaja on VALMIS. Kranaatteja on MAX_SHOTS tulitehtävää kohden.

const KENTAT := ["ammus", "perus", "suunta", "korotus", "lataus"]
var _kirja: Array = []  # tämän tulitehtävän annetut komennot: {p, ps, s, e, n}
var _kentta := 0  # täytettävä kenttä (_kentat)
var val_n := 1  # ampumiskomento: 1–5 kertaa ampukaa
var _kirja_nakyvissa := false  # pöytäkirja avattu painikkeella katsottavaksi (ei täytettäväksi)
var _annettu := false  # tämän komennon osat on annettu (lomake kiinni, heitin ampuu VALMIIN jälkeen)
var _sarja_kesken := false  # johtaja huutaa vielä komennon osia
var _toisto := {}  # toiminto -> pohjassa oloaika


## Painike näkyy, kun pöytäkirja ei ole jo täytettävänä: johtajalla komennon jälkeen, laskijalla koko tehtävän ajan.
func kirjanappi_kaytossa() -> bool:
	return role == "johtaja" and phase in ["havainto_info", "kasky", "ammunta", "havainto"] and not _kiikari_hold \
		and (laskija or not kirja_auki()) and target_i < TARGETS.size()  # viimeisen tehtävän jälkeen ei ole lomaketta


var _status_ala := 136.0  # tilanneruudun alareuna (px, 720p): sen alle tulevat napit


func _kirjanappi_rect(k: float) -> Rect2:
	return Rect2(14 * k, maxf(150.0, _status_ala + 6.0) * k, 190 * k, 34 * k)


func _draw_kirjanappi(k: float) -> void:
	var nr := _kirjanappi_rect(k)
	MG.kentta(_view, nr, k)
	_view.draw_string(ThemeDB.fallback_font, nr.position + Vector2(0, 22) * k, "%s %s" % [Settings.cap("poytakirja"),
		"Sulje" if _kirja_nakyvissa else "Pöytäkirja"], HORIZONTAL_ALIGNMENT_CENTER, nr.size.x, int(15 * k), Color(0.95, 0.93, 0.85))


func vaihda_kirja() -> void:
	_kirja_nakyvissa = not _kirja_nakyvissa
	Sfx.play("sot_naksu", -8.0)


func kirja_auki() -> bool:
	return role == "johtaja" and phase == "kasky" and not _annettu and not _kiikari_hold


func kranaatteja_jaljella() -> int:
	return maxi(0, (Sulku.KRANAATTEJA if sulku() else MAX_SHOTS) - _shots)


## Iskun kranaatit putkea kohti: vajaa isku ammutaan jäljellä olevilla.
func _iskun_koko() -> int:
	return mini(int(_massatuli()[2]), maxi(1, kranaatteja_jaljella()))


func _massatuli() -> Array:
	return MASSATULI.get(_tm.muoto, MASSATULI.isku)


## Päättyykö sarja harjoituksen johtajan käskemään yhteislaukaukseen (isku ja peite).
func yhteis_lopuksi() -> bool:
	return isku() and _tm.muoto != "ryoppy"


## Ammutaanko (tai ammuttiinko viimeksi) iskua.
func isku() -> bool:
	return _isku_sarja


## Valmis ampumiskomento: haarukointi kerran, maalissa tehoammunta (joukkueella isku).
func _kaskyn_koko(teho: int) -> int:
	if sulku():
		return maxi(1, mini(Sulku.N, kranaatteja_jaljella()))
	if not _hit:
		return 1
	return ISKU if _isku_tehtava else mini(teho, kranaatteja_jaljella())


## Ampumiskomento sallituissa rajoissa: 1–5 jäljellä olevien mukaan, joukkueella myös isku.
func _rajaa_n(n: int) -> int:
	if _isku_tehtava and n >= ISKU:
		return ISKU
	return clampi(n, 1, maxi(1, kranaatteja_jaljella()))


## Painallus tai pohjassa pidetty toiminto: ensin kerran, sitten toistuen (Shift: heti ja nopeasti).
func _painettu(a: String, delta: float) -> bool:
	if not Input.is_action_pressed(a):
		_toisto.erase(a)
		return false
	var t0: float = _toisto.get(a, -1.0)
	var t1 := t0 + delta if t0 >= 0.0 else 0.0
	_toisto[a] = t1
	if t0 < 0.0:
		return true
	var viive := 0.12 if Input.is_action_pressed("sprint") else 0.35
	var tahti := 30.0 if Input.is_action_pressed("sprint") else 10.0
	return t1 > viive and int((t1 - viive) * tahti) != int((t0 - viive) * tahti)


func _kirja_input(delta: float) -> void:
	if not kirja_auki():
		return
	if Input.is_action_just_pressed("interact"):  # Enter ensin: johtajalla solu/komento, laskijalla neula/mittari
		johtaja_enter()
		return
	if laskija:
		_taso_input(delta)
		return
	if Input.is_action_just_pressed("left"):  # ←/→ liikkuu rivin kentissä
		_kentta = maxi(0, _kentta - 1)
	if Input.is_action_just_pressed("right"):
		_kentta = mini(_kentat().size() - 1, _kentta + 1)
	var ax := (1 if _painettu("forward", delta) else 0) - (1 if _painettu("back", delta) else 0)
	if ax == 0:
		return
	match _kentat()[_kentta]:
		"ammus":
			val_p = clampi(val_p + ax, 0, PANOS_MAX)
		"perus":
			val_ps = clampi(val_ps + ax, 0, PERUSSUUNNAT.size() - 1)
		"suunta":  # piiru kerrallaan, Shift 10
			val_s = clampf(val_s + ax * (10.0 if Input.is_action_pressed("sprint") else 1.0), SIVU_RAJAT.x, SIVU_RAJAT.y)
		"korotus":
			val_e = clampf(val_e + ax * (10.0 if Input.is_action_pressed("sprint") else 1.0), E_MIN, E_MAX)
		"lataus":
			var suurin := mini(5, maxi(1, kranaatteja_jaljella()))
			if val_n == ISKU:
				val_n = suurin if ax < 0 else ISKU
			elif ax > 0 and val_n >= suurin and _isku_tehtava:
				val_n = ISKU
			else:
				val_n = _rajaa_n(val_n + ax)
	Sfx.play("sot_tikki", -14.0)


## Täytettävät kentät: koordinaattimenetelmässä ampumiskomento tulee joukkueenjohtajalta, eikä johtaja muuta sitä.
## Suorasuuntauksessa on vain yksi perussuunta (maamerkki).
func _kentat() -> Array:
	return KENTAT.filter(func(f: String) -> bool: return f != ("perus" if not koord() else "lataus" if not _tm.arvot.is_empty() else ""))


## Enter lomakkeessa: seuraava kenttä, viimeisessä komento.
func johtaja_enter() -> void:
	if not kirja_auki():
		return
	if laskija:
		_taso_enter()
		return
	if _kentta < _kentat().size() - 1:
		_kentta += 1
		Sfx.play("sot_naksu", -8.0)
	else:
		anna_komento()


## Ovatko arvot samat kuin tulitehtävän edellisessä komennossa.
func samat_arvot(p: int, ps: int, s: float, e: float) -> bool:
	if _kirja.is_empty():
		return false
	var k: Dictionary = _kirja[-1]
	return p == int(k.p) and ps == int(k.ps) and absf(s - float(k.s)) < 0.5 and absf(e - float(k.e)) < 0.5


## Komento lomakkeesta: osat järjestyksessä 1,3 s:n välein (samoilla arvoilla vain TULIKOMENTOJA ja ampumiskomento), ja viimeisenä ampumiskomento, jonka jälkeen heitin ampuu, kun suuntaaja on VALMIS.
func anna_komento() -> void:
	if _annettu or role != "johtaja" or phase != "kasky":
		return
	val_n = _rajaa_n(val_n if _tm.arvot.is_empty() else int(_tm.arvot.n))
	var osat: Array[String] = ["varoitus", "ammus", "perus", "suunta", "korotus", _lataus_id(val_n)]
	_samat = samat_arvot(val_p, val_ps, val_s, val_e)
	if _samat:
		osat = ["varoitus", _lataus_id(val_n)]
	if not _tm.arvot.is_empty() and (val_p != int(_tm.arvot.p) or val_ps != int(_tm.arvot.ps) or absf(val_s - _tm.arvot.s) > 0.5 or absf(val_e - _tm.arvot.e) > 0.5):
		_order_err += 1  # kirjattu eri arvo kuin laskija ilmoitti
	_kirja.append({"p": val_p, "ps": val_ps, "s": val_s, "e": val_e, "n": val_n, "kul": _iskun_koko() if val_n == ISKU else val_n, "la": _tm.sanotaan_lataa()})
	if sulku():
		_sulku.komento_annettu()
	_annettu = true
	if laskija:
		toiminta_valmis()
	_sarja_kesken = true
	var t := 0.0
	for osa: String in osat:
		_after(t, func() -> void:
			if phase == "kasky" and not _done:
				give(osa))
		t += 1.3
	_after(t, func() -> void:
		_sarja_kesken = false
		if phase == "kasky" and not _done and _cmd.has("lataus") and not _cmd.has("laukaisu"):
			_cmd.append("laukaisu")  # suuntaa, lataa, ampukaa: ampuu VALMIIN jälkeen
			_fire_wanted = true
			_try_fire())


# --- Laskija: tuliasemataso ------------------------------------------------------------------------------------
# Koordinaattimenetelmä: tulenjohto (TJ) ilmoittaa paikkansa (merkitty tasolle) ja maalin koordinaatit (P = pohjoinen,
# I = itä, metreinä). Laskija painaa neulan maalin kohtaan, kääntää mittarin viivaimen neulaan ja lukee ampuma-arvot:
# sivu puoliympyrältä, koro viivaimen suoralta osalta neulan kohdalta. Sarjan jälkeen TJ korjaa tulta omasta
# suunnastaan (vasemmalle/oikealle, jatka/lyhennä metreinä): laskija kääntää TJ:n kohdalle asetetun korjausympyrän
# akselin maaliin, askeltaa neulan ympyrän asteikkoa pitkin uuteen paikkaan ja lukee uudet arvot mittarilta.
# Arvot menevät pöytäkirjaan ja johtaja (NPC) huutaa ne miehistölle. Taso: x itään, y pohjoiseen (m) heittimestä;
# sivu 30-00 osoittaa perussuuntaan 1 tai 2 (PERUSSUUNNAT), ampumasektori kummassakin ± 500 piirua.

## Koordinaatit annetaan MGRS-ruutukoordinaatteina (vyöhyke + 100 km:n ruutu + itä/pohjoinen), kuten kartalla ja
## tulenjohdon ilmoituksissa — ei vanhalla "P/I"-merkinnällä. HEITIN_KOORD on heittimen paikka 100 km:n ruudussa
## metreinä (itä, pohjoinen); tason pisteet ovat metrejä siitä. Paikka on Hoikankangas, Kajaani (64°11′54″N 27°42′42″E);
## maasto on pelin oma.
const MGRS_VYOHYKE := "35W"
const MGRS_RUUTU := "NM"
const HEITIN_KOORD := Vector2(34562.0, 19308.0)  # heittimen koordinaatit 100 km:n ruudussa (itä, pohjoinen), m
## Perussuunnat 1 ja 2 kartalla (piirua pohjoisesta). Kummallakin on oma kiinnityspiste, johon sivu 30-00 osoittaa, ja oma
## ampumasektori (SECTOR). Sektorit limittyvät 2-00: käytetään sitä perussuuntaa, jonka sektorissa ollaan keskemmällä.
## Maasto on pelissä kummassakin suunnassa sama: tehtävän perussuunta (_ps) on maailmassa aina -Z.
const PERUSSUUNNAT := [5600.0, 400.0]
const VARSI_RAJAT := Vector2(-1100.0, 1100.0)  # viivaimen kääntöalue kartalla: sektoreiden yli 200 piirua (rike)
const NEULA := 0
const MITTARI := 1
const YMPYRA := 2
const SAA := 3  # sääsanoman laskenta (tason päällä) ennen neulan asettelua
var _ps := 0  # tulitehtävän perussuunta (PERUSSUUNNAT-indeksi): sektori, jossa maalin koordinaatti on
var _ps_jono: Array = []  # kolmen tulitehtävän perussuunnat, kumpikin ainakin kerran
var _neula := kartalla(0.0, 600.0)  # neulan paikka tasolla (m heittimestä), alussa perussuuntien välissä
var _varsi := -400.0  # mittarin viivaimen suunta kartalla (piirua pohjoisesta, - = länteen)
var _ympyra := 0.0  # korjausympyrän akselin suunta TJ:ltä kartalla (piirua pohjoisesta)
var _taso_vaihe := NEULA
var _mittari_panos := 1  # mittarin valittu panossarake (↑/↓ mittarivaiheessa)
var _tahystys := Vector2.ZERO  # TJ:n ilmoittama maalin paikka (m heittimestä)
var _tj := Vector2.ZERO  # tulenjohdon paikka tasolla
var _tahystyssuunta := 0.0  # TJ:n ilmoittama suunta maaliin (kartan suunta, 10 piirua)
var _ot_matka := 300.0  # TJ:n ilmoittama etäisyys maaliin (m, 10 m)
var _korjaus := Vector2.ZERO  # TJ:n korjaus: x + oikealle (piirua katselinjasta), y + jatka (m katselinjaa pitkin)
var _on_korjaus := false  # tämä komento on korjaus (korjausympyrä käytössä)
var _kohde := Vector2.ZERO  # NPC-laskijan neula (kun pelaaja on suuntaaja)
var _vanha_neula := Vector2.ZERO  # neula ennen korjausta: siitä korjataan (ruutu tasolla)
var _taso_o := Vector2.ZERO  # tason piirron muunnos (hiiren paikasta tason pisteeksi)
var _taso_ppm := 1.0
var _taso_kartta := Rect2()
var _taso_alue := TASO_ALUE  # piirretty alue (korjatessa zoomattu)


## Tason piste kartan suunnasta (piirua pohjoisesta) ja matkasta; x itään, y pohjoiseen.
static func kartalla(suunta: float, matka: float) -> Vector2:
	return Vector2(sin(suunta * MIL), cos(suunta * MIL)) * matka


## Tason piste sivusta ja matkasta: suunta kartalla = perussuunta + (sivu - 30-00). ps = -1: tehtävän perussuunta.
func taso_piste(sivu: float, matka: float, ps := -1) -> Vector2:
	return kartalla(sivu - BASE_S + float(PERUSSUUNNAT[_ps if ps < 0 else ps]), matka)


func taso_sivu_matka(p: Vector2, ps := -1) -> Vector2:
	return Vector2(ps_sivu(kartta_suunta(p), _ps if ps < 0 else ps), p.length())


## Kartan suunta sivuna perussuunnasta ps.
static func ps_sivu(suunta: float, ps: int) -> float:
	return BASE_S + wrapf(suunta - float(PERUSSUUNNAT[ps]), -3000.0, 3000.0)


## Perussuunta, jonka sektorissa kartan suunta on keskemmällä.
static func suunnan_ps(suunta: float) -> int:
	return 0 if absf(ps_sivu(suunta, 0) - BASE_S) < absf(ps_sivu(suunta, 1) - BASE_S) else 1


## Heitin perussuuntaan ps: putki ja jalat jäävät paikoilleen, ja miehistö kääntää ne uusiin lukemiin.
func _kaanna_perussuuntaan(ps: int) -> void:
	ordered_ps = ps
	if not koord():
		return
	var uusi := wrapf(float(PERUSSUUNNAT[ps]) - float(PERUSSUUNNAT[_ps]), -3000.0, 3000.0)
	tube_s += _suunnastus - uusi
	_jalat_s += _suunnastus - uusi
	_suunnastus = uusi


## Kartan suunta (piirua pohjoisesta myötäpäivään) tason vektorille, esim. tähystyssuunta TJ:ltä maaliin.
static func kartta_suunta(v: Vector2) -> float:
	return fposmod(atan2(v.x, v.y) / MIL, 6000.0)


## MGRS-koordinaatti 10 m:n tarkkuudella (8 numeroa: 4 itä + 4 pohjoinen), esim. "35W NM 3501 1975". Ylimääräiset numerot
## katkaistaan, ei pyöristetä (NGA.STND.0037): koordinaatti on 10 m:n ruudun lounaiskulma. 0,05 m = liukuluvun vara.
func koord_teksti(p: Vector2) -> String:
	var c := HEITIN_KOORD + p
	return "%s %s %04d %04d" % [MGRS_VYOHYKE, MGRS_RUUTU, int((c.x + 0.05) / 10.0) % 10000, int((c.y + 0.05) / 10.0) % 10000]


## Piste siirrettynä lähimpään 10 m:n koordinaattiin. Pyöristetään koko MGRS-luvusta eikä heittimen suhteen: heitin ei
## ole tasaluvulla, joten ilmoitettu koordinaatti ja piste tasolla erosivat muutaman metrin.
static func koord_ruutuun(p: Vector2) -> Vector2:
	return ((HEITIN_KOORD + p) / 10.0).round() * 10.0 - HEITIN_KOORD


## Ampumiskomento, jonka TJ antaa, kun arvot eivät muutu.
func _tj_ampumiskomento() -> String:
	return ampumiskomento(_kaskyn_koko(int(TARGETS[target_i].teho)))


## TJ:n korjauskomento kirjoitettuna (TUKOM O/V piirua, J/L metriä), esim. "TUKOM V30 J40".
func korjaus_teksti() -> String:
	if _korjaus == Vector2.ZERO:
		return "TULIKOMENTOJA, " + _tj_ampumiskomento().trim_suffix("!")
	var osat: Array[String] = ["TUKOM"]
	if _korjaus.x != 0.0:
		osat.append("%s%d" % ["O" if _korjaus.x > 0.0 else "V", int(absf(_korjaus.x))])
	if _korjaus.y != 0.0:
		osat.append("%s%d" % ["J" if _korjaus.y > 0.0 else "L", int(absf(_korjaus.y))])
	return " ".join(osat)


## Siirtää tason pistettä korjausneliön akselien mukaan suorassa linjassa (FM 23-91): pituus tähystyslinjaa pitkin ja sivu
## kohtisuoraan sitä vastaan. Piirut muutetaan metreiksi tähystysetäisyydellä (TJ–maali), ei siirretyn pisteen matkalla.
func _tj_siirto(p: Vector2, sivu_piirua: float, pituus_m: float) -> Vector2:
	var a := _tahystyssuunta * MIL
	var u := Vector2(sin(a), cos(a))  # tasolla y pohjoiseen
	return p + u * pituus_m + Vector2(u.y, -u.x) * sivu_piirua * MIL * _ot_matka


## Neulan etäisyys viivainta pitkin (projektio varren suunnalle).
## Piste, josta ampuma-arvot luetaan: neula, tai sääkorjauksen tultua sinisen renkaan kohta (neula + korjaus).
func _lukupiste() -> Vector2:
	if _saakorj == Vector2.ZERO:
		return _neula
	var sm := taso_sivu_matka(_neula)
	return taso_piste(sm.x + _saakorj.x, sm.y + _saakorj.y)


func _varren_matka() -> float:
	return maxf(0.0, _lukupiste().dot(kartalla(_varsi, 1.0)))


## Ampuma-arvot tason pisteelle (sivu pisteen omasta perussuunnasta, koro), luettuna kuten mittarilta.
func _arvot_pisteelle(p: Vector2) -> Vector2:
	var sm := taso_sivu_matka(p, suunnan_ps(kartta_suunta(p)))
	return Vector2(roundf(sm.x), clampf(roundf(e_for(sm.y, _panos_matkalle(sm.y))), E_MIN, E_MAX))


## NPC-laskijan arvot (pelaaja suuntaajana): neula TJ:n ilmoituksen ja korjausten mukaan.
func laskijan_arvot() -> Vector2:
	return _arvot_pisteelle(_kohde)


func laskijan_ps() -> int:
	return suunnan_ps(kartta_suunta(_kohde))


## Ensimmäinen ilmoitus: TJ noin 300 m maalin sivulla ja maalin koordinaatit kartta-arviosta.
func _ilmoita_tahystys() -> void:
	var t: Dictionary = TARGETS[target_i]
	var oikea := taso_piste(t.s, t.r)
	var sivulle := Vector2(oikea.y, -oikea.x).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
	_tj = koord_ruutuun(oikea + sivulle * rng.randf_range(260.0, 340.0) - oikea.normalized() * rng.randf_range(0.0, 80.0))
	_tahystys = koord_ruutuun(taso_piste(_est_s, _est_r))
	_kohde = _tahystys
	if kaukana and target_i == 0:  # neula odottaa perussuuntien välissä maalien etäisyydellä
		_neula = koord_ruutuun(kartalla(0.0, SAA_ALUE_MATKA))
	_tahystyssuunta = fposmod(snappedf(kartta_suunta(_tahystys - _tj), 10.0), 6000.0)
	_ot_matka = snappedf((_tahystys - _tj).length(), 10.0)
	if target_i > 0 and not laskija:  # ensimmäisessä tehtävässä kohina jäisi asemaanajon hännäksi; laskijalle tj_puhuu
		Sfx.play("sot_radio", -8.0)  # TJ ilmoittaa radiolla
	_korjaus = Vector2.ZERO
	_on_korjaus = false
	_taso_vaihe = NEULA


## Sarjan jälkeen TJ korjaa omasta suunnastaan: sivu piiruina katselinjasta (10 piirun tarkkuudella) ja pituus
## metreinä katselinjaa pitkin (10 m:n tarkkuudella), kuten TUKOM O50 J40.
func _tj_korjaa() -> void:
	var t: Dictionary = TARGETS[target_i]
	var oikea := taso_piste(t.s, t.r)
	var tp := ground_at(t.s, t.r)
	var keski := Vector2.ZERO
	for sr: Array in _series:
		var at: Vector3 = sr[0]
		keski += taso_piste(t.s + _lateral_mils(at, tp), Vector2(at.x, at.z).length())
	keski /= maxf(1.0, _series.size())
	var vm := oikea - _tj
	# TJ ilmoittaa tähystyssuunnan korjauksen mukana: laskija suunnastaa korjausneliön siihen (FM 23-91).
	_tahystyssuunta = fposmod(snappedf(kartta_suunta(vm), 10.0), 6000.0)
	_ot_matka = snappedf(vm.length(), 10.0)
	# Ero iskemästä maaliin jaetaan tähystyslinjan suuntaiseen ja sitä vastaan kohtisuoraan osaan (+ = oikealle).
	var ero := oikea - keski
	var u := vm.normalized()
	var sivu := ero.dot(Vector2(u.y, -u.x)) / (_ot_matka * MIL)
	var pituus := ero.dot(u)
	_korjaus = Vector2.ZERO if _hit else Vector2(snappedf(sivu, 10.0), snappedf(pituus, 10.0))
	# Korjaus lähtee ammuttujen arvojen mukaisesta paikasta (FM 23-91), ei siitä mihin neula jäi: neula siirretään sinne,
	# jolloin TJ:n komento siirtää iskemää juuri tarvittavan verran.
	# Tason piste on ampuma-arvot ilman sääkorjausta, ettei korjaus tule seuraavaan komentoon kahdesti.
	_neula = taso_piste(ordered_s - _saakorj.x, range_of(ordered_e, ordered_p) - _saakorj.y, ordered_ps)
	_kohde = _tj_siirto(_neula, _korjaus.x, _korjaus.y)
	_on_korjaus = true
	Sfx.play("sot_radio", -8.0)  # TJ:n korjaus radiolla
	_vanha_neula = _neula
	# Korjausneliö lasketaan paperille suunnilleen katselinjan suuntaan (100 piirun tarkkuudella, kuten paperia
	# kartalle asetellessa): laskija viimeistelee suunnastuksen ←/→. Ennen neliö aloitti aina perussuunnasta, jolloin
	# sen kääntäminen oikeaan suuntaan kesti kohtuuttoman kauan.
	_ympyra = snappedf(kartta_suunta(_vanha_neula - _tj), 100.0)
	_taso_vaihe = YMPYRA


var _kortti_t := -1.0  # viimeisin kortin painallus: kaksoisnapautus ei valitse myös seuraavan ruudun korttia


## Valintakortin napautus tai hiiren painallus valitsee ja vahvistaa sen kerralla (kosketus tuottaa hiiritapahtuman).
func _kortin_painallus(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or _t - _kortti_t < 0.4:
		return
	for napit in get_tree().get_nodes_in_group("kosketus"):
		if String(napit.call("_osuma", mb.position)) != "":
			return
	var valinnat: Array = {"taso": TASOT, "menetelma": MENETELMAT, "rooli": _roolit()}[phase]
	var s := _size()
	for i in valinnat.size():
		if not _kortti_rect(s, s.y / 720.0, i, valinnat.size()).has_point(mb.position):
			continue
		_kortti_t = _t
		get_viewport().set_input_as_handled()
		Sfx.play("sot_naksu", -8.0)
		match phase:
			"taso":
				valitse_taso(valinnat[i])
			"menetelma":
				valitse_menetelma(valinnat[i])
			"rooli":
				choose(valinnat[i])
		return


## Neulan asettelu hiirellä (ja puhelimella napauttamalla karttaa): painallus tai veto kartan päällä neulavaiheessa.
## Kosketusnappien kohdalla ei siirretä (napin painallus tuottaa myös hiiritapahtuman).
func _input(ev: InputEvent) -> void:
	if phase in ["taso", "menetelma", "rooli"]:
		_kortin_painallus(ev)
		return
	if phase == "suunnittelu":
		_suunnittelu.hiiri(ev)
		return
	if not kirja_auki() and _vierita_syotteella(ev):
		get_viewport().set_input_as_handled()
		return
	var nappi := ev as InputEventMouseButton
	if nappi != null and nappi.pressed and nappi.button_index == MOUSE_BUTTON_LEFT and not kosketus and kirjanappi_kaytossa() \
			and _kirjanappi_rect(_size().y / 720.0).has_point(nappi.position) \
			and not (_saa_nakyvissa() and _saa_rect(_size(), _size().y / 720.0).has_point(nappi.position)):
		vaihda_kirja()
		get_viewport().set_input_as_handled()
		return
	if not (laskija and kirja_auki() and _taso_vaihe == NEULA) or _kirja_nakyvissa:
		return
	var paikka := Vector2.ZERO
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		paikka = (ev as InputEventMouseButton).position
	elif ev is InputEventMouseMotion and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		paikka = (ev as InputEventMouseMotion).position
	else:
		return
	if not _taso_kartta.has_point(paikka):
		return
	for napit in get_tree().get_nodes_in_group("kosketus"):
		if String(napit.call("_osuma", paikka)) != "":
			return
	var tp := Vector2((paikka.x - _taso_o.x) / _taso_ppm + _taso_alue.position.x, _taso_alue.end.y - (paikka.y - _taso_o.y) / _taso_ppm)
	_neula = koord_ruutuun(tp)  # 10 m:n tarkkuus kuten nuolilla
	get_viewport().set_input_as_handled()


func _taso_input(delta: float) -> void:
	var nopea := Input.is_action_pressed("sprint")
	match _taso_vaihe:
		SAA:  # kursori ↑/↓, lukema ←/→
			if Input.is_action_just_pressed("hint"):
				_saa_ohje = not _saa_ohje
				Sfx.play("sot_naksu", -12.0)
			if _saa_ohje:  # avoin ohjelomake: Enter sulkee, muu ohjaus odottaa
				return
			if Input.is_action_just_pressed("forward"):
				_saa_kentta = maxi(0, _saa_kentta - 1)
				_saa_virhe = []
			if Input.is_action_just_pressed("back"):
				_saa_kentta = mini(SAA_KENTAT.size() - 1, _saa_kentta + 1)
				_saa_virhe = []
			var ax := (1 if _painettu("right", delta) else 0) - (1 if _painettu("left", delta) else 0)
			if ax != 0:
				_saa_arvot[_saa_kentta] = clampi(_saa_arvot[_saa_kentta] + ax * (10 if nopea else 1),
					SAA_RAJAT[_saa_kentta][0], SAA_RAJAT[_saa_kentta][1])
		YMPYRA:  # korjausneliön suunnastus: akseli TJ:ltä maaliin
			var ax := (1 if _painettu("right", delta) else 0) - (1 if _painettu("left", delta) else 0)
			if ax != 0:
				# Suunnastus 10 piirun askelin (Shift 100). Piirun askelin neliön kääntäminen kesti tuhansia
				# painalluksia, eikä paperia kartalla suunnasteta piiru kerrallaan vaan viivaa pitkin.
				_ympyra = fposmod(_ympyra + ax * (100.0 if nopea else 10.0), 6000.0)
		NEULA:  # korjauksessa ympyrän akseleita pitkin (↑ jatka, → oikealle), muuten ruudukkoa pitkin
			var d := Vector2((1 if _painettu("right", delta) else 0) - (1 if _painettu("left", delta) else 0),
				(1 if _painettu("forward", delta) else 0) - (1 if _painettu("back", delta) else 0))
			if d != Vector2.ZERO:
				var askel := (100.0 if kaukana and not _on_korjaus else 50.0) if nopea else 10.0  # m (korjatessa sivu piirua)
				if _on_korjaus:  # nuolen suuntaan korjausneliön viivoja pitkin: ←/→ sivu (piirua), ↑/↓ pituus (m), suorassa
					var u := kartalla(_ympyra, 1.0)  # neliön pituusakseli, kuten se on suunnastettu
					var oik := Vector2(u.y, -u.x)
					var sivu := d.x * (1.0 if oik.x >= 0.0 else -1.0)  # → vie ruudulla oikealle päin
					var matka := d.y * (1.0 if u.y >= 0.0 else -1.0)  # ↑ vie ruudulla ylöspäin
					_neula += oik * sivu * askel * MIL * _ot_matka + u * matka * askel
				else:
					_neula = koord_ruutuun(_neula + d * askel)  # koordinaattia asetettaessa ruudukkoa pitkin
				_neula = _neula.clamp(TASO_ALUE.position, TASO_ALUE.end)
		MITTARI:
			var ax := (1 if _painettu("right", delta) else 0) - (1 if _painettu("left", delta) else 0)
			if ax != 0:
				_varsi = clampf(_varsi + ax * (10.0 if nopea else 1.0), VARSI_RAJAT.x, VARSI_RAJAT.y)
			if Input.is_action_just_pressed("forward"):  # panossarake: ↑ suurempi panos, ↓ pienempi
				_mittari_panos = mini(_mittari_panos + 1, PANOS_MAX)
			if Input.is_action_just_pressed("back"):
				_mittari_panos = maxi(_mittari_panos - 1, 0)


## Enter tasolla: (korjausympyrä ->) neula -> mittarilta luetut arvot komennoksi.
func _taso_enter() -> void:
	if _taso_vaihe == SAA:
		_saa_enter()
		return
	if _taso_vaihe != MITTARI:
		if _taso_vaihe == NEULA:  # varsi lukupisteen (neula tai sääkorjattu kohta) kautta
			_varsi = clampf(roundf(wrapf(kartta_suunta(_lukupiste()), -3000.0, 3000.0)), VARSI_RAJAT.x, VARSI_RAJAT.y)
		_taso_vaihe = NEULA if _taso_vaihe == YMPYRA else MITTARI
		Sfx.play("sot_naksu", -8.0)
		return
	var t: Dictionary = TARGETS[target_i]
	val_p = _mittari_panos  # panos luetaan mittarilta (valittu sarake)
	val_ps = suunnan_ps(_varsi)  # sektori, jossa viivain on
	val_s = roundf(ps_sivu(_varsi, val_ps))  # sääkorjaus on jo lukupisteessä
	val_e = clampf(roundf(e_for(_varren_matka(), val_p)), E_MIN, E_MAX)  # 1 piiru: pienikään korjaus ei katoa pyöristykseen
	val_n = _kaskyn_koko(int(t.teho))
	anna_komento()


# --- Laskija: sääsanoma (METB3) ---------------------------------------------------------------------------------
# Toisesta tulitehtävästä alkaen laskija saa ennen ensimmäistä komentoa ballistisen sääsanoman METB3 (STANAG 4061,
# muoto FM 3-09.15:n liitteestä A) ja laskee siitä sääkorjauksen käsin kuten FM 23-91:n kohdassa 4-6 (lomake DA 2601-1):
# rivi ampumataulukosta, tuulen suunta ampumasuunnan suhteen, sivu- ja pituustuuli, lämpötila ja tiheys sanomasta
# sellaisinaan (sääasema on heittimen korkeudella, joten korkeuserokorjausta ei tarvita), lähtönopeuden muutos ruudin lämpötilasta, ja erot normaaliin kerrotaan yksikkökorjauksilla. Sanoman
# suunnat ovat NATO-piiruja (6400) ja nopeudet solmuja; korjaus saadaan pelin piiruina (6000) ja metreinä.
# Yksikkökorjausten luvut ovat pelin omia, eivät 81 mm:n ampumataulukosta. Taulukkokantamat on laadittu standardi-
# ilmakehälle (merenpinnalla +15 °C ja 1013,25 hPa), ja sanoman prosentit ovat poikkeamia siitä: taulukosta näkee
# suoraan, montako metriä kranaatti lentää pidemmälle tai lyhyemmälle.

const SOLMU := 0.514444  # m/s
const NATO_PIIRU := 6400.0
const RIVIKORKEUDET := [0.0, 200.0, 500.0, 1000.0, 1500.0, 2000.0, 3000.0]  # METB3:n rivien 00-06 yläkorkeudet (m)
const SAA_ASEMA := 170.0  # sääaseman (ja heittimen) korkeus merenpinnasta (m), vain sanoman otsikkoon
const RUUTI_NORMI := 21.0  # ruudin lämpötila (°C), jolle kantamat on laskettu
const RUUTI_DV := 0.1  # lähtönopeuden muutos (m/s) astetta kohti: kylmä ruuti lyhentää
const SAA_KENTAT := ["Sanoman rivi", "Tuulen suunta ampumasuuntaan (satoina)", "Sivutuuli (kn, + O / - V)",
	"Pituustuuli (kn, + vasta / - myötä)", "Ilman lämpötila (%)", "Ilman tiheys (%)", "Lähtönopeuden muutos DV (m/s)",
	"Sivukorjaus (piirua, + O / - V)", "Matkakorjaus (m, + J / - L)"]
const SAA_RAJAT := [[0, 6], [0, 63], [-40, 40], [-40, 40], [850, 1150], [850, 1150], [-60, 60], [-99, 99], [-150, 150]]
const SAA_VARA := [0, 1, 1, 1, 1, 1, 1, 3, 5]  # tarkistuksen hyväksymä poikkeama kentittäin
const SAA_KYMMENYKSET := [4, 5, 6]  # kentät, joiden arvo on kymmenyksinä
var _saa := {}  # voimassa oleva sanoma {ampuma, paine, ruuti, paiva, aika, rivit [[dd, ff, TTT, DDD]]}; tyhjä = ei
var _saa_arvot := [0, 0, 0, 0, 1000, 1000, 0, 0, 0]  # laskijan lomake
var _saa_kentta := 0
var _saa_laskettu := false  # lomake täytetty tässä tulitehtävässä: siihen voi palata ennen ensimmäistä komentoa
var _saa_ohje := false  # laskennan ohjelomake avattu vihjenäppäimellä
var _saa_virhe: Array = []  # miksi Enter ei hyväksynyt arvoa: näytetään lomakkeella kenttien alla
var _saakorj := Vector2.ZERO  # tasolle kirjattu korjaus: x + oikealle (piirua), y + jatka (m)


## Uusi sääsanoma tulitehtävän alussa (laskija, toisesta tehtävästä alkaen): tuuli, ilma ja ruuti vaikuttavat iskemiin.
## Sää muuttuu hitaasti: sanoma ja siitä alueelle ja panokselle laskettu korjaus ovat voimassa harjoituksen loppuun, joten
## seuraavassa tulitehtävässä korjaus otetaan suoraan käyttöön ilman uutta laskentaa, jos perussuunta on sama.
func _saa_uusi() -> void:
	_saa_laskettu = false
	if not (laskija and target_i > 0) or sulku():  # sulussa ei ole aikaa sääsanomaan
		_saa = {}
		_saakorj = Vector2.ZERO
		return
	if not _saa.is_empty() and int(_saa.ps) != _ps:  # sama sanoma, mutta tuuli tulee eri kulmasta: lasketaan uudestaan
		_saa.ps = _ps
		_saa.ampuma = _alue_ampuma()
		_saakorj = Vector2.ZERO
		_saa_voimaan()
		_saa_lomake()
		return
	if not _saa.is_empty():
		_saa_voimaan()
		_narrate("Sääsanoma voimassa: valmis sääkorjaus %s." % saakorj_teksti(_saakorj), 6.0)
		return
	_saakorj = Vector2.ZERO
	var dd := rng.randi_range(0, 63)
	var ff := rng.randi_range(8, 18)
	var lampo := rng.randi_range(985, 1035)  # 0,1 %: kesäilma, noin +11...+25 °C
	var paine := rng.randi_range(970, 1035)
	var tiheys := roundi(paine * 1000.0 / lampo)  # lämmin ilma on harvempaa
	var ilma_c := roundi(lampo * 0.28815 - 273.15)
	var rivit := []
	for i in RIVIKORKEUDET.size():  # tuuli voimistuu ja kääntyy ylöspäin, ilma ohenee
		rivit.append([posmod(dd + i + rng.randi_range(0, 1), 64), ff + i * 2 + rng.randi_range(0, 1), lampo - i * 2, tiheys - i * 3])
	_saa = {"ps": _ps, "ampuma": _alue_ampuma(), "paine": paine, "ruuti": ilma_c + rng.randi_range(0, 5), "paiva": rng.randi_range(1, 28),
		"aika": rng.randi_range(40, 180), "rivit": rivit}
	_saa_voimaan()
	_saa_arvot = [0, 0, 0, 0, 1000, 1000, 0, 0, 0]
	_saa_lomake()


## Lomake alusta; aiemmat arvot jäävät näkyviin.
func _saa_lomake() -> void:
	_saa_kentta = 0
	_saa_virhe = []
	_saa_ohje = false
	_taso_vaihe = SAA


func _saa_voimaan() -> void:
	var r: Array = _saa.rivit[saa_rivi()]
	# Sanoman suunta on karttasuunta, mistä tuulee; tuuli puhaltaa vastakkaiseen (+ 30-00).
	_tuuli = _dir(ps_sivu(float(r[0]) * 100.0 * 6000.0 / NATO_PIIRU, _ps) + 3000.0) * float(r[1]) * SOLMU
	_savutuuli = _tuuli


## Alueen ampumasuunta (NATO-piirua, 100:n tarkkuudella) ja matka (m): perussuunta ja maalialueen keskietäisyys.
func _alue_ampuma() -> Vector2:
	var suunta := snappedf(float(PERUSSUUNNAT[_ps]) * NATO_PIIRU / 6000.0, 100.0)
	return Vector2(suunta, SAA_ALUE_MATKA)


## Sanoman laskennassa käytettävä ampumasuunta ja matka.
func saa_ampuma() -> Vector2:
	return _saa.ampuma


## Sanoman rivi (ampumataulukosta): alin rivi, jonka korkeus riittää lentoradan lakikorkeudelle.
func saa_rivi() -> int:
	var r := saa_ampuma().y
	var laki := r * tan(e_for(r, SAA_ALUE_PANOS) * MIL) / 4.0
	for i in RIVIKORKEUDET.size():
		if laki <= RIVIKORKEUDET[i]:
			return i
	return RIVIKORKEUDET.size() - 1


## Taulukko A: 1 solmun tuulen sivuosa (+ korjaus oikealle) ja pituusosa (+ vastatuuli), kulma satoina NATO-piiruina.
static func saa_komponentit(kulma: int) -> Vector2:
	var a := kulma * 100.0 / NATO_PIIRU * TAU
	return Vector2(snappedf(sin(a), 0.01), snappedf(cos(a), 0.01))


## Taulukko D matkalle r: sivu (piirua / solmu), sitten matkakorjaus (m) yhtä solmua vastatuulta, 1 % lämpötilan ja
## 1 % tiheyden lisäystä sekä 1 m/s lähtönopeuden lisäystä kohti.
static func saa_yksikot(r: float) -> Array:
	var tuuli := TUULI_AJO * SOLMU  # osuman siirtymä (m) solmua kohti
	return [snappedf(tuuli / (r * MIL), 0.01), snappedf(tuuli, 0.01), snappedf(-r * 0.001, 0.01),
		snappedf(r * 0.0015, 0.01), snappedf(-r * 0.01, 0.1)]


## Oikein lasketun lomakkeen arvot (kymmenyskentät kymmenyksinä).
func saa_oikeat() -> Array:
	var rivi := saa_rivi()
	var r: Array = _saa.rivit[rivi]
	var am := saa_ampuma()
	var kulma := posmod(int(r[0]) - int(am.x / 100.0), 64)
	var komp := saa_komponentit(kulma)
	var sivu := roundi(komp.x * float(r[1]))
	var pituus := roundi(komp.y * float(r[1]))
	var lampo := int(r[2])
	var tiheys := int(r[3])
	var dv := roundi((float(_saa.ruuti) - RUUTI_NORMI) * RUUTI_DV * 10.0)
	var y := saa_yksikot(am.y)
	var matka := roundf(pituus * y[1]) + roundf((lampo - 1000) / 10.0 * y[2]) + roundf((tiheys - 1000) / 10.0 * y[3]) \
		+ roundf(dv / 10.0 * y[4])
	return [rivi, kulma, sivu, pituus, lampo, tiheys, dv, roundi(sivu * y[0]), int(matka)]


## Ilman lämpötilan, tiheyden ja ruudin lämpötilan vaikutus kantamaan r (m).
func _ilma_siirto(r: float) -> float:
	if _saa.is_empty():
		return 0.0
	var rivi: Array = _saa.rivit[saa_rivi()]
	var y := saa_yksikot(maxf(r, 50.0))
	# Taulukon yksikkökorjaus on korjaus (vastakkainen vaikutukselle).
	return -((float(rivi[2]) / 10.0 - 100.0) * y[2] + (float(rivi[3]) / 10.0 - 100.0) * y[3]
		+ (float(_saa.ruuti) - RUUTI_NORMI) * RUUTI_DV * y[4])


static func saakorj_teksti(v: Vector2) -> String:
	return "%s%d %s%d" % ["O" if v.x >= 0.0 else "V", int(absf(v.x)), "J" if v.y >= 0.0 else "L", int(absf(v.y))]


func _saa_arvo_teksti(i: int, v: int) -> String:
	if i == 0 or i == 1:
		return "%02d" % v
	if i in SAA_KYMMENYKSET:
		return "%+.1f" % (v / 10.0) if i == 6 else "%.1f" % (v / 10.0)
	return "%+d" % v


## Mitä lomakkeen arvo tekee kranaatille taulukon mukaan (korjauksen vastakohta): "6 m lyhyemmälle". Tyhjä kentille,
## joilla ei ole omaa vaikutusta.
func saa_vaikutus(i: int, v: int) -> String:
	var y := saa_yksikot(saa_ampuma().y)
	if i == 2:
		var sivu := roundi(v * y[0])
		return "" if sivu == 0 else "kranaatti %d piirua %s" % [absi(sivu), "vasemmalle" if sivu > 0 else "oikealle"]
	var korjaus := 0.0
	match i:
		3: korjaus = v * y[1]
		4: korjaus = (v - 1000) / 10.0 * y[2]
		5: korjaus = (v - 1000) / 10.0 * y[3]
		6: korjaus = v / 10.0 * y[4]
		_: return ""
	var m := roundi(korjaus)
	return "ei vaikutusta matkaan" if m == 0 else "kranaatti %d m %s" % [absi(m), "lyhyemmälle" if m > 0 else "pidemmälle"]


## Enter lomakkeella: seuraava kenttä, viimeisessä korjaus kirjataan tasolle ja siirrytään neulaan. Tutustumistasolla
## väärällä arvolla ei pääse eteenpäin, vaan oikea arvo kerrotaan.
## Vaikealla virhe näkyy vasta iskemässä.
func _saa_enter() -> void:
	Sfx.play("sot_naksu", -8.0)
	if _saa_ohje:
		_saa_ohje = false
		return
	_saa_virhe = []
	if not vaikea():
		var oikea := saa_oikeat()
		var tarkista := range(SAA_KENTAT.size()) if _saa_kentta == SAA_KENTAT.size() - 1 else [_saa_kentta]
		for i: int in tarkista:  # viimeisessä kaikki: kohtia voi hypätä nuolilla
			if absi(int(_saa_arvot[i]) - int(oikea[i])) > SAA_VARA[i]:
				_saa_kentta = i
				var nimi := String(SAA_KENTAT[i]).get_slice(" (", 0)
				_saa_virhe = ["Ei vielä, vaihe %d/%d: %s" % [i + 1, SAA_KENTAT.size(), nimi],
					"Lomakkeella on %s, oikea arvo on %s." % [_saa_arvo_teksti(i, _saa_arvot[i]), _saa_arvo_teksti(i, oikea[i])],
					"Aseta se ja paina %s." % Settings.cap("interact")]
				return
	if _saa_kentta < SAA_KENTAT.size() - 1:
		_saa_kentta += 1
		return
	_saakorj = Vector2(_saa_arvot[7], _saa_arvot[8])
	_saa_laskettu = true
	_narrate("Sääkorjaus %s kirjattu tasolle: ampuma-arvot luetaan sinisen renkaan kohdalta." % saakorj_teksti(_saakorj), 8.0)
	_taso_vaihe = NEULA


## Ohjelomakkeen teksti kohdalle i: mistä arvo luetaan ja miten se lasketaan, sanoman omilla luvuilla.
## Aiempien kohtien luvut otetaan lomakkeelta.
func saa_opastus(i: int) -> Array:
	var am := saa_ampuma()
	var nro: int = _saa_arvot[0]
	var m: Array = _saa.rivit[nro]
	var suunta := int(am.x / 100.0)
	var y := saa_yksikot(am.y)
	var rivit: Array
	match i:
		0:
			rivit = ["Sanomassa on oma rivi jokaiselle korkeudelle. Katso ampumataulukosta, mitä riviä tämä",
				"lentorata (panos %d, %d m) käyttää, ja aseta se." % [SAA_ALUE_PANOS, int(am.y)]]
		1:
			rivit = ["Rivin %02d numerot 3–4 kertovat, mistä tuulee: %02d. Vähennä ampumasuunta %02d." % [nro, m[0], suunta],
				"Jos tulos on alle nollan, lisää 64 (täysi kierros)."]
		2:
			rivit = ["Etsi 1 kn:n taulukosta rivi %02d. Kerro sen ensimmäinen luku (sivu) rivin %02d tuulen" % [_saa_arvot[1], nro],
				"nopeudella %d kn (numerot 5–6) ja pyöristä. Plus korjaa oikealle, miinus vasemmalle." % m[1]]
		3:
			rivit = ["Saman taulukkorivin toinen luku (pituus) × %d kn, pyöristettynä." % m[1],
				"Plus on vastatuulta, miinus myötätuulta."]
		4:
			rivit = ["Rivin %02d toisen ryhmän alku %03d on lämpötila prosentteina: 9xx = 9x,x %%, 0xx = 10x,x %%." % [nro, int(m[2]) % 1000],
				"Aseta se lomakkeelle sellaisenaan."]
		5:
			rivit = ["Saman ryhmän loppu %03d on ilman tiheys prosentteina, luetaan samoin." % (int(m[3]) % 1000),
				"Aseta se lomakkeelle sellaisenaan."]
		6:
			rivit = ["Ruuti on %+d °C ja taulukko on laadittu +21 °C:lle. Jokainen aste muuttaa lähtönopeutta" % _saa.ruuti,
				"%.1f m/s: kylmempi ruuti hidastaa (miinus), lämpimämpi nopeuttaa (plus)." % RUUTI_DV]
		7:
			rivit = ["Kerro sivutuuli %+d kn taulukon sivuarvolla %.2f piirua / kn ja pyöristä." % [_saa_arvot[2], y[0]],
				"Merkki säilyy: plus oikealle, miinus vasemmalle."]
		_:
			var osat: Array[String] = []
			for k in [3, 4, 5, 6]:
				var v := saa_vaikutus(k, _saa_arvot[k])
				osat.append("0" if v.begins_with("ei") else "%s%s" % ["+" if v.ends_with("lyhyemmälle") else "−", v.get_slice(" ", 1)])
			rivit = ["Kumoa vaikutukset: \"lyhyemmälle\" lisätään, \"pidemmälle\" vähennetään.",
				"Laske yhteen: %s metriä." % "  ".join(osat)]
	var otsikko := "Vaihe %d/%d: %s" % [i + 1, SAA_KENTAT.size(), String(SAA_KENTAT[i]).get_slice(" (", 0)]
	if not vaikea():
		otsikko += ".  Oikea arvo: %s" % _saa_arvo_teksti(i, saa_oikeat()[i])
	return [otsikko] + rivit


func _saa_nakyvissa() -> bool:
	return laskija and kirja_auki() and _taso_vaihe == SAA and not _kirja_nakyvissa


func _saa_rect(s: Vector2, k: float) -> Rect2:
	var koko := Vector2(900, 520) * k
	return Rect2((s - koko) * 0.5, koko)


## METB3-sanoma ja taulukot vasemmalle, laskentalomake oikealle, tason päälle.
func _draw_saa(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := _saa_rect(s, k)
	_view.draw_rect(r, Color(0.09, 0.11, 0.08))  # peittävä pohja: tason tietolaatikko ei kuulla tekstien läpi
	MG.kentta(_view, r, k)
	var am := saa_ampuma()
	var y := saa_yksikot(am.y)
	var vaalea := Color(0.95, 0.94, 0.86)
	var khaki := Color(1.0, 0.88, 0.5)
	# Korostus merkki tarkkuudella (MIL-STD-1472: kriittinen tieto erottuu muusta): vain ne numerot, joista vaiheen arvo
	# luetaan. osat = [Vector2i(ensimmäinen merkki, merkkien määrä)].
	var rivi := func(t: String, yy: float, koko: int, vari: Color, x := 22.0, osat: Array = []) -> void:
		var fk := int(koko * k)
		var alku := r.position + Vector2(x, yy) * k
		for o: Vector2i in osat:
			var vasen := font.get_string_size(t.substr(0, o.x), HORIZONTAL_ALIGNMENT_LEFT, -1, fk).x
			var leveys := font.get_string_size(t.substr(o.x, o.y), HORIZONTAL_ALIGNMENT_LEFT, -1, fk).x
			_view.draw_rect(Rect2(alku + Vector2(vasen - k, -fk), Vector2(leveys + 2.0 * k, fk * 1.25)), Color(0.15, 0.55, 1.0, 0.7))
		_view.draw_string(font, alku, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fk, vari)
	# Osan paikka tekstissä: arvo, joka alkaa merkkijonon "ennen" jälkeen.
	var osa := func(t: String, ennen: String, arvo: String) -> Vector2i:
		return Vector2i(t.find(ennen + arvo) + ennen.length(), arvo.length())
	var v := _saa_kentta
	rivi.call("SÄÄSANOMA", 32.0, 20, khaki)
	# Octantti 3 = pohjoinen leveys, itäinen pituus 0-90°; 642277 = 64,2° N 27,7° E.
	rivi.call("METB33 642277", 58.0, 16, vaalea)
	rivi.call("%02d%03d0 %03d%03d" % [_saa.paiva, _saa.aika, int(SAA_ASEMA / 10.0), int(_saa.paine) % 1000], 76.0, 16, vaalea)
	# Sanoman rivin ZZddff TTTDDD kentät ja missä vaiheessa kutakin tarvitaan.
	var kentat := [["ZZ rivi", Vector2i(0, 2), [0]], ["dd suunta (satoina)", Vector2i(2, 2), [1]],
		["ff nopeus (kn)", Vector2i(4, 2), [2, 3]], ["TTT lämpötila (%)", Vector2i(7, 3), [4]], ["DDD tiheys (%)", Vector2i(10, 3), [5]]]
	var luettava: Array = []
	for i in kentat.size():
		var nyt: bool = v in kentat[i][2]
		if nyt:
			luettava.append(kentat[i][1])
		var selite := String(kentat[i][0])
		rivi.call(selite, 98.0 + i * 18.0, 13, khaki if nyt else vaalea, 170.0, [Vector2i(0, selite.length())] if nyt else [])
	for i in _saa.rivit.size():
		var m: Array = _saa.rivit[i]
		rivi.call("%02d%02d%02d %03d%03d" % [i, m[0], m[1], int(m[2]) % 1000, int(m[3]) % 1000], 98.0 + i * 18.0, 16, vaalea,
			22.0, luettava if i == int(_saa_arvot[0]) else [])
	# Sanoman alla lähtötiedot ja ampumataulukko sarakkeina: suure, luku ja vaikutuksen suunta omissa paikoissaan.
	var viiva := func(yy: float) -> void:
		_view.draw_line(r.position + Vector2(20, yy) * k, r.position + Vector2(440, yy) * k, Color(khaki, 0.35), maxf(1.0, k))
	var solu := func(teksti: String, yy: float, x: float, valittu: bool, koko := 15) -> void:
		rivi.call(teksti, yy, koko, vaalea, x, [Vector2i(0, teksti.length())] if valittu else [])
	viiva.call(226.0)
	for tieto: Array in [["Ampumasuunta", "%02d" % int(am.x / 100.0), 246.0, 22.0, v == 1], ["Matka", "%d m" % int(am.y), 246.0, 240.0, v == 0],
			["Ruuti", "%+d °C" % _saa.ruuti, 266.0, 22.0, v == 6], ["Sanoman rivi", "%02d" % saa_rivi(), 266.0, 240.0, v == 0]]:
		rivi.call(tieto[0], tieto[2], 14, vaalea, tieto[3])
		solu.call(tieto[1], tieto[2], tieto[3] + 130.0, tieto[4], 16)
	viiva.call(276.0)
	rivi.call("AMPUMATAULUKKO, panos %d, %d m" % [SAA_ALUE_PANOS, int(am.y)], 294.0, 13, khaki)
	var taulu := [["Sivutuuli 1 kn", "%.2f" % y[0], "piirua", v == 7],
		["Vastatuuli 1 kn", "%.2f" % y[1], "m lyhyemmälle", v == 8],
		["Lämpötila +1 %", "%.2f" % -y[2], "m pidemmälle", v == 8],
		["Tiheys +1 %", "%.2f" % y[3], "m lyhyemmälle", v == 8],
		["Lähtönopeus DV +1 m/s", "%.1f" % -y[4], "m pidemmälle", v == 8],
		["Ruuti 1 °C yli +21 °C", "+%.1f" % RUUTI_DV, "m/s DV (alle: −)", v == 6]]
	for i in taulu.size():
		var yy := 313.0 + i * 18.0
		rivi.call(taulu[i][0], yy, 14, vaalea)
		solu.call(taulu[i][1], yy, 225.0, taulu[i][3])
		rivi.call(taulu[i][2], yy, 14, vaalea, 290.0)
	viiva.call(411.0)
	rivi.call("1 kn tuuli, sivu / pituus (+ O, + vasta):", 429.0, 13, khaki)
	var oma := posmod(int(_saa.rivit[_saa_arvot[0]][0]) - int(am.x / 100.0), 64)
	for i in 6:  # taulukon rivit lomakkeelle merkityn suunnan ympäriltä
		var kulma := posmod((_saa_arvot[1] if _saa_kentta > 1 else oma) - 2 + i, 64)
		var komp := saa_komponentit(kulma)
		var t := "%02d   %+.2f / %+.2f" % [kulma, komp.x, komp.y]
		var osat: Array = []
		if (v == 2 or v == 3) and kulma == int(_saa_arvot[1]):
			osat = [osa.call(t, "   ", "%+.2f" % komp.x) if v == 2 else osa.call(t, "/ ", "%+.2f" % komp.y)]
		rivi.call(t, 448.0 + (i % 3) * 17.0, 14, vaalea, 22.0 if i < 3 else 200.0, osat)

	rivi.call("LASKENTA (DA 2601-1)", 32.0, 16, khaki, 470.0)
	for i in SAA_KENTAT.size():
		var yy := 68.0 + i * 42.0
		if i == _saa_kentta:
			_view.draw_rect(Rect2(r.position + Vector2(462, yy - 18) * k, Vector2(422, 38) * k), Color(1.0, 0.85, 0.3, 0.28))
		rivi.call(String(SAA_KENTAT[i]), yy, 15, vaalea, 470.0)
		rivi.call(_saa_arvo_teksti(i, _saa_arvot[i]), yy, 18, khaki, 815.0)
		rivi.call(saa_vaikutus(i, _saa_arvot[i]), yy + 15.0, 12, khaki, 470.0)
	rivi.call("%s rivi lomakkeella   %s arvo (%s nopea)   %s %s%s" % [Settings.pair("forward", "back"),
		Settings.pair("left", "right"), Settings.cap("sprint"), Settings.cap("interact"),
		"hyväksy korjaukset" if _saa_kentta == SAA_KENTAT.size() - 1 else "seuraava",
		"   %s ohjeet" % Settings.cap("hint")], 500.0, 13, vaalea)
	if not _saa_virhe.is_empty():
		_view.draw_rect(Rect2(r.position + Vector2(462, 424) * k, Vector2(422, 60) * k), Color(1.0, 0.3, 0.2, 0.35))
		for i in _saa_virhe.size():
			rivi.call(_saa_virhe[i], 440.0 + i * 18.0, 13, khaki if i == 0 else vaalea, 470.0)


## Laskennan ohjelomake sääsanoman päälle: kursorin kohdan ohje ja sanoman lukuohje (vihjenäppäin).
func _draw_saa_ohje(s: Vector2, k: float) -> void:
	var koko := Vector2(900, 350) * k
	var r := Rect2((s - koko) * 0.5, koko)
	_view.draw_rect(r, Color(0.09, 0.11, 0.08))
	MG.kentta(_view, r, k)
	var vaalea := Color(0.95, 0.94, 0.86)
	var khaki := Color(1.0, 0.88, 0.5)
	var rivi := func(t: String, yy: float, koko_t: int, vari: Color) -> void:
		_view.draw_string(ThemeDB.fallback_font, r.position + Vector2(28, yy) * k, t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(koko_t * k), vari)
	rivi.call("LASKENNAN OHJE", 34.0, 20, khaki)
	_view.draw_rect(Rect2(r.position + Vector2(16, 50) * k, Vector2(868, 82) * k), Color(0.35, 0.75, 1.0, 0.18))
	var ohje := saa_opastus(_saa_kentta)
	for i in ohje.size():
		rivi.call(ohje[i], 71.0 + i * 24.0, 15, khaki if i == 0 else vaalea)
	rivi.call("Sanoman lukeminen", 162.0, 15, khaki)
	var luku := ["Rivi, esim. 011016 928028: rivi 01, tuulen suunta 10, nopeus 16 kn, lämpötila 92,8 %, tiheys 102,8 %.",
		"Suunta on satoina NATO-piiruina (täysi kierros 64), mistä tuulee: 00 pohjoinen, 16 itä, 32 etelä, 48 länsi.",
		"Lämpötila ja tiheys ovat prosentteja normaalista; satojen ykkönen on jätetty pois (028 = 102,8 %).",
		"Normaali = standardi-ilmakehä: +15 °C ja 1013,25 hPa merenpinnalla.",
		"Otsikon toinen rivi: päivä ja kellonaika, sääaseman korkeus %d m ja ilmanpaine %.1f %%." % [int(SAA_ASEMA), _saa.paine / 10.0]]
	for i in luku.size():
		rivi.call(luku[i], 186.0 + i * 24.0, 14, vaalea)
	rivi.call("%s tai %s sulje" % [Settings.cap("hint"), Settings.cap("interact")], 330.0, 13, vaalea)


# --- Johtaja: komennot ------------------------------------------------------------------------------------------

func _cat(id: String) -> String:
	for p in PARTS:
		if p[0] == id:
			return p[2]
	return ""


## Seuraava komennon osa: jokainen komento annetaan kokonaan ORDER-järjestyksessä.
func _expected() -> Array:
	return [ORDER[_cmd.size()]] if _cmd.size() < ORDER.size() else []


## Suunta- ja korotusrepliikki: sanat ja suluissa merkintä (suunta aina väliviivalla).
static func suunta_line(s: float) -> String:
	return suunta_text(s)  # tekstinä pelkkä luku (23-25); ääneen (_speak) sanoina


## Panos komennossa: pelkkä järjestysluku ("nollas", "ensimmäinen").
static func panos_cmd(p: int) -> String:
	return ["Nollas", "Ensimmäinen", "Toinen", "Kolmas", "Neljäs", "Viides"][clampi(p, 0, PANOS_MAX)]


## Perussuunta komennossa: pelkkä numero ("yksi", "kaksi").
static func ps_cmd(ps: int) -> String:
	return ["Yksi", "Kaksi"][ps]


static func koro_line(e: float) -> String:
	return "%d" % int(roundf(e))  # kuplassa numeroina; ääneen (_speak) lukusanana


## Johtajan komennon osa (valikko tai testi). Väärä järjestys = "Häh?" eikä laukausta. Lataus ennen panosta: lataaja kysyy
## panosta; lataus panoksen jälkeen mutta ennen suuntaa ja koroa (heitin suuntaamatta) on turvallisuusrike.
func give(id: String) -> void:
	if role != "johtaja" or _done:
		return
	var cat := _cat(id)
	if phase != "kasky":
		return
	if cat == "lataus" and not _cmd.has("ammus"):
		_say("johtaja", _part_text(id), 2.4)
		_order_err += 1
		_tt += 4.0
		return
	if cat == "lataus" and not (_cmd.has("suunta") and _cmd.has("korotus")):
		_say("johtaja", _part_text(id), 2.4)
		_after(0.6, func() -> void: _rikos("Lataus ennen kuin heitin on suunnattu"))
		return
	_say("johtaja", _part_text(id), 2.4)
	if not (cat in _expected()):
		_order_err += 1
		_tt += 4.0
		return
	_cmd.append(cat)
	match cat:
		"varoitus":
			if _samat:  # vanhat arvot: jäljellä on vain ampumiskomento, ja suuntaus tarkistetaan
				_cmd.append_array(ORDER.slice(1, 5))
				_start_lay(1.0)
		"ammus":
			ordered_p = val_p
		"perus":
			_kaanna_perussuuntaan(val_ps)
		"suunta":
			if val_s < SECTOR.x or val_s > SECTOR.y:
				_after(0.5, func() -> void: _rikos("Suunta turvakulman ulkopuolella (%s)" % suunta_text(val_s)))
				return
			ordered_s = val_s
		"korotus":
			ordered_e = val_e
			sight_e = ordered_e
			_start_lay(1.0)
		"lataus":
			_isku_sarja = id == "isku"
			_rounds = _iskun_koko() if _isku_sarja else mini(ROUNDS_OF[id], maxi(1, kranaatteja_jaljella()))  # enintään jäljellä olevat
			_teho = _hit
			_merkki = "sivu"  # johtaja on valmiiksi LATAA-asennossa
		"laukaisu":
			_fire_wanted = true
			_after(0.4, _try_fire)


static func _lataus_id(n: int) -> String:
	return "isku" if n == ISKU else LATAUS_IDS[clampi(n, 1, 5) - 1]


## Ampumiskomento sanoina: "KAKSI KERTAA AMPUKAA!" (tai LATAA!) tai "ISKU, AMPUKAA!".
func ampumiskomento(n: int) -> String:
	return _part_text(_lataus_id(n))


func _part_text(id: String) -> String:
	match id:
		"ammus":
			return panos_cmd(val_p) + "!"
		"perus":
			return ps_cmd(val_ps) + "!"
		"suunta":
			return suunta_line(val_s) + "!"
		"korotus":
			return koro_line(val_e) + "!"
	for p in PARTS:
		if p[0] == id and id in LATAUS_IDS and sulku():
			return "ESTE, AMPUKAA!"
		if p[0] == id and id in LATAUS_IDS and _tm.sanotaan_lataa():
			return String(p[1]).replace("AMPUKAA", "LATAA")
		if p[0] == id and id == "isku":
			return "%s, AMPUKAA!" % _massatuli()[0]
		if p[0] == id:
			return p[1]
	return id


## Suuntain ja apukeppi tulevat näkyviin, kun ensimmäistä suuntausta aletaan tehdä.
func _nayta_suuntain() -> void:
	_suuntain_naytetty = true
	(_parts["suuntain"] as Node3D).visible = true
	_keppi.visible = koord()


## NPC-suuntaaja suuntaa heittimen käsketyille arvoille. Miehistö toimii aina oikein:
## harjoituksen virheet tulevat pelaajan omista komennoista ja suuntauksesta.
func _start_lay(delay: float) -> void:
	_laying = false
	_valmis = false
	_after(delay, func() -> void:
		_nayta_suuntain()
		_laying = true
		_lay_t = -TAHTAYS_S  # rummut ja tähtäys ensin: heitin ei vielä liiku
		_lay_from = Vector3(tube_s, tube_e, tilt)
		_lay_to = Vector3(ordered_s, ordered_e, 0.0))  # kuplat keskelle: NPC suuntaa käsketyt arvot tarkasti


func _step_world(delta: float) -> void:
	if role == "suuntaaja":
		if auto and not manual_dial:
			dial_s = ordered_s
			dial_e = ordered_e
		if phase in ["kasky", "suuntaus"]:
			_miehiston_pari(delta)
		sight_e = dial_e  # korotuskupla on keskellä, kun putki on suuntaimeen asetetulla korolla
	if phase in ["kasky", "suuntaus", "ammunta", "havainto"] and not (phase == "ammunta" and (isku() or not _flying.is_empty())):  # lentoaika ei ole pelaajan aikaa
		_tt += delta
		if _saa_nakyvissa():
			_saa_aika += delta
	if _laying and role == "johtaja":
		var k0 := _lay_t / 3.0
		_lay_t += delta
		var k := clampf(_lay_t / 3.0, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var prev := Vector2(tube_s, tube_e)
		var puoli := smoothstep(0.0, 0.6, k)  # suuntaaja puoliväliin ja apusuuntaaja suoristaa: loput siitä
		var suoristus := smoothstep(0.6, 1.0, k)
		var vali := (_lay_to.x - _lay_from.x) * 0.5
		tube_s = _lay_from.x + vali * (puoli + suoristus)
		tube_e = lerpf(_lay_from.y, _lay_to.y, e)
		tilt = lerpf(_lay_from.z, _lay_to.z, e) + clampf(vali * 0.1, -12.0, 12.0) * (puoli - suoristus)
		_crank_a += Vector2(tube_s - prev.x, tube_e - prev.y) * (TAU / CRANK_MIL)
		if k >= 0.6 and k0 < 0.6:
			_say("suuntaaja", "Onko?", 1.5)
		if k >= 1.0:
			_laying = false
			_valmis = true
			_say("apusuuntaaja", "On – on!", 1.5)
			_valmis_aika = float(kello_tiedot().aika)
			_say("suuntaaja", "VALMIS!", 2.0)
			if _fire_wanted:
				_after(0.5, _try_fire)
	if role == "suuntaaja" and phase == "suuntaus":
		_lay_clock += delta
	# Lentävät kranaatit ja savut.
	for i in range(_flying.size() - 1, -1, -1):
		var fl: Array = _flying[i]
		fl[3] += delta
		# Iskun aiemmat kranaatit eivät putoa ennen viimeistä laukausta: koko isku nähdään lennossa ja maalissa.
		if isku() and phase == "ammunta" and _series.size() < _sarjan_iskemat():
			fl[3] = minf(fl[3], maxf(0.0, fl[4] - 2.0 * LENNON_ALKU - 0.25 * i))
		var k := clampf(fl[3] / fl[4], 0.0, 1.0)
		var b: Vector3 = fl[2]
		var p := _ratapiste(fl, k)
		var n: Node3D = fl[0]
		var nxt := _ratapiste(fl, minf(1.0, k + 0.01))
		n.global_position = p
		if nxt.distance_to(p) > 0.001:
			var fd := (nxt - p).normalized()  # kärki (+Y) lentosuuntaan
			n.global_basis = Basis(_perp(fd), fd, _perp(fd).cross(fd)).orthonormalized()
		# Kiikarissa aina oikeassa koossa, vaikka lentonäkymä olisi sen alla.
		if _cam_mode == "lento" and not _kiikari_hold:  # oikeankokoinen ei erottuisi satojen metrien päästä: sama kranaatti suurennettuna
			n.global_basis = n.global_basis.scaled(Vector3.ONE * maxf(1.0, _cam.global_position.distance_to(p) * LENTOKOKO))
		elif _cam_mode == "komppania" and not _kiikari_hold:
			n.global_basis = n.global_basis.scaled(Vector3.ONE * minf(5.0, 1.0 + fl[3] * 30.0))
		if k >= 1.0:
			n.queue_free()
			_flying.remove_at(i)
			_impact(b)
	_lentoon_kun_lahteneet()
	# Lento näytetään kokonaan: maalialueelle siirrytään, kun ensimmäinen kranaatti on kohteessa ja kaikki ovat lähteneet.
	if phase == "ammunta" and not _maalissa_nahty and not maalialue_piilossa():
		if _series.size() >= _sarjan_iskemat() and _flying.any(func(fl: Array) -> bool: return fl[4] - fl[3] <= ISKEMAAN):
			_maalissa_nahty = true
			_set_cam("maali")
	_step_debris(delta)
	if sulku():
		_sulku.askel(delta)
	_step_viholliset(delta)
	for i in range(_puffs.size() - 1, -1, -1):
		var pf: Array = _puffs[i]
		pf[2] += delta
		var k: float = pf[2] / pf[3]
		var n: Node3D = pf[0]
		if k >= 1.0:
			_palauta("lisaava" if (pf[1] as StandardMaterial3D).blend_mode == BaseMaterial3D.BLEND_MODE_ADD else "savu", pf[1])
			n.queue_free()
			_puffs.remove_at(i)
			continue
		n.scale = Vector3.ONE * (pf[6] + pf[4] * sqrt(k))
		if float(pf[10]) > 0.0:
			pf[5] = (pf[5] as Vector3) * exp(-float(pf[10]) * delta)
		n.position += pf[5] * delta
		var a: float = (1.0 - k * k * k) if pf[11] else (1.0 - k) * (1.0 - k)
		var c: Color = (pf[8] as Color).lerp(pf[9], clampf(k * 1.4, 0.0, 1.0))
		(pf[1] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, a * float(pf[7]))
	_step_streaks(delta)
	if _flash != null:
		_flash_t -= delta
		_flash.visible = _flash_t > 0.0
		_flash.light_energy = SUULIEKKI * maxf(0.0, _flash_t / 0.16)  # hiipuu, ei sammu kerralla


## Räjähdys lähellä: eloon jääneet juoksevat iskukohdasta poispäin 8–16 m (ryhmän alueen sisällä) ja jatkavat sitten.
func _viholliset_pakenevat(at: Vector3) -> void:
	if target_i >= _jokot.size() or sulku():  # sulussa ryhmä suojautuu itse (sulku.gd)
		return
	for jk: Array in _jokot[target_i]:
		var n: Node3D = jk[0]
		if jk[1] or n.has_meta("makaa") or n.global_position.distance_to(at) > 45.0:
			continue
		var juuri := n.get_parent() as Node3D
		var pois := juuri.to_local(n.global_position) - juuri.to_local(at)
		pois.y = 0.0
		var suunta := pois.normalized() if pois.length() > 0.1 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		# Pakenee hautaa pitkin: siihen pätkän päähän, joka vie kauimmas räjähdyksestä.
		var tassa := Vector2(n.position.x, n.position.z)
		var kohde := tassa
		var paras := -INF
		for pk: Array in Korpi.haudan_patkat(tassa):
			for q: Vector2 in pk:
				var hyoty := (q - tassa).dot(Vector2(suunta.x, suunta.z))
				if q.distance_to(tassa) > 0.3 and hyoty > paras:
					paras = hyoty
					kohde = q
		jk[2] = Vector3(kohde.x, 0, kohde.y)
		jk[3] = 0.0
		jk[4] = rng.randf_range(2.5, 4.0)
		jk[5] = 0.0


## Viholliset liikkuvat juoksuhaudoissa: kävelevät rauhallisesti pätkän päähän tai satunnaiseen kohtaan sillä pätkällä,
## pysähtyvät hetkeksi ja jatkavat. Kaatuneet jäävät paikalleen. Vain maali, jota ammutaan (ja seuraava näkyvissä).
const KAVELY := 1.1  # m/s
const HAHMO_R := 0.35  # hahmon säde esteisiin nähden (m)


func _step_viholliset(delta: float) -> void:
	for ti in _jokot.size():
		if ti < target_i or ti > target_i + 1 or (sulku() and ti == target_i and _sulku.kello > 0.0):
			continue
		for jk: Array in _jokot[ti]:
			if jk[1] or (jk[0] as Node3D).has_meta("makaa"):
				continue
			var n: Node3D = jk[0]
			var keho := n.get_child(0) as MeshInstance3D
			if jk[3] > 0.0:
				jk[3] -= delta
				if String(keho.get_meta("asento")) != "seisoo":
					Vihollinen.aseta(keho, "seisoo")
				continue
			var kohde: Vector3 = jk[2]
			var ero := kohde - n.position
			ero.y = 0.0
			jk[5] += delta
			if ero.length() < 0.15:  # perillä: seuraava kohde samalta tai risteävältä pätkältä
				var tassa := Vector2(n.position.x, n.position.z)
				var patkat := Korpi.haudan_patkat(tassa)
				var pk: Array = patkat[rng.randi() % patkat.size()]
				var q: Vector2 = pk[rng.randi() % 2] if rng.randf() < 0.6 else (pk[0] as Vector2).lerp(pk[1], rng.randf())
				var koti: Vector2 = n.get_meta("koti", q)
				if q.distance_to(koti) > REVIIRI:  # hautaa pitkin takaisin omaa paikkaa kohti
					q = Geometry2D.get_closest_point_to_segment(koti, pk[0], pk[1])
				jk[2] = Vector3(q.x, 0, q.y)
				jk[3] = rng.randf_range(1.0, 5.0)
				continue
			var nopeus := KAVELY
			if jk[4] > 0.0:  # pakenee räjähdystä juosten
				jk[4] -= delta
				nopeus = KAVELY * 3.2
			var askel := ero.normalized() * minf(nopeus * delta, ero.length())
			n.position += askel
			var w: Vector3 = (n.get_parent() as Node3D).to_global(n.position)
			n.position.y = _h(w.x, w.z) - (n.get_parent() as Node3D).position.y
			n.rotation.y = atan2(ero.x, ero.z)
			Vihollinen.aseta(keho, "juoksee" if jk[4] > 0.0 else "kavelee", _t + float(n.get_instance_id() % 7) * 0.17)


func _perp(v: Vector3) -> Vector3:
	var u := v.cross(Vector3.UP)
	return u.normalized() if u.length() > 0.001 else Vector3.RIGHT


# --- Suuntaaja: kuuntelu ja ruuvit ---------------------------------------------------------------------------------

var _lay_pen := 0.0
var _rejects := 0  # johtajan hylkäämät suuntaukset
var _tilt_k := 0.03  # kallistus per sivuruuvin piiru; arvotaan jokaiselle suuntaukselle
## Vaikealla tasaus vaikuttaa takaisin suuntaukseen: tasausruuvi kiertää heitintä hieman myös sivusuunnassa, joten
## suuntaa–tasaa on toistettava, kunnes kumpikin on kohdallaan (tutustumistasolla tasaus ei riko suuntausta).
var _cmd_same := false  # komento ei muuttanut sivua eikä koroa (tehoammunta vanhoilla arvoilla)
var _tasattu := 0  # apusuuntaajan kuittaamat kuplat: 1 = sivu, 2 = sivu ja koro
var _tasaus_tauko := 0.0
var _onko_kysytty := false  # tietokonesuuntaaja on kysynyt "Onko?" (pelaaja apusuuntaajana)
const TASAUS_KIERROKSIA := 5  # suuntaa–tasaa saa kiertää näin monta kertaa ennen johtajan tarkistusta
var _tasaus_kierros := 0
var _queue_tail: Array = []  # tulikomennon loppu (lataa): sanotaan vasta suuntaajan VALMIS-ilmoituksen jälkeen
var _lay_step := 0  # suuntaus: 0 = rummun sivu ja koro, 1 = suuntaus (←→ putki ristikon ja apukepin symmetriaan), 2 = kuplat (↑↓ koro, kupla keskelle); E siirtää seuraavaan, viimeinen E = VALMIS ja tuli
var _lay_clock := 0.0


## NPC-johtajan komento jonoon: aina kaikki osat. Laukaisu on aina
## KOMENNOSTANI: TULI tulee vasta suuntaajan VALMIS-ilmoituksen jälkeen. Jonon osa: [luokka, teksti, vastaanottaja]; suuntaaja
## (pelaaja) kuittaa omat osansa (kuittaa), muut etenevät itsestään. Ryhmä ei toista komentoja.
func _npc_command() -> void:
	var t: Dictionary = TARGETS[target_i]
	_queue.clear()
	if not koord() and _cmd_new and not _esisuunnattu:  # ensin peruslukemilla johtajan osoittamaan kohtaan
		_esisuunnattu = true
		_esisuuntaus = true
		_cmd_same = false
		_queue_tail = []
		ordered_s = BASE_S
		ordered_e = PERUSKORO
		_dial_e_on = true
		_queue.append(["suunta", "Peruslukemilla suuntaa, %s, %d!" % [suunta_text(BASE_S), int(PERUSKORO)], "suuntaaja"])
		_next_part(0.8)
		return
	var new_s := ordered_s
	var new_e := ordered_e
	if _cmd_new:
		ordered_p = _panos_matkalle(_kohde.length())
		new_s = BASE_S  # suorasuuntaus: sivu aina 30-00 ja koro etäisyyden mukaan; muuten arvot tulevat laskijalta alempana
		new_e = roundf(e_for(_est_r, ordered_p) / 10.0) * 10.0
	elif not sulku():
		var last: Vector3 = _impacts[-1]
		var tp := ground_at(t.s, t.r)
		var lat := _lateral_mils(last, tp)
		var dr := Vector2(last.x, last.z).length() - Vector2(tp.x, tp.z).length()
		new_s = roundf(ordered_s - lat)
		new_e = clampf(roundf((ordered_e + de_for(dr, ordered_p, ordered_e)) / 5.0) * 5.0, E_MIN, E_MAX)
	if koord():  # arvot laskijalta tulenjohdon koordinaateista
		var la := laskijan_arvot()
		new_s = la.x
		new_e = la.y
	var uusi_panos := sulku() and not _cmd_new and _panos_matkalle(_kohde.length()) != ordered_p
	if uusi_panos:
		ordered_p = _panos_matkalle(_kohde.length())
	var s_changed := _cmd_new or absf(new_s - ordered_s) >= 1.0
	var e_changed := _cmd_new or uusi_panos or absf(new_e - ordered_e) >= 1.0
	if _hit and not _cmd_new and not sulku():  # tehoammunta vanhoilla arvoilla
		new_s = ordered_s
		new_e = ordered_e
		s_changed = false
		e_changed = false
	_dial_s_on = not s_changed  # ei uutta sivua: rumpu on jo oikein ja vapaa
	_dial_e_on = not e_changed
	_cmd_same = not s_changed and not e_changed  # vanhoilla arvoilla: suuntausta ei tarvitse tehdä uudestaan
	_queue.append(["varoitus", "TULIKOMENTOJA!", "suuntaaja"])
	if not _cmd_same:  # samoilla arvoilla sanotaan vain TULIKOMENTOJA ja ampumiskomento
		_queue.append_array([["ammus", panos_cmd(ordered_p) + "!", "ammusmies"],
			["perus", ps_cmd(ordered_ps) + "!", "suuntaaja"], ["suunta", suunta_line(new_s) + "!", "suuntaaja"],
			["korotus", koro_line(new_e) + "!", "suuntaaja"]])
	var koko := _kaskyn_koko(int(t.teho))
	_isku_sarja = koko == ISKU
	_rounds = _iskun_koko() if _isku_sarja else maxi(1, koko)
	_teho = _hit
	# Johtaja sanoo ensin vain sivun ja koron, odottaa suuntauksen ja tasauksen (VALMIS) ja käskee vasta sitten ladata.
	_queue_tail = [["lataus", _part_text("isku" if isku() else _lataus_id(_rounds)), "lataaja"]]
	ordered_s = new_s
	ordered_e = new_e
	if sulku():
		_sulku.komento_annettu()
	_next_part(0.8)


func _next_part(delay: float) -> void:
	_after(delay, func() -> void:
		if _queue.is_empty() or _done:
			return
		var part: Array = _queue.pop_front()
		_say("johtaja", part[1], 3.5)
		if part[0] == "suunta":
			_nayta_suuntain()  # suuntaaja alkaa kääntää rumpua
			_dial_s_on = true  # rumpua saa kääntää jo, vaikka johtaja vielä sanoo käskyä
		elif part[0] == "korotus":
			_dial_e_on = true
		if part[2] == "suuntaaja":
			_pending = part
			if not auto:  # pelaajan ei tarvitse rämpyttää E:tä: seuraava osa tulee itsestään, kun tämä on kuultu
				_after(1.7, kuittaa)
			return
		if part[0] == "lataus":  # ladataan heti; HUOMIO ja TULTA tulevat, kun kranaatti on suulla (_load_and_fire)
			_merkki = "sivu"
			_fire_wanted = true
			_after(2.6, _try_fire)
			return
		_next_part(1.8))


## Rummuille merkityt lukemat vastaavat käskyä: niihin ei enää palata, jäljellä on suuntaus apusuuntaajan kanssa.
func _rummut_oikein() -> bool:
	return absf(dial_s - ordered_s) <= 0.5 and absf(dial_e - ordered_e) <= 0.5


func _aloitusvaihe() -> int:
	return 2 if apu else 1 if _rummut_oikein() else 0


## Suuntaaja on kuullut komennon osan (E). Viimeisen osan jälkeen suuntaus alkaa.
func kuittaa() -> void:
	if role != "suuntaaja" or _pending.is_empty() or phase != "kasky":
		return
	_pending = []
	if _queue.is_empty():
		phase = "suuntaus"
		_lay_clock = 0.0
		_siirto = Vector2(absf(ordered_s - tube_s), absf(ordered_e - tube_e))
		_lay_step = _aloitusvaihe()
		_tasaus_kierros = 0
		_onko_kysytty = false
		_tilt_k = rng.randf_range(0.06, 0.14) * (1.0 if rng.randf() < 0.5 else -1.0)
		_lay_pen = maxf(0.0, _lay_pen)
		# Tehoammunta vanhoilla arvoilla: rummut, suuntaus ja kuplat ovat yhä kohdallaan eikä heitintä ole koskettu,
		# joten suuntaaja ilmoittaa suoraan VALMIS. Ennen koko suuntaus tehtiin turhaan uudestaan, vaikka mikään ei
		# muuttunut. Vaikealla heitin suunnataan silti joka laukaukselle uudestaan, kuten oikeassa harjoituksessa.
		if _cmd_same and not vaikea():
			_after(0.6, report_ready)
			return
		_narrate(_step_text(), 6.0)
	else:
		_next_part(0.5)


func _step_text() -> String:
	if apu:
		return "Tuo korokupla keskelle korkokammella ↑↓ jo suuntauksen aikana. Kun suuntaaja kysyy \"Onko?\", tuo sivukupla keskelle sivukammella ←→ (Shift nopea). %s = \"On – on!\"" % Settings.action_key("interact")
	match _lay_step:
		0:
			return "1/2 Rummut: aseta suuntaimeen sivu %s (←→) ja koro %d (↑↓). Shift nopea. %s = valmis." % [suunta_text(ordered_s), int(ordered_e), Settings.action_key("interact")]
		1 when vaikea():  # tähtäys luetaan itse suuntaimesta
			return ""
		1 when not koord():  # suorasuuntaus
			return "2/2 Suuntaa puoliväliin: käännä suuntakampea ←→ puoleen matkaan tähtäyspisteestä (%s). Apusuuntaaja suoristaa, ja tähtäys osuu kohdalleen. %s = \"Onko?\"" % [String(MAAMERKIT[target_i][0]).to_lower(), Settings.action_key("interact")]
		1:
			return "2/2 Suuntaa puoliväliin: käännä suuntakampea ←→ puoleen matkaan kohdasta, jossa keltainen viiva ja apukeppi ovat yhtä kaukana laatan keskustasta. Apusuuntaaja suoristaa. %s = \"Onko?\"" % Settings.action_key("interact")
	return "Apusuuntaaja tasaa kuplat."


## E suuntauksessa. Suuntaaja: rummut -> tähtäys -> apusuuntaaja tasaa. Apusuuntaaja: kuplat ovat keskellä.
func lay_confirm() -> void:
	if role != "suuntaaja" or phase != "suuntaus":
		return
	if apu:
		if absf(dial_s - ordered_s) > 0.5 or absf(dial_e - ordered_e) > 0.5 or absf(suoristettu_s() - ordered_s) > 0.6:
			_narrate("Suuntaus on vielä kesken.", 2.0)
			return
		var sivu_on := absf(tilt) <= 1.5
		var koro_on := absf(tube_e - sight_e) <= 2.0
		if sivu_on and koro_on:  # "on" kummallekin kuplalle; jos kupla ei ole keskellä, apusuuntaaja on siitä hiljaa
			_kuplapuhe("apusuuntaaja", "On – on!")
		elif sivu_on or koro_on:
			_kuplapuhe("apusuuntaaja", "On!")
		if sivu_on and koro_on:
			report_ready()
		return
	if _lay_step < 2:
		_lay_step += 1
		if _lay_step == 2:
			_tasattu = 0
			_tasaus_tauko = 0.6
			_kuplapuhe("suuntaaja", "Onko?")
		_narrate(_step_text(), 6.0)
		Sfx.play("sot_naksu", -8.0, 0.9)


## Tietokoneen ohjaama pari tekee oman osansa: apusuuntaajalle suuntaaja kääntää rummut ja suuntakammen, suuntaajalle
## apusuuntaaja tasaa kuplat tähtäyksen jälkeen.
func _miehiston_pari(delta: float) -> void:
	if apu:
		if phase == "suuntaus" or _dial_s_on:
			dial_s = move_toward(dial_s, ordered_s, 250.0 * delta)  # heti, kun sivu on kuultu komennosta
		if (phase == "suuntaus" or _dial_e_on) and dial_s == ordered_s:  # koro vasta sivun jälkeen
			dial_e = move_toward(dial_e, ordered_e, 150.0 * delta)
		# Rumpujen merkintä ei liikuta heitintä: vasta kun lukemat on merkitty ja laattaan tähdätty, putki kääntyy.
		var merkitty := phase == "suuntaus" and dial_s == ordered_s and dial_e == ordered_e
		_pari_t = _pari_t + delta if merkitty else 0.0
		var vajaa := ordered_s - suoristettu_s()
		if _pari_t > TAHTAYS_S and absf(vajaa) > 0.01:
			turn_screws(clampf(vajaa * 0.5, -80.0 * delta, 80.0 * delta), 0.0, 0.0)  # puoliväliin: loput tulee suoristuksesta
		elif _pari_t > TAHTAYS_S and not _onko_kysytty:
			_onko_kysytty = true
			_kuplapuhe("suuntaaja", "Onko?")
	elif phase == "suuntaus" and _lay_step == 2:
		_tasaa_kuplat(delta)


## Suuntaaja kysyi "Onko?": apusuuntaaja tasaa ensin sivukuplan ja sitten korokuplan ja kuittaa kummankin erikseen.
func _tasaa_kuplat(delta: float) -> void:
	_tasaus_tauko -= delta
	if _tasaus_tauko > 0.0:
		return
	var de := move_toward(tube_e, sight_e, 100.0 * delta) - tube_e
	var dt := move_toward(tilt, 0.0, 6.0 * delta) - tilt
	match _tasattu:
		0:
			if absf(dt) > 0.001:
				turn_screws(0.0, 0.0, dt)
				return
			_kuplapuhe("apusuuntaaja", "On!")
		1:
			if absf(de) > 0.001:
				turn_screws(0.0, de, 0.0)
				return
			_kuplapuhe("apusuuntaaja", "On – on!")
		_:
			_tasaus_valmis()
			return
	_tasattu += 1
	_tasaus_tauko = 0.5


## Suuntaajan ja apusuuntaajan lyhyt vuoropuhelu.
func _kuplapuhe(r: String, kupla: String) -> void:
	_say(r, kupla, 2.0)


## Hyväksyttävä suuntausvirhe piiruina: puoliväli arvioidaan silmällä.
func sallittu_virhe() -> float:
	return 3.0 if vaikea() else 5.0


## Suoristus siirtää putkea sivussa (turn_screws), joten suuntaus tarkistetaan sen jälkeen: jos puoliväli ei osunut,
## palataan suuntaamaan. Suuntaa–tasaa toistuu, kunnes kumpikin on kohdallaan — enintään TASAUS_KIERROKSIA
## kertaa, minkä jälkeen johtaja tarkistaa arvot (report_ready) eikä suuntaaja jää kehään.
func _tasaus_valmis() -> void:
	if _tasaus_kierros < TASAUS_KIERROKSIA and (absf(sight_picture().asym) > sallittu_virhe() or absf(tube_e - ordered_e) > 2.0):
		_tasaus_kierros += 1
		_lay_step = 1
		Sfx.play("sot_naksu", -8.0, 0.9)
		_narrate(_step_text(), 6.0)
		return
	report_ready()


## Rummun pyöritys nuolilla: ←→ sivu, ↑↓ koro. Pito toistaa askelia, ja vauhti kasvaa pitäessä (1 → 14 → 40/s); Shift ×5.
var _dial_s_on := true  # sivurumpu aktiivinen, kun suuntakomento on alkanut kuulua
var _dial_e_on := true


## Suuntaajan rummut (lukemien merkitseminen): painallus kääntää piirun, Shift 10 piirua; pohjassa pidettäessä toistuu.
func _turn_dials(delta: float) -> void:
	var askel := 10.0 if Input.is_action_pressed("sprint") else 1.0
	var ds := (1 if _painettu("right", delta) else 0) - (1 if _painettu("left", delta) else 0)
	var de := (1 if _painettu("back", delta) else 0) - (1 if _painettu("forward", delta) else 0)  # ↓ suurempi koro, ↑ pienempi
	if phase == "kasky" and not _dial_s_on:
		ds = 0
	if phase == "kasky" and not _dial_e_on:
		de = 0
	if ds != 0:
		dial_s = clampf(dial_s + ds * askel, 2500.0, 3499.0)
	if de != 0:
		dial_e = clampf(dial_e + de * askel, E_MIN, E_MAX)


## Sivu, johon putki asettuu, kun heitin suoristetaan.
func suoristettu_s() -> float:
	return tube_s + tilt / _tilt_k


## Ruuvit (suuntaaja-rooli tai testi): suunta ja korotus piiruina, kallistus. Puolivälisääntö: suuntaruuvi kallistaa
## heitintä (sivukupla), ja suoristus siirtää putkea vielä saman verran samaan suuntaan — putki käännetään siis puoliväliin.
func turn_screws(ds: float, de: float, dt: float) -> void:
	tube_s = clampf(tube_s + ds - dt / _tilt_k, SIVU_RAJAT.x, SIVU_RAJAT.y)
	tube_e = clampf(tube_e + de, E_MIN, E_MAX)
	tilt = clampf(tilt + dt + ds * _tilt_k, -60.0, 60.0)
	_crank_a += Vector2(ds, de) * (TAU / CRANK_MIL)
	_crank_t += dt * 1.6
	if (absf(ds) + absf(de) + absf(dt)) > 0.0 and fmod(_t, 0.18) < get_process_delta_time():
		Sfx.play("rattle", -16.0, 1.6)


## VALMIS (suuntaaja-rooli): virhe piiruina ja kuplat -> pisteet; liian aikainen = hajonta (ei rike). Suunta
## turvakulman ulkopuolella on rike.
func report_ready() -> void:
	if role != "suuntaaja" or phase != "suuntaus":
		return
	if tube_s < SECTOR.x or tube_s > SECTOR.y:
		_rikos("Suunta turvakulman ulkopuolella (%s)" % suunta_text(tube_s))
		return
	if absf(tilt) <= 1.5:  # kupla näyttää olevan keskellä: viimeiset hiuksenhienot erot pois
		turn_screws(0.0, 0.0, -tilt)
	var pic := sight_picture()
	_acc_now = pic.acc
	var ds := tube_s - ordered_s  # = kollimaattorikuvan epäsymmetria (sight_picture asym)
	var de := tube_e - ordered_e  # todellinen virhe käskyyn: myös väärin asetettu nuppi tuo virhettä
	# Johtaja tarkistaa ampuma-arvot: jos jokin ei täsmää, suunnataan kokonaan uudestaan eikä ammuta missään tapauksessa.
	var bad: Array = []
	if absf(dial_s - ordered_s) > 0.5:
		bad.append("sivurumpu väärin, pitää olla %s" % suunta_text(ordered_s))
	if absf(dial_e - ordered_e) > 0.5:
		bad.append("kororumpu väärin, pitää olla %d" % int(ordered_e))
	if absf(pic.asym) > sallittu_virhe():
		bad.append(("ei suunnattu tasan: viiva ja apukeppi eri etäisyydellä laatasta, putki liikaa %s" if koord() else "viiva ei ole tähtäyspisteessä, putki liikaa %s") % ("oikealla" if ds > 0.0 else "vasemmalla"))
	if absf(de) > 2.0:
		bad.append("koro %s" % ("liian suuri" if de > 0.0 else "liian pieni"))
	if absf(tilt) > 2.5:
		bad.append("kupla ei ole keskellä")
	if not bad.is_empty():
		_lay_pen += 10.0
		_lay_step = _aloitusvaihe()
		_tasaus_kierros = 0
		_onko_kysytty = false
		_tilt_k = rng.randf_range(0.06, 0.14) * (1.0 if rng.randf() < 0.5 else -1.0)
		_narrate("Suuntaus ei kelpaa: %s." % ", ".join(bad), 7.0)
		_rejects += 1
		return
	var pts := 100.0 - 6.0 * maxf(0.0, absf(ds) - 2.0) - 6.0 * absf(de) - 4.0 * absf(tilt) - maxf(0.0, _lay_clock - suuntausaika()) * 2.0 - _lay_pen
	pts = clampf(pts, 0.0, 100.0)
	_layings.append({"pts": pts, "ds": ds, "de": de, "tilt": tilt, "t": _lay_clock, "acc": pic.acc, "lay_pts": pts,
		"raja": suuntausaika(), "hylatty": roundi(_lay_pen / 10.0), "kierros": _tasaus_kierros})
	_diag("KRH suuntaus: suunta %.1f (käsky %s, virhe %.1f), kollimaattori risti-laatta %.1f, laatta-keppi %.1f, tarkkuus %.0f %%, korotus %.1f (virhe %.1f), kallistus %.1f, aika %.1f s, pisteet %.0f%s" % [
		tube_s, suunta_text(ordered_s), ds, pic.c_l, pic.l_a, pic.acc, tube_e, de, tilt, _lay_clock, pts, ""])
	_lay_pen = 0.0
	_note_t = 0.0  # suuntausvaiheen ohje pois
	_say("suuntaaja", "VALMIS!", 2.0)
	phase = "kasky"
	if _esisuuntaus:  # heitin on peruslukemilla maalin suunnassa: nyt tulikomento, koro etäisyyden mukaan
		_esisuuntaus = false
		_after(1.2, _npc_command)
		return
	_valmis = true
	if sulku():
		_sulku.pelaaja_valmis()
	if not _queue_tail.is_empty():  # nyt vasta johtaja käskee ladata
		_queue = _queue_tail.duplicate()
		_queue_tail = []
		_next_part(1.0)


# --- Laukaus ja osuma ----------------------------------------------------------------------------------------------

func _try_fire() -> void:
	if _done or not _valmis or not _fire_wanted or phase == "ammunta":
		return
	if sulku() and not _tm.hj():  # johtajalla sulku ammutaan hänen TULTA-merkistään
		_sulku.laukaisu()
	phase = "ammunta"
	_merkki = "sivu"  # LATAA tuli tulikomennossa
	_fire_wanted = false
	_valmis = false
	_series.clear()
	_sarja_id += 1
	_yhteis = 0
	if _poydalla < _rounds:  # vain esteessä, kun kannellinen on ammuttu
		_tayta_ammuspoyta()
	_maalissa_nahty = false
	if _tm.hj():
		if isku():
			_isku_alku = _shots
		_set_cam("johtaja")
		_tm.aloita_sarja(_sarja_id)
		return
	if isku():
		_isku_alku = _shots
		_set_cam("wide")
		_narrate("%s: %d %s%s niin nopeasti kuin pystytään. %s pohjassa ohittaa." % [_massatuli()[0], _rounds, "kranaatti" if _rounds == 1 else "kranaattia",
			" putkea kohti, %s %d," % ["komppanialta" if raskas else "joukkueelta", _sarjan_iskemat()] if koord() else "", Settings.cap("interact")], 8.0)
		var ajat := _latausajat(_rounds)
		for n in _rounds - 1:
			_after(ajat[n], _load_and_fire.bind(false, _sarja_id))
		_after(ajat[_rounds - 1], _load_and_fire.bind(true, _sarja_id))  # viimeinen on yhteislaukaus
		return
	if role == "suuntaaja":  # suuntaimelta koko ryhmään: johtajan merkit ja lataaja näkyvät
		_set_cam("johtaja")
	var ajat := _latausajat(_rounds)
	for n in _rounds:
		_after(ajat[n], _load_and_fire.bind(n == _rounds - 1, _sarja_id))


## Sarjan latausten alkuhetket (s). Joukkueena myös oman ryhmän väli vaihtelee hieman, ettei isku kulje kellon tahdissa.
func _latausajat(n: int) -> Array:
	var ajat: Array = []
	var t := 0.0
	for i in n:
		ajat.append(t)
		t += LATAUS_VALI + (rng.randf_range(0.0, LATAUS_HEITTO) if koord() and (yhteis_lopuksi() or not isku()) else 0.0)
	return ajat


## Näytetäänkö ammuntaa maalialueella (kamera siirtyi sinne ensimmäisen kranaatin pudotessa).
func iskua_katsotaan() -> bool:
	return phase == "ammunta" and _cam_mode == "maali"


## Iskun ohitus: ampumatta olevat ja ilmassa olevat kranaatit merkitään saman tien maahan ja siirrytään iskemiin.
func ohita_isku() -> void:
	if phase != "ammunta" or not isku() or _tm.hj():  # johtajan isku näytetään kokonaan
		return
	_sarja_id += 1
	_yhteis = 0
	for fl: Array in _flying:
		(fl[0] as Node3D).queue_free()
	_flying.clear()
	if _held != null:
		_held.queue_free()
		_held = null
	_putkessa = false
	for r: String in _kranaattiotteet:
		(_people[r] as Node3D).clear_ik()
		for lr: String in ["_r", "_l"]:
			(_people[r] as Node3D).clear_grip(lr)
	_kranaattiotteet.clear()
	if _komppania != null:
		_komppania.lopeta()
	var muut := _muut()
	for nro: int in [OMA_RYHMA] + muut.keys():
		var paikka: Vector3 = muut.get(nro, Vector3.ZERO)
		var arvot := heittimen_arvot(nro)
		var ammuttu := _series.filter(func(sr: Array) -> bool: return sr[4] == nro).size()
		for i in _rounds - ammuttu:
			var r := range_of(arvot.y, int(arvot.z))
			var siirto := _peitteen_siirto(nro)
			_series.append([_iskemapiste(arvot.x, r, paikka + siirto), _siirretty(ground_at(arvot.x + _suunnastus, r), paikka + siirto), false, false, nro])
			if nro == OMA_RYHMA:
				_shots += 1
	_tayta_ammuspoyta()  # ohitetutkin kranaatit pois kannelta
	for sr: Array in _series:
		if not sr[2]:
			sr[2] = true
			_impacts.append(sr[0])
	_start_cutscene()


## Joukkueen tietokoneen ohjaamat heitinryhmät: numero -> paikka pelaajan ryhmästä (m). Ne ovat kuvan
## ulkopuolella eikä niistä piirretä mitään; ne ampuvat laskijan arvoilla (samat panos, sivu ja koro), joten niiden
## iskemät ovat maalissa saman verran sivussa kuin ryhmä asemassa. Pelaajan ryhmä on keskellä.
const OMA_RYHMA := 2
const MUUT_RYHMAT := {1: Vector3(-20, 0, 0), 3: Vector3(20, 0, 0)}


## Muut ampuvat heittimet: numero -> paikka omasta heittimestä (m). Suorasuuntauksessa ampuu vain oma heitin,
## koordinaattimenetelmässä kevyellä joukkue (3) ja raskaalla koko komppania (9).
func _muut() -> Dictionary:
	if not koord():
		return {}
	if raskas:
		_pystyta_komppania()
		return _komppania.muut()
	return MUUT_RYHMAT


## Heittimen ampuma-arvot (x = sivu, y = koro, z = panos). Oma joukkue ampuu laskijan arvoilla. Raskaalla 2. ja 3. joukkueella
## on omansa: ne on laskettu joukkueen asemasta hieman maalin sivuun (Komppania.HAJAUTUS), jotta tuli leviää maalialueelle.
func heittimen_arvot(nro: int) -> Vector3:
	var j := Komppania.joukkue(nro)
	if not raskas or j == 1:
		return Vector3(ordered_s, ordered_e, ordered_p)
	var kasky := _kasketty_paikka()
	var eteen := Vector3(kasky.x, 0, kasky.z).normalized()
	var h: Vector2 = Komppania.HAJAUTUS[j]
	var d: Vector3 = kasky + eteen.cross(Vector3.UP) * h.x + eteen * h.y - _komppania.keskikohta(j)
	var r := Vector2(d.x, d.z).length()
	var p := _panos_etaisyydelle(r)
	return Vector3(roundf(BASE_S + atan2(d.x, -d.z) / MIL - _suunnastus), roundf(e_for(r, p)), p)


## Kauempana oleva joukkue voi tarvita toisen panoksen: käsketty, jos se ylettyy matkalle r, muuten lähin ylettyvä.
func _panos_etaisyydelle(r: float) -> int:
	for d: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
		var p := ordered_p + d
		if p >= 0 and p <= PANOS_MAX and r >= range_of(E_MIN, p) and r <= (E_MAX if p == 0 else float(_kantamat[p])):
			return p
	return ordered_p


const RYHMAN_HEITTO := 0.9  # muun ryhmän laukaus enintään näin paljon (s) ennen tai jälkeen oman
const VIIMEINEN_HEITTO := 0.15
const LATAUS_HEITTO := 0.5  # koordinaattimenetelmässä latausvälin satunnainen lisä (s)


## Iskemiä sarjassa: koordinaattimenetelmässä jokainen ryhmä ampuu käsketyt kranaatit.
func _sarjan_iskemat() -> int:
	return _rounds * (1 + _muut().size())


## Muiden heitinryhmien vaihe tilanneruutuun.
func ryhmien_tila() -> String:
	if phase == "ammunta":
		return "ampuvat"
	if _valmis:
		return "VALMIS"
	return "suuntaavat" if _laying or _annettu or phase == "suuntaus" else "odottavat"


## Muun heitinryhmän laukaus: lähtö kuuluu sivulta vaimeampana, iskemä lentoajan päästä.
func _ryhma_ampuu(nro: int, id: int) -> void:
	if _done or phase != "ammunta" or id != _sarja_id:
		return
	var paikka: Vector3 = _muut()[nro]
	var arvot := heittimen_arvot(nro)
	var r := range_of(arvot.y, int(arvot.z))
	# Kauempana olevan joukkueen laukaus kuuluu vaimeampana ja äänen matka-ajan päästä.
	var vaimennus := -10.0 - maxf(0.0, paikka.length() - 30.0) * 0.07 - (6.0 if _wear_muffs else 0.0)
	var korkeus := rng.randf_range(0.85, 0.95) * _aanen_korkeus()
	if raskas:
		_komppania.laukaus(nro)
		_after(paikka.length() / 340.0, func() -> void: Sfx.play("krh_lahto", vaimennus, korkeus))
	else:
		Sfx.play("krh_lahto", vaimennus, korkeus)
	var siirto := _peitteen_siirto(nro)
	var to := _iskemapiste(arvot.x, r, paikka + siirto)
	_series.append([to, _siirretty(ground_at(arvot.x + _suunnastus, r), paikka + siirto), false, false, nro])
	_lennata(_muzzle() + paikka, to, arvot.x, r, arvot.y, nro)
	_diag("KRH ryhmä %d laukaus maali %d: suunta %.0f korotus %.0f panos %d -> paikka %s" % [nro, target_i + 1, arvot.x,
		arvot.y, int(arvot.z), to.snapped(Vector3.ONE * 0.1)])


## Peitteen seuraavan laukauksen siirto käsketystä pisteestä (m): koko tuliyksikön laukaukset jakautuvat tasaisesti PEITE_ALA:lle
## poikittain ampumasuuntaan. Muissa tulimuodoissa nolla.
func _peitteen_siirto(nro: int) -> Vector3:
	if not isku() or _tm.muoto != "peite":
		return Vector3.ZERO
	var putket: Array = [OMA_RYHMA] + _muut().keys()
	var ammuttu := _series.filter(func(sr: Array) -> bool: return sr[4] == nro).size()
	var i := ammuttu * putket.size() + putket.find(nro)
	var n := putket.size() * _rounds
	var eteen := Vector3(_kasketty_paikka().x, 0, _kasketty_paikka().z).normalized()
	return eteen.cross(Vector3.UP) * ((i + 0.5) / n - 0.5) * PEITE_ALA.x + eteen * (fposmod(i * 0.618 + 0.25, 1.0) - 0.5) * PEITE_ALA.y


## Maaston piste siirrettynä heitinryhmän paikan verran.
static func _siirretty(p: Vector3, paikka: Vector3) -> Vector3:
	var q := p + paikka
	q.y = _h(q.x, q.z)
	return q


## Käskettyjen arvojen osoittama kohta maastossa.
func _kasketty_paikka() -> Vector3:
	return ground_at(ordered_s + _suunnastus, range_of(ordered_e, ordered_p))


## Iskemä sivulukemasta (piirua) ja kantamasta (m), ryhmän paikasta laskettuna: sää (vain sääsanoman kanssa) ja
## tehoammunnassa satunnaishajonta. Kerta-ammunnassa kranaatti putoaa arvojen ja suuntauksen osoittamaan kohtaan.
func _iskemapiste(s_eff: float, r_eff: float, paikka := Vector3.ZERO) -> Vector3:
	s_eff += _suunnastus
	if _rounds >= 2:
		r_eff += rng.randfn(0.0, HAJONTA_MATKA) * hajonta
		s_eff += rng.randfn(0.0, HAJONTA_SIVU) * hajonta
	r_eff += _ilma_siirto(r_eff)
	# Tuuli: ajautuma ampumasuunnassa (pidentää/lyhentää) ja sivulle (piiruiksi etäisyyden mukaan).
	var ta := (s_eff - BASE_S) * MIL
	var eteen := Vector3(sin(ta), 0, -cos(ta))
	var oik := Vector3(cos(ta), 0, sin(ta))
	r_eff += _tuuli.dot(eteen) * TUULI_AJO
	s_eff += (_tuuli.dot(oik) * TUULI_AJO / maxf(r_eff, 50.0)) / MIL
	return _siirretty(ground_at(s_eff, r_eff), paikka)


const VALUU := 0.4  # kranaatin valumisaika putkeen (s): päästöstä lähtöön


func _load_and_fire(viimeinen: bool, id: int) -> void:
	if _done or id != _sarja_id:
		return
	_lataa_kranaatti()
	_anna_merkki("sivu", "LATAA!", id)
	if viimeinen and yhteis_lopuksi():  # pelaajan ollessa johtaja merkit tulevat tässäkin itsestään
		_yhteislaukaus(id)
		return
	_after(PUDOTUS + 0.1 if raskas else SUUSSA - 0.2, _anna_merkki.bind("ylos", "HUOMIO!", id))  # sana ehtii loppuun ennen TULTA:a
	_after(PAASTO + VALUU - NARUN_VETO if raskas else PAASTO - 0.1, _anna_merkki.bind("alas", "TULTA!", id))
	if koord():
		for nro: int in _muut():
			# Joka ryhmällä ja laukauksella oma viiveensä, joten iskemien järjestys ja välit vaihtelevat. Viimeinen
			# yhteislaukaus lähtee lähes yhtä aikaa.
			_after(PAASTO + VALUU + muun_viive(viimeinen, false), _ryhma_ampuu.bind(nro, id))
	_after(0.5, func() -> void:
		if id != _sarja_id:
			return
		if _merkki == "sivu" and not isku() and not _maalissa_nahty:  # koko ryhmä ja johtajan käsimerkit kuvassa
			_set_cam("johtaja"))
	if raskas:
		_after(PAASTO + VALUU - NARUN_VETO, _veda_narusta.bind(viimeinen, id))
	else:
		_after(PAASTO, _irti.bind(viimeinen, id))


var _yhteis := 0  # iskun yhteislaukaus: 1 = kranaatti suulla, odotetaan HUOMIO:ta, 2 = odotetaan TULTA:a


## Iskun viimeinen yhteislaukaus: kun kranaatti on suulla, joukkueenjohtaja komentaa HUOMIO, heittimet toistavat sen, ja
## vasta sitten tulee TULTA, jonka kaikki toistavat. (Pelaaja johtajana komentaa yhteislaukaustehtävän ensimmäisen
## laukauksen itse: tulimuodot.gd.)
func _yhteislaukaus(id: int) -> void:
	_yhteis = 1
	_merkki = "sivu"
	_set_cam("johtaja")
	var vaihe := func(t: float, f: Callable) -> void:
		_after(t, func() -> void:
			if id == _sarja_id and not _done and phase == "ammunta":
				f.call())
	vaihe.call(ladattu_t() + 0.6, func() -> void: _say("valvoja", "HUOMIO!", 2.0))
	vaihe.call(ladattu_t() + 1.5, func() -> void:
		_yhteis = 2
		_anna_merkki("ylos", "HUOMIO!", id)
		ryhmat_huutavat("HUOMIO!"))
	vaihe.call(ladattu_t() + 2.9, func() -> void: _say("valvoja", "TULTA!", 1.6))
	vaihe.call(ladattu_t() + 3.3, func() -> void:
		_yhteis = 0
		_anna_merkki("alas", "TULTA!", id)
		ryhmat_huutavat("TULTA!")
		_paasta_kranaatti(true, id)
		if koord():
			for nro: int in _muut():
				_after(laukaisuviive() + muun_viive(true, true), _ryhma_ampuu.bind(nro, id)))


## Joukkueen muiden heittimien huuto (ne ovat kuvan ulkopuolella).
func ryhmat_huutavat(sana: String) -> void:
	if koord():
		_say("ryhmat", sana, 1.6)


## Kranaatti odottaa suulla komentoa: miehistö ei vielä kumarru.
func _odottaa_lupaa() -> bool:
	return _tm.odottaa() or _yhteis != 0


## Panostaja ja lataaja vievät seuraavan kranaatin putken suulle.
func _lataa_kranaatti() -> void:
	Sfx.play("sot_kolahdus", -6.0, rng.randf_range(0.95, 1.05))  # panostaja nostaa kranaatin laatikolta
	var alku := _seuraava_kranaatti()
	_poydalla = maxi(0, _poydalla - 1)
	_paivita_ammuspoyta()
	if _held != null and not _ote_irti:  # putkeen valuva poistaa itsensä (_irti)
		_held.queue_free()
	_held = _round()
	_stage.add_child(_held)
	_held.global_transform = alku
	_ojennus_alku = alku
	_ojennus_t = 0.0
	_ote_irti = false
	_putkessa = false
	if raskas:
		_komppania.lataa(_muut().keys())
		_after(PUDOTUS, _irti.bind(false, _sarja_id))


## Kranaatti on paikallaan latauksen alusta (s): kevyellä suulla, raskaalla putken pohjalla. Johtaja voi antaa merkit tästä alkaen.
func ladattu_t() -> float:
	return POHJASSA if raskas else SUUSSA


## TULTA-merkistä laukaukseen (s): kevyellä kranaatti valuu putkeen, raskaalla johtaja vetää narusta.
func laukaisuviive() -> float:
	return NARUN_VETO if raskas else 0.1 + VALUU


## Raskas: johtaja vetää laukaisunarusta, ja putkessa oleva kranaatti lähtee.
func _veda_narusta(viimeinen: bool, id: int) -> void:
	if _done or id != _sarja_id:
		return
	_veto_t = 0.0
	var ladattu := _putkessa  # luetaan jo vedettäessä: seuraava lataus voi alkaa samalla hetkellä kuin laukaus
	_after(NARUN_VETO, func() -> void:
		if id == _sarja_id and ladattu:
			_putkessa = false
			Sfx.play("as_salpa", -8.0, 1.3)
			_shoot(viimeinen))


## Johtajan TULTA-merkki: suulla pidetty kranaatti päästetään, raskaalla vedetään narusta.
func _paasta_kranaatti(viimeinen: bool, id: int) -> void:
	if raskas:
		_veda_narusta(viimeinen, id)
		return
	_ojennus_t = maxf(_ojennus_t, PAASTO - 0.1)
	_after(0.1, _irti.bind(viimeinen, id))


## Lataaja päästää: kranaatti valuu putkeen ("suuih"), sitten lähtö ("pum"). Raskaalla se jää kolahtaen pohjalle.
func _irti(viimeinen: bool, id: int) -> void:
	if _done or id != _sarja_id:
		return
	_ote_irti = true
	Sfx.play("krh_valuu", -3.0 if not _wear_muffs else -9.0, rng.randf_range(0.95, 1.05))
	if _held != null:
		_held.global_transform = _suulla(0.0)
		var d := _heitin.global_basis * _tube_dir()
		var tw := _held.create_tween()
		tw.tween_property(_held, "global_position", _held.global_position - d * (_putki_l - _pyrsto - _putken_pohja), VALUU).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# Seuraavan lataus alkaa samalla hetkellä: poistetaan juuri tämä kranaatti, ei jo suulle nostettavaa uutta.
	var tama := _held
	_after(VALUU, func() -> void:
		if is_instance_valid(tama):
			tama.queue_free()
		if _held == tama:
			_held = null
		if id == _sarja_id and raskas:
			_putkessa = true
			Sfx.play("sot_kolahdus", -3.0 if not _wear_muffs else -9.0, 0.6)
		elif id == _sarja_id:
			_shoot(viimeinen))


func _anna_merkki(merkki: String, sana: String, id: int) -> void:
	if _done or id != _sarja_id or phase != "ammunta":
		return
	_merkki = merkki
	_say("johtaja", sana, 1.6)


## Raskaan laukaus ja iskemä kuuluvat matalampina.
func _aanen_korkeus() -> float:
	return Raskas.AANI if raskas else 1.0


func _muzzle() -> Vector3:
	return _heitin.to_global(_nivel + _tube_dir() * (_putki_l + 0.005))


const LIESKA := 2.0  # tulenlieskan pituus (m), raskaalla kranaatin koon verran pidempi
const SUULIEKKI := 3.0  # valon voima: kirkkaampi värjäsi suuntaajan ja apusuuntaajan välähtäen keltaisiksi


## Laukaus: suuliekki ja valo, savu putken suulta, kameran tärähdys ja pamaus (kuulosuojaimet vaimentavat). Osuman paikka
## suunnasta ja korotuksesta: s_eff = suunta + kallistus (sivukuplan virhe), kantama range_of(korotus).
func _shoot(viimeinen := true) -> void:
	_shots += 1
	_vasta.laukaus()
	_laukaus_t = 0.0
	var d := _heitin.global_basis * _tube_dir()
	var m := _muzzle()
	Sfx.play("krh_lahto", 0.0 if not _wear_muffs else -8.0, rng.randf_range(0.95, 1.05) * _aanen_korkeus())  # kranaatin lähtö putkesta
	if not iskua_katsotaan():  # maalialueen kuva ei tärähdä laukauksista
		_shake = 1.0
	if _flash == null:
		_flash = OmniLight3D.new()
		_flash.light_color = Color(1.0, 0.75, 0.35)
		_flash.omni_range = 4.0
		_stage.add_child(_flash)
	_flash.global_position = m + d * 0.5
	_flash.omni_range = 5.0 * _kr
	_flash.light_energy = SUULIEKKI
	_flash_t = 0.16
	Suuliekki.tee(_stage, m, d.normalized(), LIESKA * _kr)
	Rajahdys.suupurkaus(_stage, m, d.normalized(), _kr, m.y, _savutuuli)
	_people.suuntaaja.play("Crouch_Idle", 0.12)
	var s_eff := tube_s + tilt * 0.9
	var r_eff := range_of(tube_e, ordered_p)
	var siirto := _peitteen_siirto(OMA_RYHMA)
	var to := _iskemapiste(s_eff, r_eff, siirto)
	_series.append([to, _siirretty(_kasketty_paikka(), siirto), false, false, OMA_RYHMA])
	_siirra_kaukometsa(to)
	_lennata(m, to, s_eff, r_eff, tube_e)
	if viimeinen and _tm.hj():
		_after(0.8, _tm.ilmoita_ammuttu)
	_diag("KRH laukaus %d maali %d: suunta %.1f korotus %.1f panos %d kallistus %.1f -> osuma suunta %.1f, kantama %.1f m, paikka %s" % [
		_shots, target_i + 1, tube_s, tube_e, ordered_p, tilt, s_eff, r_eff, to.snapped(Vector3.ONE * 0.1)])  # suunta ja kantama ennen hajontaa ja tuulta
	# Putken suu (suuliekki ja savu), sitten lentonäkymä, josta siirrytään maalialueelle ensimmäisen pudotessa (_process).
	# Iskussa vasta viimeisen (yhteislaukauksen) jälkeen, ettei nopea sarja saa kuvaa hyppimään.
	if not _maalissa_nahty and (viimeinen or not isku()):
		var komppaniana := raskas and koord()  # kaikki kolme asemaa kuvassa, kun ne ampuvat
		_set_cam("lataus")
		if komppaniana:  # oma laukaus läheltä, sitten muiden lähdöt yleiskuvasta
			var id := _sarja_id
			_after(OMA_LAHTO, func() -> void:
				if phase == "ammunta" and id == _sarja_id and not _maalissa_nahty:
					_set_cam("komppania")
					_komppania.oma_savu(OMA_LAHTO))
		else:
			_after(0.45, func() -> void:
				if phase == "ammunta" and not _maalissa_nahty and not _flying.is_empty():
					_set_cam("lento"))
	_after(1.3, func() -> void:
		_people.suuntaaja.play(_idle_anim("suuntaaja"), 0.3))


## Komppanian lähdöt katsotaan yleiskuvassa loppuun: lentoratanäkymään siirrytään vasta, kun viimeinenkin kranaatti on ollut
## ilmassa LAHTO_KUVA sekuntia.
const LAHTO_KUVA := 1.8
const OMA_LAHTO := 0.8  # s oman heittimen lähikuvaa ennen yleiskuvaa


func _lentoon_kun_lahteneet() -> void:
	if _cam_mode != "komppania" or phase != "ammunta" or _flying.is_empty() or _series.size() < _sarjan_iskemat():
		return
	if _flying.all(func(fl: Array) -> bool: return fl[3] >= LAHTO_KUVA):
		_set_cam("lento")


## Muun heittimen laukauksen viive omaan laukaukseen nähden (s). Raskaalla muut ampuvat oman jälkeen, jolloin lähdöt nähdään
## yleiskuvasta, johon siirrytään omalla laukauksella; iskussa vain viimeinen laukaus nähdään siitä.
func muun_viive(viimeinen: bool, yhteislaukaus: bool) -> float:
	if raskas and (viimeinen or not isku()):
		return OMA_LAHTO + (rng.randf_range(0.15, 0.4) if yhteislaukaus else rng.randf_range(0.15, 2.0))
	var heitto := VIIMEINEN_HEITTO if yhteislaukaus else RYHMAN_HEITTO
	return rng.randf_range(-heitto, heitto)


## Kranaatti ilmaan: _flying = [solmu, lähtö, iskemä, aika, lentoaika, suunta, kantama, koro, heitinryhmä].
func _lennata(m: Vector3, to: Vector3, s_eff: float, r_eff: float, koro: float, nro := OMA_RYHMA) -> void:
	var rnd := _round()
	_stage.add_child(rnd)
	rnd.global_position = m
	_flying.append([rnd, m, to, 0.0, lentoaika(Vector2(to.x - m.x, to.z - m.z).length(), koro), s_eff, r_eff, koro, nro])


## Osuma: multa- ja savupilvi (harjoituskranaatti: pienempi), ääni viiveellä.
## Kranaatin lento päättyy maahan. Iskemä näytetään heti, jos pelaaja katsoo sitä: vaikealla aina (sarjaa ei käydä
## näyttämässä) ja tutustumistasolla silloin, kun johtaja tai laskija pitää kiikaria (tulenjohdon näkymää) silmillä.
## Muuten koko sarja näytetään laukausten jälkeen maalialueella (_start_cutscene -> _reveal), eikä lennon aikana
## kuulu räjähdyksiä. Kerran näytettyä ei näytetä uudelleen (sr[3]), joten pamaus ei tule tuplana.
## Heittimellä jyrähdys kuuluu viiveellä, koska ääni kulkee n. 340 m/s.
func _impact(at: Vector3) -> void:
	_impacts.append(at)
	if sulku():
		_sulku.iskema(at)
	var katsotaan := iskua_katsotaan()
	var heti := maalialue_piilossa() or _kiikari_hold or katsotaan
	if heti:
		_explosion(at, isku())
		if katsotaan and not _kiikari_hold:  # kamera maalialueella: pamaus heti eikä kaukaisena jyrähdyksenä
			_shake = 0.5
			Sfx.play("krh_rajahdys", -4.0, rng.randf_range(0.92, 1.05) * _aanen_korkeus())
		else:
			_rajahdys_kaukaa(at)
		_kaada_lahella(at)
	var landed := 0
	var merkitty := false
	for sr: Array in _series:
		if not merkitty and not sr[2] and sr[0].distance_to(at) < 0.01:
			sr[2] = true  # vain yksi: tarkassa sarjassa kaikki osumat ovat samassa kohdassa
			sr[3] = heti
			merkitty = true
		if sr[2]:
			landed += 1
	if landed >= _sarjan_iskemat() and phase == "ammunta":
		_after(0.2, _start_cutscene)
	if koord():  # havainto joukkueen sarjasta: iskemien keskipiste, kun kaikki ovat maassa
		if landed < _sarjan_iskemat():
			return
		at = _sarjan_keskipiste()
	var msr := _maali_sr()
	var tp := ground_at(msr.x, msr.y)
	var o := _tahystaja()
	var lat := _lateral_mils(at - o, tp - o)
	var matka := Vector2(tp.x - o.x, tp.z - o.z).length()
	var dr := Vector2(at.x - o.x, at.z - o.z).length() - matka
	var dist := Vector2(at.x - tp.x, at.z - tp.z).length()
	# Sivu "suunnassa" alle 10 m:n poikkeamalla, sama raja kuin tähystyksessä.
	_last_obs = "Osuma %s, %s" % [("%d piirua %s" % [int(roundf(absf(lat) / 5.0) * 5.0), "vasemmalla" if lat < 0.0 else "oikealla"])
		if absf(lat) * MIL * matka >= 10.0 else "suunnassa", ("PITKÄ, n. %d m" % int(roundf(dr / 10.0) * 10.0)) if dr > 0.0 else ("LYHYT, n. %d m" % int(roundf(-dr / 10.0) * 10.0))]
	if dist <= HIT_R:
		_last_obs = "MAALISSA! (%d m maalista)" % int(dist) if koord() else "MAALISSA!"
	elif not koord():
		_last_obs = pituushavainto(dr)
	if not koord():
		_obs_sarja = ""  # edellisen sarjan havainto väistyy uuden iskemän tieltä
		_obs_korjaus = ""
	_diag("KRH osuma maali %d: sivu %.1f piirua, etäisyysvirhe %.1f m, maalista %.1f m" % [target_i + 1, lat, dr, dist])


## Iskemän jyrähdys heittimelle: ääni kulkee n. 340 m/s, joten se kuuluu viiveellä ja vaimeana; kuulosuojaimet
## vaimentavat lisää.
func _rajahdys_kaukaa(at: Vector3) -> void:
	var korkeus := rng.randf_range(0.9, 1.08) * _aanen_korkeus()
	var vaimennus := -3.0 if not _wear_muffs else -9.0
	_after(Vector2(at.x, at.z).length() / 340.0, func() -> void: Sfx.play("krh_kaukaa", vaimennus, korkeus))


## Sarjan iskemien keskipiste. Joukkueena se on maali, johon tuli korjataan: ryhmien iskemät ovat sen molemmin puolin.
func _sarjan_keskipiste() -> Vector3:
	var keski := Vector3.ZERO
	for sr: Array in _series:
		keski += sr[0]
	return keski / maxf(1.0, _series.size())


## Mistä osumat tähystetään: heittimeltä, koordinaattimenetelmässä tulenjohdon paikalta. "Oikealle" ja "pitkäksi" ovat
## tähystäjän suuntia.
func _tahystaja() -> Vector3:
	return _kiikari_silma() if koord() else Vector3.ZERO


## Sarjan keskiosuma maalista: sivu (+ = oikealla) ja etäisyys (+ = pitkä) metreinä tähystäjän katselinjasta.
func _series_poikkeama() -> Vector2:
	var msr := _tahtays_sr()
	var tp := ground_at(msr.x, msr.y)
	var o := _tahystaja()
	var u := Vector3(tp.x - o.x, 0, tp.z - o.z).normalized()  # tähystäjältä maalille
	var oikea := u.cross(Vector3.UP)
	var keski := Vector3.ZERO
	var n := 0
	for sr: Array in _series:
		keski += sr[0]
		n += 1
	if n == 0:
		return Vector2.ZERO
	var d: Vector3 = keski / n - tp
	d.y = 0.0
	return Vector2(d.dot(oikea), d.dot(u))


## Suorasuuntauksen havainto iskemästä: montako metriä lyhyt tai pitkä (10 m:n tarkkuus, vaikealla silmämääräinen arvio
## 50 m:n tarkkuudella). Sivua ei kerrota: johtaja mittaa sen piirukiikarilla tai sormilla.
func pituushavainto(ero: float) -> String:
	var m := int(snappedf(absf(ero), 50.0 if vaikea() else 10.0))
	if m == 0:
		return "Iskemät etäisyydeltään kohdallaan."
	return "Iskemät %s%d m %s." % ["noin " if vaikea() else "", m, "pitkät" if ero > 0.0 else "lyhyet"]


## Tähystys: mihin sarja osui. Suorasuuntauksessa johtaja tähystää itse ja saa vain pituushavainnon, tulenjohdon
## havainto on 10 m:n tarkkuudella. Havainnosta lasketaan uudet ampuma-arvot pöytäkirjaan. Maalissa (HIT_R) kerrotaan tehoammunnasta.
func _tahysta() -> void:
	var p := _series_poikkeama()
	var msr := _tahtays_sr()
	var tp := ground_at(msr.x, msr.y)
	var keski := Vector3.ZERO
	for sr: Array in _series:
		keski += sr[0]
	var etaisyys := Vector2(keski.x / maxf(1.0, _series.size()) - tp.x, keski.z / maxf(1.0, _series.size()) - tp.z).length()
	var pyorista := func(v: float) -> int: return int(roundf(absf(v) / 10.0) * 10.0)
	var osat: Array[String] = []
	osat.append("%d m %s" % [pyorista.call(p.x), "oikealle" if p.x > 0.0 else "vasempaan"] if absf(p.x) >= 10.0 else "suunnassa")
	osat.append("%d m %s" % [pyorista.call(p.y), "pitkäksi" if p.y > 0.0 else "lyhyeksi"] if absf(p.y) >= 10.0 else "etäisyys oikein")
	_obs_sarja = "Osumat osuivat " + " ja ".join(osat) + "."
	if not koord():
		_obs_sarja = pituushavainto(p.y)
	_obs_korjaus = ("Este osui ryhmään" if sulku() else "MAALISSA, tehoammuntaan") if etaisyys <= HIT_R else ""  # korjauksen laskee johtaja itse havainnosta
	_diag("KRH tähystys maali %d: sivu %.0f m, etäisyys %.0f m%s" % [target_i + 1, p.x, p.y, ", maalissa" if etaisyys <= HIT_R else ""])


## Osuman sivupoikkeama maalista piiruina (+ = oikealla).
func _lateral_mils(at: Vector3, tp: Vector3) -> float:
	var a := atan2(at.x, -at.z)
	var b := atan2(tp.x, -tp.z)
	return wrapf(a - b, -PI, PI) / MIL


## Lentävä kappale (multa, sirpale, lastu, kypärä, tynnyri, taulun palanen): painovoima, pyöriminen, pomppu maasta.
## shard = metallisirpale, joka tekee tuhoa maahan osuessaan. keep = jää makaamaan (tynnyri), muuten häipyy.
func _launch(n: Node3D, vel: Vector3, life := 3.0, off := 0.03, shard := false, keep := false) -> void:
	_debris.append({"n": n, "v": vel, "spin": Vector3(rng.randf_range(-12, 12), rng.randf_range(-12, 12), rng.randf_range(-12, 12)),
		"t": 0.0, "life": life, "rest": false, "off": off, "shard": shard, "keep": keep})


func _debris_piece(at: Vector3, size: Vector3, col: Color, vel: Vector3, life := 3.0, shard := false) -> void:
	size = (size / 0.05).round().max(Vector3.ONE) * 0.05  # koot välimuistista (uusi verkko joka sirpaleelle nyki)
	var mi := B.mesh(_stage, B.boxm(size), at, _sirpaleen_materiaali(col).albedo_color)  # sama materiaali paletista
	mi.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	_launch(mi, vel, life, size.y * 0.5, shard)


func _step_debris(delta: float) -> void:
	for i in range(_debris.size() - 1, -1, -1):
		var d: Dictionary = _debris[i]
		if not is_instance_valid(d.n):  # tarkistus ennen tyypitettyä muuttujaa: vapautetun solmun sijoitus on virhe
			_debris.remove_at(i)
			continue
		var n: Node3D = d.n
		d.t += delta
		if d.t >= d.life and not d.keep:
			n.queue_free()
			_debris.remove_at(i)
			continue
		if d.rest:
			continue
		var v: Vector3 = d.v
		v.y -= 9.8 * delta
		n.global_position += v * delta
		if d.has("trail") and d.t < 1.6:  # savuvana lentävän multakokkareen perässä
			d.trail = float(d.trail) - delta
			if float(d.trail) <= 0.0:
				d.trail = 0.05
				_fx(_stage.to_local(n.global_position), Color(0.3, 0.27, 0.23, 0.7), Color(0.55, 0.54, 0.52, 0.5), 0.25, 1.2, 0.9, Vector3(0, 0.4, 0), false, 0.0, false, 0.6)
		n.rotation += (d.spin as Vector3) * delta
		var gy := _h(n.global_position.x, n.global_position.z) + float(d.off)
		if n.global_position.y < gy:
			n.global_position.y = gy
			if d.shard:  # sirpale osuu maahan: tekee tuhoa lähellä oleviin
				d.shard = false
				_shard_landed(n.global_position)
			if absf(v.y) > 1.5:
				v = Vector3(v.x * 0.5, -v.y * 0.35, v.z * 0.5)
				d.spin = (d.spin as Vector3) * 0.5
			else:
				d.rest = true
				continue
		d.v = v
		if not d.keep and d.t > d.life - 0.6:  # viime hetket: kutistuu pois
			n.scale = Vector3.ONE * clampf((d.life - d.t) / 0.6, 0.05, 1.0)


## Sirpale osuu maahan kohdassa at: lähellä oleva hahmo kaatuu, tynnyri lentää ja taulu repeää.
func _shard_landed(at: Vector3) -> void:
	if target_i >= _jokot.size():
		return
	for jk: Array in _jokot[_maali_i()]:
		var n: Node3D = jk[0]
		if not jk[1] and n.global_position.distance_to(at) < 2.2:
			_topple(jk, at)
	_hit_props(at, 2.5, 1)


## Hahmo kaatuu taaksepäin; kypärä, reppu ja kivääri lentävät irti.
func _topple(jk: Array, at: Vector3) -> void:
	var n: Node3D = jk[0]
	jk[1] = true
	var up := n.global_position + Vector3(0, 1.7, 0)
	var away := (n.global_position - at).normalized() * 6.0
	_debris_piece(up, Vector3(0.28, 0.14, 0.28), Color(0.25, 0.28, 0.22), away + Vector3(0, 9.0, 0), 3.5)
	_debris_piece(up - Vector3(0, 0.5, 0), Vector3(0.3, 0.38, 0.14), Color(0.3, 0.32, 0.24), away * 0.7 + Vector3(0, 7.0, 0), 3.0)
	_debris_piece(up - Vector3(0, 0.3, 0), Vector3(0.05, 0.05, 0.7), Color(0.4, 0.27, 0.13), away * 1.2 + Vector3(rng.randf_range(-2, 2), 8.0, rng.randf_range(-2, 2)), 3.0)
	var keho := n.get_child(0) as MeshInstance3D
	var alku := 0.45 if String(keho.get_meta("asento")) == "maassa" else 0.0  # maissa ollut ei nouse ensin pystyyn
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void: Vihollinen.aseta(keho, "kuolee", k), alku, 1.2, 1.2 - alku)


const SUORA_HAHMOON := 1.5  # iskemä näin lähellä hahmomaalia on suora osuma (m)


## Suora osuma: hahmomaali hajoaa varusteiksi ja kankaan paloiksi (piippalakki, reppu, kivääri, huopikkaat, mantteli).
func _hajota_hahmo(jk: Array, at: Vector3) -> void:
	var n: Node3D = jk[0]
	if n.has_meta("hajalla"):
		return
	n.set_meta("hajalla", true)
	jk[1] = true
	(n.get_child(0) as Node3D).visible = false
	var sarka := Color(0.42, 0.34, 0.24)
	var palat := [[1.75, Vector3(0.25, 0.3, 0.25), sarka], [1.8, Vector3(0.1, 0.1, 0.05), Color(0.62, 0.1, 0.07)],
		[1.3, Vector3(0.3, 0.4, 0.15), Color(0.3, 0.32, 0.24)], [1.2, Vector3(0.05, 0.05, 0.75), Color(0.4, 0.27, 0.13)],
		[1.1, Vector3(0.05, 0.05, 0.6), Color(0.24, 0.24, 0.26)], [0.2, Vector3(0.12, 0.35, 0.25), Color(0.36, 0.34, 0.31)],
		[0.2, Vector3(0.12, 0.35, 0.25), Color(0.36, 0.34, 0.31)]]
	for i in 8:
		palat.append([0.5 + i * 0.13, Vector3(rng.randf_range(0.2, 0.45), 0.05, rng.randf_range(0.15, 0.4)), sarka.darkened(rng.randf() * 0.3)])
	var pois := n.global_position - at
	pois.y = 0.0
	pois = pois.normalized() if pois.length() > 0.05 else Vector3.ZERO
	for q: Array in palat:
		var a := rng.randf() * TAU
		_debris_piece(n.global_position + Vector3(0, q[0], 0), q[1], q[2], pois * 3.0
			+ Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, 5.0) + Vector3(0, rng.randf_range(4.0, 11.0), 0), 99.0)
		_debris[-1]["keep"] = true


## Maamerkit: tynnyrit lentelevät säteellä rad (sirpaleesta pienemmällä), taulu repeää (palasia irtoaa ja jäljelle palaa jälkiä).
## Maamerkin särkyminen osumakohdasta: lähimmät osat pirstaloituvat (_pirstaloi), ajoneuvot vaurioituvat (panssari tuskin lainkaan), vähän kauempana olevat
## tynnyrit lentävät kokonaisina, ja reunalle jäävät osat saavat reikiä ja kärventymiä.
func _hit_props(at: Vector3, rad: float, tears: int) -> void:
	if target_i >= _props.size():
		return
	var pr: Dictionary = _props[target_i]
	var pirstaloitu := 0
	for pv in pr.get("palat", []):
		if not is_instance_valid(pv):
			continue
		var pala: MeshInstance3D = pv
		if pala.has_meta("lent") or pala.has_meta("rikki"):
			continue
		if pala.global_position.distance_to(at) > rad * 0.75:
			continue  # kauempana oleva osa jää pystyyn (tynnyri voi silti lentää, ks. alla)
		pala.set_meta("rikki", true)
		if pala.has_meta("tolppa"):  # tolpan kaatuessa loputkin pressut irtoavat, eivät jää ilmaan
			tears = maxi(tears, 9)
		_pirstaloi(pala, at)
		pirstaloitu += 1
	if pirstaloitu > 0:
		Sfx.play("sot_ryske", -6.0, rng.randf_range(0.9, 1.1))
	if rad >= 9.0:  # sirpaleet eivät pure korsuun
		for ko: Dictionary in pr.korsut:
			var d_ko := Vector2((ko.n as Node3D).global_position.x - at.x, (ko.n as Node3D).global_position.z - at.z).length()
			if not ko.rikki and d_ko < float(ko.sade) + Linnoitus.SUORA:
				_sorra_korsu(ko, at)
	for aj: Dictionary in pr.ajoneuvot:
		var d_aj := _ajoneuvon_etaisyys(aj, at)
		if d_aj <= rad * 0.75:
			_osu_ajoneuvoon(aj, at, d_aj, rad)
	for bv in pr.barrels:
		if not is_instance_valid(bv):
			continue
		var b: Node3D = bv
		if b.has_meta("lent") or b.has_meta("rikki"):
			continue
		var d := b.global_position - at
		d.y = 0.0
		if d.length() > rad:
			continue
		b.set_meta("lent", true)
		var dir := d.normalized() if d.length() > 0.05 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		var power := clampf(1.6 - d.length() / rad, 0.5, 1.6)
		_launch(b, dir * rng.randf_range(4.0, 9.0) * power + Vector3(0, rng.randf_range(7.0, 13.0) * power, 0), 99.0, 0.3, false, true)
		_puff(b.global_position, Color(0.3, 0.27, 0.24, 0.8), 0.5, 1.2, 1.0, Vector3(0, 1, 0))
	var sheet: Array = pr.sheet
	var alive: Array = []
	for pv in sheet:
		if is_instance_valid(pv) and not (pv as Node3D).has_meta("lent") and not (pv as Node3D).has_meta("rikki"):
			alive.append(pv)
	alive.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(at) < y.global_position.distance_to(at))
	for k in mini(tears, alive.size()):
		var pc2: Node3D = alive[k]
		if pc2.global_position.distance_to(at) > rad + 4.0:
			break
		pc2.set_meta("lent", true)
		var d2 := pc2.global_position - at
		d2.y = 0.0
		var dir2 := d2.normalized() if d2.length() > 0.05 else Vector3.BACK
		_launch(pc2, dir2 * rng.randf_range(2.0, 7.0) + Vector3(0, rng.randf_range(4.0, 9.0), 0), 6.0, 0.03)
	for pc3v in alive:  # jäljelle jääneisiin palaoloihin: reikä- ja kärventymäjälkiä
		var pc3: Node3D = pc3v
		if pc3.global_position.distance_to(at) < rad + 3.0 and not pc3.has_meta("lent"):
			var hole := B.mesh(pc3, B.boxm(Vector3(rng.randf_range(0.1, 0.35), rng.randf_range(0.08, 0.3), 0.01)), Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.25, 0.25), 0.03), Color(0.05, 0.05, 0.04))
			hole.rotation.z = rng.randf() * PI


## Täysosuma korsuun: katto sortuu, hirret lentävät ja sisältä purkautuu savua.
func _sorra_korsu(ko: Dictionary, at: Vector3) -> void:
	ko.rikki = true
	var n: Node3D = ko.n
	var keski := n.global_position
	Linnoitus.raunio(ko)
	for i in 14:
		var a := rng.randf() * TAU
		var ulos := Vector3(cos(a), 0, sin(a))
		_debris_piece(keski + ulos * rng.randf_range(0.2, 2.2) + Vector3(0, 1.2, 0), Vector3(0.2, 0.2, rng.randf_range(0.8, 2.0)),
			Linnoitus.HIRSI.darkened(rng.randf() * 0.3), ulos * rng.randf_range(2.0, 8.0) + Vector3(0, rng.randf_range(6.0, 14.0), 0), 99.0)
		_debris[-1]["keep"] = true
	for i in 8:
		_fx(keski + Vector3(rng.randf_range(-1.5, 1.5), 0.6 + i * 0.5, rng.randf_range(-1.5, 1.5)), Color(0.10, 0.09, 0.08, 0.0), Color(0.3, 0.29, 0.28, 0.0),
			1.6, rng.randf_range(7.0, 12.0), 3.0, _savutuuli * 0.5 + Vector3(0, rng.randf_range(1.5, 3.5), 0), false, 0.3, false, 0.85)
	Sfx.play("sot_ryske", -1.0, 0.6)
	_diag("KRH korsu sortui, iskemä %.1f m keskeltä" % Vector2(keski.x - at.x, keski.z - at.z).length())


## Maalialueen korsut: [tuhottuja, kaikkiaan].
func korsuja(ti: int) -> Vector2i:
	var k: Array = _props[ti].korsut
	return Vector2i(k.filter(func(ko: Dictionary) -> bool: return ko.rikki).size(), k.size())


## Kranaatti lähellä ajoneuvoa (d = etäisyys koriin, rad = vaikutussäde: kranaatti 9 m,
## raskaan 12 m, sirpale 2,5 m). Panssari ei tuhoudu, mutta siihen jää jälkiä ja lommoja (_osu_panssariin). Raskaan kranaatti räjäyttää
## muut ajoneuvot kerralla, kun se osuu PYSAYTYS-säteelle. Kevyellä ne ajoneuvot vaurioituvat
## osuman puolelta: reikiä, irtoavia paloja ja joskus pyörä. Keulan puolelle läheltä osunut hajottaa
## moottorin ja pysäyttää auton; perään osunut sytyttää perän, mutta auto jatkaa matkaansa. Seuraava osuma pysähtyneeseen
## autoon tai jo palavaan perään räjäyttää sen (_tuhoa_ajoneuvo).
const SUORA_OSUMA := 0.5  # iskemä näin lähellä koria on suora osuma (m)
const PYSAYTYS := 4.5  # kranaatti näin lähellä rikkoo moottorin tai sytyttää perän (m)
const JALKIA_MAX := 24  # ajoneuvoon kertyvien jälkien enimmäismäärä
const PALOAIKA := 90.0  # moottori ja hylky palavat (s)
var _kilahdus_t := -1.0
var _renkaat: Array = []  # hylystä vierivät pyörät: [solmu, nopeus, säde]


func _osu_ajoneuvoon(aj: Dictionary, at: Vector3, d: float, rad: float) -> void:
	var car: Node3D = aj.n
	var ab: AABB = aj.laatikko
	var kranaatti := rad >= 9.0
	var iso := rad > 9.5  # raskaan kranaatti; palava bensa on enintään 9 m myös raskaalla
	if aj.get("panssari", false):
		_kilahda(aj, at, 14 if iso else 6 if kranaatti else 1)
		if kranaatti:
			_osu_panssariin(aj, at, d, iso)
		return
	var maara := 6 if kranaatti else 1
	var keski := car.to_global(ab.get_center())
	for i in maara:
		var pinta := _jalki(aj, at + Vector3(0, rng.randf_range(0.4, 1.6), 0), rng.randf_range(0.06, 0.13))
		if pinta == Vector3.INF or not kranaatti:
			continue
		var ulos := Vector3(pinta.x - keski.x, 0, pinta.z - keski.z).normalized()
		_debris_piece(pinta, Vector3(rng.randf_range(0.15, 0.5), 0.05, rng.randf_range(0.1, 0.35)), (aj.vari as Color).darkened(rng.randf_range(0.0, 0.25)),
			ulos * rng.randf_range(2.0, 6.0) + Vector3(0, rng.randf_range(3.0, 7.0), 0), 99.0)
		_debris[-1]["keep"] = true
	if not kranaatti:
		return
	Sfx.play("sot_sarky", -5.0, rng.randf_range(0.9, 1.05))
	for w: Node3D in (aj.pyorat as Array).duplicate():
		if w.global_position.distance_to(at) < 2.0:  # aivan vieressä: pyörä irtoaa ja ajoneuvo painuu sen puolelle
			var paikka := car.to_local(w.global_position)
			aj.pyorat.erase(w)
			w.reparent(_stage)
			var wd := Vector3(w.global_position.x - keski.x, 0, w.global_position.z - keski.z).normalized()
			_launch(w, wd * rng.randf_range(3.0, 7.0) + Vector3(0, rng.randf_range(4.0, 8.0), 0), 99.0, 0.34, false, true)
			car.create_tween().tween_property(car, "rotation:z", car.rotation.z - signf(paikka.x) * 0.07, 0.3)
			break
	if d > PYSAYTYS or aj.has("tuhottu"):
		return
	var keulassa := _keulasta(aj, car.to_local(at).z) < 0.5
	if iso or aj.rikki or (aj.has("perapalo") and not keulassa):
		_tuhoa_ajoneuvo(aj, at)
	elif keulassa:
		_hajota_moottori(aj)
	else:
		aj["perapalo"] = Rajahdys.vana(car, _paassa(aj, false), 0.55, PALOAIKA, _savutuuli)


const LOMMOJA_MAX := 12  # panssarin lommojen enimmäismäärä


## Kranaatti panssarin lähellä: sirpaleiden naarmut iskemän puoleisessa kyljessä, läheltä pieniä lommoja ja täysosumasta iso lommo
## iskemän kohtaan. iso = raskaan kranaatti. Vaunu ei pysähdy.
func _osu_panssariin(aj: Dictionary, at: Vector3, d: float, iso: bool) -> void:
	var car: Node3D = aj.n
	var ab: AABB = aj.laatikko
	if d <= SUORA_OSUMA:
		var l := car.to_local(at)
		_lommo(aj, car.to_global(Vector3(clampf(l.x, ab.position.x + 0.25, ab.end.x - 0.25), ab.end.y + 1.0, clampf(l.z, ab.position.z + 0.3, ab.end.z - 0.9))),
			0.5 if iso else 0.32, 0.15 if iso else 0.07)
	if d <= (PYSAYTYS if iso else 2.0):
		for i in 3 if iso else 1:
			_lommo(aj, at + Vector3(0, rng.randf_range(0.5, 1.7), 0), rng.randf_range(0.18, 0.3) if iso else 0.15, rng.randf_range(0.05, 0.08) if iso else 0.03)
	for i in 7 if iso else 3:
		_jalki(aj, at + Vector3(0, rng.randf_range(0.4, 1.8), 0), rng.randf_range(0.03, 0.07))


func _lommo(aj: Dictionary, from: Vector3, sade: float, syvyys: float) -> void:
	if int(aj.get("lommoja", 0)) >= LOMMOJA_MAX:
		return
	var o := _pinnan_osuma(aj, from)
	if o.is_empty():
		return
	aj["lommoja"] = int(aj.get("lommoja", 0)) + 1
	Pelti.lommo((aj.n as Node3D).get_child(0), o[0], o[1], sade, syvyys)


## Kohta z keulasta perään (0–1). Keula on Vehicles-malleissa -Z, hyökkäyksen ajoneuvoissa (vaunut.gd) +Z.
static func _keulasta(aj: Dictionary, z: float) -> float:
	var ab: AABB = aj.laatikko
	var k := (z - ab.position.z) / ab.size.z
	return 1.0 - k if aj.has("vaunu") else k


## Moottorin paikka keulassa tai palon paikka perässä (auton koordinaateissa).
static func _paassa(aj: Dictionary, keula: bool) -> Vector3:
	var ab: AABB = aj.laatikko
	return Vector3(ab.get_center().x, ab.position.y + ab.size.y * 0.6, ab.end.z - 0.6 if keula == aj.has("vaunu") else ab.position.z + 0.6)


## Moottoriosuma: konepellin palat ja kipinät lentävät, auto pysähtyy ja moottorista alkaa nousta savu.
func _hajota_moottori(aj: Dictionary) -> void:
	var car: Node3D = aj.n
	aj.rikki = true
	var paikka := _paassa(aj, true)
	var p := car.to_global(paikka)
	Sfx.play("punch_heavy", -4.0, 0.7)
	for i in 7:
		var a := rng.randf() * TAU
		_debris_piece(p, Vector3(rng.randf_range(0.15, 0.6), 0.05, rng.randf_range(0.1, 0.4)),
			(aj.vari as Color).darkened(0.1) if i < 3 else Color(0.16, 0.16, 0.17),
			Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, 5.0) + Vector3(0, rng.randf_range(5.0, 9.0), 0), 99.0)
		_debris[-1]["keep"] = true
		_streak(_stage.to_local(p), Vector3(cos(a) * 5.0, rng.randf_range(3.0, 8.0), sin(a) * 5.0), 0.5)
	aj["moottorisavu"] = Rajahdys.savuta(car, paikka, 0.6, PALOAIKA, _savutuuli)


const REPEAMA := 0.85  # osumakohtaan repeytyvän reiän säde (m)


## Ajoneuvo räjähtää iskemän at puolelta: osumakohta repeää ulospäin ja jää palamaan, kori hypähtää ja nokeentuu vain sen ympäriltä.
## Polttoaine syttyy hetkeä myöhemmin, paloja lentää ja kaksi pyörää lähtee vierimään. Räjähdys on vain näkyvä: se ei kaada hahmoja eikä vaikuta pisteisiin.
func _tuhoa_ajoneuvo(aj: Dictionary, at: Vector3) -> void:
	var car: Node3D = aj.n
	var ab: AABB = aj.laatikko
	aj.rikki = true
	aj["tuhottu"] = true
	for palo: String in ["moottorisavu", "perapalo"]:
		if is_instance_valid(aj.get(palo)):
			aj[palo].sammuta()
	var keski_l := ab.get_center()
	var keski := car.to_global(keski_l)
	var maa := Vector3(keski.x, _h(keski.x, keski.z), keski.z)
	Rajahdys.rajayta(_stage, _stage.to_local(maa + Vector3(0, 0.8, 0)), 1.6, 1.0, _savutuuli)
	_rajahdyksen_valo(_stage.to_local(maa), 1.6)
	_palojalki(_stage.to_local(maa), 9.0)
	if _cam_mode == "maali":
		_shake = maxf(_shake, 0.9)
		Sfx.play("rajahdys", -2.0, rng.randf_range(0.92, 1.04))
	else:
		_rajahdys_kaukaa(maa)
	var tankki := car.to_global(aj.tankki)
	_after(0.22, func() -> void: Rajahdys.rajayta(_stage, _stage.to_local(tankki), 1.1, 1.0, _savutuuli))
	for i in 14:
		var a := rng.randf() * TAU
		_debris_piece(keski, Vector3(rng.randf_range(0.15, 0.7), 0.05, rng.randf_range(0.1, 0.45)),
			(aj.vari as Color).darkened(rng.randf_range(0.2, 0.8)),
			Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 11.0) + Vector3(0, rng.randf_range(6.0, 13.0), 0), 99.0)
		_debris[-1]["keep"] = true
	# Osumakohta korin pinnalla: täysosumassa ylhäältä, muuten iskemän puoleisesta kyljestä.
	var al := car.to_local(at)
	var katolle := Vector3(clampf(al.x, ab.position.x + 0.5, ab.end.x - 0.5), ab.end.y + 1.0, clampf(al.z, ab.position.z + 0.5, ab.end.z - 0.5))
	var paalla := al.x > ab.position.x - 0.2 and al.x < ab.end.x + 0.2 and al.z > ab.position.z - 0.2 and al.z < ab.end.z + 0.2
	var osuma: Array = []
	for yritys in 4:
		if osuma.is_empty():
			osuma = _pinnan_osuma(aj, car.to_global(katolle) if paalla or yritys == 3 else at + Vector3(0, 0.9, 0))
	if osuma.is_empty():
		osuma = [Vector3(keski_l.x, ab.end.y, keski_l.z), Vector3.UP]
	var kohta: Vector3 = osuma[0]
	var ulospain: Vector3 = osuma[1]
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.global_transform.affine_inverse() * car.global_transform
		if mi.has_meta("jalki"):
			if mi.position.distance_to(kohta) < REPEAMA:
				mi.queue_free()
		elif mi.get_aabb().grow(REPEAMA * 0.5).has_point(xf * kohta):
			Pelti.repeama(mi, xf * kohta, (xf.basis * ulospain).normalized(), REPEAMA)
	var onkalo := B.mesh(car, B.sphere(REPEAMA * 0.62, 14), kohta - ulospain * REPEAMA * 0.4, Pelti.NOKI)  # reiän läpi näkyy pimeä sisus
	onkalo.material_override = _onkalon_materiaali()
	onkalo.set_meta("jalki", true)
	Pelti.nokea(car, kohta, 1.9)
	var ulos_w := (car.global_basis * ulospain).normalized()
	var kohta_w := car.to_global(kohta)
	Suuliekki.tee(_stage, _stage.to_local(kohta_w), ulos_w, 3.2, 0.4)
	for i in 16:  # peltiä ja kipinöitä reiästä ulospäin
		var suunta := (ulos_w + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.1, 0.7), rng.randf_range(-0.6, 0.6))).normalized()
		if i % 2 == 0:
			_debris_piece(kohta_w + ulos_w * 0.3, Vector3(rng.randf_range(0.15, 0.5), 0.05, rng.randf_range(0.1, 0.35)),
				(aj.vari as Color).darkened(rng.randf_range(0.1, 0.6)), suunta * rng.randf_range(6.0, 14.0), 99.0)
			_debris[-1]["keep"] = true
		_streak(_stage.to_local(kohta_w + ulos_w * 0.2), suunta * rng.randf_range(8.0, 18.0), 0.6)
	for i in mini(2, (aj.pyorat as Array).size()):
		var w: Node3D = (aj.pyorat as Array).pop_at(rng.randi() % (aj.pyorat as Array).size())
		var sade := clampf(w.global_position.y - _h(w.global_position.x, w.global_position.z), 0.28, 0.6)
		var ulos := Vector3(w.global_position.x - keski.x, 0, w.global_position.z - keski.z).normalized()
		w.reparent(_stage)
		_renkaat.append([w, ulos * rng.randf_range(7.0, 11.0), sade])
	var y0 := car.position.y
	var tw := car.create_tween()
	tw.tween_property(car, "position:y", y0 + 0.7, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(car, "rotation:z", car.rotation.z + rng.randf_range(0.06, 0.12) * (1.0 if rng.randf() < 0.5 else -1.0), 0.3)
	tw.tween_property(car, "position:y", y0 - 0.08, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Rajahdys.vana(car, kohta + ulospain * 0.1, 0.9, PALOAIKA, _savutuuli)
	Rajahdys.savuta(car, kohta + Vector3(0, 0.3, 0), 0.8, PALOAIKA, _savutuuli)


static var _onkalo: StandardMaterial3D


## Pallon sisäpinta mustana: vain takaseinä piirtyy, joten se näkyy reiän läpi mutta ei pullistu siitä ulos.
static func _onkalon_materiaali() -> StandardMaterial3D:
	if _onkalo == null:
		_onkalo = StandardMaterial3D.new()
		_onkalo.albedo_color = Color(0.012, 0.01, 0.01)
		_onkalo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_onkalo.cull_mode = BaseMaterial3D.CULL_FRONT
	return _onkalo


## Hylystä lähteneet pyörät vierivät, hidastuvat ja kaatuvat kyljelleen.
func _step_renkaat(delta: float) -> void:
	for i in range(_renkaat.size() - 1, -1, -1):
		var n: Node3D = _renkaat[i][0]
		var v: Vector3 = _renkaat[i][1]
		var sade: float = _renkaat[i][2]
		if v.length() < 0.5:
			_renkaat.remove_at(i)
			var tw := n.create_tween().set_parallel(true)
			tw.tween_property(n, "rotation:z", PI / 2.0, 0.5).set_ease(Tween.EASE_IN)
			tw.tween_property(n, "position:y", n.position.y - sade + 0.12, 0.5).set_ease(Tween.EASE_IN)
			continue
		var p := n.global_position + v * delta
		n.global_position = Vector3(p.x, _h(p.x, p.z) + sade, p.z)
		n.rotation = Vector3(n.rotation.x - v.length() * delta / sade, atan2(-v.x, -v.z), 0.0)
		_renkaat[i][1] = v * exp(-0.8 * delta)


## Säde kohdasta from korin keskelle (hieman hajoten) verkon kolmioihin: [osumakohta, normaali] ajoneuvon koordinaateissa tai
## tyhjä, jos säde meni ohi.
func _pinnan_osuma(aj: Dictionary, from: Vector3) -> Array:
	var car: Node3D = aj.n
	var ab: AABB = aj.laatikko
	var alku := car.to_local(from)
	var loppu := ab.get_center() + Vector3(rng.randf_range(-0.35, 0.35) * ab.size.x, rng.randf_range(-0.25, 0.3) * ab.size.y,
		rng.randf_range(-0.35, 0.35) * ab.size.z)
	if alku.y > ab.end.y + 0.5:  # ylhäältä: suora osuma putoaa iskemän kohdalta
		loppu = Vector3(alku.x, ab.position.y, alku.z)
	var paras := Vector3.INF
	var normaali := Vector3.UP
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("jalki"):
			continue
		var xf := car.global_transform.affine_inverse() * mi.global_transform
		var f := mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var q: Variant = Geometry3D.segment_intersects_triangle(alku, loppu, xf * f[i], xf * f[i + 1], xf * f[i + 2])
			if q != null and (paras == Vector3.INF or alku.distance_squared_to(q) < alku.distance_squared_to(paras)):
				paras = q
				normaali = (xf * f[i + 1] - xf * f[i]).cross(xf * f[i + 2] - xf * f[i]).normalized()
	if paras == Vector3.INF:
		return []
	return [paras, -normaali if normaali.dot(alku - paras) < 0.0 else normaali]


## Jälki ajoneuvon pintaan. Palauttaa osumakohdan tai INF, jos säde meni ohi.
func _jalki(aj: Dictionary, from: Vector3, sade: float) -> Vector3:
	var o := _pinnan_osuma(aj, from)
	if o.is_empty():
		return Vector3.INF
	var car: Node3D = aj.n
	var paras: Vector3 = o[0]
	var normaali: Vector3 = o[1]
	if int(aj.get("jalkia", 0)) < JALKIA_MAX:
		aj["jalkia"] = int(aj.get("jalkia", 0)) + 1
		var kanta := Basis(Quaternion(Vector3.UP, normaali))
		if aj.get("panssari", false):  # maali kulunut naarmun ympäriltä
			var keha := B.mesh(car, B.cyl(sade * 1.35, sade * 1.35, 0.008, 14), paras + normaali * 0.008, Color(0.34, 0.31, 0.24))
			keha.basis = kanta
			keha.set_meta("jalki", true)
		var jalki := B.mesh(car, B.cyl(sade, sade, 0.01, 10), paras + normaali * 0.014, Color(0.05, 0.05, 0.04))
		jalki.basis = kanta
		jalki.set_meta("jalki", true)
	return car.to_global(paras)


## Sirpaleet panssarin kylkeen: kuiva rapsahdus ja kipinät.
func _kilahda(aj: Dictionary, at: Vector3, kipinoita: int) -> void:
	if _t - _kilahdus_t > 0.2:
		_kilahdus_t = _t
		Sfx.play("sot_ryske", -6.0, rng.randf_range(1.15, 1.3))
	var car: Node3D = aj.n
	var keski := car.to_global((aj.laatikko as AABB).get_center())
	var puoli := Vector3(at.x - keski.x, 0, at.z - keski.z).normalized()
	for i in kipinoita:
		var p := keski + puoli * 1.15 + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.5, 0.5))
		_streak(p, puoli * rng.randf_range(3.0, 8.0) + Vector3(0, rng.randf_range(1.0, 5.0), 0), 0.25)


## Kranaatti tai bensaroihu katkaisee säteellä olevat puut: runko poikki keskivaiheilta, latvaosa kaatuu iskemästä
## poispäin ja tynkä jää pystyyn sälöisenä. Lähimmät katkeavat alempaa. Osa latvoista ja viereisistä puista syttyy. Myös heinät ja pensaat iskemän kohdalta häviävät.
func _katko_puut(at: Vector3, sade: float, palo := false) -> void:
	var r2 := sade * sade * 0.2
	for kv: Array in _kasvit:
		var b: PackedFloat32Array = kv[1]
		for k in range(0, b.size(), 12):
			var dx := b[k + 3] - at.x
			var dz := b[k + 11] - at.z
			if dx * dx + dz * dz < r2:
				(kv[0] as MultiMesh).set_instance_transform(k / 12, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(b[k + 3], b[k + 7], b[k + 11])))
	var aani := false
	for puu: Dictionary in _puut:
		var p: Vector3 = puu.p
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if puu.poikki or d > sade + SYTTYMISVARA:
			continue
		if d > sade:  # pystyyn jäänyt puu voi syttyä
			if not puu.has("pysty") and rng.randf() < (0.7 if palo else 0.35):
				_sytyta_pystypuu(puu)
			continue
		puu.poikki = true
		aani = true
		_katkaise(puu, at, clampf(0.3 + 0.25 * d / sade + rng.randf_range(-0.06, 0.06), 0.25, 0.6), palo or rng.randf() < 0.6)
	if aani:
		Sfx.play("sot_ryske", -4.0, 0.85)


func _katkaise(puu: Dictionary, at: Vector3, osuus: float, palo := false) -> void:
	var p: Vector3 = puu.p
	var h: float = puu.h
	var y := h * osuus  # katkeamiskorkeus
	var puuaines := Color(0.83, 0.68, 0.43)
	if puu.has("pysty"):  # palava pystypuu katkeaa: sen tilalle tulevat tynkä ja latva
		(puu.pysty as Node3D).queue_free()
	var latva := Node3D.new()  # origo katkeamiskohdassa
	latva.position = p + Vector3(0, y, 0)
	_stage.add_child(latva)
	_latvat.append(latva)
	var tynka := Node3D.new()
	tynka.position = p
	_stage.add_child(tynka)
	var paks := 0.9
	var kuori: Color = PUU_VARIT.get(String(puu.laji) + "_runko", PUU_VARIT.manty_runko)
	for o: Array in puu.osat:
		var xf: Transform3D = o[2]
		(_puu_mm[o[0]] as MultiMesh).set_instance_transform(o[1], Transform3D(Basis().scaled(Vector3.ONE * 0.001), xf.origin))
		if String(o[0]).ends_with("runko"):
			paks = xf.basis.get_scale().x
		elif String(o[0]).ends_with("oksat"):  # oksisto kaatuu latvan mukana (katkeamiskohdan yläpuoli)
			var oksat := MeshInstance3D.new()
			oksat.mesh = (_puu_mm[o[0]] as MultiMesh).mesh
			oksat.material_override = (_puu_mm[o[0]] as MultiMesh).get_meta("mat")
			oksat.transform = Transform3D(xf.basis, xf.origin - latva.position)
			latva.add_child(oksat)
	var sade_y := lerpf(0.17, 0.11, osuus) * paks
	B.mesh(tynka, B.cyl(sade_y, 0.17 * paks, y, 7), Vector3(0, y * 0.5, 0), kuori)
	B.mesh(latva, B.cyl(0.11 * paks, sade_y, h - y, 7), Vector3(0, (h - y) * 0.5, 0), kuori)
	for k in 5:  # vaaleat sälöt katkeamiskohdassa
		var a := TAU * k / 5.0
		var ero := Vector3(cos(a), 0, sin(a)) * sade_y * 0.6
		var pit := rng.randf_range(0.25, 0.7)
		B.mesh(tynka, B.cyl(0.0, sade_y * 0.42, pit, 4), ero + Vector3(0, y + pit * 0.45, 0), puuaines)
		B.mesh(latva, B.cyl(sade_y * 0.42, 0.0, pit, 4), ero - Vector3(0, pit * 0.45, 0), puuaines)
	B.merge(latva)
	B.merge(tynka)
	var pois := Vector3(p.x - at.x, 0, p.z - at.z)
	pois = pois.normalized() if pois.length() > 0.05 else Vector3.RIGHT
	pois = pois.rotated(Vector3.UP, rng.randf_range(-0.35, 0.35))
	for k in 6:
		_debris_piece(latva.position, Vector3(0.05, rng.randf_range(0.2, 0.6), 0.05), puuaines,
			pois.rotated(Vector3.UP, rng.randf_range(-1.2, 1.2)) * rng.randf_range(2.0, 8.0) + Vector3(0, rng.randf_range(2.0, 7.0), 0), 4.0)
	_puff(latva.position, Color(0.42, 0.37, 0.28, 0.7), 0.7, 1.4, 1.6, Vector3(0, 0.6, 0))
	# Latva kääntyy nurin ja sen tyvi putoaa tyngän viereen; lopussa runko makaa maan pinnan suuntaisena.
	var tyvi := p + pois * 0.9
	tyvi.y = _h(tyvi.x, tyvi.z) + sade_y
	var karki := tyvi + pois * (h - y)
	var kulma := PI / 2.0 - atan2(_h(karki.x, karki.z) + 0.5 - tyvi.y, h - y)  # latvus jää hieman koholle
	var akseli := Vector3.UP.cross(pois).normalized()
	var alku := latva.position
	var tw := latva.create_tween()
	tw.tween_method(func(k: float) -> void:
		latva.basis = Basis(akseli, kulma * k)
		var q := alku.lerp(tyvi, k)
		q.y = lerpf(alku.y, tyvi.y, k * k)  # tyvi putoaa vasta, kun latva on jo kallellaan
		latva.position = q, 0.0, 1.0, 0.9 + (h - y) * 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	latva.set_meta("pituus", h - y)
	if palo:
		_sytyta_puu(latva, h - y)
	var kaato := {"tyvi": tyvi, "karki": karki, "latva": latva}
	_kaadot.append(kaato)
	tw.tween_callback(func() -> void:
		_puu_maahan(kaato)
		_puff(karki + Vector3(0, 0.4, 0), Color(0.45, 0.4, 0.32, 0.6), 0.9, 1.6, 2.0, Vector3(0, 0.5, 0)))


const SYTTYMISVARA := 4.0  # katkeamissäteen ulkopuolelta tältä matkalta puu voi syttyä pystyyn (m)
const PALAVIA_PUITA := 16  # yhtä aikaa palavien puiden enimmäismäärä
var _puupalot: Array = []  # palavien puiden liekit (rajahdys.gd)
static var _hiiltyneet := {}  # havujen materiaali -> sama hiiltyneenä


## Pystypuu syttyy: MultiMeshin puu vaihdetaan omiksi solmuiksi, jotta se voi hiiltyä.
func _sytyta_pystypuu(puu: Dictionary) -> void:
	if not _mahtuu_palamaan():
		return
	var n := Node3D.new()
	n.position = puu.p
	_stage.add_child(n)
	for o: Array in puu.osat:
		var xf: Transform3D = o[2]
		var mm: MultiMesh = _puu_mm[o[0]]
		var mi := MeshInstance3D.new()
		mi.mesh = mm.mesh
		mi.material_override = mm.get_meta("mat")
		mi.transform = Transform3D(xf.basis, xf.origin - n.position)
		n.add_child(mi)
		mm.set_instance_transform(o[1], Transform3D(Basis().scaled(Vector3.ONE * 0.001), xf.origin))
	puu["pysty"] = n
	_sytyta_puu(n, puu.h)


func _mahtuu_palamaan() -> bool:
	_puupalot = _puupalot.filter(func(q: Variant) -> bool: return is_instance_valid(q))
	return _puupalot.size() < PALAVIA_PUITA


## Puu tai katkennut latva palaa pituudeltaan ja hiiltyy muutamassa sekunnissa.
func _sytyta_puu(n: Node3D, pituus: float) -> void:
	if n.has_meta("palaa") or not _mahtuu_palamaan():
		return
	n.set_meta("palaa", true)
	_puupalot.append(Rajahdys.puupalo(n, pituus, rng.randf_range(20.0, 35.0), _savutuuli))
	var tw := n.create_tween()
	tw.tween_interval(rng.randf_range(4.0, 7.0))
	tw.tween_callback(func() -> void: _hiilla(n))


func _hiilla(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m == null:
			Rajahdys.nokea(mi, 0.75)
			continue
		if not _hiiltyneet.has(m):
			var h := m.duplicate() as ShaderMaterial
			h.set_shader_parameter("savy", Color(0.2, 0.15, 0.12))
			_hiiltyneet[m] = h
		mi.material_override = _hiiltyneet[m]


## Kaatuvat latvat, joiden vaikutus on vielä tulossa. Yhteenveto ja ohitus laskevat ne heti loppuun (_puut_maahan),
## jotta puun kaatamat eivät siirry seuraavan sarjan tiliin.
var _kaadot: Array = []


func _puut_maahan() -> void:
	for kaato: Dictionary in _kaadot.duplicate():
		_puu_maahan(kaato)


## Latva osuu maahan: alle jäävä hahmo kaatuu, bensatynnyri syttyy ja ajoneuvon katto painuu.
func _puu_maahan(kaato: Dictionary) -> void:
	if not kaato in _kaadot:
		return
	_kaadot.erase(kaato)
	var tyvi: Vector3 = kaato.tyvi
	var karki: Vector3 = kaato.karki
	Sfx.play("punch_heavy", -8.0, 0.6)
	var alla := func(p: Vector3, leveys: float) -> bool:
		return p.distance_to(Geometry3D.get_closest_point_to_segment(p, tyvi, karki)) < leveys
	for jk: Array in _jokot[_maali_i()]:
		if not jk[1] and alla.call((jk[0] as Node3D).global_position, 1.2):
			_topple(jk, tyvi)
	var pr: Dictionary = _props[_maali_i()]
	for pv in pr.palat:
		if is_instance_valid(pv) and (pv as Node3D).has_meta("bensa") and alla.call((pv as Node3D).global_position, 1.0):
			_sytyta(pv, 10.0)
	for aj: Dictionary in pr.ajoneuvot:
		if aj.rikki or aj.has("painunut") or aj.get("panssari", false):  # puu ei paina panssaria kasaan
			continue
		for i in 9:
			if _ajoneuvon_etaisyys(aj, tyvi.lerp(karki, i / 8.0)) < 0.3:
				aj["painunut"] = true
				Sfx.play("sot_sarky", -6.0, rng.randf_range(0.95, 1.1))
				(aj.n as Node3D).create_tween().tween_property(aj.n, "scale:y", 0.82, 0.12)
				break


## Bensatynnyri: punainen tynnyri, keltainen vyö ja musta palava-merkki kyljessä. Osuma sytyttää bensaroihun
## (_bensa_roihu), joka kaataa hahmoja ja sytyttää vieressä olevat tynnyrit ketjuna.
func _bensatynnyri(parent: Node3D, pos: Vector3, kallellaan := false) -> MeshInstance3D:
	var punainen := Color(0.66, 0.11, 0.08)
	var mi := B.mesh(parent, B.cyl(0.3, 0.3, 0.9, 14), pos + Vector3(0, 0.45, 0), punainen)
	for y in [-0.2, 0.2]:
		B.mesh(mi, B.cyl(0.31, 0.31, 0.04, 14), Vector3(0, y, 0), punainen.darkened(0.35))  # vannerenkaat
	B.mesh(mi, B.cyl(0.305, 0.305, 0.16, 14), Vector3(0, 0.02, 0), Color(0.88, 0.76, 0.12))  # keltainen vyö
	var merkki := B.mesh(mi, B.boxm(Vector3(0.2, 0.2, 0.01)), Vector3(0, 0.02, -0.305), Color(0.1, 0.1, 0.1))
	merkki.rotation.z = PI / 4.0  # musta vinoneliö: palavaa ainetta
	B.mesh(mi, B.cyl(0.1, 0.1, 0.04, 10), Vector3(0.15, 0.46, 0), Color(0.3, 0.3, 0.3))  # täyttökorkki
	if kallellaan:
		mi.rotation = Vector3(PI / 2.0, 0.4, 0)
		mi.position.y = pos.y + 0.3
	mi.set_meta("bensa", true)
	return mi


## Bensaroihu: tulipallo, musta savupatsas ja painevalo, joka kaataa hahmot ja pirstaloi lähellä olevat osat
## (ketjureaktio tynnyristä toiseen, enintään ROIHU_KETJU askelta).
const ROIHU_KETJU := 3
const PUU_R := 7.0  # kranaatti katkaisee puut tällä säteellä (m)
var _roihu_syvyys := 0
var _palavat: Array = []  # palavat kohteet: {"n", "t", "kesto", "seur"}


func _bensa_roihu(at: Vector3, teho := 1.0) -> void:
	Sfx.play("krh_rajahdys", -1.0, 0.8)
	_after(0.12, func() -> void: Sfx.play("punch_heavy", -3.0, 0.45))
	_shake = maxf(_shake, 1.0)
	_rajahdyksen_valo(at, 1.5 * teho)
	Rajahdys.rajayta(_stage, at, 1.5 * teho, 1.0, _savutuuli)
	for k in 14:  # palava bensa roiskuu maahan
		var a := TAU * float(k) / 14.0 + rng.randf() * 0.4
		_puff(at + Vector3(cos(a), 0.3, sin(a)) * 1.2 * teho, Color(1.0, 0.5, 0.12, 0.8), 0.7 * teho, 1.6, 1.6,
			Vector3(cos(a), 0.4, sin(a)) * rng.randf_range(6.0, 12.0) * teho, true)
	# Palava bensa leviää ympärille: lähimmät maalit ja esineet kaatuvat ja jäävät palamaan, ja viereinen
	# bensatynnyri syttyy hetken kuluttua omaan roihuunsa (ketju etenee esineestä toiseen, ei kerralla).
	for jk: Array in _jokot[_maali_i()]:
		var n: Node3D = jk[0]
		var d := n.global_position.distance_to(at)
		if d > 10.0 * teho:
			continue
		if not jk[1]:
			_topple(jk, at)
		var viive := 0.1 + d * 0.07
		var wn: WeakRef = weakref(n)  # solmu voi pirstoutua ennen sytytystä
		_after(viive, func() -> void: _sytyta(wn.get_ref(), rng.randf_range(9.0, 18.0)))
	if target_i < _props.size():
		for pv in _props[target_i].get("palat", []):
			if not is_instance_valid(pv):
				continue
			var osa: Node3D = pv
			var d2 := osa.global_position.distance_to(at)
			if d2 > 9.0 * teho or osa.has_meta("rikki"):
				continue
			var wo: WeakRef = weakref(osa)
			_after(0.15 + d2 * 0.08, func() -> void: _sytyta(wo.get_ref(), rng.randf_range(8.0, 16.0)))
		for aj: Dictionary in _props[target_i].ajoneuvot:  # palava bensa sytyttää viereisen ajoneuvon
			var d_aj := _ajoneuvon_etaisyys(aj, at)
			if d_aj < 5.0 * teho:  # palava bensa vaurioittaa viereisen ajoneuvon
				_after(rng.randf_range(0.4, 1.0), func() -> void: _osu_ajoneuvoon(aj, at, d_aj, 9.0))
	for latva: Node3D in _latvat:  # ennestään maassa olevat latvat syttyvät
		if latva.global_position.distance_to(at) < 5.0 * teho:
			_sytyta_puu(latva, latva.get_meta("pituus"))
	_katko_puut(at, 4.0 * teho, true)
	if _roihu_syvyys < ROIHU_KETJU:  # painevaikutus pirstaloi lähimmät esineet heti
		_roihu_syvyys += 1
		_after(0.25, func() -> void:
			_hit_props(at, 3.5 * teho, 1)
			_roihu_syvyys -= 1)


## Kohde syttyy palamaan: liekkejä ja savua nousee sen kohdalta kesto sekunnin ajan (_step_world piirtää). Palava
## bensatynnyri tai auton tankki räjähtää hetken kuluttua omaan roihuunsa, jolloin palo leviää siitä eteenpäin.
func _sytyta(n: Object, kesto := 12.0) -> void:
	if n == null or not is_instance_valid(n) or not (n is Node3D) or n.has_meta("palaa"):
		return
	n.set_meta("palaa", true)
	_palavat.append({"n": n, "t": 0.0, "kesto": kesto, "seur": rng.randf() * 0.1})
	if n.has_meta("bensa") and not n.has_meta("rikki"):
		var wn: WeakRef = weakref(n)
		_after(rng.randf_range(0.5, 1.5), func() -> void:
			var o: Node3D = wn.get_ref()
			if o != null and not o.has_meta("rikki"):
				o.set_meta("rikki", true)
				_pirstaloi(o, o.global_position - Vector3(0, 0.4, 0)))


## Palavien kohteiden liekit: pieni tulikieleke ja mustaa savua muutaman kerran sekunnissa, kunnes palo sammuu.
func _step_palot(delta: float) -> void:
	for i in range(_palavat.size() - 1, -1, -1):
		var e: Dictionary = _palavat[i]
		if not is_instance_valid(e.n):  # tarkistus ennen tyypitettyä muuttujaa: vapautetun solmun sijoitus on virhe
			_palavat.remove_at(i)
			continue
		var n: Node3D = e.n
		e.t += delta
		e.seur -= delta
		if e.seur <= 0.0:
			e.seur = rng.randf_range(0.1, 0.2) * maxf(1.0, _palavat.size() / 6.0)  # monta palavaa: harvemmin (partikkeleita rajallisesti)
			var loppu := clampf(1.0 - e.t / maxf(1.0, e.kesto), 0.15, 1.0)  # liekki hiipuu loppua kohti
			var koko: Vector2 = n.get_meta("palokoko", Vector2(0.3, 0.3))  # hylky palaa koko pituudeltaan
			var p: Vector3 = n.global_position + (n.global_basis.orthonormalized() if n.has_meta("palokoko") else Basis()) * Vector3(rng.randf_range(-koko.x, koko.x), 0.35, rng.randf_range(-koko.y, koko.y))
			_puff(p, Color(1.0, 0.62 - rng.randf() * 0.25, 0.12, 0.85 * loppu), 0.4 * loppu, 0.55, 2.2,
				Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(2.2, 3.6), rng.randf_range(-0.6, 0.6)), true)
			if rng.randf() < 0.5:
				var t2 := rng.randf_range(0.08, 0.2)
				_puff(p + Vector3(0, 0.5, 0), Color(t2, t2 * 0.95, t2 * 0.9, 0.5 * loppu), 0.55, 2.2, 2.4,
					Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(1.4, 2.4), rng.randf_range(-0.4, 0.4)))
		if e.t > e.kesto:
			if is_instance_valid(n):
				n.remove_meta("palaa")
			_palavat.remove_at(i)


## Osa pirstaleiksi: alkuperäinen kappale katoaa ja tilalle tulee joukko paloja sen oman muodon sisältä, väri ja
## koko kappaleesta (AABB), lentosuunta osumasta poispäin. Palat putoavat maahan ja jäävät makaamaan (_launch keep),
## jotta maalialueelle jää jälki siitä mihin osui. Kappaleen mukana katoavat sen merkityt lisäosat (pölkyn päädyt).
func _pirstaloi(mi: MeshInstance3D, at: Vector3) -> void:
	var ab := mi.get_aabb()
	if ab.size.length() < 0.001:
		mi.queue_free()
		return
	var vari := Color(0.45, 0.4, 0.35)
	var m := mi.material_override
	if m is StandardMaterial3D:
		vari = (m as StandardMaterial3D).albedo_color
	# Paloja koon mukaan: pieni lista palaa 3-4 kappaleeksi, iso pölkky tai konepelti 8:ksi.
	var maara := clampi(int(ab.size.length() * 2.5), 3, 8)
	var perus := ab.size / 2.2
	for i in maara:
		var lp := ab.position + Vector3(rng.randf() * ab.size.x, rng.randf() * ab.size.y, rng.randf() * ab.size.z)
		var gp := mi.to_global(lp)
		var koko := Vector3(maxf(0.03, perus.x * rng.randf_range(0.4, 1.0)), maxf(0.03, perus.y * rng.randf_range(0.4, 1.0)),
			maxf(0.03, perus.z * rng.randf_range(0.4, 1.0)))
		var pala := B.mesh(_stage, B.boxm(koko), _stage.to_local(gp), vari.darkened(rng.randf() * 0.3))
		pala.rotation = mi.global_rotation + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
		var d := gp - at
		d.y = maxf(d.y, 0.0)
		var dir := Vector3(d.x, 0, d.z)
		dir = dir.normalized() if dir.length() > 0.05 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		_launch(pala, dir * rng.randf_range(2.5, 9.0) + Vector3(0, rng.randf_range(3.5, 9.0), 0), 99.0, koko.y * 0.5, false, true)
	if mi.has_meta("bensa"):
		_bensa_roihu(mi.global_position + Vector3(0, 0.4, 0), 1.0 if mi.get_meta("bensa") is bool else float(mi.get_meta("bensa")))  # meta on true tai määrä
	else:
		_puff(mi.global_position, Color(0.35, 0.31, 0.27, 0.7), maxf(0.3, ab.size.length() * 0.3), 1.1, 1.2, Vector3(0, 1.2, 0))
	for c in mi.get_parent().get_children():  # kappaleeseen merkityt lisäosat (pölkyn vaalea pääty) pois samalla
		if c is Node3D and (c as Node3D).has_meta("isanta") and (c as Node3D).get_meta("isanta") == mi:
			(c as Node3D).queue_free()
	mi.queue_free()


## Kranaatin räjähdys kerroksina, joilla on oma ajoitus, sekoitus ja elinikä: (1) välähdys ja valo, joka jää oranssiksi
## jälkihehkuksi; (2) tulipallo, musta savu, kipinät ja maan pölyrengas (rajahdys.gd); (3) kranaatille tyypillinen
## multapatsas; (4) painerengas; (5) roskat: multakokkareet (osa savuvanoineen), lastut ja metallisirpaleet (osuessaan
## maahan tekevät tuhoa, _shard_landed); (6) vaalea savupylväs, joka jää näkymään tähystykseen ja ajautuu tuulessa;
## (7) palojälki maahan.
## Räjähdyksen valo: yksi pysyvä valo, jota siirretään (uuden valon luonti joka räjähdykselle nyki selaimessa).
var _rajahdysvalo: OmniLight3D
var _rajahdysvalo_tw: Tween
static var _torus: TorusMesh


## Räjähdyksen valo syttyy kohtaan at ja hiipuu oranssina.
func _rajahdyksen_valo(at: Vector3, koko: float) -> void:
	if _rajahdysvalo == null:
		_explosion_valo_valmiiksi()
	var lamp := _rajahdysvalo
	if _rajahdysvalo_tw != null and _rajahdysvalo_tw.is_valid():
		_rajahdysvalo_tw.kill()
	lamp.position = at + Vector3(0, 2.2 * koko, 0)
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 20.0 * koko
	var lt := lamp.create_tween()
	_rajahdysvalo_tw = lt
	lt.tween_property(lamp, "light_energy", 6.0 * koko, 0.1)
	lt.parallel().tween_property(lamp, "light_color", Color(1.0, 0.5, 0.18), 0.25)
	lt.tween_property(lamp, "light_energy", 0.0, 1.2).set_ease(Tween.EASE_OUT)


func _palojalki(at: Vector3, leveys: float, juuri: Node3D = null) -> void:
	var dec := Decal.new()
	dec.texture_albedo = _soft_tex()
	dec.modulate = Color(0.06, 0.05, 0.04, 0.85)
	dec.size = Vector3(leveys, 3.0, leveys)
	dec.position = at
	(juuri if juuri != null else _stage).add_child(dec)


const VASTATULI_KUVASSA := 2.5  # vastatulen räjähdysten koko yleiskuvassa


## juuri: vastatulen iskemä, jonka jäljet häviävät asemaa vaihdettaessa: ei katkaise puita eikä koske maaliin.
func _explosion(at: Vector3, kevyt := false, juuri: Node3D = null) -> void:
	var osa := 0.3 if kevyt else 1.0  # iskussa 27 räjähdystä peräkkäin: kustakin vain osa hiukkasista
	if juuri == null:
		_viholliset_pakenevat.call_deferred(at)  # kaatuneet ensin (_impact), sitten eloonjääneet pakenevat
	var koko := Raskas.ISKEMA if raskas else 1.0
	if juuri != null:  # vastatuli katsotaan yleiskuvasta satojen metrien päästä
		koko *= VASTATULI_KUVASSA
	_rajahdyksen_valo(at, koko)
	var wind := _savutuuli
	# (1) Välähdys
	_fx(at + Vector3(0, 0.8, 0), Color(1.0, 0.97, 0.85), Color(1.0, 0.8, 0.4), 2.6, 0.09, 4.0, Vector3.ZERO, true)
	# (2) Tulipallo, musta savu, kipinät ja pölyrengas
	Rajahdys.rajayta(_stage, at, koko, osa, wind)
	# (3) Multapatsas: tumma maa nousee kapeana, lähes pystysuorana patsaana (ei leveänä kartiona) ja vaalenee
	# noustessaan. Iskemän tuntomerkki on kapea korkea patsas, ei matala pölypilvi.
	for k in int(24 * osa):
		var a := rng.randf() * TAU
		var lean := rng.randf_range(0.0, 0.16)
		var dir := Vector3(cos(a) * lean, 1.0, sin(a) * lean).normalized()
		var tone := rng.randf_range(0.09, 0.19)
		_fx(at + Vector3(0, 0.3, 0), Color(tone * 1.1, tone * 0.9, tone * 0.7, 0.95), Color(0.34, 0.31, 0.27, 0.9), rng.randf_range(0.45, 0.8),
			rng.randf_range(2.8, 4.4), rng.randf_range(2.2, 3.2), dir * rng.randf_range(16.0, 28.0) * sqrt(koko) + wind * 0.3, false, 1.5, false)
	# (4) Paineaalto: hetken näkyvä painerengas
	var ring := MeshInstance3D.new()
	if _torus == null:
		_torus = TorusMesh.new()
		_torus.inner_radius = 0.92
		_torus.outer_radius = 1.0
		_torus.rings = 48
		_torus.ring_segments = 4
	ring.mesh = _torus
	var rm := _rengas_pohja().duplicate() as StandardMaterial3D
	rm.albedo_color = Color(0.7, 0.65, 0.55, 0.16)  # hento pölyrengas, ei valkoinen kaari
	ring.material_override = rm
	ring.position = at + Vector3(0, 0.25, 0)
	ring.scale = Vector3(0.5, 0.3, 0.5)
	_stage.add_child(ring)
	var rt := ring.create_tween().set_parallel(true)
	rt.tween_property(ring, "scale", Vector3(18, 0.3, 18), 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	rt.tween_property(rm, "albedo_color:a", 0.0, 0.4)
	rt.chain().tween_callback(ring.queue_free)
	# (5) Roskat: multakokkareet (joka neljännellä savuvana), puun ja pahvin lastut, metallisirpaleet.
	for k in int(30 * osa):
		var a2 := rng.randf() * TAU
		var sp := rng.randf_range(3.0, 13.0)
		_debris_piece(at + Vector3(0, 0.3, 0), Vector3.ONE * rng.randf_range(0.08, 0.3), Color(0.28, 0.2, 0.12).lerp(Color(0.45, 0.43, 0.4), rng.randf() * 0.5),
			Vector3(cos(a2) * sp, rng.randf_range(7.0, 17.0), sin(a2) * sp), 3.5)
		if k % 4 == 0:
			_debris[-1]["trail"] = 0.0
	for k in int(14 * osa):
		var a3 := rng.randf() * TAU
		var sp2 := rng.randf_range(4.0, 14.0)
		_debris_piece(at + Vector3(0, 0.6, 0), Vector3(rng.randf_range(0.04, 0.1), rng.randf_range(0.2, 0.55), 0.02), Color(0.7, 0.55, 0.33).lerp(Color(0.85, 0.82, 0.7), rng.randf()),
			Vector3(cos(a3) * sp2, rng.randf_range(5.0, 14.0), sin(a3) * sp2), 3.0)
	for k in int(16 * osa):  # metallisirpaleet: nopeita, matalia, tekevät tuhoa maahan osuessaan
		var a4 := rng.randf() * TAU
		var sp3 := rng.randf_range(9.0, 24.0)
		_debris_piece(at + Vector3(0, 0.4, 0), Vector3(0.14, 0.03, 0.06), Color(0.24, 0.24, 0.26), Vector3(cos(a4) * sp3, rng.randf_range(2.0, 9.0), sin(a4) * sp3), 2.4, true)
	# (6) Savupatsas: kranaatin savu nousee kapeana, tiiviinä ja vaaleana pylväänä korkealle tulipallon yläpuolelle ja
	# levenee vasta ylhäällä sieneksi; alaosa on vielä tulen valaisema. Pylväs ajautuu tuulessa ja jää näkymään
	# tähystykseen. Aiemmin savu levisi heti sivuille matalaksi pilveksi, jolloin iskemää ei erottanut kauas.
	for k in (5 if kevyt else 14):
		var korkeus := 1.0 + k * (3.0 if kevyt else 1.15)  # puskat pitkin pystysuoraa linjaa: alin heti, ylin patsaan nokassa
		var leveys := 0.35 + k * 0.22  # pylväs kapenee alhaalla ja levenee ylöspäin
		var a5 := rng.randf() * TAU
		var sivu := Vector3(cos(a5), 0, sin(a5)) * rng.randf_range(0.0, leveys)
		var tone := lerpf(0.17, 0.42, float(k) / 13.0)  # alaosa tummempi, nokka vaaleampi
		_fx(at + sivu + Vector3(0, korkeus, 0), Color(tone * 1.02, tone, tone * 0.98, 0.0), Color(0.62, 0.62, 0.61, 0.0),
			rng.randf_range(1.1, 1.8) + k * 0.12, rng.randf_range(12.0, 18.0), rng.randf_range(4.0, 7.0),
			wind * (0.4 + k * 0.08) + sivu * 0.25 + Vector3(0, rng.randf_range(7.0, 11.0) - k * 0.35, 0), false, 0.25, false, 0.9)
	for k in (1 if kevyt else 5):  # patsaan nokka pullistuu sieneksi
		var a6 := rng.randf() * TAU
		var sivu2 := Vector3(cos(a6), 0, sin(a6)) * rng.randf_range(0.8, 3.0)
		_fx(at + sivu2 + Vector3(0, rng.randf_range(15.0, 19.0), 0), Color(0.58, 0.58, 0.57, 0.0), Color(0.66, 0.66, 0.65, 0.0),
			rng.randf_range(3.0, 4.2), rng.randf_range(13.0, 19.0), rng.randf_range(6.0, 9.0),
			wind * 1.2 + sivu2 * 0.4 + Vector3(0, rng.randf_range(1.0, 2.4), 0), false, 0.2, false, 0.8)
	# (7) Palojälki maahan
	_palojalki(at, 6.0 * koko, juuri)
	if juuri != null:
		return
	_katko_puut(at, PUU_R * koko)
	_hit_props(at, 9.0 * koko, 2)


## Kaikki savut ja pölyt pois kerralla (asemaa vaihdettaessa).
func _puffs_pois() -> void:
	for pf: Array in _puffs:
		_palauta("lisaava" if (pf[1] as StandardMaterial3D).blend_mode == BaseMaterial3D.BLEND_MODE_ADD else "savu", pf[1])
		(pf[0] as Node3D).queue_free()
	_puffs.clear()


## Kipinäviiru: ohut hehkuva sauva nopeusvektorin suuntaan (pituus nopeuden mukaan), painovoima kaartaa.
func _streak(at: Vector3, vel: Vector3, life: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 1.0)
	mi.mesh = bm
	var m := _fx_materiaali("viiru")
	m.albedo_color = Color(1.0, 0.75, 0.3)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	_stage.add_child(mi)
	_streaks.append([mi, m, vel, 0.0, life])


func _step_streaks(delta: float) -> void:
	for i in range(_streaks.size() - 1, -1, -1):
		var st: Array = _streaks[i]
		var n: MeshInstance3D = st[0]
		st[3] += delta
		var k: float = st[3] / st[4]
		if k >= 1.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_palauta("viiru", st[1])
			_streaks.remove_at(i)
			continue
		var v: Vector3 = st[2]
		v.y -= 9.8 * delta
		v *= exp(-1.2 * delta)
		st[2] = v
		n.position += v * delta
		var len := clampf(v.length() * 0.045, 0.15, 1.1)
		if v.length() > 0.1:
			var z := v.normalized()
			var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
			n.basis = Basis(x, z.cross(x), z).scaled(Vector3(1.0, 1.0, len))
		(st[1] as StandardMaterial3D).albedo_color.a = 1.0 - k * k


static var _soft: GradientTexture2D = null


static var _clouds: Array[ImageTexture] = []


## Kohinareunainen pilvi (kolme muunnelmaa): säteittäinen vaimennus kerrottuna fraktaalikohinalla, jotta tuli ja savu eivät ole
## pyöreitä palloja (pelien savulehdyköiden tapaan).
static func _cloud_tex(v: int) -> ImageTexture:
	if _clouds.is_empty():
		for s in 3:
			var n := FastNoiseLite.new()
			n.seed = 17 + s * 31
			n.frequency = 0.045
			n.fractal_octaves = 4
			var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
			for y in 128:
				for x in 128:
					var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
					var fall := clampf(1.0 - d, 0.0, 1.0)
					var nz := n.get_noise_2d(x, y) * 0.5 + 0.5
					var a := clampf(fall * 1.6 * (0.35 + nz * 1.1) - 0.08, 0.0, 1.0)
					var sh := 0.75 + 0.25 * nz  # sisäinen sävy: kohina näkyy myös värissä
					img.set_pixel(x, y, Color(sh, sh, sh, a))
			img.generate_mipmaps()
			_clouds.append(ImageTexture.create_from_image(img))
	return _clouds[v % _clouds.size()]


static func _soft_tex() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	return _soft


## Savu- ja tulipilvi: pehmeäreunainen billboard (säteittäinen häivytys), ei kova pallo. glow = tuli (itsevalaiseva).
func _puff(at: Vector3, col: Color, size: float, life: float, grow: float, vel: Vector3, glow := false) -> void:
	_fx(at, col, col, size, life, grow, vel, glow and col.a > 0.5 and col.r > 0.8, 0.0, false, col.a * (0.95 if glow else 0.85), false)


## Efektien pohjamateriaalit pysyvät muistissa koko pelin: Godot vapauttaa sävytinohjelman, kun viimeinen sitä
## käyttävä materiaali vapautuu, ja seuraava laukaus käänsi sen uudelleen (Compatibility-renderöijällä ~130 ms nykäys
## joka laukauksella ja räjähdyksellä). Partikkelien materiaalit kopioidaan näistä.
static var _fx_pohjat := {}
static var _quad: QuadMesh


## Materiaalipooli: päättyneen partikkelin materiaali kierrätetään (uuden materiaalin luonti maksoi Compatibility-
## renderöijällä ~130 ms, kun räjähdys loi kymmeniä kerralla). Esilämmitys luo poolin valmiiksi (_esilammita).
static var _poolit := {}


static func _fx_materiaali(avain: String) -> StandardMaterial3D:
	var pooli: Array = _poolit.get(avain, [])
	if not pooli.is_empty():
		return pooli.pop_back()
	var pohja := _viiru_pohja() if avain == "viiru" else _fx_pohja(avain == "lisaava")
	return pohja.duplicate() as StandardMaterial3D


static func _palauta(avain: String, m: StandardMaterial3D) -> void:
	if not _poolit.has(avain):
		_poolit[avain] = []
	(_poolit[avain] as Array).append(m)


## Sirpaleiden ja roskien värit pieneen palettiin: jokainen satunnainen väri loi uuden materiaalin (ks. yllä).
static var _sirpalevarit := {}


static func _sirpaleen_materiaali(c: Color) -> StandardMaterial3D:
	var q := Color(snappedf(c.r, 0.08), snappedf(c.g, 0.08), snappedf(c.b, 0.08))
	var avain := q.to_html(false)
	if not _sirpalevarit.has(avain):
		_sirpalevarit[avain] = B.mat(q)  # vahva viittaus: materiaali ei vapaudu sarjojen välissä
	return _sirpalevarit[avain]


static func _fx_quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2.0, 2.0)
	return _quad


static func _fx_pohja(lisaava: bool) -> StandardMaterial3D:
	var avain := "lisaava" if lisaava else "savu"
	if not _fx_pohjat.has(avain):
		var m := StandardMaterial3D.new()
		m.albedo_texture = _soft_tex()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_receive_shadows = true
		if lisaava:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_fx_pohjat[avain] = m
	return _fx_pohjat[avain]


## Kipinäviiru- ja paineaaltomateriaalien pohjat (ks. yllä).
static func _viiru_pohja() -> StandardMaterial3D:
	if not _fx_pohjat.has("viiru"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.75, 0.3)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.6, 0.2)
		m.emission_energy_multiplier = 4.0
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_fx_pohjat["viiru"] = m
	return _fx_pohjat["viiru"]


static func _rengas_pohja() -> StandardMaterial3D:
	if not _fx_pohjat.has("rengas"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fx_pohjat["rengas"] = m
	return _fx_pohjat["rengas"]


## Hiukkaspilvi (billboard): väri c0 -> c1 elinkaaren aikana, kasvu, nopeus ja vastus (drag 1/s). add = additiivinen (tuli),
## muuten tavallinen sekoitus (savu, multa). late = alfa pysyy pitkään ja hiipuu lopussa (tulipallo), muuten hiipuu alusta.
## alpha < 0: alfa c0:sta. cloud = kohinareunainen pilvitekstuuri (pehmeä pallo, jos false).
func _fx(at: Vector3, c0: Color, c1: Color, size: float, life: float, grow: float, vel: Vector3, add := false, drag := 0.0,
		late := false, alpha := -1.0, cloud := true) -> void:
	var col := c0
	var a0 := alpha if alpha >= 0.0 else (c0.a if c0.a > 0.0 else 0.85)
	var glow := add
	var mi := MeshInstance3D.new()
	mi.mesh = _fx_quad()
	var m := _fx_materiaali("lisaava" if glow else "savu")
	m.albedo_color = Color(col.r, col.g, col.b, a0)
	m.albedo_texture = _cloud_tex(rng.randi() % 3) if cloud else _soft_tex()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.rotation.z = rng.randf() * TAU
	mi.scale = Vector3.ONE * size
	_stage.add_child(mi)
	_puffs.append([mi, m, 0.0, life, grow, vel, size, a0, c0, c1, drag, late])


# --- Sarjan cutscene: maali, osumat ja tilasto ------------------------------------------------------------------

var _cut_id := 0
var _cut_shown := 0  # näytettyjä osumia


## Sarja (1–3 laukausta) on maassa: kamera vihollisryhmään, osumat yksi kerrallaan (multa ja savu, kaatuvat hahmot),
## lopuksi tilasto. E tai Esc ohittaa (kaikki osumat heti ja tilasto).
func _start_cutscene() -> void:
	if _done or phase != "ammunta":
		return
	_obs_sarja = ""
	_obs_korjaus = ""
	phase = "cutscene"
	_pito = -1.0
	_cut_id += 1
	_cut_shown = 0
	_cut_stats = ""
	_cut_t = 0.0
	_bubbles.clear()
	_note_t = 0.0
	# Asetuksella "älä näytä maalialuetta" sarjaa ei käydä näyttämässä maalikameralla eikä siitä anneta tilastoa: osumat
	# nähdään vain kiikarista (koordinaattimenetelmässä tulenjohdon ilmoituksesta), kuten oikeassa ammunnassa. Kaatuneet
	# ja pisteet lasketaan silti, ja kamera jää heittimelle.
	if maalialue_piilossa():
		for i in _series.size():
			_reveal(i)  # räjähdykset nähtiin jo iskemän hetkellä (sr[3])
		for i in 90:  # sirpaleet maahan ennen yhteenvetoa, ettei kaatuneita siirry seuraavan sarjan tiliin
			_step_debris(1.0 / 30.0)
		_puut_maahan()
		_cut_summary()
		_set_cam("wide")
		_after_impacts()
		return
	_set_cam("maali")
	var id := _cut_id
	# Joukkueena ryhmien iskemät tulevat yhteislaukauksina: saman kierroksen iskemät lähes yhtä aikaa.
	var ryhmia := _sarjan_iskemat() / maxi(1, _rounds)
	var vali := 0.35 if isku() else 1.7  # iskun iskemät tiheänä ryöppynä
	var porras := minf(0.11 if isku() else 0.35, vali * 0.9 / ryhmia)
	if _series.all(func(sr: Array) -> bool: return sr[3]):  # koko sarja nähtiin jo: vain yhteenveto
		vali = 0.0
		porras = 0.0
	var kesto := 0.9 + ceilf(float(_series.size()) / ryhmia) * vali
	for i in _series.size():
		_after(0.9 + (i / ryhmia) * vali + (i % ryhmia) * porras, func() -> void:
			if id == _cut_id:
				_reveal(i))
	_after(kesto + 0.3, func() -> void:
		if id == _cut_id:
			_cut_summary())
	_after(kesto + 4.3, func() -> void:
		if id == _cut_id:
			_end_cutscene())


func skip_cutscene() -> void:
	if phase != "cutscene":
		return
	for i in range(_cut_shown, _series.size()):
		_reveal(i)
	# Sirpaleet kaatavat kohteita vasta maahan osuessaan: lasketaan lento loppuun ennen yhteenvetoa, ettei ohitus
	# muuta tulosta (kaatuneet menisivät muuten seuraavan sarjan tiliin).
	for i in 90:
		_step_debris(1.0 / 30.0)
	_puut_maahan()
	_cut_summary()
	_end_cutscene()


## Säteellä JOKKO_R iskemästä olevat vihollishahmot kaatuvat, ja suora osuma hajottaa hahmon (myös jo kaatuneen). Maalin indeksi rajattuna (_maali_i), koska tätä
## kutsutaan myös iskemän hetkellä: viimeisen tulitehtävän jälkeen target_i on jo kasvanut listan ohi.
func _kaada_lahella(at: Vector3) -> void:
	for jk: Array in _jokot[_maali_i()]:
		var n: Node3D = jk[0]
		if n.global_position.distance_to(at) <= SUORA_HAHMOON:
			_hajota_hahmo(jk, at)
			continue
		if jk[1] or n.global_position.distance_to(at) > (Raskas.KAATO_R if raskas else JOKKO_R):
			continue
		_topple(jk, at)


## Osuma i näkyviin maalialueella. Kranaatti räjähtää vain kerran: jos iskemä on jo nähty sen tapahtuessa
## (kiikarista tai vaikealla), tässä näytetään enää vaikutus maalissa.
func _reveal(i: int) -> void:
	if i < _cut_shown or i >= _series.size():
		return
	_cut_shown = i + 1
	var at: Vector3 = _series[i][0]
	if not bool(_series[i][3]):
		_series[i][3] = true
		_explosion(at, isku())
		_shake = 0.5
		Sfx.play("krh_rajahdys", -2.0, rng.randf_range(0.92, 1.05) * _aanen_korkeus())
	_kaada_lahella(at)


func fallen_count(ti: int) -> int:
	var n := 0
	for jk: Array in _jokot[ti]:
		if jk[1]:
			n += 1
	return n


## Sarjan tilasto: kaatuneet hahmot, osumien etäisyys ryhmän keskeltä ja suuntauksen osuus (osuma vs. käskyn mukainen piste).
## Suuntaajan suorituksen pisteisiin lisätään osumaosuus (0,7 × suuntaus + 30 × osumat käskyn pisteeseen).
func _cut_summary() -> void:
	if _cut_stats != "":
		return
	var tp := ground_at(TARGETS[target_i].s, TARGETS[target_i].r)
	var before := 0
	for e: Dictionary in _series_log:
		if e.target == target_i:
			before += int(e.fallen)
	var total := fallen_count(target_i)
	var nearest := INF
	var miss := 0.0
	var omat := 0
	for sr: Array in _series:
		nearest = float(_sulku.osumat.min()) if sulku() else minf(nearest, Vector2(sr[0].x - tp.x, sr[0].z - tp.z).length())
		if sr[4] == OMA_RYHMA:  # suuntaajan tarkkuus vain oman ryhmän osumista
			miss += Vector2(sr[0].x - sr[1].x, sr[0].z - sr[1].z).length()
			omat += 1
	miss /= maxf(1.0, omat)
	var acc := _acc_now if role == "suuntaaja" else 100.0
	var entry := {"target": target_i, "rounds": _series.size(), "isku": isku(), "fallen": total - before, "total": total, "of": _jokot[target_i].size(),
		"nearest": nearest, "cmd_miss": miss, "acc": acc, "putkia": 1 + _muut().size()}
	_series_log.append(entry)
	_tahysta()
	if role == "suuntaaja" and not _layings.is_empty():
		var l: Dictionary = _layings[-1]
		var hitq := clampf(1.0 - miss / 15.0, 0.0, 1.0)
		l.pts = clampf(0.7 * float(l.lay_pts) + 30.0 * hitq, 0.0, 100.0)
		l["hitq"] = hitq
	_cut_stats = "%s: %d %s. Kaatui %d, maalissa kaatuneita yhteensä %d/%d.%s\nSuuntaus: tarkkuus %d %%, osumat keskimäärin %.1f m käskyn mukaisesta pisteestä." % [
		("Komppanian sarja" if raskas else "Joukkueen sarja") if koord() else "Sarja", _series.size(), "laukaus" if _series.size() == 1 else "laukausta", total - before, total, _jokot[target_i].size(),
		"" if role == "johtaja" and not koord() else " Lähin osuma %d m ryhmän keskeltä." % int(nearest), int(acc), miss]
	if kaukana:
		_cut_stats += "\nKorsuja sortunut %d/%d." % [korsuja(target_i).x, korsuja(target_i).y]
	_diag("KRH sarja maali %d: laukauksia %d, kaatui %d (yht. %d/%d), lähin %.1f m, käskystä %.1f m, tarkkuus %.0f %%" % [
		target_i + 1, _series.size(), total - before, total, _jokot[target_i].size(), nearest, miss, acc])


func _end_cutscene() -> void:
	if phase != "cutscene":
		return
	_cut_id += 1
	_after_impacts()


## Osumien jälkeen: tulitehtävä jatkuu, kunnes kaikki MAX_SHOTS kranaattia on ammuttu tai toisen tuliannoksen jälkeen
## kaikki maalialueella ovat kaatuneet. Maalialueella siirrytään
## tehoammuntaan (loput kranaatit maaliin), muuten johtaja korjaa ja ampuu uudestaan (haarukointi).
func _after_impacts() -> void:
	if _done:
		return
	phase = "havainto"
	if sulku():
		_sulku.iskemien_jalkeen()
		return
	var t: Dictionary = TARGETS[target_i]
	var tp := ground_at(t.s, t.r)
	var dist := INF
	for sr: Array in _series:
		dist = minf(dist, Vector2(sr[0].x - tp.x, sr[0].z - tp.z).length())
	if koord():  # yhden ryhmän sivuosuma ei vielä riitä: joukkueen tulen keskipisteen on oltava maalissa
		var keski := _sarjan_keskipiste()
		dist = Vector2(keski.x - tp.x, keski.z - tp.z).length()
	var kaikki_kaatuneet: bool = fallen_count(target_i) == _jokot[target_i].size()
	var maalissa := dist <= HIT_R or kaikki_kaatuneet
	if maalissa and not _hit:
		_hit = true
		_haarukka = _isku_alku + 1 if isku() else _shots  # haarukointiin menneet laukaukset (pisteytys)
	if isku() or _shots >= MAX_SHOTS or (_komento_n >= 2 and kaikki_kaatuneet):
		_after(1.5, func() -> void:
			_say("johtaja" if role == "suuntaaja" else "valvoja", "TULI SEIS!", 2.5)
			if target_i + 1 < TARGETS.size():
				_vasta.tarkista(_end_target.bind(not _hit))
			else:  # harjoitus päättyy: komppania lähtee asemasta joka tapauksessa
				_end_target(not _hit))
		return
	# Kranaatteja on jäljellä: osumasta tehoammuntaan, muuten johtaja korjaa ja ampuu uudestaan.
	_after(1.4 if not maalissa else 1.2, func() -> void:
		_vasta.tarkista(func() -> void:
			_cmd_new = false
			_begin_command()))


var _sulut_alku := 0  # tämän tehtävän ensimmäinen este ja ajoitusvirhe (_sulku.sulut, _tm.virheet)
var _ajoitus_alku := 0


func _end_target(out: bool) -> void:
	var t: Dictionary = TARGETS[target_i]
	if role == "johtaja":
		var adj := _haarukka if _hit else mini(_shots, MAX_SHOTS)  # haarukointiin käytetyt laukaukset (tehoammunta ei ole virhe)
		var fallen: float = float(fallen_count(target_i)) / _jokot[target_i].size()
		var yli := maxf(0.0, _tt - t.par - minf(_saa_aika, SAA_AIKA) - _tm.odotus) if vaikea() else 0.0
		var sakko := minf(0.4 * yli, LASKIJAN_AIKASAKKO) if laskija else 0.4 * yli
		var tarkkuus := 100.0 - 15.0 * maxf(0.0, adj - 2.0) - 6.0 * _order_err - (25.0 if out else 0.0) - 20.0 * maxf(0.0, 0.6 - fallen)
		var pts := tarkkuus - sakko - _tm.sakko
		if sulku():
			pts = _sulku.pisteet() - 6.0 * _order_err
		_results.append({"shots": _shots, "time": _tt, "pts": clampf(pts, 0.0, 100.0), "out": out, "fallen": fallen_count(target_i), "of": _jokot[target_i].size(),
			"yli": 0.0 if sulku() else yli, "hidas": _hidas_s, "tarkka": not sulku() and _hit and tarkkuus >= 85.0 and fallen >= 0.6})
	else:
		_results.append({"shots": _shots, "time": _tt, "pts": 0.0, "out": out, "fallen": fallen_count(target_i), "of": _jokot[target_i].size()})
	_diag("KRH maali %d valmis: laukauksia %d, aika %.0f s, järjestysvirheitä %d%s" % [target_i + 1, _shots, _tt, _order_err, ", ammukset loppu" if out else ""])
	if kaukana:
		_results[-1]["korsut"] = korsuja(target_i)
	_results[-1].merge({"hit": _hit, "haarukka": _haarukka, "virheet": _order_err, "este": sulku(), "ajoitus": _tm.virheet.slice(_ajoitus_alku),
		"myohassa": _sulku.sulut.slice(_sulut_alku).filter(func(e: Array) -> bool: return float(e[0]) > 0.0).size(), "matka": _sulku.etaisyys() if sulku() else 0.0})
	_results[-1]["loppu"] = _sulku.loppu if sulku() else ("ammukset loppu" if out else "")
	target_i += 1
	if target_i >= TARGETS.size():
		_after(2.0, func() -> void:
			if not _done:
				_show_result())
	else:
		_after(2.0, _seuraava_tehtava)


func score() -> float:
	var list: Array = []
	if role == "suuntaaja":
		for l in _layings:
			list.append(l.pts)
	else:
		for r in _results:
			list.append(r.pts)
	if list.is_empty():
		return 0.0
	var s := 0.0
	for v in list:
		s += v
	return maxf(0.0, s / list.size() - _vasta.sakko())


func grade() -> String:
	if _rike != "":
		return "Hylätty"
	var s := score()
	return "Kiitettävä" if s >= 85.0 else "Hyvä" if s >= 65.0 else "Tyydyttävä" if s >= 45.0 else "Heikko"


var _tulos := {}  # suorituksen analyysi tulosruutuun (analyysi.gd)


func _show_result() -> void:
	phase = "tulos"
	_pito = -1.0
	_note_t = 0.0
	_set_cam("wide")
	_bubbles.clear()
	_tulos = Analyysi.tee(self)
	_diag("KRH tulos: rooli %s, arvosana %s, pisteet %.0f" % [role, grade(), score()])


func _rikos(why: String) -> void:
	if _done or phase in ["rike", "tulos"]:
		return
	_rike = why
	phase = "rike"
	_pito = -1.0
	_note_t = 0.0
	_seq.clear()
	_flying.clear()
	_laying = false
	Sfx.play("sot_pilli", -3.0)  # rike: pilli
	_shake = 0.4
	_people.valvoja.position = _paikat[role][0] + Vector3(-0.9, 0, 1.3)
	_people.valvoja.rotation.y = 0.6
	_people.valvoja.play("Idle_Talking", 0.2)
	_say("valvoja", "TULI SEIS!", 99.0)
	_set_cam("rike")
	_diag("KRH RIKE: " + why)


func _finish(quit: bool) -> void:
	if _done:
		return
	_done = true
	var g := grade()
	finished.emit({"quit": quit, "rike": _rike, "role": role, "grade": g, "score": score(),
		"pass": not quit and _rike == "" and phase == "tulos" and g in ["Kiitettävä", "Hyvä", "Tyydyttävä"],
		"completed": not quit and phase == "tulos"})
	queue_free()


## Pelaajan oma hahmo: laskijana pelaaja antaa komennot johtajan vaiheissa (role), mutta hahmo on laskija.
func _oma() -> String:
	return "laskija" if laskija else _pelihahmo()


## Hahmo, jolle pelaajan ulkoasu annetaan (laskijalla johtajan paikka, ks. choose).
func _pelihahmo() -> String:
	return "apusuuntaaja" if apu else role


## Takaisin heittimen ääreen seuraavaa tulitehtävää varten.
func _to_posts() -> void:
	for r: String in _paikat:
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		ch.position = _paikat[r][0]
		ch.rotation = Vector3(0, _paikat[r][1], 0)
		if r == "lataaja":
			_kneel(ch)
		else:
			ch.play(_idle_anim(r), 0.3)
	_johtajan_polvi_t = -1.0
	var jo: Node3D = _people.get("johtaja")
	if jo != null and jo.has_meta("kiikari"):
		(jo.get_meta("kiikari") as Node3D).visible = true


## Tulitehtävästä suoraan seuraavaan: ryhmä pysyy heittimellä.
func _seuraava_tehtava() -> void:
	if _done:
		return
	_bubbles.clear()
	_note_t = 0.0
	_to_posts()
	_start_target()


# --- Kamera ---------------------------------------------------------------------------------------------------

## Kamerakulmat. Rajaus lasketaan projisoimalla: _fit hakee etäisyyden, jolla kohteen pisteet täyttävät halutun osan
## ruudusta (kohde keskellä). Kiikari: johtajan silmästä maaliin, kapea kuvakulma (piiruasteikko ruudun päällä).
func _set_cam(mode: String) -> void:
	if mode != _cam_mode:
		_lento_katse = Vector3.INF
	_cam_mode = mode
	match mode:
		"wide":  # koko heitinryhmä, maavalli ja ympäristöä; laskija tasonsa ääressä renkaan ulkopuolella kulmassa
			_fit(Vector3(0.45, 0.8, 1.0), Vector3(-0.5, 0.5, 0.2), _crew_points() + _rengas_points(), 0.8, 48.0, true)
		"komppania":  # raskaan kaikki kolme asemaa takaa yläviistosta, heittimillä numerot (_draw_komppania)
			_pystyta_komppania()
			var pisteet: Array = []
			var ala := AABB(_komppania.asema(2), Vector3.ZERO)
			for nro: int in _komppania.paikat:
				var p: Vector3 = _komppania.asema(nro) + Vector3(0, 3.0, 0)
				pisteet.append(p)
				ala = ala.expand(p)
			var katse := ala.get_center()
			if phase == "ammunta":
				katse.y += Komppania.AMMUNNAN_NOSTO
			_fit(Komppania.KUVA_SUUNTA, katse, pisteet, 0.78, Komppania.KUVA_FOV, true, 135.0, 900.0)
		"johtaja":
			_fit(Vector3(0.5, 0.75, 1.0), Vector3(-0.5, 0.7, -0.6), _heitin_points() + [Vector3(-1.5, 1.9, 1.4), Vector3(1.05, 0.0, 0.75)], 0.8, 50.0, true)
		"suuntaaja":
			_fit_suuntaaja()
		"lataus":
			var m := _muzzle()
			# Matalalta viistosti: koko putki, miehistö sen ympärillä ja tila suusta purkautuvalle lieskalle.
			_fit(Vector3(-1.0, 0.06, 0.75), m + Vector3(0, 0.25, -0.2) * _kr, [m + Vector3(0, 2.0, -0.6) * _kr, m + Vector3(0, -1.2, 0) * _kr], 0.9, 52.0)
		"rike":
			var p: Vector3 = _people.valvoja.position
			_fit(Vector3(0.6, 0.3, 1.0), p.lerp(_paikat[role][0], 0.5) + Vector3(0, 1.1, 0), [p + Vector3(0, 1.9, 0), p, _paikat[role][0]], 0.8, 45.0)
		"lento":
			pass
		"maali":
			# Cutscene: vihollisryhmä heittimen puolelta vinosti yläviistosta; rajaus hahmoista ja lähellä olevista osumista.
			var msr := _tahtays_sr()
			var tp := ground_at(msr.x, msr.y)
			var to_h := Vector3(-tp.x, 0, -tp.z).normalized()
			# Viisto yläkulma (n. 35° sivuun ampumalinjasta, n. 35° ylhäältä): lyhyt tai pitkä sarja on heittimen
			# katsesuunnassa, ja matalalta kuvattuna se 50 m:n syvyys pakotti kameran kymmenien metrien päähän,
			# jolloin vihollisryhmä jäi pieneksi. Ylhäältä syvyys kääntyy ruudun pystysuunnaksi ja kuva pysyy lähempänä.
			var dir := to_h.rotated(Vector3.UP, 0.55) + Vector3(0, 0.7, 0)
			var pts: Array = []
			for jk: Array in _jokot[target_i]:
				var n: Node3D = jk[0]
				if sulku() and jk[1] and n.global_position.distance_to(tp) > 25.0:  # aiempiin sulkuihin kaatuneet eivät venytä kuvaa
					continue
				pts.append(n.global_position)
				pts.append(n.global_position + Vector3(0, 2.2, 0))
			for aj: Dictionary in _props[target_i].ajoneuvot:  # hyökkäyksen panssarit mukaan kuvaan
				if aj.has("vaunu") and (aj.n as Node3D).global_position.distance_to(tp) < (55.0 if sulku() else 32.0):
					pts.append((aj.n as Node3D).global_position)
					pts.append((aj.n as Node3D).global_position + Vector3(0, 2.2, 0))
			for ko: Dictionary in _props[target_i].korsut:
				pts.append((ko.n as Node3D).global_position + Vector3(0, 1.5, 0))
			if sulku():
				pts.append(tp)
			var osumat := _series.map(func(sr: Array) -> Vector3: return sr[0])
			if not osumat.is_empty() and osumat.all(func(p: Vector3) -> bool: return Vector2(p.x - tp.x, p.z - tp.z).length() >= MAALI_KAUKO):
				# Koko sarja meni hakoteille: katsotaan sinne, minne se putosi, eikä tyhjää maalialuetta.
				pts.clear()
				for sivu: Vector3 in [Vector3(-14, 0, 0), Vector3(14, 0, 0), Vector3(0, 0, -14), Vector3(0, 9, 14)]:
					pts.append(osumat[0] + sivu)
				tp = osumat[0]
			var look := tp + Vector3(0, 1.0, 0)
			# Kaikki sarjan osumat mukaan rajaukseen (ennen vain alle 45 m päässä olevat, jolloin kauas mennyt
			# sarja jäi kokonaan kuvan ulkopuolelle). Yli MAALI_KAUKO:n osumat jätetään pois, ettei ryhmä kutistu
			# pisteeksi yhden hurjan ohilaukauksen takia.
			for sr: Array in _series:
				if Vector2(sr[0].x - tp.x, sr[0].z - tp.z).length() < MAALI_KAUKO:
					pts.append(sr[0])
					pts.append(sr[0] + Vector3(0, 2.0, 0))  # räjähdyksen korkeus
			# Katse koko joukon laatikon keskelle (ei painopisteeseen: kolme osumaa samassa kasassa vetäisi keskipisteen
			# sivuun, jolloin contain-rajaus venyttää kuvan kauas).
			var lo3 := pts[0] as Vector3
			var hi3 := lo3
			for q: Vector3 in pts:
				lo3 = Vector3(minf(lo3.x, q.x), minf(lo3.y, q.y), minf(lo3.z, q.z))
				hi3 = Vector3(maxf(hi3.x, q.x), maxf(hi3.y, q.y), maxf(hi3.z, q.z))
			look = (lo3 + hi3) * 0.5
			# Etäisyyshaku 12-160 m: ryhmä on n. 13 m leveä ja osumat voivat olla kymmenien metrien päässä, joten
			# vanha 15 m:n yläraja jätti kuvan liian lähelle. contain = false: mitta on koko joukon laatikko, ei
			# kaksinkertainen etäisyys ruudun keskeltä (se vei kuvan niin kauas, että hahmot olivat pisteitä).
			# contain = true katsepisteen ollessa joukon keskellä: takaa, että jokainen hahmo ja osuma on kuvassa,
			# vaikka perspektiivi siirtäisi laatikon keskikohtaa. 0,85 jättää reunoille marginaalin.
			var d := _fit_tiukka(dir, (lo3 + hi3) * 0.5, pts, 0.8, 40.0, 14.0, 220.0)
			_diag("KRH maalikuva: maali %d, %d pistettä, etäisyys %.0f m, laatikko %.0f x %.0f x %.0f m" % [target_i + 1,
				pts.size(), d, hi3.x - lo3.x, hi3.y - lo3.y, hi3.z - lo3.z])


## Kameran paikka lasketaan suoraan: pienin etäisyys, jolla kaikki pts mahtuvat kuvaan, ja katsepiste keskitetään
## sivu- ja pystysuunnassa. Iteroiva _fit osaa siirtää kameraa vain katseakselilla, joten viistossa kuvassa joukko jäi
## ruudun kulmaan ja kamera peruutti kauas kattamaan tyhjää maata.
## Kameran kehyksessä piste p: s = etäisyys katseakselilla, x = sivu, y = korkeus. Kun kamera on etäisyydellä d ja
## sivussa (a, b), pisteen ruutukoordinaatit ovat (x - a) / (s + d) ja (y - b) / (s + d); nämä pitää mahtua
## kuvakulman tangentteihin. Kullekin d:lle sallittu a on väli [max(x - th(s+d)), min(x + th(s+d))]: jos väli on
## olemassa, d kelpaa, ja a otetaan sen keskeltä. Palauttaa valitun etäisyyden.
func _fit_tiukka(dir: Vector3, origo: Vector3, pts: Array, frac: float, fov: float, lahin: float, kauin: float) -> float:
	var koko := Vector2(_vp.size) if _vp.size.x > 10 else Vector2(1280, 720)
	var f := -dir.normalized()
	var oikea := f.cross(Vector3.UP).normalized()
	if oikea.length() < 0.5:
		oikea = Vector3.RIGHT
	var yla := oikea.cross(f).normalized()
	var tv := tan(deg_to_rad(fov) * 0.5) * frac
	var th := tv * koko.x / koko.y
	var sl := PackedFloat32Array()
	var xl := PackedFloat32Array()
	var yl := PackedFloat32Array()
	for p: Vector3 in pts:
		var v: Vector3 = p - origo
		sl.append(v.dot(f))
		xl.append(v.dot(oikea))
		yl.append(v.dot(yla))
	var paras := kauin
	var pa := 0.0
	var pb := 0.0
	for i in 80:
		var d: float = lahin + (kauin - lahin) * i / 79.0
		var a_lo := -INF
		var a_hi := INF
		var b_lo := -INF
		var b_hi := INF
		var kelpaa := true
		for j in sl.size():
			var z: float = sl[j] + d
			if z < 1.0:  # piste kameran takana tai kiinni linssissä
				kelpaa = false
				break
			a_lo = maxf(a_lo, xl[j] - th * z)
			a_hi = minf(a_hi, xl[j] + th * z)
			b_lo = maxf(b_lo, yl[j] - tv * z)
			b_hi = minf(b_hi, yl[j] + tv * z)
		if kelpaa and a_lo <= a_hi and b_lo <= b_hi:
			paras = d
			pa = (a_lo + a_hi) * 0.5
			pb = (b_lo + b_hi) * 0.5
			break
	_cam_fov = fov
	_cam_look = origo + oikea * pa + yla * pb
	_cam_eye = _cam_look - f * paras
	return paras


## Lentonäkymä: kaukaa sivulta takaviistosta niin, että heitin, maali ja radan laki mahtuvat kuvaan. Paikka lasketaan
## käsketystä pisteestä (ei yksittäisen kranaatin hajonnasta), ja katse kääntyy pehmeästi uusimman kranaatin mukana.
func _lentokamera() -> void:
	var fl: Array = _flying[0]  # ensimmäisenä lähtenyt
	var alku := _muzzle()
	var maali := _kasketty_paikka()
	var laki := lakikorkeus(alku.distance_to(maali), fl[7])
	var eteen := Vector3(maali.x - alku.x, 0, maali.z - alku.z).normalized()
	var keski := (alku + maali) * 0.5
	var suunta := eteen.cross(Vector3.UP) * cos(0.7) - eteen * sin(0.7) + Vector3.UP * 0.4
	var kohteet: Array = [alku, maali, keski + Vector3.UP * laki]
	if raskas and koord():
		kohteet.append_array([_komppania.keskikohta(2), _komppania.keskikohta(3)])
	_fit(suunta, keski + Vector3.UP * laki * 0.4, kohteet, 0.72, 48.0, true, 60.0, 9000.0 if kaukana else 4000.0)
	var n: Node3D = fl[0]
	var tavoite := _cam_look.lerp(n.global_position, 0.2)
	_lento_katse = tavoite if _lento_katse == Vector3.INF else _lento_katse.lerp(tavoite, 1.0 - exp(-4.0 * get_process_delta_time()))
	_cam.look_at_from_position(_cam_eye, _lento_katse)
	_ymparisto.fog_density = SUMU * (0.25 if kaukana else 0.12)  # korkealta ja kaukaa näkyy


## Lentonäkymään heittimen (koordinaattimenetelmässä kaikkien kolmen) ja maalin paikat sekä kranaatteihin niiden heittimen numero.
func _draw_lento(s: Vector2, k: float) -> void:
	var mitta := s / Vector2(_vp.size)
	var kerma := Color(1.0, 0.95, 0.8)
	var maali := _kasketty_paikka()
	if not _cam.is_position_behind(maali):
		var mq := _cam.unproject_position(maali) * mitta
		_view.draw_arc(mq, 9.0 * k, 0.0, TAU, 24, kerma, 2.0 * k, true)
		_lentoteksti(mq + Vector2(0, 28) * k, "MAALI", 15, kerma, k)
	var heittimet: Array = []  # [ruutukohta, teksti, väri]
	if raskas and koord():
		_draw_komppania(s, k, false)
	for nro: int in ([] if raskas and koord() else [1, OMA_RYHMA, 3] if koord() else [OMA_RYHMA]):
		var p: Vector3 = _muzzle() + MUUT_RYHMAT.get(nro, Vector3.ZERO)
		if not _cam.is_position_behind(p):
			heittimet.append([_cam.unproject_position(p) * mitta, "%d. HEITIN" % nro if koord() else "HEITIN",
				HEITINVARIT[nro] if koord() else kerma])
	heittimet.sort_custom(func(a: Array, b: Array) -> bool: return a[0].x < b[0].x)
	# Heittimet ovat 20 m:n välein eli kaukaa lähes päällekkäin: nimet rinnakkain niiden alla, viiva kuhunkin.
	var keski := Vector2.ZERO
	for h: Array in heittimet:
		keski += h[0] / heittimet.size()
	for i in heittimet.size():
		var h: Array = heittimet[i]
		_view.draw_arc(h[0], (6.0 if koord() else 9.0) * k, 0.0, TAU, 24, h[2], 2.0 * k, true)
		var at: Vector2 = h[0] + Vector2(0, 28) * k
		if koord():
			at = keski + Vector2((i - (heittimet.size() - 1) * 0.5) * 92.0, 56.0) * k
			_view.draw_line(h[0] + (at - h[0]).normalized() * 6.0 * k, at - Vector2(0, 15) * k, h[2], 1.5 * k, true)
		_lentoteksti(at, h[1], 15, h[2], k)
	if koord():
		for fl: Array in _flying:
			var p: Vector3 = (fl[0] as Node3D).global_position
			if not _cam.is_position_behind(p):
				_lentoteksti(_cam.unproject_position(p) * mitta + Vector2(16, -8) * k, str(fl[8]), 16, Komppania.vari(fl[8]) if raskas else HEITINVARIT[fl[8]], k)


## Komppanian yleiskuvaan heittimien numerot ja joukkueiden nimet; oma heitin on merkitty. Lentonäkymässä heittimet ovat
## kaukana lähes vierekkäin, joten siinä on vain joukkueiden nimet (numerot = false); numerot ovat kranaattien vieressä.
func _draw_komppania(s: Vector2, k: float, numerot := true) -> void:
	var mitta := s / Vector2(_vp.size)
	if not numerot:
		for j in [1, 2, 3]:
			var p: Vector3 = _komppania.keskikohta(j)
			if not _cam.is_position_behind(p):
				var q := _cam.unproject_position(p) * mitta
				_view.draw_arc(q, 8.0 * k, 0.0, TAU, 24, Komppania.VARIT[j - 1], 2.0 * k, true)
				_lentoteksti(q + Vector2([0, -78, 78][j - 1], 26 if j == 1 else 12) * k, "%d. JOUKKUE" % j, 15, Komppania.VARIT[j - 1], k)
		return
	# Lähtevän kranaatin vana suulta alkaen: kranaatti on kuvassa alle sekunnin, vana haipuu hetken päästä.
	for fl: Array in _flying:
		var ika: float = fl[3]
		if ika > LAHTO_KUVA:
			continue
		var pisteet := PackedVector2Array()
		var varit := PackedColorArray()
		for i in 15:
			var p := _ratapiste(fl, ika * i / 14.0 / float(fl[4]))
			if _cam.is_position_behind(p):
				break
			pisteet.append(_cam.unproject_position(p) * mitta)
			varit.append(Color(1.0, 0.97, 0.9, 0.75 * pow(i / 14.0, 0.7) * (1.0 - ika / LAHTO_KUVA)))
		if pisteet.size() > 1:
			var hehku := PackedColorArray()  # kuuma vana hehkuu alussa oranssina
			for c in varit:
				hehku.append(Color(1.0, 0.5, 0.12, c.a * 0.6 * maxf(0.0, 1.0 - ika / 0.9)))
			_view.draw_polyline_colors(pisteet, hehku, 9.0 * k, true)
			_view.draw_polyline_colors(pisteet, varit, 3.0 * k, true)
			if ika < 0.9:
				_view.draw_circle(pisteet[-1], 3.5 * k, Color(1.0, 0.85, 0.5, 1.0 - ika / 0.9), true, -1.0, true)
	for nro: int in _komppania.paikat:
		var p: Vector3 = _komppania.asema(nro) + Vector3(0, 1.0, 0)
		if nro in _vasta.tuhotut or _cam.is_position_behind(p):
			continue
		var q := _cam.unproject_position(p) * mitta
		var vari := Komppania.vari(nro)
		# Ammunnassa numerot ovat heittimien alla, jotta lieskat ja lähtevät kranaatit näkyvät.
		var alas := 1.0 if phase == "ammunta" else -1.0
		var n := q + Vector2(0, 46 if alas < 0.0 else 34) * k * alas
		_view.draw_line(q + Vector2(0, 6) * k * alas, n - Vector2(0, 14) * k * alas, vari, 2.0 * k, true)
		_view.draw_circle(n, 15.0 * k, Color(0.07, 0.08, 0.05, 0.85))
		_view.draw_arc(n, 15.0 * k, 0.0, TAU, 32, vari, (4.0 if nro == OMA_RYHMA else 2.0) * k, true)
		_lentoteksti(n + Vector2(0, 7) * k, str(nro), 20, vari, k)
		if nro % 3 == 2:
			_lentoteksti(q + Vector2(0, 34 if alas < 0.0 else 70) * k, "%d. JOUKKUE" % Komppania.joukkue(nro), 16, vari, k)
		if nro == OMA_RYHMA:
			_lentoteksti(n + (Vector2(0, -24) if alas < 0.0 else Vector2(38, 6)) * k, "SINÄ", 15, vari, k)


## Heitinryhmien tunnusvärit lentonäkymässä.
const HEITINVARIT := {1: Color(1.0, 0.72, 0.35), 2: Color(1.0, 0.95, 0.8), 3: Color(0.55, 0.85, 1.0)}


## Reunustettu teksti vaakasuunnassa keskitettynä kohtaan p.
func _lentoteksti(p: Vector2, teksti: String, koko: int, vari: Color, k: float) -> void:
	var font := ThemeDB.fallback_font
	var alku := p - Vector2(60 * k, 0)
	_view.draw_string_outline(font, alku, teksti, HORIZONTAL_ALIGNMENT_CENTER, 120 * k, int(koko * k), int(5 * k), Color.BLACK)
	_view.draw_string(font, alku, teksti, HORIZONTAL_ALIGNMENT_CENTER, 120 * k, int(koko * k), vari)


## Kamera suunnasta dir (katsepisteestä poispäin) etäisyydelle, jolla pts:n projisoitu korkeus tai leveys on frac ruudusta.
## contain: mitta keskipisteestä (kaikki pisteet kuvassa, vaikka ne eivät ole symmetrisesti katsepisteen ympärillä).
func _fit(dir: Vector3, look: Vector3, pts: Array, frac: float, fov: float, contain := false, lahin := 0.6, kauin := 15.35) -> void:
	var size := Vector2(_vp.size) if _vp.size.x > 10 else Vector2(1280, 720)
	_cam.fov = fov
	var best := lahin
	var best_err := INF
	var askel := (kauin - lahin) / 59.0
	for i in 60:
		var dist := lahin + i * askel
		var eye := look + dir.normalized() * dist
		_cam.look_at_from_position(eye, look)
		var lo := Vector2(INF, INF)
		var hi := -lo
		var behind := false
		for p: Vector3 in pts:
			if _cam.is_position_behind(p):
				behind = true
				break
			var q := _cam.unproject_position(p)
			lo = lo.min(q)
			hi = hi.max(q)
		if behind:
			continue
		var ext := maxf((hi.y - lo.y) / size.y, (hi.x - lo.x) / size.x)
		if contain:
			var c := size * 0.5
			ext = maxf(maxf(c.x - lo.x, hi.x - c.x) * 2.0 / size.x, maxf(c.y - lo.y, hi.y - c.y) * 2.0 / size.y)
		var err := absf(ext - frac)
		if err < best_err:
			best_err = err
			best = dist
	_cam_eye = look + dir.normalized() * best
	_cam_look = look
	_cam_fov = fov


## Suuntaajan kuva: ruuvit, suuntain ja suuntaajan kädet näkyvät. Kamerasuunta valitaan ehdokkaista (lähinnä perussuuntaa
## vasemmalta edestä), joissa suuntaajan kypärä ja hartiat (pallot pään ja rintakehän luiden ympärillä) eivät ole minkään
## kohdepisteen näkölinjalla; rajaus _fit:llä.
func suuntaaja_targets() -> Array:
	var ch: Node3D = _people.get("suuntaaja")
	var pts: Array = [_heitin.to_global(_heitin.get_meta("suuntaruuvi", Vector3.ZERO)),
		_heitin.to_global(_heitin.get_meta("tahtain", Vector3.ZERO))]
	if ch != null:
		for b in ["hand_l", "hand_r"]:
			pts.append(ch.to_global(ch.bone_position(b)))
	return pts


## Suuntaajan, apusuuntaajan ja lataajan pään ja hartioiden peittopallot [keskipiste, säde] (kamera ei saa katsoa kohteita niiden läpi).
func suuntaaja_blockers() -> Array:
	var pallot: Array = []
	for r: String in ["suuntaaja", "apusuuntaaja", "lataaja"]:
		var ch: Node3D = _people.get(r)
		if ch != null:
			pallot.append([ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.08, 0), 0.2])
			pallot.append([ch.to_global(ch.bone_position("spine_03")), 0.24])
	return pallot


## Peittääkö jokin pallo näkölinjan silmästä pisteeseen (pallon pinta alle säteen janasta).
static func line_blocked(eye: Vector3, pts: Array, blockers: Array) -> bool:
	for p: Vector3 in pts:
		for b: Array in blockers:
			var q := Geometry3D.get_closest_point_to_segment(b[0], eye, p)
			if q.distance_to(b[0]) < b[1] and q.distance_to(p) > 0.05:
				return true
	return false


func _fit_suuntaaja() -> void:
	var c := _heitin.to_global(_heitin.get_meta("tahtain", Vector3.ZERO))
	var look := c + Vector3(0.12, -0.08, 0.0)
	var frame := [c + Vector3(0, -0.3, 0), c + Vector3(0, 0.25, 0), c + Vector3(0.3, 0, 0), c + Vector3(-0.3, 0, 0)]
	var targets := suuntaaja_targets()
	var blockers := suuntaaja_blockers()
	var base := Vector3(-0.7, 0.55, -0.85)
	var best_cost := INF
	var best := base
	var peitossa := 0
	for yi in range(-14, 15, 2):
		for up in [0.55, 0.8, 1.1, 1.5, 2.0, 3.0]:
			var d := Vector3(base.x, 0, base.z).rotated(Vector3.UP, yi * 0.15)
			d.y = up
			_fit(d, look, frame, 0.45, 42.0)
			# Miehet ovat heittimen ympärillä, joten kaikkea ei aina näe: jokainen peittyvä kohde maksaa.
			var piilossa := targets.filter(func(p: Vector3) -> bool: return line_blocked(_cam_eye, [p], blockers)).size()
			var cost := absf(yi) * 0.15 + absf(up - base.y) + piilossa * 1.5
			if cost < best_cost:
				best_cost = cost
				peitossa = piilossa
				best = d
	_fit(best, look, frame, 0.45, 42.0)
	_diag("KRH suuntaajan kamera: suunta %s (kohteita peitossa %d/%d)" % [best.snapped(Vector3.ONE * 0.01), peitossa, targets.size()])


func _heitin_points() -> Array:
	var pts: Array = [_heitin.to_global(_nivel), _muzzle()]
	for f: Vector3 in _jalkapaikat:
		pts.append(_heitin.to_global(f))
	return pts


func _crew_points() -> Array:
	var pts: Array = _heitin_points()
	for r: String in ["suuntaaja", "apusuuntaaja", "lataaja", "ammusmies", "johtaja", "laskija", "valvoja"]:
		var p: Vector3 = _paikat[r][0]
		pts.append(p)
		pts.append(p + Vector3(0, 1.9, 0))
	return pts


## Maavalli kehältä: aloitusnäkymään koko asema.
func _rengas_points() -> Array:
	var pts: Array = []
	for i in 8:
		var a := TAU * i / 8.0
		pts.append(Vector3(cos(a), 0.0, sin(a)) * 3.4)
	return pts


## Suuntaajan oma näkymä: pelaaja katsoo suuntaimen läpi (FPS), kuva = kollimaattorin kamera koko ruudulla.
func _sight_view() -> bool:
	return role == "suuntaaja" and phase in ["suuntaus", "kasky"] and not _done


## Apusuuntaaja on suuntaimen edessä: läpi katsottaessa hän väistää näkölinjalta eli häntä ei piirretä.
var _apu_vaisti := false


func _vaista_nakolinja() -> void:
	if _sight_view() != _apu_vaisti:
		_apu_vaisti = not _apu_vaisti
		(_people["apusuuntaaja" if apu else "suuntaaja"] as Node3D).visible = not _apu_vaisti


## Kiikarin paikka: johtajan silmät tai koordinaattimenetelmässä tulenjohdon paikka.
func _kiikari_silma() -> Vector3:
	if not koord():
		return KIIKARI_EYE
	var tj := taso_sivu_matka(_tj)
	return ground_at(tj.x, tj.y) + Vector3(0, 5.0 if kaukana else 2.0, 0)  # raskaalla kumpareelta: korsut ja esteet näkyvät


## Kiikarin lukemat: etäisyys silmästä maaliin ja iskemään (m, 5 m:n tarkkuus; -1 = ei ristikon kohdalla; suorasuuntauksessa
## maalin etäisyys näkyy aina, koska korotaulukkoa luetaan sillä)
## ja sivukorjaus (piirua, + oikealle), joka siirtää ristikon kohdalla olevan iskemän maaliin. Näytöllä on vain mitattu:
## laser mittaa sen, kumpi on lähempänä ristikkoa, suorasuuntauksessa aina maalin.
func kiikari_lukemat() -> Dictionary:
	var silma := _kiikari_silma()
	var m := _maali_sr()
	var maaliin := ground_at(m.x, m.y) - silma
	var iskema := -1.0
	var lahin := MITTARI_KEILA
	for sr: Array in _series:
		if not sr[2]:  # vielä ilmassa
			continue
		var d: Vector3 = sr[0] - silma
		var ero := absf(_lateral_mils(d, maaliin) - _kiikari_sivu)
		if ero <= lahin:
			lahin = ero
			iskema = Vector2(d.x, d.z).length()
	var maali := snappedf(Vector2(maaliin.x, maaliin.z).length(), 5.0) if not koord() or absf(_kiikari_sivu) <= MITTARI_KEILA else -1.0
	iskema = snappedf(iskema, 5.0) if iskema >= 0.0 else -1.0
	return {"maali": maali, "iskema": iskema, "sivu": -roundf(_kiikari_sivu),
		"mitattu": iskema if koord() and iskema >= 0.0 and lahin < absf(_kiikari_sivu) else maali}


## Oikeat ampuma-arvot maaliin tuuli huomioiden (sivu, koro) tai Vector2.ZERO, jos panos p ei sovi etäisyydelle.
func oikeat_arvot(p: int) -> Vector2:
	var m := _tahtays_sr()
	var eteen := _dir(m.x)
	var oik := Vector3(-eteen.z, 0, eteen.x)
	var r: float = m.y - _tuuli.dot(eteen) * TUULI_AJO - _ilma_siirto(m.y)
	if r > range_of(E_MAX, p) or r < range_of(E_MIN, p):
		return Vector2.ZERO
	return Vector2(roundf(m.x - _tuuli.dot(oik) * TUULI_AJO / m.y / MIL - (0.0 if koord() else _suunnastus)), roundf(e_for(r, p)))


## Vihje oikeasta korjauksesta: muutos viimeksi ammuttuihin arvoihin ja uudet arvot.
func vihje_teksti() -> String:
	if _shots == 0:
		return "VIHJE: ammu ensin, korjaa iskemästä"
	if kranaatteja_jaljella() == 0:
		return "VIHJE: kranaatit on ammuttu"
	var p := _mittari_panos if laskija else val_p
	var a := oikeat_arvot(p)
	if a == Vector2.ZERO:
		return "VIHJE: panos %d ei sovi, käytä panosta %d" % [p, _panos_matkalle(_tahtays_sr().y)]
	if ordered_ps != _ps:
		return "VIHJE: perussuunta %d, sivu %s, koro %d" % [_ps + 1, suunta_text(a.x), int(a.y)]
	return "VIHJE: sivu %+d (%s)   koro %+d (%d)" % [int(a.x - roundf(ordered_s)), suunta_text(a.x), int(a.y - roundf(ordered_e)), int(a.y)]


func _update_cam(delta: float) -> void:
	var suuntaimelta := _sight_view() and not apu
	if suuntaimelta:
		(_parts["suuntain"] as Node3D).visible = true
	elif _asema == null or not _asema.kaynnissa():
		(_parts["suuntain"] as Node3D).visible = _suuntain_naytetty
	if _sight_view():
		if apu:  # apusuuntaaja katsoo heitintä ja kampiaan
			_cam.near = 0.05
			_cam.fov = APU_FOV
			_cam.look_at_from_position(_heitin.to_global(_apu_silma), _heitin.to_global(_apu_katse))
			return
		# Katse heittimen takaa suuntaimen yli. Tähdätessä katse kääntyy kollimaattorin mukana: viiva pysyy laatikon keskellä
		# ja maasto liukuu sen yllä, joten koko matka oikeaan kohtaan on näkyvissä ja puolivälin voi arvioida.
		_cam.near = 0.05
		var ikkuna := _ikkunan_kohta(Vector3.ZERO)
		var tahtaa := phase == "suuntaus" and _lay_step > 0
		if tahtaa and _lay_step == 1 and not _tahdattiin:
			_lahto_s = tube_s
		_tahdattiin = tahtaa and _lay_step == 1
		_silma_w = move_toward(_silma_w, 1.0 if tahtaa else 0.0, delta / 0.5)
		var w := smoothstep(0.0, 1.0, _silma_w)
		var kohti := _tahtayskohde() - ikkuna
		var laattaan := atan2(-kohti.x, -kohti.z)
		var yaw := laattaan
		var silma := ikkuna
		for i in 4:  # silmä on viivan suunnan takana, ja suunta riippuu silmän paikasta
			silma = ikkuna - _yaw_dir(yaw) * 0.85
			yaw = lerp_angle(laattaan, _viivan_yaw(silma, tube_s), w)
		_cam.fov = 34.0
		_cam.global_transform = Transform3D(Basis.from_euler(Vector3(-0.115, yaw - lerpf(0.14, 0.07, w), 0.0)), silma + Vector3(0, 0.03, 0))
		return
	_cam.near = 0.05
	if _sormimitta != null and not (_kiikari_hold and sormitila()):
		_sormimitta.piilota()
	if _esilammitys > 0:  # sävyttimien käännös latauksessa: yleiskuva koko alueesta (ks. _esilammita)
		_esilammitys -= 1
		_cam.fov = 70.0
		_cam.look_at_from_position(Vector3(0, 60, 120), ground_at(BASE_S, 450.0))
		return
	(_parts["laatta"] as Node3D).visible = not _kiikari_hold  # kiinnityspiste edessä ei peitä kiikarin kuvaa
	if _kiikari_hold:
		_cam.fov = 6.0 if sulku() else 9.0 if koord() else 2.2 if kaukana else 4.5
		var silma := _kiikari_silma()
		var m := _maali_sr()
		var katse := ground_at(m.x, m.y) + Vector3(0, 1.5, 0) - silma
		_cam.look_at_from_position(silma, silma + katse.rotated(Vector3.UP, -_kiikari_sivu * MIL))
		if sormitila():
			_cam.fov = Sormimitta.FOV
			if _sormimitta == null:
				_sormimitta = Sormimitta.new(_look("johtaja"), _tee_kiikari())
				_stage.add_child(_sormimitta)
			_sormimitta.nayta(_mittatapa, _cam.global_transform, delta)
		return
	if _cam_mode == "lento" and not _flying.is_empty():
		_lentokamera()
		return
	_ymparisto.fog_density = SUMU * (0.25 if _cam_mode == "komppania" else 1.0)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * (0.5 if _cam_mode == "komppania" else 0.06 if _cam_mode == "lataus" else 0.03)
	_cam.fov = _cam_fov
	_cam.look_at_from_position(_cam_eye + jolt, _cam_look)


# --- Ruutu ----------------------------------------------------------------------------------------------------

func _takaisin_ohje(minne := "takaisin") -> String:
	return "%s %s   " % [Settings.cap("takaisin"), minne] if voi_palata() else ""


func _update_hint() -> void:
	var quit := "Esc tauko" if esc_tauko else "Esc lopeta"
	var t := ""
	match phase:
		"taso":
			t = "%s valitse   %s vahvista vaikeustaso   %s" % [Settings.pair("left", "right"), Settings.cap("interact"), quit]
		"menetelma":
			t = "%s valitse   %s vahvista menetelmä   %s takaisin   %s" % [Settings.pair("left", "right"), Settings.cap("interact"), Settings.cap("takaisin"), quit]
		"rooli":
			t = "%s valitse   %s vahvista rooli   %s takaisin   %s" % [Settings.pair("left", "right"), Settings.cap("interact"), Settings.cap("takaisin"), quit]
		"suunnittelu":
			t = "←→↑↓ siirrä   %s nopea   %s %s   %s takaisin   %s" % [Settings.cap("sprint"), Settings.cap("interact"),
				"seuraava" if _suunnittelu.valittu == 2 else "valmis", Settings.cap("takaisin"), quit]
		"pystytys":
			t = "%s %s   %s%s" % [Settings.cap("interact"), "ohita", _takaisin_ohje("roolin valintaan"), quit]
		"havainto_info":
			t = "%s komentoon   %s%s" % [Settings.cap("interact"), _takaisin_ohje("roolin valintaan"), quit]
		"kasky", "havainto", "ammunta":
			if _tm.odottaa() and not _kiikari_hold:
				t = "%s käsimerkki%s   %s %s   %s" % [Settings.cap("interact"), "" if vaikea() else ": " + _tm.odotettu.to_upper(),
					Settings.cap("jump"), "TJ" if koord() else "kiikari", quit]
			elif lento_ohitettavissa() and not _kiikari_hold:
				t = "%s pohjassa: ohita   %s" % [Settings.cap("interact"), quit]
			elif role == "johtaja":
				if _kiikari_hold:
					t = "%s käännä   %s nopea   %s%s%s" % [Settings.pair("left", "right"), Settings.cap("sprint"),
						"" if koord() else Settings.cap("fingers") + " %s   " % Sormimitta.TAVAT[seuraava_mittatapa()].nimi,
						Settings.cap("hint") + " vihje   " if vaikea() else "", quit]
				else:
					t = _takaisin_ohje() if kirja_auki() else "%s %s   %s" % [Settings.cap("jump"), "TJ" if koord() else "kiikari", quit]
			else:
				t = quit if apu or _pending.is_empty() else "%s jatka   %s" % [Settings.cap("interact"), quit]
		"suuntaus":
			t = "↑↓ korkokampi  ←→ sivukampi   %s nopea   %s on–on   %s" if apu else ["←→ sivu  ↑↓ koro   %s nopea   %s seuraava   %s", "←→ suuntakampi   %s nopea   %s onko?   %s", "apusuuntaaja tasaa   %s"][_lay_step]
			t = t % ([quit] if _lay_step == 2 and not apu else [Settings.cap("sprint"), Settings.cap("interact"), _takaisin_ohje() + quit])
		"cutscene":
			t = "%s pohjassa: ohita   %s" % [Settings.cap("interact"), quit]
		"vasta":
			t = quit
		"tulos", "rike":
			t = "%s pohjassa: %s" % [Settings.cap("interact"), "uusi harjoitus" if alone else "takaisin heitinpaikalle"]
	_keys.set_text("" if kosketus else t)  # puhelimella napit riittävät, näppäinohjeita ei näytetä


func _size() -> Vector2:
	return _view.size if _view.size.x > 10.0 else Vector2(1280, 720)


func _draw_ui() -> void:
	var s := _size()
	var k := s.y / 720.0
	if _kiikari_hold:
		_draw_binoculars(s, k)
	elif _cam_mode == "lento" and not _flying.is_empty():
		_draw_lento(s, k)
	elif _cam_mode == "komppania":
		_draw_komppania(s, k)
	_bubble_rects.clear()
	if _note_t > 0.0 and _note != "":
		var nr := _kerronta_rect(s, k)
		_bubble_rects.append(Rect2(nr.position.x, 0, nr.size.x, nr.end.y))
	if role != "" and phase in ["havainto_info", "kasky", "ammunta", "havainto", "suuntaus"]:
		_bubble_rects.append(Rect2(0, 0, 270.0 * k, (_status_ala + 4.0) * k))  # tilanneruutu
	if phase == "taso":
		_draw_tasot(s, k)
	if phase == "menetelma":
		_draw_menetelmat(s, k)
	if phase == "rooli":
		_draw_roles(s, k)
	if phase == "suunnittelu":
		_suunnittelu.piirra(_view, s, k)
	if role != "" and phase in ["havainto_info", "kasky", "ammunta", "havainto", "suuntaus"]:
		_draw_status(s, k)
		if _sight_view():
			_draw_sight(s, k)  # kuplat piirretään vasta tämän päälle
			_bubble_rects.append(_suuntaimen_ala(s))
	if (kirja_auki() or kirjanappi_kaytossa()) and not kosketus:
		_bubble_rects.append(_kirjanappi_rect(k))
	if kosketus:  # taukonappi (kosketus.gd) on samassa reunassa kuin kuplat
		_bubble_rects.append(Rect2(18 * k, maxf(142.0, _status_ala + 6.0) * k, 64 * k, 64 * k))
	if _kello_nakymassa():
		var kc := Vector2(90 * k, (_status_ala + 90.0) * k) if kosketus else Vector2(s.x - 90 * k, 92 * k)
		if kosketus and role == "johtaja":
			kc = _laskijan_kellon_paikka(s, k)
		_draw_sekuntikello(kc, 54 * k, k)
		_bubble_rects.append(Rect2(kc - Vector2(78, 72) * k, Vector2(156, 184) * k))
	for b in _bubbles:  # suuntaimen kuvan päälle, mutta ei sen laatikoiden
		_draw_bubble(b[0], b[1], s, k)
	if _note_t > 0.0 and _note != "":
		_draw_kerronta(s, k)
	if _obs_sarja != "" and phase in ["havainto", "kasky", "ammunta"] and _kiikari_hold and not (vaikea() and koord()):  # koord.menetelmässä TJ ilmoittaa itse
		_draw_havainto(s, k)
	_taso_leike.visible = kirja_auki() and laskija
	if kirja_auki():
		if laskija:
			_draw_taso(s, k)
			if _saa_nakyvissa():
				if not kosketus:
					_draw_kirjanappi(k)  # kapealla ruudulla sääsanoman taakse
				_draw_saa(s, k)
				if _saa_ohje:
					_draw_saa_ohje(s, k)
		else:
			_draw_kirja(s, k)
	if kirjanappi_kaytossa():
		if _kirja_nakyvissa:
			_taso_leike.visible = false  # tason sisältö on oma pintansa ja peittäisi pöytäkirjan
			_draw_kirja(s, k, true)
		if not kosketus and not _saa_nakyvissa():  # puhelimella KIRJA-nappi (kosketus.gd)
			_draw_kirjanappi(k)
	if phase == "cutscene":
		_draw_cutscene(s, k)
	if phase == "vasta":
		var otsikko := Vector2(0, s.y - 70.0 * k)
		_view.draw_string_outline(ThemeDB.fallback_font, otsikko, "VASTATULI", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(30 * k), int(5 * k), Color.BLACK)
		_view.draw_string(ThemeDB.fallback_font, otsikko, "VASTATULI", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(30 * k), Color(1.0, 0.45, 0.25))
	if phase == "rike":
		_draw_rike(s, k)
	if phase == "tulos":
		_draw_result(s, k)


## Heittimenjohtajan ampumanäkymässä ja suorasuuntauksen suuntaajalla sekuntikello on oikeassa yläkulmassa.
func _kello_nakymassa() -> bool:
	if not phase in ["kasky", "suuntaus", "ammunta"] or kirja_auki() or _kirja_nakyvissa or _kiikari_hold or _cam_mode == "lento":
		return false
	return _tm.hj() or role == "suuntaaja" and not koord()


## Mittaväline, johon F vaihtaa seuraavaksi.
func seuraava_mittatapa() -> int:
	return (_mittatapa + 1) % Sormimitta.TAVAT.size()


## Mittaako johtaja sormilla kiikarin sijaan. Tulenjohdon näkymässä (koordinaattimenetelmä) sitä ei ole.
func sormitila() -> bool:
	return _mittatapa > 0 and not koord()


## Tähystyksen tulos tilanneruudun alle: pelkkä havainto (_tahysta), korjauksen laskee johtaja itse pöytäkirjaan. Jää
## näkyviin koko komennon ajaksi, jotta johtaja ehtii laskea uudet ampuma-arvot.
func _draw_havainto(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var leveys := minf(400.0 * k, s.x * 0.34)
	var havainto := _wrap_lines(_obs_sarja, leveys - 32 * k, int(17 * k))
	var rivit := havainto + (_wrap_lines(_obs_korjaus, leveys - 32 * k, int(20 * k)) if _obs_korjaus != "" else [])
	var korkeus := (34 + rivit.size() * 24) * k
	var ylos := maxf(142.0, _status_ala + 6.0) + 72.0 if kosketus else 146.0  # puhelimella tauon ja muiden nappien alle
	var r := Rect2(14 * k, ylos * k, leveys, korkeus)  # tilanneruudun (270 x 130) alapuolella, ei näppäinohjeen alla
	MG.kentta(_view, r, k)
	_view.draw_string(font, r.position + Vector2(16 * k, 20 * k), "TÄHYSTYS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.8, 0.78, 0.6))
	var y := 42.0
	for i in rivit.size():
		var ekat: bool = i < havainto.size()
		_view.draw_string(font, r.position + Vector2(16 * k, y * k), rivit[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			int((17 if ekat else 20) * k), Color(0.95, 0.94, 0.88) if ekat else Color(1.0, 0.88, 0.45))
		y += 24.0


## Cutscenen otsikko ja laukauslaskuri ylhäällä, tilasto alhaalla (näppäinohjeen yläpuolella), ei hahmojen päällä keskellä.
func _draw_cutscene(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var t: Dictionary = TARGETS[target_i]
	var kuvaus := "este etenevän vihollisryhmän eteen" if sulku() else String(t.desc).replace("KIIREELLINEN: ", "")
	var head := "MAALI %d/3: %s" % [target_i + 1, kuvaus.to_upper()]
	var r := Rect2(s.x * 0.5 - 380 * k, 14 * k, 760 * k, 62 * k)
	MG.kentta(_view, r, k)
	_view.draw_string(font, r.position + Vector2(0, 28 * k), head, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(19 * k), Color(1.0, 0.88, 0.5))
	_view.draw_string(font, r.position + Vector2(0, 52 * k), "Laukaus %d / %d   ·   kaatuneita %d / %d" % [_cut_shown, _series.size(),
		fallen_count(target_i), _jokot[target_i].size()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(17 * k), Color(0.95, 0.94, 0.88))
	if koord():  # heitinryhmän numero iskemän kohdalla
		for i in (mini(_cut_shown, 3) if isku() else _cut_shown):  # iskun tiheät numerot peittäisivät kaiken
			var at: Vector3 = _series[i][0]
			if _cam.is_position_behind(at):
				continue
			var p := _cam.unproject_position(at) * (s / Vector2(_vp.size))
			var nro := ("%d" if raskas else "%d. ryhmä") % int(_series[i][4])
			_view.draw_string_outline(font, p + Vector2(-60 * k, 20 * k), nro, HORIZONTAL_ALIGNMENT_CENTER, 120 * k, int(15 * k), 5, Color.BLACK)
			_view.draw_string(font, p + Vector2(-60 * k, 20 * k), nro, HORIZONTAL_ALIGNMENT_CENTER, 120 * k, int(15 * k), Color(1.0, 0.88, 0.5))
	if _cut_stats != "" and not vaikea():  # vaikealla iskemät näytetään, mutta mitattuja lukuja ei
		var lines := _wrap_lines(_cut_stats, 820 * k, int(18 * k))
		var br := Rect2(s.x * 0.5 - 430 * k, s.y - (70 + lines.size() * 24) * k, 860 * k, (lines.size() * 24 + 20) * k)
		MG.kentta(_view, br, k)
		for i in lines.size():
			_view.draw_string(font, br.position + Vector2(20 * k, (28 + i * 24) * k), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.97, 0.95, 0.88))


const KERRONTA_KOKO := 19


## Kerrontalaatikko: leveällä ruudulla keskellä, kapealla tilanneruudun oikealta puolelta reunaan (tai kelloon) asti ja
## pystyruudulla tilanneruudun alla. Pitkä teksti vieritetään, ettei laatikko peitä näkymää.
func _kerronta_rect(s: Vector2, k: float) -> Rect2:
	var kello := _kello_nakymassa() and not kosketus
	var oikea := 280.0 if s.x >= 1120.0 * k else 190.0 if kello else 14.0
	var r := Rect2(280.0 * k, 14.0 * k, s.x - (280.0 + oikea) * k, 0.0)
	if r.size.x < 300.0 * k:  # tauko- tai kirjanappi jää tilanneruudun ja laatikon väliin
		r = Rect2(14.0 * k, (maxf(150.0, _status_ala + 6.0) + (84.0 if kosketus else 42.0)) * k, s.x - 28.0 * k, 0.0)
	var rivit := mini(_wrap_lines(_note, r.size.x - 40.0 * k, int(KERRONTA_KOKO * k)).size(), _kerronnan_enimmaisrivit())
	r.size.y = (rivit * KERRONTA_KOKO * 1.3 + 22.0) * k
	return r


func _kerronnan_enimmaisrivit() -> int:
	return 9  # noin kolmannes ruudun korkeudesta


## Vieritys rivien verran (+ alas).
func vierita_kerrontaa(rivia: int) -> void:
	var s := _size()
	var k := s.y / 720.0
	var kaikki := _wrap_lines(_note, _kerronta_rect(s, k).size.x - 40.0 * k, int(KERRONTA_KOKO * k)).size()
	_note_rivi = clampi(_note_rivi + rivia, 0, maxi(0, kaikki - _kerronnan_enimmaisrivit()))


## Hiiren rulla, kosketuslevyn vieritys tai sormella veto kerrontalaatikon päällä.
func _vierita_syotteella(ev: InputEvent) -> bool:
	if _note_t <= 0.0 or _note == "" or not (ev is InputEventMouse or ev is InputEventPanGesture):
		return false
	var s := _size()
	var k := s.y / 720.0
	if not _kerronta_rect(s, k).has_point(ev.position):
		return false
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		vierita_kerrontaa(1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return true
	if ev is InputEventPanGesture:
		_note_veto += ev.delta.y
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_note_veto -= ev.relative.y / (KERRONTA_KOKO * 1.3 * k)
	else:
		return false
	var rivia := int(_note_veto)
	_note_veto -= rivia
	vierita_kerrontaa(rivia)
	return true


func _draw_kerronta(s: Vector2, k: float) -> void:
	var r := _kerronta_rect(s, k)
	var koko := int(KERRONTA_KOKO * k)
	var rivit := _wrap_lines(_note, r.size.x - 40.0 * k, koko)
	var n := _kerronnan_enimmaisrivit()
	_note_rivi = clampi(_note_rivi, 0, maxi(0, rivit.size() - n))  # ikkunan koko voi muuttua
	MG.kentta(_view, r, k)
	for i in mini(n, rivit.size()):
		_view.draw_string(ThemeDB.fallback_font, r.position + Vector2(16.0, 14.0 + KERRONTA_KOKO * (1.0 + i * 1.3)) * k, rivit[_note_rivi + i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, koko, Color(0.97, 0.95, 0.88))
	if rivit.size() > n:  # vierityspalkki
		var ura := Rect2(r.end.x - 14.0 * k, r.position.y + 14.0 * k, 5.0 * k, r.size.y - 28.0 * k)
		_view.draw_rect(ura, Color(0.42, 0.46, 0.33, 0.5))
		_view.draw_rect(Rect2(ura.position + Vector2(0, ura.size.y * _note_rivi / rivit.size()), Vector2(ura.size.x, ura.size.y * n / rivit.size())),
			Color(1.0, 0.85, 0.35))


func _wrap_lines(text: String, w: float, size: int) -> Array:
	var font := ThemeDB.fallback_font
	var out: Array = []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t := word if line == "" else line + " " + word
			if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
				out.append(line)
				line = word
			else:
				line = t
		out.append(line)
	return out


## Puhekupla puhujan pään yläpuolella. Ruudun ulkopuolinen puhuja: kupla yläreunaan.
func _draw_bubble(r: String, text: String, s: Vector2, k: float) -> void:
	var ch: Node3D = _people.get(r)
	if ch == null and r != "ryhmat" or phase == "cutscene" or iskua_katsotaan() or ((_kiikari_hold or _cam_mode in ["lento", "komppania"]) and not phase in ["rike", "tulos"]):
		return
	var head := Vector3.ZERO if ch == null else ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.3, 0)
	var tip := Vector2(s.x * (0.7 if ch == null else 0.5), s.y * 0.3)
	var on := ch != null and not _cam.is_position_behind(head)
	if on:
		tip = _cam.unproject_position(head) * (s / Vector2(_vp.size))
	if not on or not Rect2(Vector2.ZERO, s).has_point(tip):  # puhuja kuvan ulkopuolella: kupla yläreunaan, ei valintojen päälle
		tip.y = 30 * k
	tip = tip.clamp(Vector2(30, 30) * k, s - Vector2(30, 120) * k)
	var font := ThemeDB.fallback_font
	var fs := int(18 * k)
	var lines := _wrap_lines(text, 300 * k, fs)
	var w := 0.0
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var who := _speaker(r)
	var who_w := font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k)).x
	var kulmat: int = KULMAT.get(r, 0)
	w = maxf(w, who_w + (20 * k if kulmat != 0 else 0.0))
	var bw := w + 28 * k
	var bh := lines.size() * fs * 1.3 + 30 * k
	var rr := Rect2(tip.x - bw * 0.5, tip.y - bh - 10 * k, bw, bh)
	var right_edge := s.x
	tip.x = minf(tip.x, right_edge - 20 * k)
	rr.position.x = clampf(rr.position.x, 8 * k, right_edge - bw - 8 * k)
	if rr.position.y < 8 * k:
		rr.position.y = tip.y + 10 * k
	# Ei toisen kuplan eikä ruutulaatikon päälle: ehdokkaat (oma paikka, kunkin varatun yläpuolelle, alle, vasemmalle ja
	# oikealle) ja niistä lähin, joka ei osu mihinkään varattuun ja mahtuu ruutuun (yksi siirto saattoi viedä kolmannen päälle).
	var area := Rect2(8 * k, 8 * k, right_edge - 16 * k, s.y - 60 * k)
	var cands: Array = [rr.position]
	for other: Rect2 in _bubble_rects:
		cands.append(Vector2(rr.position.x, other.position.y - rr.size.y - 10 * k))
		cands.append(Vector2(rr.position.x, other.end.y + 10 * k))
		cands.append(Vector2(other.position.x - rr.size.x - 10 * k, rr.position.y))
		cands.append(Vector2(other.end.x + 10 * k, rr.position.y))
	var best_d := INF
	var best_p: Vector2 = rr.position
	for cp: Vector2 in cands:
		var cr := Rect2(cp, rr.size)
		if not area.encloses(cr):
			continue
		var free := true
		for other: Rect2 in _bubble_rects:
			if cr.grow(4 * k).intersects(other):
				free = false
				break
		if free and cp.distance_to(rr.position) < best_d:
			best_d = cp.distance_to(rr.position)
			best_p = cp
	rr.position = best_p
	_bubble_rects.append(rr)
	var ink := Color(0.12, 0.1, 0.08)
	MG.box(_view, rr, Color.WHITE, int(12 * k), int(3 * k), ink, 2)
	_view.draw_string(font, rr.position + Vector2(12 * k, 17 * k), who, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.45, 0.32, 0.12))
	if kulmat != 0:
		_draw_arvomerkki(Rect2(rr.position + Vector2(17 * k + who_w, 5 * k), Vector2(15, 15) * k), kulmat)
	for i in lines.size():
		_view.draw_string(font, rr.position + Vector2(14 * k, 20 * k + (i + 1) * fs * 1.25), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


var _bubble_rects: Array = []


## Maastopuvun arvomerkki oliivinvihreällä laatalla: keltaiset ylöspäin osoittavat kulmat tai ruusuke.
func _draw_arvomerkki(r: Rect2, kulmat: int) -> void:
	_view.draw_rect(r, Color(0.24, 0.26, 0.13))
	var u := r.size.x / 15.0
	if kulmat == RUUSUKE:
		var keski := r.get_center()
		for i in 8:
			_view.draw_circle(keski + Vector2.from_angle(TAU * i / 8.0) * 4.0 * u, 1.9 * u, Color(1.0, 0.8, 0.18), true, -1.0, true)
		_view.draw_circle(keski, 3.4 * u, Color(1.0, 0.8, 0.18), true, -1.0, true)
		_view.draw_arc(keski, 2.4 * u, 0.0, TAU, 16, Color(0.4, 0.28, 0.05), 0.8 * u, true)
		return
	for i in kulmat:
		var y := r.position.y + r.size.y * 0.5 + (i - (kulmat - 1) * 0.5) * 5.0 * u
		var vasen := r.position.x + 2.0 * u
		var oikea := r.end.x - 2.0 * u
		var keski := r.position.x + r.size.x * 0.5
		_view.draw_polyline(PackedVector2Array([Vector2(vasen, y + 1.5 * u), Vector2(keski, y - 1.5 * u), Vector2(oikea, y + 1.5 * u)]),
			Color(1.0, 0.8, 0.18), 2.6 * u, true)


func _speaker(r: String) -> String:
	if r == _oma():
		return "Sinä"
	if r == "ryhmat" and raskas:
		return "Komppania"
	return NPC_NAMES.get(r, r)


## Valintakortit (vaikeustaso, menetelmä, rooli): kenttäkyltin tyyliset laatikot — suorat kulmat, oliivinvihreä
## pohja, tumma otsikkopalkki ja kulmamerkit. Valittu kortti on kirkkaasti kehystetty ja merkitty kulmahaoin;
## numeroita ei näytetä, koska valinta tehdään ←/→ ja Enterillä tai napauttamalla korttia.
func _kortti_rect(s: Vector2, k: float, i: int, n: int) -> Rect2:
	var w := minf(440 * k, (s.x - 20 * k) / n - 20 * k)  # kolme korttia mahtuu rinnakkain kapeampina
	var y := s.y - (390.0 if kosketus else 260.0) * k  # puhelimella nuoliristin ja Enterin yläpuolella
	return Rect2(s.x * 0.5 + (i - (n - 1) * 0.5) * (w + 20 * k) - w * 0.5, y, w, 126 * k)


func _draw_kortti(rect: Rect2, k: float, otsikko: String, kuvaus: String, valittu: bool) -> void:
	var font := ThemeDB.fallback_font
	var kehys := Color(1.0, 0.85, 0.35) if valittu else Color(0.42, 0.46, 0.33)
	MG.box(_view, rect, Color(0.13, 0.16, 0.11, 0.94) if valittu else Color(0.07, 0.09, 0.07, 0.86), 0, int(5 * k), kehys, 3 if valittu else 2)
	var palkki := Rect2(rect.position + Vector2(3, 3) * k, Vector2(rect.size.x - 6 * k, 32 * k))
	MG.box(_view, palkki, Color(0.26, 0.31, 0.19) if valittu else Color(0.14, 0.17, 0.12), 0)
	_view.draw_string(font, palkki.position + Vector2(12 * k, 23 * k), otsikko.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		_mahtuva(otsikko.to_upper(), int(21 * k), palkki.size.x - 24 * k), Color(1.0, 0.9, 0.55) if valittu else Color(0.78, 0.8, 0.68))
	var rivit := _wrap_lines(kuvaus, rect.size.x - 28 * k, int(16 * k))
	for j in mini(rivit.size(), 4):
		_view.draw_string(font, rect.position + Vector2(14 * k, (58 + j * 20) * k), String(rivit[j]), HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(16 * k), Color(0.93, 0.92, 0.86) if valittu else Color(0.72, 0.74, 0.66))
	# Kulmamerkit kehyksen sisään, kuten kenttäkyltin kiinnikkeet; valitussa kortissa kirkkaat.
	var d := 16 * k
	for kulma: Array in [[rect.position, Vector2(1, 1)], [Vector2(rect.end.x, rect.position.y), Vector2(-1, 1)],
			[Vector2(rect.position.x, rect.end.y), Vector2(1, -1)], [rect.end, Vector2(-1, -1)]]:
		var p: Vector2 = kulma[0] + (kulma[1] as Vector2) * 7 * k
		var v: Vector2 = kulma[1]
		_view.draw_line(p, p + Vector2(v.x * d, 0), kehys, 2.0)
		_view.draw_line(p, p + Vector2(0, v.y * d), kehys, 2.0)


func _draw_kortit(s: Vector2, k: float, nimet: Array, kuvaukset: Array) -> void:
	for i in nimet.size():
		_draw_kortti(_kortti_rect(s, k, i, nimet.size()), k, String(nimet[i]), String(kuvaukset[i]), _sel == i)


func _draw_tasot(s: Vector2, k: float) -> void:
	_draw_kortit(s, k, ["Tutustuminen", "Vaikea kevyt", "Vaikea raskas"],
		["Harjoituksen kulku opastettuna: pöytäkirjassa korjaukset metreinä, iskemät näytetään sarjan jälkeen ja suuntauksesta näkyy tarkkuus.",
		"Kuten oikeasti: ei metrisiä korjauksia eikä tarkkuuslukemaa, iskemät vain kiikarista, suuntaus ja tasaus toistetaan.",
		"Sama ilman helpotuksia 120 mm:n heittimellä: kuorma-auto tuo sen perässään ja ryhmä ajaa sen asemaan."])


func _draw_menetelmat(s: Vector2, k: float) -> void:
	_draw_kortit(s, k, ["Suorasuuntaus", "Koordinaattimenetelmä"],
		["Johtaja tähystää itse kiikarilla ja korjaa tulta. Roolit: johtaja, suuntaaja ja apusuuntaaja.",
		"Tulenjohto ilmoittaa maalin, laskija laskee arvot tasolla, ja niillä %s." % ("ampuu koko komppania, yhdeksän heitintä" if raskas else "ampuu kolme heitinryhmää: oma ja kaksi tietokoneen ohjaamaa")])


func _draw_roles(s: Vector2, k: float) -> void:
	var kuvaus := {"johtaja": "Laskijan arvot pöytäkirjaan, komento ryhmälle ja merkit HUOMIO, TULTA ajallaan." if koord() else
			"Tulikomennot pöytäkirjasta, havainnot kiikarilla, haarukointi ja merkit HUOMIO, TULTA.",
		"suuntaaja": "Suuntaimen sivu ja koro, suuntakammella tähtäys ja VALMIS ajallaan.",
		"apusuuntaaja": "Korko- ja sivukammella kuplat keskelle, näkymä kohdealueelle. Asemaan: vastin ja tuen vastaanotto.",
		"laskija": "Tähystyksen koordinaatit tasolle, mittari neulaan ja ampuma-arvot mittarilta."}
	for i in _roolit().size():
		var r: String = _roolit()[i]
		var rect := _kortti_rect(s, k, i, _roolit().size())
		_draw_kortti(rect, k, _role_name(r), String(kuvaus[r]), _sel == i)


func _draw_status(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(14 * k, 14 * k, 250 * k, 0)
	var t: Dictionary = TARGETS[mini(target_i, TARGETS.size() - 1)]
	var rows := ["MAALI %d/3: %s" % [mini(target_i + 1, 3), String(t.id).to_upper()], "Laukauksia: %d   Aika: %d s" % [_shots, int(_tt)],
		"Pisteet nyt: %d" % int(score())]
	if not _saa.is_empty():
		rows.insert(2, "Tuuli: ks. sääsanoma")
	if _tm.hj() and koord():
		rows.append("Kello %s" % Tulimuodot.kellonaika(_tm.kello))
		rows.append(("AMPUKAA, tuloaika %s" % Tulimuodot.kellonaika(_tm.tuloaika)) if _tm.muoto == "tuloaika" and not _tm.arvot.is_empty()
			else "Komento-osa: %s" % ("TULO, AM" if _tm.muoto == "tuloaika" else "LATAA" if _tm.sanotaan_lataa() else "AMPUKAA"))
	if koord():
		var naapurit := [1, 3].filter(func(n: int) -> bool: return not n in _vasta.tuhotut)
		if not raskas:
			rows.append("Ryhmät 1 ja 3: %s" % ryhmien_tila())
		elif not naapurit.is_empty():
			var tila := ryhmien_tila()
			if naapurit.size() == 2:
				rows.append("Heittimet 1 ja 3: %s" % tila)
			else:  # toinen menetetty vastatulessa: verbi yksikössä
				rows.append("Heitin %d: %s" % [naapurit[0], {"ampuvat": "ampuu", "suuntaavat": "suuntaa", "odottavat": "odottaa"}.get(tila, tila)])
		if raskas:  # joukkueiden omat ampuma-arvot, kun komento on annettu
			for j in [2, 3]:
				var a := heittimen_arvot(j * 3)
				var teksti := "%s, koro %d" % [suunta_text(a.x), int(a.y)] + (", panos %d" % int(a.z) if int(a.z) != ordered_p else "")
				rows.append("%d. joukkue: %s" % [j, teksti if _annettu or _valmis or phase == "ammunta" else "odottaa"])
	if sulku():
		rows[2] = "Vihollinen: %d m   Kaatui: %d" % [int(_sulku.etaisyys()), _sulku.kaatuneita()]
		rows.append(_sulku.tilanne() if phase in ["kasky", "suuntaus", "ammunta"] else "Kranaatteja: %d" % kranaatteja_jaljella())
	var uhkarivi := -1
	if _vasta.kaytossa():
		uhkarivi = rows.size()
		rows.append(_vasta.tila())
	var vali := 22 if rows.size() > 3 else 24
	r.size.y = (24 + rows.size() * vali) * k
	_status_ala = 14.0 + 24.0 + rows.size() * vali
	if _kiikari_hold:  # kiikarissa ja tulenjohdon näkymässä näkyy vain etäisyys
		return
	MG.kentta(_view, r, k)
	for i in rows.size():
		var col := _vasta.vari() if i == uhkarivi else Color(0.95, 0.93, 0.85)
		_view.draw_string(font, r.position + Vector2(12 * k, (24 + i * vali) * k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), col)


const ROOMAN := ["", "I", "II", "III", "IV", "V"]
const KIRJA_SARAKKEET := [["Korjaus\n(m)", 0.10], ["Panos", 0.10], ["Perus-\nsuunta", 0.10], ["Sivu", 0.13], ["Koro", 0.12],
	["Sivu\nkorj.", 0.10], ["Koro\nkorj.", 0.10], ["Valmius- ja\nampumiskomento", 0.15], ["Huom\n(a-kul.)", 0.10]]


## Fonttikoko, jolla teksti mahtuu leveyteen (enintään koko).
func _mahtuva(teksti: String, koko: int, leveys: float) -> int:
	var w := ThemeDB.fallback_font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x
	return koko if w <= leveys else maxi(8, int(koko * leveys / w))


## Pöytäkirjan rivin solut: korjaus (mitä muuttunut sivu ja koro tekevät maastossa, metreinä), panos, perussuunta
## (1 tai 2), sivu, koro, korjaukset edelliseen (piirua / koro), ampumiskomento ("N KE AM" = N kertaa ampukaa), a-kulutus.
## Sivun kasvu vie osumaa oikealle, koron kasvu lyhentää (_npc_command).
func _kirja_solut(c: Dictionary, ed: Dictionary) -> Array:
	var uusi_ps: bool = not ed.is_empty() and int(c.get("ps", 0)) != int(ed.get("ps", 0))  # sivujen ero ei silloin kerro mitään
	var ks := "" if ed.is_empty() or uusi_ps else ("%+d" % int(c.s - ed.s) if absf(c.s - ed.s) > 0.5 else "–")
	var ke := "" if ed.is_empty() else ("%+d" % int(c.e - ed.e) if absf(c.e - ed.e) > 0.5 else "–")
	var korj := ""
	# Vaikealla metriset korjaukset eivät ole lomakkeella valmiina, vain sivun muistisääntö: OILI = sivua lisätty,
	# VAPO = sivua vähennetty (tutustumistasolla metrit lasketaan tähän helpotuksena).
	if uusi_ps:
		korj = "PS %d" % (int(c.ps) + 1)
	elif not ed.is_empty() and vaikea():
		korj = "–" if absf(c.s - ed.s) <= 0.5 else ("OILI" if c.s > ed.s else "VAPO")
	elif not ed.is_empty():
		var r: float = range_of(c.e, int(c.p))
		var sivu_m: float = (float(c.s) - float(ed.s)) * r * MIL
		var matka_m: float = r - range_of(ed.e, int(ed.p))
		var osat: Array[String] = []
		if absf(sivu_m) >= 5.0:
			osat.append("%s %d" % ["oik." if sivu_m > 0.0 else "vas.", int(roundf(absf(sivu_m) / 5.0) * 5.0)])
		if absf(matka_m) >= 5.0:
			# Pituuskorjaus samoilla sanoilla kuin tulenjohdon komento (J = jatka, L = lyhennä), ei "pid.".
			osat.append("%s %d" % ["jatka" if matka_m > 0.0 else "lyhennä", int(roundf(absf(matka_m) / 5.0) * 5.0)])
		korj = "\n".join(osat) if not osat.is_empty() else "–"
	return [korj, "%d." % int(c.p), "%d" % (int(c.get("ps", 0)) + 1), suunta_text(c.s), "%d" % int(c.e), ks, ke, String(_massatuli()[0]) if int(c.n) == ISKU else "%d KE %s" % [int(c.n), "LA" if c.get("la", _tm.sanotaan_lataa()) else "AM"],
		ROOMAN[clampi(int(c.get("kul", _iskun_koko() if int(c.n) == ISKU else c.n)), 0, 5)]]


## Onko pöytäkirjassa korotaulukko: suorasuuntauksen johtajalla kummallakin vaikeustasolla.
func korotaulukko_kaytossa() -> bool:
	return role == "johtaja" and not koord()


## Korotaulukon solu: koro, jolla panos p kantaa matkan m, tai "–".
static func taulukon_koro(m: float, p: int) -> String:
	if m < range_of(E_MIN, p) - 0.5 or m > range_of(E_MAX, p) + 0.5:
		return "–"
	return "%d" % int(roundf(e_for(m, p)))


## Korotaulukko pöytäkirjan alalaidassa: ampumaetäisyys ja sen koro panoksittain.
func _draw_korotaulukko(r: Rect2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var musta := Color(0.12, 0.12, 0.12)
	var nimi_w := 130.0 * k
	var matkat: Array = Raskas.TAULUKON_MATKAT if raskas else TAULUKON_MATKAT
	var panokset: Array = Raskas.TAULUKON_PANOKSET if raskas else TAULUKON_PANOKSET
	var sw := (r.size.x - nimi_w) / matkat.size()
	var rk := r.size.y / (panokset.size() + 1)
	for i in panokset.size() + 2:
		_view.draw_line(r.position + Vector2(0, i * rk), r.position + Vector2(r.size.x, i * rk), musta, 1.0)
	_view.draw_line(r.position, Vector2(r.position.x, r.end.y), musta, 1.0)
	for j in matkat.size() + 1:
		var x := r.position.x + nimi_w + j * sw
		_view.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), musta, 1.0)
	for i in panokset.size() + 1:
		var y := r.position.y + i * rk + rk * 0.72
		_view.draw_string(font, Vector2(r.position.x + 6 * k, y), "Etäisyys (m)" if i == 0 else "Koro, panos %d" % panokset[i - 1],
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), musta)
		for j in matkat.size():
			var teksti := str(matkat[j]) if i == 0 else taulukon_koro(matkat[j], panokset[i - 1])
			_view.draw_string(font, Vector2(r.position.x + nimi_w + j * sw, y), teksti, HORIZONTAL_ALIGNMENT_CENTER, sw, int(14 * k), musta)


const KIRJA_REUNA := 190.0  # (px, 720p) vihkon kummallekin puolelle jäävä tila: sekuntikello mahtuu viereen


## Vanha nidottu vihko, jonka taite on yläreunassa: edellinen sivu pilkottaa taitteen yli, taitteessa on ompeleet,
## paperin reunat ovat kuluneet ja tahraiset, alakulmissa hiirenkorvat ja sivulla painetun lomakkeen kaksoisreunus.
func _draw_vihko(r: Rect2, k: float) -> void:
	var paperin := Color(0.89, 0.87, 0.80)
	var reunan := Color(0.45, 0.38, 0.27)
	var muste := Color(0.2, 0.18, 0.15, 0.55)
	# Kansi ja alemmat sivut pilkottavat sivuilta ja alta.
	MG.box(_view, Rect2(r.position.x - 7 * k, r.position.y - 4 * k, r.size.x + 14 * k, r.size.y + 12 * k),
		Color(0.36, 0.32, 0.25), int(9 * k), int(12 * k))
	for i: int in [3, 2, 1]:
		var sivu := Rect2(r.position.x - i * 1.5 * k, r.position.y, r.size.x + i * 3.0 * k, r.size.y + i * 2.0 * k)
		_view.draw_rect(sivu, paperin.darkened(0.08 + 0.03 * i))
		_view.draw_rect(sivu, Color(reunan, 0.5), false, 1.0)
	# Edellinen sivu taitteen yläpuolella: kapenee kauemmas, näkyvissä painetun taulukon alaosa.
	var h := 30.0 * k
	var yla := r.position.y - h
	var edellinen := PackedVector2Array([Vector2(r.position.x + 16 * k, yla), Vector2(r.end.x - 16 * k, yla),
		Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.position.y)])
	_view.draw_colored_polygon(edellinen, paperin.darkened(0.07))
	edellinen.append(edellinen[0])
	_view.draw_polyline(edellinen, Color(reunan, 0.6), 1.0, true)
	for i in 14:
		var x := r.position.x + 30 * k + i * (r.size.x - 60 * k) / 13.0
		_view.draw_line(Vector2(x, yla), Vector2(x, r.position.y - 9 * k), Color(muste, 0.3), 1.0)
	_view.draw_line(Vector2(r.position.x + 26 * k, r.position.y - 9 * k), Vector2(r.end.x - 26 * k, r.position.y - 9 * k), Color(muste, 0.4), 1.2 * k)
	# Sivu: reunat hieman epätasaiset ja kulmat pyöristyneet (sama joka piirrolla), alakulmat taitettu.
	var oik := 30.0 * k
	var vas := 18.0 * k
	var kulmat: Array[Vector2] = [r.position + Vector2(0, 2 * k), r.position + Vector2(3 * k, 0), Vector2(r.end.x - 3 * k, r.position.y),
		Vector2(r.end.x, r.position.y + 2 * k), r.end - Vector2(0, oik), r.end - Vector2(oik, 0),
		Vector2(r.position.x + vas, r.end.y), Vector2(r.position.x, r.end.y - vas)]
	var muoto := PackedVector2Array()
	for i in kulmat.size():
		var a := kulmat[i]
		var b := kulmat[(i + 1) % kulmat.size()]
		var normaali := (b - a).orthogonal().normalized()
		var paloja := maxi(1, int(a.distance_to(b) / (40 * k)))
		muoto.append(a)
		for p in range(1, paloja):
			muoto.append(a.lerp(b, float(p) / paloja) + normaali * sin(i * 7.3 + p * 2.9) * 1.1 * k)
	_view.draw_colored_polygon(muoto, paperin)
	muoto.append(muoto[0])
	_view.draw_polyline(muoto, Color(reunan, 0.12), 9.0 * k, true)  # likaiset reunat
	_view.draw_polyline(muoto, Color(reunan, 0.7), 1.2, true)
	for i in 70:  # ruskeat pilkut
		var p := r.position + Vector2(fposmod(sin(i * 12.9898) * 43758.5453, 1.0), fposmod(sin(i * 78.233) * 24634.6345, 1.0)) \
			* (r.size - Vector2(48, 48) * k) + Vector2(24, 24) * k
		_view.draw_circle(p, (0.7 + 1.6 * fposmod(i * 0.37, 1.0)) * k, Color(reunan, 0.22))
	# Taitteen varjo ja ompeleet.
	for i in 6:
		_view.draw_rect(Rect2(r.position.x, r.position.y + i * 2.0 * k, r.size.x, 2.0 * k), Color(0.25, 0.18, 0.08, 0.17 * (1.0 - i / 6.0)))
	_view.draw_line(r.position, Vector2(r.end.x, r.position.y), Color(reunan, 0.8), 1.5 * k)
	for osuus: float in [0.22, 0.5, 0.78]:
		var p := Vector2(r.position.x + r.size.x * osuus, r.position.y)
		for reika: float in [-20.0, 20.0]:
			_view.draw_circle(p + Vector2(reika, 0) * k, 2.2 * k, Color(0.25, 0.2, 0.13))
		_view.draw_line(p + Vector2(-20, 0.5) * k, p + Vector2(20, 0.5) * k, Color(0.55, 0.47, 0.33), 2.6 * k, true)
		_view.draw_line(p + Vector2(-20, -0.5) * k, p + Vector2(20, -0.5) * k, Color(0.93, 0.89, 0.76), 1.0 * k, true)
	# Painetun lomakkeen kaksoisreunus.
	_view.draw_rect(r.grow(-13 * k), muste, false, 1.6 * k)
	_view.draw_rect(r.grow(-17 * k), muste, false, 1.0)
	for korva: Array in [[r.end - Vector2(0, oik), r.end - Vector2(oik, 0), r.end - Vector2(oik - 2 * k, oik - 4 * k)],
			[Vector2(r.position.x + vas, r.end.y), Vector2(r.position.x, r.end.y - vas), Vector2(r.position.x + vas - k, r.end.y - vas + 2 * k)]]:
		var a: Vector2 = korva[0]
		var b: Vector2 = korva[1]
		var c: Vector2 = korva[2]
		_view.draw_colored_polygon(PackedVector2Array([a, b, c + Vector2(0, -4) * k]), Color(0, 0, 0, 0.16))
		_view.draw_colored_polygon(PackedVector2Array([a, b, c]), paperin.darkened(0.1))
		_view.draw_polyline(PackedVector2Array([a, c, b, a]), Color(reunan, 0.7), 1.0, true)


## Tulikomentopöytäkirja vihkon sivuna vaakaan ruudun keskellä: otsikko ja taulukko annetuista komennoista sekä
## täytettävä rivi, jonka valittu solu on korostettu. Ei aputekstejä: ↑/↓ muuttaa lukua, ←/→ siirtää, Enter hyväksyy.
func _draw_kirja(s: Vector2, k: float, vain_luku := false) -> void:
	var font := ThemeDB.fallback_font
	_view.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.6))
	var lev_max := s.x - (600.0 if kosketus else KIRJA_REUNA * 2.0) * k  # puhelimella nuoliristi ja Enter jäävät sivuille
	var w := minf(lev_max, (s.y - 64 * k) * 1.414)
	var paperi := Rect2(s.x * 0.5 - w * 0.5, s.y * 0.5 - w / 1.414 * 0.5 + 14 * k, w, w / 1.414)  # ylle jää edellinen sivu
	var kc := Vector2(minf(paperi.end.x + 92 * k, s.x - 78 * k), paperi.position.y + 80 * k)
	if kosketus:  # kello on laskijan kellon kohdalla, ja paperi väistää sitä tarvittaessa vasemmalle
		kc = _laskijan_kellon_paikka(s, k)
		paperi.position.x = minf(paperi.position.x, kc.x - 90 * k - w)
	_draw_vihko(paperi, k)
	_draw_sekuntikello(kc, 54 * k, k)
	var muste := MG.NOTE_INK
	var musta := Color(0.12, 0.12, 0.12)
	var m := 26 * k
	var x0 := paperi.position.x + m
	var lev := paperi.size.x - 2 * m
	var t: Dictionary = TARGETS[target_i]
	var otsikko := "TULIKOMENTOPÖYTÄKIRJA     Tulitehtävä %d/3: %s" % [target_i + 1, String(t.id)]
	_view.draw_string(font, Vector2(x0, paperi.position.y + 38 * k), otsikko, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_mahtuva(otsikko, int(20 * k), lev), musta)
	var y0 := paperi.position.y + 58 * k
	var otsake := 42 * k
	var rivit := maxi(1, _kirja.size()) if vain_luku else _kirja.size() + 1
	var taulukko_k := 96.0 * k if korotaulukko_kaytossa() else 0.0
	if taulukko_k > 0.0:
		_draw_korotaulukko(Rect2(x0, paperi.end.y - m - 88 * k, lev, 88 * k), k)
	var ilmoitus := "" if vain_luku else _tm.ilmoitus()
	if ilmoitus != "":
		var rivit_i := ilmoitus.split("\n")
		taulukko_k = (6.0 + 24.0 * rivit_i.size()) * k
		for i in rivit_i.size():
			_view.draw_string(font, Vector2(x0, paperi.end.y - m - (rivit_i.size() - 1 - i) * 24 * k), rivit_i[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
				_mahtuva(rivit_i[i], int(18 * k), lev), muste)
	var rivi_k := minf(62 * k, (paperi.end.y - m - y0 - otsake - taulukko_k) / maxf(1.0, rivit))
	var xs: Array[float] = [x0]
	for sar: Array in KIRJA_SARAKKEET:
		xs.append(xs[-1] + lev * float(sar[1]))
	var ala := y0 + otsake + rivit * rivi_k
	for x in xs:
		_view.draw_line(Vector2(x, y0), Vector2(x, ala), musta, 1.0)
	_view.draw_line(Vector2(x0, y0), Vector2(x0 + lev, y0), musta, 1.5)
	for i in rivit + 1:
		var yy := y0 + otsake + i * rivi_k
		_view.draw_line(Vector2(x0, yy), Vector2(x0 + lev, yy), musta, 1.5 if i == 0 or i == rivit else 1.0)
	for j in KIRJA_SARAKKEET.size():
		var osat: PackedStringArray = String(KIRJA_SARAKKEET[j][0]).split("\n")
		var sw := xs[j + 1] - xs[j] - 8 * k
		for li in osat.size():
			_view.draw_string(font, Vector2(xs[j] + 4 * k, y0 + (17 + li * 15) * k), osat[li], HORIZONTAL_ALIGNMENT_LEFT, -1,
				_mahtuva(osat[li], int(13 * k), sw), musta)
	var nyt := {"p": val_p, "ps": val_ps, "s": val_s, "e": val_e, "n": val_n}
	var sarake_kentta := {"ammus": 1, "perus": 2, "suunta": 3, "korotus": 4, "lataus": 7}
	for i in (_kirja.size() if vain_luku else rivit):
		var c: Dictionary = _kirja[i] if i < _kirja.size() else nyt
		var ed: Dictionary = _kirja[i - 1] if i > 0 and i - 1 < _kirja.size() else {}
		var solut := _kirja_solut(c, ed)
		var yy := y0 + otsake + i * rivi_k
		var taytettava := i == _kirja.size() and not vain_luku
		if taytettava:
			var sx: int = sarake_kentta[_kentat()[_kentta]]
			_view.draw_rect(Rect2(xs[sx] + 1, yy + 1, xs[sx + 1] - xs[sx] - 2, rivi_k - 2), Color(1.0, 0.92, 0.3, 0.6))
		for j in solut.size():
			var sw := xs[j + 1] - xs[j] - 8 * k
			var koko := int((15 if j == 0 else 20) * k)
			var rivit_solu: Array = Array(String(solut[j]).split("\n"))
			var vali := koko * 1.15
			var ylin := yy + rivi_k * 0.5 - (rivit_solu.size() - 1) * vali * 0.5 + koko * 0.35
			for li in rivit_solu.size():
				var teksti: String = rivit_solu[li]
				_view.draw_string(font, Vector2(xs[j] + 4 * k, ylin + li * vali), teksti, HORIZONTAL_ALIGNMENT_LEFT, -1,
					_mahtuva(teksti, koko, sw), muste)


const TASO_KANSI := 74.0  # rasian pystyyn avattu kansi paperin yläpuolella (px, 720p)
const TASO_ETUREUNA := 48.0  # rasian etureuna kahvoineen paperin alapuolella


## Vanerin syyt suorakaiteeseen (siemen pitää kuvion paikallaan).
func _draw_syyt(r: Rect2, siemen: int, maara: int, k: float) -> void:
	var sat := RandomNumberGenerator.new()
	sat.seed = siemen
	for i in maara:
		var y := r.position.y + r.size.y * (i + sat.randf()) / maara
		var viiva := PackedVector2Array()
		var vaihe := sat.randf() * TAU
		var aalto := sat.randf_range(0.5, 3.0) * k
		for j in 25:
			viiva.append(Vector2(r.position.x + r.size.x * j / 24.0, clampf(y + sin(vaihe + j * 0.5) * aalto, r.position.y, r.end.y)))
		_view.draw_polyline(viiva, Color(0.45, 0.3, 0.14, sat.randf_range(0.18, 0.45)), sat.randf_range(0.8, 2.0) * k)


## Tason ympärys: avattu, vihreäksi maalattu vanerikotelo (kansi pystyssä, metalliset saranat, salvat ja kahva) ja sen pohjalla vaneritaso,
## jonka päälle millimetripaperi on levitetty.
func _draw_rasia(paperi: Rect2, k: float) -> void:
	var tumma := Color(0.11, 0.13, 0.07)
	var seina := Color(0.29, 0.33, 0.2)  # armeijan vihreäksi maalattu vaneri
	var puu := Color(0.76, 0.59, 0.36)
	var teras := Color(0.45, 0.46, 0.44)
	var varjo := Color(0.16, 0.15, 0.13)
	var vaneri := paperi.grow_individual(15 * k, 6 * k, 15 * k, 10 * k)
	var pohja := vaneri.grow_individual(20 * k, 10 * k, 20 * k, 12 * k)
	# Kansi: seinämät, sisälevy syineen ja kaksi tukirimaa.
	var kansi := Rect2(pohja.position.x + 8 * k, 4 * k, pohja.size.x - 16 * k, pohja.position.y + 8 * k)
	MG.box(_view, kansi, seina, int(2 * k), int(10 * k), tumma, int(2 * k))
	var sisa := kansi.grow(-11 * k)
	MG.box(_view, sisa, seina.darkened(0.12), 0, 0, tumma, 1)
	_draw_syyt(sisa, 1941, 9, k)
	for sivu: float in [0.12, 0.82]:
		MG.box(_view, Rect2(sisa.position.x + sisa.size.x * sivu, sisa.position.y, 40 * k, sisa.size.y), seina, 0, int(3 * k), tumma, 1)
	_view.draw_string(ThemeDB.fallback_font, Vector2(sisa.position.x, sisa.get_center().y + 2 * k), "%s   TASOLAATIKKO" % _heittimen_nimi(),
		HORIZONTAL_ALIGNMENT_CENTER, sisa.size.x, int(19 * k), Color(0.88, 0.86, 0.66, 0.9))  # sapluunamaalaus
	# Pohjakotelo: vaneriseinämät ja niiden viilukerrokset.
	MG.box(_view, pohja, seina, int(2 * k), int(12 * k), tumma, int(2 * k))
	_view.draw_rect(pohja.grow(-9 * k), Color(0.11, 0.13, 0.07, 0.8), false, 1.5 * k)
	for laatikko: Rect2 in [kansi, pohja]:  # teräksiset kulmaraudat niiteillä
		for kulma: Array in [[laatikko.position, Vector2(1, 1)], [Vector2(laatikko.end.x, laatikko.position.y), Vector2(-1, 1)],
				[Vector2(laatikko.position.x, laatikko.end.y), Vector2(1, -1)], [laatikko.end, Vector2(-1, -1)]]:
			var p: Vector2 = kulma[0]
			var v: Vector2 = kulma[1]
			_view.draw_colored_polygon(PackedVector2Array([p, p + Vector2(v.x * 30, 0) * k, p + Vector2(v.x * 30, v.y * 9) * k,
				p + Vector2(v.x * 9, v.y * 9) * k, p + Vector2(v.x * 9, v.y * 30) * k, p + Vector2(0, v.y * 30) * k]), teras)
			for q: Vector2 in [Vector2(22, 4.5), Vector2(4.5, 22), Vector2(5, 5)]:
				_view.draw_circle(p + v * q * k, 2.0 * k, varjo)
	for sivu: float in [0.2, 0.8]:  # saranat kannen ja pohjan välissä
		var sx := pohja.position.x + pohja.size.x * sivu
		MG.box(_view, Rect2(sx - 40 * k, pohja.position.y - 6 * k, 80 * k, 12 * k), teras, int(6 * k), int(3 * k), varjo, 1)
		for i in 3:
			_view.draw_line(Vector2(sx + (i - 1) * 20 * k, pohja.position.y - 6 * k), Vector2(sx + (i - 1) * 20 * k, pohja.position.y + 6 * k), varjo, 1.5 * k)
	# Vaneritaso ja ruuvit kulmissa.
	MG.box(_view, vaneri, puu, int(3 * k), int(5 * k))
	_draw_syyt(vaneri, 1939, 46, k)
	for kulma: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var p := vaneri.position + Vector2(7, 7) * k + (vaneri.size - Vector2(14, 14) * k) * kulma
		MG.ball(_view, p, 4.5 * k, teras, 0.35)
		_view.draw_line(p - Vector2(3, 2) * k, p + Vector2(3, 2) * k, varjo, 1.2 * k)
	# Etureuna: kaksi salpaa ja kantokahva.
	var y0 := pohja.end.y - 6 * k
	for sivu: float in [0.17, 0.83]:
		var sx := pohja.position.x + pohja.size.x * sivu
		MG.box(_view, Rect2(sx - 17 * k, y0 - 8 * k, 34 * k, 28 * k), teras, int(4 * k), int(4 * k), varjo, int(2 * k))
		MG.box(_view, Rect2(sx - 9 * k, y0 + 2 * k, 18 * k, 8 * k), varjo, int(3 * k))
	var kx := pohja.get_center().x
	for sivu: float in [-1.0, 1.0]:
		MG.box(_view, Rect2(kx + sivu * 110 * k - 10 * k, y0 - 4 * k, 20 * k, 20 * k), teras, int(4 * k), 0, varjo, 1)
	MG.box(_view, Rect2(kx - 112 * k, y0 + 10 * k, 224 * k, 14 * k), Color(0.2, 0.19, 0.14), int(3 * k), int(5 * k), varjo, int(2 * k))


## Mittarin keskitappi: reikä paperissa, varjo ja teräksinen kanta.
func _draw_tappi(p: Vector2, k: float) -> void:
	_view.draw_circle(p, 7.0 * k, Color(0, 0, 0, 0.14))  # paperi painunut tapin ympäriltä
	_view.draw_circle(p + Vector2(2.5, 3.5) * k, 5.0 * k, Color(0, 0, 0, 0.3))
	MG.ball(_view, p, 5.0 * k, Color(0.55, 0.56, 0.58), 0.5)


## Neula: aseteltaessa irti paperista (varjo erillään), Enterin jälkeen painettuna paperin läpi vaneriin.
func _draw_neula(p: Vector2, k: float, painettu: bool, vari: Color) -> void:
	var karki := p if painettu else p + Vector2(1, -5) * k
	var nuppi := karki + (Vector2(4, -9) if painettu else Vector2(7, -16)) * k
	if painettu:
		_view.draw_circle(p, 5.0 * k, Color(0, 0, 0, 0.16))  # painauma
		_view.draw_circle(p, 2.2 * k, Color(0.3, 0.2, 0.1))  # reikä vaneriin asti
	_view.draw_line(p, p + (Vector2(9, -5) if painettu else Vector2(14, -6)) * k, Color(0, 0, 0, 0.25), 2.0 * k)  # varjo
	_view.draw_line(karki, nuppi, Color(0.45, 0.46, 0.48), 2.0 * k)
	_view.draw_line(karki + Vector2(-0.6, 0) * k, nuppi + Vector2(-0.6, 0) * k, Color(0.85, 0.86, 0.88), 0.8 * k)
	MG.ball(_view, nuppi, 5.0 * k, vari, 0.45)
	if not painettu:
		_view.draw_circle(p, 1.4 * k, Color(0.1, 0.1, 0.1))  # kohta, johon neula painetaan


const TASO_LAHI := Rect2(-800, -320, 1600, 1280)  # kevyen heittimen taso (m heittimestä); raskaalla Raskas.TASO-kertainen


## Millimetripaperi MGRS-koordinaatiston mukaan: viivat 1, 5 ja 10 mm:n välein (TASO_MM = metriä millimetrillä). Kevyellä
## 10, 50 ja 100 m, raskaalla (1:20 000) 20, 100 ja 200 m. Senttiviivoilla ruutuluvut MGRS:n päänumeroin (3 numeroa); koko
## raskaan tasossa luvut ovat vain kilometriviivoilla, jotka ovat muita vahvempia. Ei karttamerkintöjä: vain perussuunnat ja
## laskijan omat merkinnät.
func _draw_ruudukko(ruutu: Callable, alue: Rect2, ppm: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	var mm := int(TASO_MM)
	var tihea := 10.0 * mm * ppm < 40.0 * k  # senttiruutu niin pieni, etteivät luvut mahdu joka viivalle
	var milli := clampf(mm * ppm / 4.0, 0.0, 1.0)  # millimetriviivat vaalenevat, kun ne ovat ruudulla alle 4 px:n välein
	for akseli in 2:
		var loppu: float = HEITIN_KOORD[akseli] + alue.end[akseli]
		var m := ceili((HEITIN_KOORD[akseli] + alue.position[akseli]) / mm) * mm
		while m <= loppu:
			var a := alue.position
			var b := alue.end
			a[akseli] = m - HEITIN_KOORD[akseli]
			b[akseli] = a[akseli]
			var pa: Vector2 = ruutu.call(a)
			var pb: Vector2 = ruutu.call(b)
			var kilometri := tihea and m % 1000 == 0
			var tummuus := 0.65 if kilometri else 0.45 if m % (10 * mm) == 0 else 0.2 if m % (5 * mm) == 0 else 0.09 * milli
			_view.draw_line(pa, pb, Color(0.2, 0.2, 0.2, tummuus), 1.5 if kilometri else 1.0, tihea)
			if kilometri or (not tihea and m % (10 * mm) == 0):
				var paikka := pb + Vector2(3, 12 * k) if akseli == 0 else pa + Vector2(3, -3)
				_view.draw_string(font, paikka, "%03d" % ((m / 100) % 1000), HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * k), Color(0.25, 0.25, 0.25))
			m += mm


## Tason tietolaatikko oikeassa alakulmassa (FM 23-91, 4-3 Data Sheet: yksikkö ja ase, peruskappaleen koordinaatit ja
## ampumasuunta, tulenjohtajan paikka, ampumatarvikkeet).
func tietolaatikon_rivit() -> Array:
	return [
		"%s, %s" % [_heittimen_nimi(), "1. joukkue" if raskas else "1.–3. ryhmä"],
		"Heitin  %s" % koord_teksti(Vector2.ZERO),
		"PS 1: %s   PS 2: %s   (sivu %s)" % [suunta_text(PERUSSUUNNAT[0]), suunta_text(PERUSSUUNNAT[1]), suunta_text(BASE_S)],
		"TJ  %s" % koord_teksti(_tj),
		"Tähystys  %s, %d m" % [suunta_text(_tahystyssuunta), int(_ot_matka)],
		"Maali  %s" % koord_teksti(_tahystys),
		"Vihollinen  %d m" % int(_sulku.etaisyys()) if sulku() else "Sääkorjaus  %s" % ("–" if _saa.is_empty() or _taso_vaihe == SAA else saakorj_teksti(_saakorj)),
		"Kranaatit: ammuttu %d, jäljellä %d" % [_shots, kranaatteja_jaljella()],
	]


## Laatikko rasian viereen oikealle, ettei se peitä karttaa eikä sen koordinaatteja.
const TIETO_LEVEYS := 228.0  # (px, 720p)


const SUORA_TAVOITE := [47.0, 34.0, 29.0]  # suorasuuntauksen johtaja: tulitehtävän 1., 2. ja sitä seuraavat komennot (s); miehistö vie niistä 9–12 s
var _komento_n := 0  # tulitehtävän komentojen määrä
var _komento_t := 0.0  # harjoituksen kello (_tm.kello), kun komento alkoi
var _toiminta_t := -1.0  # komennon alusta pelaajan suoritukseen (s); -1 = kello käy
var _valmis_aika := -1.0  # kellon lukema, kun NPC-suuntaaja ilmoitti VALMIS


## Kellon lukema ja tavoiteaika (s komennon alusta; INF = ei tavoiteaikaa).
func kello_tiedot() -> Dictionary:
	if sulku():
		return {"aika": _sulku.pelaajan_aika(), "raja": _sulku.aikaraja(), "valmis": _sulku.valmis()}
	if role == "suuntaaja":
		return {"aika": _lay_clock, "raja": suuntausaika(), "valmis": phase != "suuntaus" and _lay_clock > 0.0}
	var raja := INF
	if _tm.hj() and _tm.muoto == "tuloaika" and not _tm.arvot.is_empty():  # TULTA-hetki
		raja = _tm.tuloaika - _tm.lento - laukaisuviive() - _komento_t
	elif _tm.hj() and not koord():
		raja = toiminta_raja()
	var valmis := _toiminta_t >= 0.0
	return {"aika": _toiminta_t if valmis else _tm.kello - _komento_t, "raja": raja, "valmis": valmis}


## Suorasuuntauksen johtajan tavoiteaika komennosta TULTA-merkkiin. Tutustumistasolla ei ole aikarajoja.
func toiminta_raja() -> float:
	return SUORA_TAVOITE[clampi(_komento_n - 1, 0, SUORA_TAVOITE.size() - 1)] if vaikea() else INF


## Suuntaajan ja apusuuntaajan tavoiteaika siirron suuruuden mukaan. Mitattu ripeä suuntaus kestää 8 s, kun siirto on
## 20/20 piirua, ja 17–20 s, kun se on 200/150–350/200 (toinen suuntaa–tasaa-kierros): tavoite on noin kaksinkertainen.
const SUUNTAUS_PERUS := 12.0
const SUUNTAUS_SIVU := 15.0  # sivun piirua yhtä lisäsekuntia kohti
const SUUNTAUS_KORO := 50.0  # koron piirua yhtä lisäsekuntia kohti
const SUUNTAUS_MAX := 45.0


## Lisäaika siirron (sivu, koro) suuruudesta: sama sääntö suuntauksessa, tuloajassa ja esteessä.
static func siirtolisa(siirto: Vector2) -> float:
	return siirto.x / SUUNTAUS_SIVU + siirto.y / SUUNTAUS_KORO


var _siirto := Vector2.ZERO  # käsketyn siirron suuruus: sivu ja koro (piirua)


func suuntausaika() -> float:
	if not vaikea():
		return INF
	return minf(SUUNTAUS_PERUS + siirtolisa(_siirto), SUUNTAUS_MAX)


## Pelaajan osuus komennosta on tehty (laskijan komento, johtajan ensimmäinen TULTA): kello pysähtyy. Suorasuuntauksen
## johtajalta vähennetään piste jokaisesta tavoiteajan ylittäneestä sekunnista.
func toiminta_valmis() -> void:
	if _toiminta_t >= 0.0:
		return
	_toiminta_t = _tm.kello - _komento_t
	if not _tm.hj() or koord():
		return
	var yli := _toiminta_t - toiminta_raja()
	if yli >= 1.0:
		_tm.sakko += minf(TOIMINTASAKKO, yli)
		_hidas_s += yli


const TOIMINTASAKKO := 20.0  # suurin pistevähennys yhdestä hitaasta komennosta
var _hidas_s := 0.0  # tässä tulitehtävässä tavoiteaikojen ylitykset yhteensä (s)


## Kellon alla näkyvät rivit.
func kellon_rivit() -> Array:
	var d := kello_tiedot()
	var aika: float = d.aika
	var raja: float = d.raja
	if raja == INF:
		return ["%d s" % int(aika)]
	var t := raja - aika
	var rivit: Array = []
	if sulku():
		rivit.append(_sulku.tilanne())
	elif d.valmis:
		rivit.append("%d s ajoissa" % int(t) if t >= 0.0 else "%d s myöhässä" % ceili(-t))
	else:
		rivit.append("Aikaa: %d s" % ceili(t) if t >= 0.0 else "Myöhässä: %d s" % ceili(-t))
	if role == "johtaja" and _tm.hj() and _valmis_aika >= 0.0:  # suuntauksen on oltava valmis, ennen kuin kranaatti ehtii suulle
		var vara := raja - SUUSSA - _valmis_aika
		rivit.append("Suuntaus %d s %s" % [int(absf(vara)), "ajoissa" if vara >= 0.0 else "myöhässä"])
	return rivit


## Sekuntikello: osoitin mittaa aikaa komennosta, vihreä sektori on tavoiteaika ja punainen sen ylitys. Ilman
## tavoiteaikaa koko kehä on vihreä. Taulu on 60 s kierros, pitkällä tavoiteajalla useampi minuutti.
func _draw_sekuntikello(c: Vector2, sade: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	var d := kello_tiedot()
	var aika := maxf(0.0, d.aika)
	var raja: float = d.raja
	var kierros := 60.0 if raja == INF else 60.0 * maxf(1.0, ceilf((raja + 10.0) / 60.0))
	var kulma := func(s: float) -> float: return -PI * 0.5 + TAU * s / kierros
	var musta := Color(0.1, 0.1, 0.1)
	_view.draw_rect(Rect2(c + Vector2(-5 * k, -sade - 15 * k), Vector2(10, 12) * k), Color(0.55, 0.55, 0.52))  # nuppi
	_view.draw_circle(c, sade + 5 * k, Color(0.62, 0.62, 0.59))
	_view.draw_circle(c, sade, Color(0.97, 0.97, 0.94))
	var kaari := func(a: float, b: float, vari: Color) -> void:
		if b - a > 0.05:
			_view.draw_arc(c, sade * 0.60, kulma.call(a), kulma.call(b), 64, vari, sade * 0.16)
	var vihrea := clampf(raja, 0.0, kierros)
	kaari.call(0.0, vihrea, Color(0.30, 0.62, 0.30, 0.55))
	kaari.call(vihrea, clampf(aika, 0.0, kierros), Color(0.85, 0.15, 0.1, 0.75))
	for i in 60:
		var u := Vector2.from_angle(kulma.call(i * kierros / 60.0))
		_view.draw_line(c + u * sade * 0.96, c + u * sade * (0.84 if i % 5 == 0 else 0.91), musta, (1.6 if i % 5 == 0 else 1.0) * k)
		if i % 15 == 0:
			var luku := int((i if i > 0 else 60) * kierros / 60.0)
			_view.draw_string(font, c + u * sade * 0.74 + Vector2(-12, 4) * k, str(luku), HORIZONTAL_ALIGNMENT_CENTER, 24 * k, int(11 * k), musta)
	_view.draw_string(font, c + Vector2(-sade, sade * 0.40), "%d s" % int(aika), HORIZONTAL_ALIGNMENT_CENTER, sade * 2.0, int(14 * k), musta)
	var o := Vector2.from_angle(kulma.call(aika))
	_view.draw_line(c - o * sade * 0.15, c + o * sade * 0.86, Color(0.75, 0.08, 0.05), 2.2 * k, true)
	_view.draw_circle(c, 3.5 * k, musta)
	if raja == INF:
		return
	var rivit := kellon_rivit()
	for i in rivit.size():
		var r := Rect2(c + Vector2(-75 * k, sade + (12 + 24 * i) * k), Vector2(150, 22) * k)
		var myohassa: bool = String(rivit[i]).to_lower().contains("myöhässä")
		_view.draw_rect(r, Color(0.85, 0.15, 0.1) if myohassa else Color(1, 1, 1, 0.94))
		_view.draw_string(font, r.position + Vector2(0, 16 * k), rivit[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(14 * k), Color.WHITE if myohassa else musta)


func _draw_tietolaatikko(paperi: Rect2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var rivit := tietolaatikon_rivit()
	var r := Rect2(paperi.end.x + 42 * k, paperi.position.y, TIETO_LEVEYS * k, (12 + rivit.size() * 16) * k)
	_view.draw_rect(r, Color(1, 1, 1, 0.94))
	_view.draw_rect(r, Color(0.15, 0.15, 0.15), false, 1.5)
	for i in rivit.size():
		_view.draw_string(font, r.position + Vector2(8, 18 + i * 16) * k, rivit[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			_mahtuva(rivit[i], int(12 * k), r.size.x - 16 * k), Color(0.1, 0.1, 0.1))
	_draw_sekuntikello(_laskijan_kellon_paikka(_size(), k), 54 * k, k)


## Tuliasemataso: koordinaattiruudukko (100 m), heitin, neula ja mittari (puoliympyrä heittimen kohdalla, siitä nouseva
## viivain koroasteikkoineen). Yläreunassa tähystyksen koordinaatit. Valittu osa (neula tai mittari) korostettuna.
## Taso piirretään kahdessa osassa: paperi ja otsikko ruudulle, kartan sisältö leikkaavalle pinnalle (_taso_leike), jotta
## zoomattu ympyrä, viivain ja mittarin pohja eivät valu paperin yli.
var _taso_leike: Control


func _draw_taso_leike() -> void:
	var s := _size()
	var k := s.y / 720.0
	var vanha := _view
	_view = _taso_leike
	_taso_leike.draw_set_transform(-_taso_leike.position)
	_draw_taso(s, k, true)
	_view = vanha


## Tuliasematason paperi: keskelle, kapealla ruudulla vasemmalle sen verran, että tietolaatikko mahtuu viereen.
## Zoomattu alue on samassa kuvasuhteessa, joten paperi ei muutu.
func _tason_paperi(s: Vector2, k: float) -> Rect2:
	var h := s.y - (TASO_KANSI + TASO_ETUREUNA) * k
	var w := TASO_ALUE.size.x * (h - 70 * k) / TASO_ALUE.size.y + 40 * k
	var x := maxf(36 * k, minf(s.x * 0.5 - w * 0.5, s.x - w - (TIETO_LEVEYS + 50.0) * k))
	return Rect2(x, TASO_KANSI * k, w, h)


## Laskijan sekuntikellon keskipiste: tason viereisen tietolaatikon alla. Puhelimella heittimenjohtajan kello on samassa.
func _laskijan_kellon_paikka(s: Vector2, k: float) -> Vector2:
	var paperi := _tason_paperi(s, k)
	var korkeus := (12 + tietolaatikon_rivit().size() * 16) * k
	return Vector2(paperi.end.x + (42 + TIETO_LEVEYS * 0.5) * k, paperi.position.y + korkeus + 82 * k)


## Tasosta näkyvä alue. Korjatessa zoomaus iskemään (vanha neula keskellä) ja mittarille koko taso. Raskaan iso taso näkyy
## neulaa asetettaessa kevyen tason kokoisena ikkunana, joka siirtyy neulan mukana: 10 m:n ruudut erottuvat.
func _tason_nakyma() -> Rect2:
	if _taso_vaihe == MITTARI:
		return TASO_ALUE
	if _on_korjaus:
		return Rect2(_vanha_neula - TASO_LAHI.size * 0.25, TASO_LAHI.size * 0.5)
	if not kaukana:
		return TASO_ALUE
	var vara := TASO_LAHI.size * 0.32
	var puoli := TASO_LAHI.size * 0.5
	_ikkuna = _ikkuna.clamp(_neula - vara, _neula + vara).clamp(TASO_ALUE.position + puoli, TASO_ALUE.end - puoli)
	return Rect2(_ikkuna - puoli, TASO_LAHI.size)


var _ikkuna := Vector2(0, 2000)  # raskaan tason näkyvän ikkunan keskikohta
const VARSI_PARKKI := 1500.0  # mittari odottaa itään käännettynä, kummankin perussuunnan sektorin ulkopuolella
var _varsi_nakyva := VARSI_PARKKI  # viivaimen piirretty suunta: kääntyy neulan kautta vasta, kun neula on painettu


func _kaanna_mittari(delta: float) -> void:
	var tavoite := _varsi if _taso_vaihe == MITTARI else VARSI_PARKKI
	_varsi_nakyva = move_toward(_varsi_nakyva, tavoite, delta * maxf(400.0, absf(tavoite - _varsi_nakyva) * 7.0))


func _draw_taso(s: Vector2, k: float, sisalto := false) -> void:
	var font := ThemeDB.fallback_font
	if not sisalto:
		_view.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.6))
	var alue := _tason_nakyma()
	_taso_alue = alue
	var paperi := _tason_paperi(s, k)
	var ppm := (paperi.size.y - 70 * k) / alue.size.y
	if not sisalto:
		_draw_rasia(paperi, k)
		MG.box(_view, paperi, Color(0.98, 0.98, 0.97), int(2 * k), int(4 * k))
	var o := Vector2(paperi.position.x + 20 * k, paperi.position.y + 56 * k)  # alueen vasen yläkulma ruudulla
	_taso_o = o
	_taso_ppm = ppm
	_taso_kartta = Rect2(o, alue.size * ppm)
	var ruutu := func(p: Vector2) -> Vector2:
		return o + Vector2(p.x - alue.position.x, alue.end.y - p.y) * ppm
	var musta := Color(0.15, 0.15, 0.15)
	var t: Dictionary = TARGETS[target_i]
	if not sisalto:  # otsikko paperille ja kartan sisältö leikkaavalle pinnalle
		var otsikko := "TULIASEMATASO %s  Tulitehtävä %d/3" % ["1:20 000 " if kaukana else "", target_i + 1]
		if _on_korjaus:
			otsikko += "   TJ: %s   neliö %s" % [korjaus_teksti(), suunta_text(fposmod(_ympyra, 6000.0))]
		_view.draw_string(font, paperi.position + Vector2(20 * k, 36 * k), otsikko, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_mahtuva(otsikko, int(18 * k), paperi.size.x - 40 * k), musta)
		_taso_leike.position = o
		_taso_leike.size = alue.size * ppm
		_taso_leike.visible = _taso_vaihe != SAA  # sääsanoma on ruudun kokoinen: leikattu kartta peittäisi sen
		_taso_leike.queue_redraw()
		_draw_tietolaatikko(paperi, k)
		return
	_draw_ruudukko(ruutu, alue, ppm, k)
	var c0: Vector2 = ruutu.call(Vector2.ZERO)
	# Perussuunnat ja niiden ampumasektorit (turvakulma): rajaviivat katkoviivalla, kaari niiden välissä ja rajan sivu
	# viivan sektorin puolella. Sektorit limittyvät pohjoisessa.
	for nro in PERUSSUUNNAT.size():
		var ps: Vector2 = ruutu.call(taso_piste(BASE_S, SEKTORI_SADE, nro))
		_view.draw_line(c0, ps, Color(0.1, 0.1, 0.1, 0.85), 1.5)
		var rajat := PackedVector2Array()
		for i in 13:
			rajat.append(ruutu.call(taso_piste(lerpf(SECTOR.x, SECTOR.y, i / 12.0), SEKTORI_SADE, nro)))
		_view.draw_polyline(rajat, Color(0.1, 0.1, 0.1, 0.7), 1.5)
		for sivu: float in [SECTOR.x, SECTOR.y]:
			var paa: Vector2 = ruutu.call(taso_piste(sivu, SEKTORI_SADE, nro))
			_view.draw_dashed_line(c0, paa, Color(0.1, 0.1, 0.1, 0.7), 1.5, 8.0 * k)
			var tw := font.get_string_size(suunta_text(sivu), HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * k)).x
			_view.draw_string(font, c0.lerp(paa, 0.93) + Vector2(5 * k if sivu < BASE_S else -tw - 5 * k, 4 * k), suunta_text(sivu),
				HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * k), musta)
	# Mittari kuin kenkä: viivain nousee heittimen kohdalta varren suuntaan, ja sen takana on puoliympyrä (pohja),
	# joka kääntyy mukana. Sivuasteikko on kaarella; luku tulee tason kiinteän merkin kohdalta suoraan heittimen alta.
	var c: Vector2 = ruutu.call(Vector2.ZERO)
	var sade := 95.0 * k
	var mittari := _taso_vaihe == MITTARI
	var kehys := Color(0.05, 0.05, 0.05) if mittari else Color(0.4, 0.4, 0.4)
	var u := kartalla(_varsi_nakyva, 1.0)
	var suunta := Vector2(u.x, -u.y)  # ruudulla (y alas)
	var taakse := -suunta
	var normaali := Vector2(-suunta.y, suunta.x)
	var kaari := PackedVector2Array()
	for i in 65:
		kaari.append(c + taakse.rotated(-PI * 0.5 + PI * i / 64.0) * sade)
	_view.draw_colored_polygon(kaari, Color(1.0, 1.0, 1.0, 0.7))
	_view.draw_polyline(kaari, kehys, 2.0)
	_view.draw_line(kaari[0], kaari[64], kehys, 2.0)
	var dl := -1500
	while dl <= 1500:
		var suuntaus := taakse.rotated(dl * MIL)
		var pit := (12.0 if dl % 200 == 0 else 6.0) * k
		_view.draw_line(c + suuntaus * sade, c + suuntaus * (sade - pit), musta, 1.0)
		if dl % 300 == 0 and absi(dl) < 1500:
			_view.draw_string(font, c + suuntaus * (sade - 26 * k) + Vector2(-8, 4) * k, "%d" % ((3000 - dl) / 100),
				HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * k), musta)
		dl += 50
	# Kiinteät lukumerkit tasossa kummankin perussuunnan vastakkaisella puolella: sivu luetaan sen perussuunnan merkistä,
	# jonka sektorissa viivain on.
	var luettava := suunnan_ps(_varsi_nakyva) if mittari else -1  # sivussa odottavalta mittarilta ei lueta
	for nro in PERUSSUUNNAT.size():
		var pu := kartalla(PERUSSUUNNAT[nro], 1.0)
		var vasta := -Vector2(pu.x, -pu.y)
		var merkki := c + vasta * sade
		_view.draw_colored_polygon(PackedVector2Array([merkki, merkki + vasta.rotated(0.5) * 13 * k, merkki + vasta.rotated(-0.5) * 13 * k]),
			musta if nro == luettava else Color(0.6, 0.6, 0.6))
		if nro != luettava:
			continue
		var luku := merkki + vasta * 28 * k
		MG.box(_view, Rect2(luku - Vector2(44, 10) * k, Vector2(88, 20) * k), Color(1, 1, 1, 0.95), int(4 * k), 0, kehys, 1)
		_view.draw_string(font, luku + Vector2(-44 * k, 5 * k), "PS %d  %s" % [nro + 1, suunta_text(roundf(ps_sivu(_varsi_nakyva, nro)))],
			HORIZONTAL_ALIGNMENT_CENTER, 88 * k, int(12 * k), musta)
	# Viivain: suora osa pohjasta varren suuntaan. Panosten koroasteikot peräkkäin viivainta pitkin kunkin kantama-alueella:
	# panos 0 lähimpänä, sitten 1, 2...; parilliset vasemmassa, parittomat oikeassa laidassa, jolloin vierekkäiset
	# limittyvät. Panoksen 0 asteikko (200–750 m) ulottuu panoksen 2 alun rinnalle, joten 2 on sen sisäpuolella. Matka luetaan keskiviivalta (neula), koro valitun panoksen asteikosta.
	var pituus := TASO_ALUE.end.y * ppm  # paperin sisällä
	var sarake := 30.0 * k
	var leveys := sarake * 3.0 + 10.0 * k
	_view.draw_colored_polygon(PackedVector2Array([c + normaali * leveys, c + normaali * leveys + suunta * pituus,
		c + suunta * pituus, c]), Color(1.0, 1.0, 1.0, 0.65))
	_view.draw_line(c, c + suunta * pituus, kehys, 2.0 if mittari else 1.5)
	_view.draw_line(c + normaali * leveys, c + normaali * leveys + suunta * pituus, Color(kehys, 0.6), 1.0)
	for pn in PANOS_MAX + 1:
		var oikea := pn % 2 == 1
		var x0 := (leveys - sarake - 2.0 * k) if oikea else 2.0 * k
		if pn == 2:
			x0 += sarake + 2.0 * k
		var alku := range_of(E_MIN, pn) * ppm
		var loppu := minf(range_of(E_MAX, pn) * ppm, pituus)
		if alku >= pituus:
			continue
		if pn == _mittari_panos:
			_view.draw_colored_polygon(PackedVector2Array([c + normaali * x0 + suunta * alku, c + normaali * (x0 + sarake) + suunta * alku,
				c + normaali * (x0 + sarake) + suunta * loppu, c + normaali * x0 + suunta * loppu]), Color(0.3, 0.3, 0.3, 0.16))
		var ulko := x0 + sarake if not oikea else x0  # merkit laidasta sisäänpäin
		var sisaan := -1.0 if not oikea else 1.0
		var e := E_MIN
		var viim_luku := -999.0  # luvut vain, jos tilaa (asteikko tihenee suurimman kantaman päässä)
		while e <= E_MAX + 0.1:
			var d := range_of(e, pn) * ppm
			if d <= pituus:
				var q := c + suunta * d + normaali * (x0 if not oikea else x0 + sarake)
				var iso := int(e) % 50 == 0
				var suunta_n := normaali * (1.0 if not oikea else -1.0)
				_view.draw_line(q, q + suunta_n * sarake * (0.45 if iso else 0.22), musta, 1.0)
				if iso and absf(d - viim_luku) > 13.0 * k:
					viim_luku = d
					_view.draw_string(font, q + suunta_n * sarake * 0.5 + suunta * 3.0 * k + Vector2(-4, 3) * k, "%d" % int(e),
						HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * k), musta)
			e += 10.0
		var otsake := c + suunta * maxf(alku - 12.0 * k, 4.0 * k) + normaali * (x0 + sarake * 0.35)
		_view.draw_string(font, otsake + Vector2(-4, 4) * k, "P%d" % pn, HORIZONTAL_ALIGNMENT_LEFT, -1, int(10 * k),
			musta)
	for nro in PERUSSUUNNAT.size():  # nimet viivaimen päälle, jotta ne näkyvät aina
		var paa: Vector2 = ruutu.call(taso_piste(BASE_S, SEKTORI_SADE, nro))
		_view.draw_string(font, paa + Vector2(-50, -5) * k, "PS %d  %s" % [nro + 1, suunta_text(PERUSSUUNNAT[nro])],
			HORIZONTAL_ALIGNMENT_CENTER, 100 * k, int(13 * k), musta)
	# Korjausneliö iskemän kohdalla: läpinäkyvä korjauspaperi, joka keskeistetään korjattavaan pisteeseen (vanha neula)
	# ja suunnastetaan TJ:ltä maaliin. Ruudukon akselit ovat tulenjohdon komennon akselit: katselinjan suunnassa
	# pituus metreinä (J = jatka ylöspäin, L = lyhennä) ja sitä vastaan sivu piiruina (O = oikealle, V = vasempaan).
	# Sivuviivojen väli metreinä riippuu TJ:n etäisyydestä maaliin (piiru = n. etäisyys / 955).
	var tjp: Vector2 = ruutu.call(_tj)
	if _on_korjaus:
		var aktiivi := _taso_vaihe == YMPYRA
		var yv := Color(0.1, 0.1, 0.1)
		var akseli := kartalla(_ympyra, 1.0)
		var ak := Vector2(akseli.x, -akseli.y)  # katselinjan suunta ruudulla (TJ -> maali)
		var nvec := Vector2(-ak.y, ak.x)  # oikealle (O) katselinjasta
		var vp: Vector2 = ruutu.call(_vanha_neula)
		var r_tj := maxf(_ot_matka, 100.0)
		var piiru_m := r_tj * MIL  # yhden piirun leveys maastossa TJ:n etäisyydellä
		# Korjausneliö on oikeasti neliö: yhtä suuri maastossa kumpaankin suuntaan, jolloin se asettuu iskemän
		# ympärille eikä veny pitkäksi suikaleeksi tason halki. Sivuviivat ovat piiruja, mutta piirun leveys
		# maastossa riippuu TJ:n etäisyydestä, joten piiruväli valitaan niin, että viivoja ei tule tiheään.
		var puoli := 200.0  # neliön puolikas (m) kumpaankin suuntaan
		var n_pit := puoli * ppm
		var n_sivu := puoli * ppm
		var sivu_askel := 200.0
		for ehdokas: float in [10.0, 20.0, 50.0, 100.0, 200.0]:
			if ehdokas * piiru_m >= 25.0:  # viivojen väli vähintään 25 m maastossa
				sivu_askel = ehdokas
				break
		var sivu_max := floorf(puoli / piiru_m / sivu_askel) * sivu_askel
		var kulma := func(a: float, b: float) -> Vector2: return vp + ak * a + nvec * b
		_view.draw_colored_polygon(PackedVector2Array([kulma.call(n_pit, -n_sivu), kulma.call(n_pit, n_sivu), kulma.call(-n_pit, n_sivu),
			kulma.call(-n_pit, -n_sivu)]), Color(0.6, 0.6, 0.6, 0.1))
		var pit := -200.0
		while pit <= 200.1:  # J/L-viivat (poikittain katselinjaan nähden) 50 m:n välein, luvut 100 m:n välein
			var d := pit * ppm
			var iso := int(absf(pit)) % 100 == 0
			_view.draw_line(vp + ak * d - nvec * n_sivu, vp + ak * d + nvec * n_sivu,
				Color(yv, (0.85 if aktiivi else 0.6) if iso else 0.3), 2.5 if pit == 0.0 else (1.5 if iso else 1.0))
			if iso and pit != 0.0:
				_view.draw_string(font, vp + ak * d + nvec * n_sivu + Vector2(5, 3) * k, "%s%d" % ["J" if pit > 0.0 else "L", int(absf(pit))],
					HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 * k), yv)
			pit += 50.0
		var sivu := -sivu_max
		while sivu <= sivu_max + 0.1:  # O/V-viivat katselinjan suuntaisina; luvut joka toiselle
			var d2 := sivu * piiru_m * ppm
			var iso2 := int(absf(sivu) / sivu_askel) % 2 == 0
			_view.draw_line(vp + nvec * d2 - ak * n_pit, vp + nvec * d2 + ak * n_pit,
				Color(yv, (0.85 if aktiivi else 0.6) if iso2 else 0.3), 2.5 if sivu == 0.0 else (1.5 if iso2 else 1.0))
			if iso2 and sivu != 0.0:
				_view.draw_string(font, vp + nvec * d2 + ak * n_pit + Vector2(-10, -5) * k, "%s%d" % ["O" if sivu > 0.0 else "V", int(absf(sivu))],
					HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 * k), yv)
			sivu += sivu_askel
		# Katselinja TJ:ltä neliön läpi ja kärki maaliin päin: näin suunnastuksen osuvuus näkyy heti.
		_view.draw_dashed_line(tjp, vp, Color(yv, 0.7), 1.5, 7.0 * k)
		_view.draw_colored_polygon(PackedVector2Array([vp + ak * n_pit, vp + ak * (n_pit - 14 * k) + nvec * 6 * k,
			vp + ak * (n_pit - 14 * k) - nvec * 6 * k]), yv)
		# Korjattava piste neliön keskellä: siitä korjataan (tarkemmat kuin 50 m / 50 piirua arvioidaan silmämääräisesti).
		var mv := Color(0.05, 0.05, 0.05)
		_view.draw_rect(Rect2(vp - Vector2(6, 6) * k, Vector2(12, 12) * k), mv, false, 2.0)
	# Tulenjohdon paikka (merkitty tasolle ilmoituksen mukaan).
	_view.draw_colored_polygon(PackedVector2Array([tjp + Vector2(0, -9) * k, tjp + Vector2(-8, 6) * k, tjp + Vector2(8, 6) * k]), musta)
	_view.draw_string(font, tjp + Vector2(10, 5) * k, "TJ", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * k), musta)
	# Lukuikkuna lukupisteen (neula tai sääkorjattu kohta) kohdalla: valitun panoksen koro (tai ei kanna). TJ-merkin ja korjausneliön päällä.
	if mittari and absf(_varsi_nakyva - _varsi) < 1.0:  # kun viivain on kääntynyt neulan kohdalle
		var dm := _varren_matka()
		var lukema := "ei kanna"
		if dm >= range_of(E_MIN, _mittari_panos) and dm <= range_of(E_MAX, _mittari_panos):
			lukema = "%d" % int(roundf(e_for(dm, _mittari_panos)))
		var ik := c + suunta * dm * ppm + normaali * (leveys + 34.0 * k)
		MG.box(_view, Rect2(ik - Vector2(34, 11) * k, Vector2(68, 22) * k), Color(1, 1, 1, 0.95), int(4 * k), 0, kehys, 1)
		_view.draw_string(font, ik + Vector2(-34 * k, 5 * k), "P%d: %s" % [_mittari_panos, lukema], HORIZONTAL_ALIGNMENT_CENTER,
			68 * k, int(11 * k), musta)
	# Heitin ja neula.
	_draw_tappi(c, k)  # mittarin keskitappi: paperin läpi vaneriin
	var n: Vector2 = ruutu.call(_neula)
	var neula_vari := Color(0.85, 0.1, 0.1) if _taso_vaihe == NEULA else Color(0.55, 0.1, 0.1)
	if _taso_vaihe == NEULA:
		_view.draw_arc(n, 12.0 * k, 0, TAU, 24, Color(0.85, 0.1, 0.1, 0.5 + 0.4 * sin(_t * 6.0)), 2.0)
	_draw_neula(n, k, _taso_vaihe != NEULA, neula_vari)
	if not _saa.is_empty() and _taso_vaihe != SAA:  # neulan piste siirrettynä sääkorjauksen verran: tästä arvot
		var sp: Vector2 = ruutu.call(_lukupiste())
		var sininen := Color(0.1, 0.3, 0.75)
		_view.draw_line(n, sp, sininen, 1.5)
		_view.draw_arc(sp, 5.0 * k, 0, TAU, 16, sininen, 1.5)
		_view.draw_string(font, sp + Vector2(7, -4) * k, "sää", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 * k), sininen)


## Suuntaajan mittarit: käsky sanoina ja numeroina, kollimaattorinäkymä (suuntalaatta palloineen, apukeppi ja hiusristikko;
## kahden etäisyyden palkit ja tarkkuus), suunnan asteikko turvakulman rajoineen, korotus- ja sivukupla ja aikapalkki.
## Suuntaimen läpi katsominen: pyöreä rajaus, hiusristikko piirukaluineen, käsky ja nuppien arvot, kuplat ja aika.
const TAHTAYSSILMA := Vector3(-0.32, 0.87, 0.35)  # suuntaajan silmän paikka: laatta ja apukeppi mitataan siitä
const APU_VASEMMALLA := Vector3(-1.6, 0, -1.6)
const APU_VASEMMALLA_NOJA := 0.45
const APU_FOV := 57.0  # apusuuntaajan näkymä heittimeen


## Suuntaajan ja apusuuntaajan näkymä. Suuntaaja katsoo heittimen takaa suuntaimen yli: rummut käännetään ja kollimaattorin
## viiva tähdätään samassa kuvassa. Kuplat ovat kummallakin suurennettuina vasemmassa alakulmassa.
func _draw_sight(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var c := s * 0.5
	var pic := sight_picture()
	var rummut := not apu and not (phase == "suuntaus" and _lay_step > 0)  # oikein merkittyihin rumpuihin ei palata
	if not apu:
		_draw_kollimaattori(s, k)
	var act_s := not apu and ((phase == "suuntaus" and _lay_step == 0) or (phase == "kasky" and _dial_s_on))
	var act_e := not apu and ((phase == "suuntaus" and _lay_step == 0) or (phase == "kasky" and _dial_e_on))
	var ala := _suuntaimen_ala(s)
	_suuntain3d.paivita(Vector2i(ala.size), -(tube_e - sight_e) / 12.0, tilt / 8.0, apu, not (apu and vaikea()))
	if apu:  # suurennoksesta viiva oikeaan suuntaimeen
		var laite: Vector2 = _cam.unproject_position(_ikkunan_kohta(Vector3(0.02, -0.11, 0))) * (s / Vector2(_vp.size))
		var kulma := Vector2(ala.position.x, clampf(laite.y, ala.position.y + 12 * k, ala.end.y - 12 * k))
		_view.draw_line(laite, kulma, Color(1.0, 0.85, 0.4, 0.8), 2.0 * k, true)
		_view.draw_circle(laite, 4.0 * k, Color(1.0, 0.85, 0.4))
		_draw_kampien_nappaimet(s, k, font)
	MG.box(_view, ala, Color(0.04, 0.05, 0.04, 0.82), int(8 * k), 0, Color(1.0, 0.85, 0.4, 0.8), int(2 * k) if apu else 0)
	if apu:
		if _hehku != null:
			_hehku.emission_energy_multiplier = 0.55 + 0.35 * sin(_t * 5.0)
	elif rummut:
		_draw_lukemat(s, k, font, act_s, act_e)
	_view.draw_texture_rect(_suuntain3d.get_texture(), ala, false)
	_draw_suuntaajan_tiedot(s, k, font, c, pic)


## Apusuuntaajan kampien näppäimet kampien vieressä: vuorossa oleva kullanvärisenä.
func _draw_kampien_nappaimet(s: Vector2, k: float, font: Font) -> void:
	var vuorossa := _vuorossa_kampi()
	for m: Array in [["korotusruuvi", "KORKO ↑↓", -1.0], ["sivuruuvi", "SIVU ←→", 1.0]]:
		var p: Vector2 = _cam.unproject_position(_heitin.to_global(_heitin.get_meta(m[0]))) * (s / Vector2(_vp.size))
		var r := Rect2(p + Vector2(m[2] * 112.0 - 55.0, -14.0) * k, Vector2(110, 28) * k)
		r.position.x = clampf(r.position.x, 6.0 * k, s.x - r.size.x - 6.0 * k)
		var oma: bool = m[0] == vuorossa
		MG.box(_view, r, Color(0.04, 0.05, 0.04, 0.8), int(6 * k), 0)
		_view.draw_string(font, r.position + Vector2(0, 20 * k), m[1], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(16 * k),
			Color(1.0, 0.85, 0.4) if oma else Color(0.8, 0.8, 0.74, 0.8))


## Suuntaimen lukemat laitteen alla; käännettävä lukema kullanvärisenä.
func _draw_lukemat(s: Vector2, k: float, font: Font, sivu_vuorossa: bool, koro_vuorossa: bool) -> void:
	var alla: Vector2 = _cam.unproject_position(_ikkunan_kohta(Vector3(0.03, -0.215, 0))) * (s / Vector2(_vp.size))
	var rivit := [["SIVU  %s  ←→" % suunta_text(dial_s), sivu_vuorossa], ["KORO  %d  ↑↓" % int(roundf(dial_e)), koro_vuorossa]]
	for i in 2:
		var r := Rect2(alla.x + (i * 176 - 172) * k, alla.y + 8 * k, 168 * k, 32 * k)
		MG.box(_view, r, Color(0.04, 0.05, 0.04, 0.86), int(6 * k), 0)
		_view.draw_string(font, r.position + Vector2(0, 23 * k), rivit[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(18 * k),
			Color(1.0, 0.85, 0.4) if rivit[i][1] else Color(0.8, 0.8, 0.74))


## Kuplien suurennoksen alue ruudulla.
func _suuntaimen_ala(s: Vector2) -> Rect2:
	if apu:  # suuntaimen vieressä oikealla, sekuntikellon ja oikean alakulman laatikon välissä
		var k := s.y / 720.0
		var koko := Vector2(minf(390.0 * k, s.x * 0.45), (190.0 if kosketus else 225.0) * k)
		return Rect2(Vector2(s.x - koko.x - 16.0 * k, 200.0 * k), koko)
	if kosketus:
		return Rect2(s.x * 0.02, s.y * 0.3, s.x * 0.22, s.y * 0.2)
	return Rect2(s.x * 0.015, s.y * 0.74, s.x * 0.22, s.y * 0.2)


## Kollimaattorin ikkunan piste p (ikkunan keskeltä, m) maailmassa.
func _ikkunan_kohta(p: Vector3) -> Vector3:
	var laite: Node3D = (_parts["suuntain"] as Node3D).get_node("laite")
	return laite.to_global(Suuntain.IKKUNA + p)


## Mihin suunnataan: kiinnityspistelaatta tai suorasuuntauksessa johtajan osoittama maastonkohta.
func _tahtayskohde() -> Vector3:
	return _laatta.global_position + Vector3(0, _laatta_y, 0) if koord() else _tahtayspiste + _stage.global_position


## Kollimaattorin viivan suunta silmästä, kun putki on suunnassa sivu. Oikea kuva: viiva yhtä kaukana laatasta kuin
## apukeppi, eri puolella (suorasuuntauksessa tähtäyspisteessä). Putken suuntavirhe siirtää viivaa siitä.
func _viivan_yaw(silma: Vector3, sivu: float) -> float:
	var suunta := func(p: Vector3) -> float: return atan2(silma.x - p.x, silma.z - p.z)
	var yaw: float = suunta.call(_tahtayskohde())
	if koord():
		yaw = 2.0 * yaw - float(suunta.call(_keppi.global_position))
	return yaw - (sivu - dial_s) * MIL


## Kollimaattorin keltainen viiva laatikon ikkunassa: se näyttää suuntaimen suunnan maastossa (kuin äärettömyydessä),
## joten se verrataan laattaan ja apukeppiin suuntaimen yli. Ikkunan, laatan tai kepin ulkopuolella oleva näytetään nuolella.
func _draw_kollimaattori(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var mittakaava := s / Vector2(_vp.size)
	var ruudulla := func(p: Vector3) -> Vector2: return _cam.unproject_position(p) * mittakaava
	var yla: Vector2 = ruudulla.call(_ikkunan_kohta(Vector3(-0.026, 0.013, 0)))
	var ala: Vector2 = ruudulla.call(_ikkunan_kohta(Vector3(0.026, -0.013, 0)))
	var yaw := _viivan_yaw(_cam.global_position, tube_s)
	var x: float = ruudulla.call(_cam.global_position + _yaw_dir(yaw) * 1000.0).x
	var keltainen := Color(1.0, 0.88, 0.1)
	if x >= yla.x and x <= ala.x:
		_view.draw_line(Vector2(x, yla.y), Vector2(x, ala.y), Color(keltainen, 0.3), 7.0 * k)
		_view.draw_line(Vector2(x, yla.y), Vector2(x, ala.y), keltainen, 2.0 * k)
	else:
		var sx := 1.0 if x > ala.x else -1.0
		var tipp := Vector2(ala.x - 8 * k if sx > 0 else yla.x + 8 * k, (yla.y + ala.y) * 0.5)
		_view.draw_colored_polygon(PackedVector2Array([tipp, tipp + Vector2(-sx * 18 * k, -10 * k), tipp + Vector2(-sx * 18 * k, 10 * k)]), keltainen)
	if phase == "suuntaus" and _lay_step > 0 and not vaikea():  # mistä lähdettiin ja mihin suoristuksen jälkeen pitää päätyä
		var merkit := [["lähtö", _lahto_s, Color(0.92, 0.92, 0.88)]]
		if koord():  # suorasuuntauksessa kohde on jo merkitty maamerkin nimellä
			merkit.append(["kohde", dial_s, Color(1.0, 0.85, 0.3)])
		for m: Array in merkit:
			var mx: float = ruudulla.call(_cam.global_position + _yaw_dir(_viivan_yaw(_cam.global_position, m[1])) * 1000.0).x
			var karki := Vector2(mx, yla.y - 54 * k)  # laatan yläreunan yläpuolella
			_view.draw_colored_polygon(PackedVector2Array([karki, karki + Vector2(-7, -13) * k, karki + Vector2(7, -13) * k]), m[2])
			_view.draw_string_outline(font, karki + Vector2(-40, -18) * k, m[0], HORIZONTAL_ALIGNMENT_CENTER, 80 * k, int(13 * k), 5, Color(0, 0, 0, 0.8))
			_view.draw_string(font, karki + Vector2(-40, -18) * k, m[0], HORIZONTAL_ALIGNMENT_CENTER, 80 * k, int(13 * k), m[2])
	var kohteet := [["laatta" if koord() else String(MAAMERKIT[target_i][0]).to_lower(), _tahtayskohde()]]
	if koord():
		kohteet.append(["apukeppi", _keppi.global_position + Vector3(0, _laatta_y, 0)])
	var rivi := 0
	for item: Array in kohteet:
		var p: Vector2 = ruudulla.call(item[1])
		if _cam.is_position_behind(item[1]) or p.x < 0.0 or p.x > s.x:  # ruudun ulkopuolella: nuoli reunaan
			var sx := -1.0 if p.x < s.x * 0.5 else 1.0
			var tipp := Vector2(s.x * 0.5 + sx * (s.x * 0.5 - 20 * k), s.y * 0.45 + rivi * 40 * k)
			_view.draw_colored_polygon(PackedVector2Array([tipp, tipp + Vector2(-sx * 18 * k, -10 * k), tipp + Vector2(-sx * 18 * k, 10 * k)]), Color(1.0, 0.85, 0.3))
			_view.draw_string(font, tipp + Vector2(-sx * 26 * k - (90 * k if sx > 0 else 0.0), 5 * k), item[0], HORIZONTAL_ALIGNMENT_LEFT, 90 * k, int(15 * k), Color(1.0, 0.9, 0.5))
			rivi += 1
		elif not koord():  # johtajan osoittama tähtäyspiste
			_view.draw_arc(p, 16 * k, 0, TAU, 48, Color(1.0, 0.85, 0.3), 2.5 * k, true)
			_view.draw_string(font, p + Vector2(-100, -24) * k, MAAMERKIT[target_i][0], HORIZONTAL_ALIGNMENT_CENTER, 200 * k, int(14 * k), Color(1.0, 0.85, 0.3))


## Käsky, tarkkuus ja aikapalkki kummankin näkymän päällä.
func _draw_suuntaajan_tiedot(s: Vector2, k: float, font: Font, c: Vector2, pic: Dictionary) -> void:
	# Käsky ja tarkkuus pienessä laatikossa oikeassa alakulmassa, jottei se peitä suuntaimen kuvaa. Puhelimella napit
	# ovat kulmissa, joten siellä laatikko on alhaalla keskellä.
	var top := Rect2(s.x - 246 * k, s.y - 92 * k, 230 * k, 76 * k)
	if kosketus:
		top.position = Vector2(c.x - top.size.x * 0.5, s.y - 92 * k)
	var x0 := top.position.x + 14 * k
	var good := absf(pic.asym) <= sallittu_virhe()
	var acc: float = pic.acc
	var acc_col := Color(0.4, 1.0, 0.5) if good else (Color(1.0, 0.85, 0.4) if acc > 50.0 else Color(1.0, 0.45, 0.35))
	var unsafe := tube_s < SECTOR.x or tube_s > SECTOR.y
	MG.kentta(_view, top, k)
	_view.draw_string(font, Vector2(x0, top.position.y + 28 * k), "KÄSKY  %s   %d" % [suunta_text(ordered_s), int(ordered_e)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * k), Color(1.0, 0.85, 0.45))
	# Vaikealla tarkkuusprosentti ei ole näkyvissä: symmetria arvioidaan silmällä, kuten suuntaimen takana oikeasti.
	# Turvakulman ylitys näkyy silti punaisena: se on turvallisuusasia.
	if unsafe:
		_view.draw_string(font, Vector2(x0, top.position.y + 58 * k), "TURVAKULMA YLITETTY", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(1.0, 0.35, 0.3))
	elif not vaikea() and phase == "suuntaus" and _lay_step == 1:
		# Paljonko kampea on vielä käännettävä puoliväliin (→ pienentää sivulukemaa, ks. ohjaus).
		var puoleen := roundi((ordered_s - suoristettu_s()) * 0.5)
		var puolivalissa := absf(ordered_s - suoristettu_s()) <= sallittu_virhe() * 0.8
		_view.draw_string(font, Vector2(x0, top.position.y + 58 * k), "PUOLIVÄLISSÄ" if puolivalissa else "PUOLIVÄLIIN %s %d" % ["→" if puoleen > 0 else "←", absi(puoleen)],
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(0.4, 1.0, 0.5) if puolivalissa else Color(1.0, 0.85, 0.4))
	elif not vaikea():
		_view.draw_string(font, Vector2(x0, top.position.y + 58 * k), "TARKKUUS %d %%" % int(acc), HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), acc_col)
	if suuntausaika() == INF:
		return
	var f := clampf(_lay_clock / suuntausaika(), 0, 1)
	var tr := Rect2(top.position.x, top.position.y - 14 * k, top.size.x, 8 * k)
	_view.draw_rect(tr, Color(0.2, 0.2, 0.18))
	_view.draw_rect(Rect2(tr.position, Vector2(tr.size.x * f, tr.size.y)), Color(0.4, 0.85, 0.3).lerp(Color(0.95, 0.25, 0.15), f))


## Kiikarinäkymä: kaksi pyöreää näkökenttää mustan maskin sisällä ja piiruasteikko (10 piirun välein, numerot 20:n välein).
func _draw_binoculars(s: Vector2, k: float) -> void:
	var c := s * 0.5
	var rad := minf(s.y * 0.47, s.x * 0.34)  # leveys on 2,84 × säde: mahtuu myös pystyruutuun
	var ca := c + Vector2(-rad * 0.42, 0)
	var cb := c + Vector2(rad * 0.42, 0)
	# Maski: musta kaikkialla paitsi kahden ympyrän alueella (monikulmio reunasta).
	var n := 48
	var outline := PackedVector2Array()
	for i in n + 1:
		var a := PI * 0.5 + PI * i / n
		outline.append(ca + Vector2(cos(a), sin(a)) * rad)
	for i in n + 1:
		var a := -PI * 0.5 + PI * i / n
		outline.append(cb + Vector2(cos(a), sin(a)) * rad)
	var fpx := (s.y * 0.5) / tan(deg_to_rad(_cam.fov) * 0.5)  # kiikari 4,5°, TJ 9°, paljas silmä 24°
	var pm := fpx * MIL  # px / piiru
	if sormitila():
		_draw_sormimitta(s, k, pm)
	else:
		_mask(outline, s)
	var font := ThemeDB.fallback_font
	if not sormitila():
		_draw_piiruasteikko(c, rad, pm, k)
	_draw_kiikarin_lukemat(c, rad)
	# Suorasuuntauksessa iskemän hetkellä pituusvirhe (sarjan jälkeen se on TÄHYSTYS-laatikossa). Tulenjohdon näkymässä
	# vaikealla poikkeama mitataan itse, joten havainto kertoo vain osuman maaliin.
	if _last_obs != "" and phase in ["havainto", "kasky", "ammunta"] and not _impacts.is_empty() and (_obs_sarja == "" if not koord() else not vaikea() or _last_obs.begins_with("MAALISSA")):
		_view.draw_string_outline(font, Vector2(0, s.y - 96 * k), _last_obs, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(22 * k), 6, Color.BLACK)
		_view.draw_string(font, Vector2(0, s.y - 96 * k), _last_obs, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(22 * k), Color(1.0, 0.92, 0.6))


## Sormimitan reunat ja nimi. Käsi itse on 3D-malli (sormimitta.gd); reunamerkit kertovat mitan leveyden piiruina.
func _draw_sormimitta(s: Vector2, k: float, pm: float) -> void:
	var font := ThemeDB.fallback_font
	var tapa: Dictionary = Sormimitta.TAVAT[_mittatapa]
	var puoli: float = float(tapa.piirut) * pm * 0.5
	var y := s.y * 0.5 - 6.0 * k
	for sd: float in [-1.0, 1.0]:
		var x := s.x * 0.5 + sd * puoli
		_view.draw_line(Vector2(x, y - 14 * k), Vector2(x, y + 10 * k), Color.BLACK, 4.0 * k)
		_view.draw_line(Vector2(x, y - 13 * k), Vector2(x, y + 9 * k), Color(1.0, 0.92, 0.6), 2.0 * k)
	var teksti := "%s = %d piirua" % [tapa.nimi, int(tapa.piirut)]
	var koko := int(17 * k)
	_view.draw_string_outline(font, Vector2(0, y - 24 * k), teksti, HORIZONTAL_ALIGNMENT_CENTER, s.x, koko, 6, Color.BLACK)
	_view.draw_string(font, Vector2(0, y - 24 * k), teksti, HORIZONTAL_ALIGNMENT_CENTER, s.x, koko, Color(1.0, 0.92, 0.6))


## Laserkiikarin piiruasteikko: viivat 10 piirun ja pisteet 5 piirun välein ristikon keskeltä, numerot 20:n välein. Keskellä on
## punainen tähtäysneliö (leveys 5 piirua), jonka kohteen laser mittaa. 1 piiru on noin 1 m kilometrin päässä.
func _draw_piiruasteikko(c: Vector2, rad: float, pm: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	var musta := Color(0.03, 0.03, 0.03, 0.95)
	var tausta := Color(0.9, 0.95, 0.9, 0.6)  # ohut vaalea reuna: viivat erottuvat myös tummaa metsää vasten
	var vaaka := int(rad * 1.2 / pm / 10.0) * 10
	var pysty := int(rad * 0.5 / pm / 10.0) * 10
	var viivat := PackedVector2Array()
	var pisteet := PackedVector2Array()
	for suunta: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var pitka := vaaka if suunta.y == 0.0 else pysty
		var poikki := Vector2(suunta.y, suunta.x).abs()
		for v in range(5, pitka + 1, 5):
			var p := c + suunta * v * pm
			if v % 10 == 0:
				var h := (11.0 if v % 20 == 0 else 7.0) * k
				viivat.append_array([p - poikki * h, p + poikki * h])
			else:
				pisteet.append(p)
			if v % 20 == 0 and suunta.y == 0.0:
				var q := p + Vector2(-20.0, -16.0) * k
				_view.draw_string_outline(font, q, str(v), HORIZONTAL_ALIGNMENT_CENTER, 40 * k, int(14 * k), int(3 * k), tausta)
				_view.draw_string(font, q, str(v), HORIZONTAL_ALIGNMENT_CENTER, 40 * k, int(14 * k), musta)
	_view.draw_multiline(viivat, tausta, 4.0 * k)
	_view.draw_multiline(viivat, musta, 1.8 * k)
	for p in pisteet:
		_view.draw_circle(p, 3.0 * k, tausta, true, -1.0, true)
		_view.draw_circle(p, 1.9 * k, musta, true, -1.0, true)
	var r := 2.5 * pm
	_view.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), LED, false, 1.8 * k)


const LED := Color(1.0, 0.16, 0.1)
## Seitsemän segmentin numerot: ylä, oikea ylä, oikea ala, ala, vasen ala, vasen ylä, keski.
const SEGMENTIT := {"0": 0b0111111, "1": 0b0000110, "2": 0b1011011, "3": 0b1001111, "4": 0b1100110, "5": 0b1101101, "6": 0b1111101,
	"7": 0b0000111, "8": 0b1111111, "9": 0b1101111, "-": 0b1000000}


## Laserin mittaama etäisyys kiikarin punaisella näytöllä, p = tekstin keskikohta.
func _draw_led(teksti: String, p: Vector2, h: float) -> void:
	var w := h * 0.52
	var vali := h * 0.82
	var x := p.x - (teksti.length() * vali + h * 0.3) * 0.5
	var viivat := PackedVector2Array()
	for merkki in teksti:
		var a := Vector2(x, p.y - h * 0.5)
		var kulmat := [a, a + Vector2(w, 0), a + Vector2(w, h * 0.5), a + Vector2(w, h), a + Vector2(0, h), a + Vector2(0, h * 0.5)]
		var maski: int = SEGMENTIT.get(merkki, 0)
		for i in 7:
			if maski & (1 << i):
				var alku: Vector2 = kulmat[i] if i < 6 else kulmat[5]
				var loppu: Vector2 = kulmat[(i + 1) % 6] if i < 6 else kulmat[2]
				var d := (loppu - alku).normalized() * h * 0.07  # rako segmenttien väliin
				viivat.append_array([alku + d, loppu - d])
		x += vali
	_view.draw_multiline(viivat, Color(0, 0, 0, 0.55), h * 0.26)
	_view.draw_multiline(viivat, Color(LED, 0.35), h * 0.2)
	_view.draw_multiline(viivat, LED, h * 0.1)
	var font := ThemeDB.fallback_font
	var fs := int(h * 0.75)
	_view.draw_string_outline(font, Vector2(x, p.y + h * 0.5), "m", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(h * 0.16), Color(0, 0, 0, 0.55))
	_view.draw_string(font, Vector2(x, p.y + h * 0.5), "m", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LED)


## Näkökentän alaosassa vain etäisyys: kiikarissa laserin mittaama, sormimitassa (paljain silmin) tekstinä. Vaikealla pyydettäessä
## vihje. Mitat säteestä: mahtuu myös pystyruutuun.
func _draw_kiikarin_lukemat(c: Vector2, rad: float) -> void:
	var font := ThemeDB.fallback_font
	var mitattu: float = kiikari_lukemat().mitattu
	var rivit := []
	if sormitila():
		rivit.append("ETÄISYYS  %d m" % int(mitattu))
	else:
		_draw_led("%d" % int(mitattu) if mitattu >= 0.0 else "----", c + Vector2(0, rad * 0.62), rad * 0.085)
	if _vihje and vaikea():
		rivit.append(vihje_teksti())
	for i in rivit.size():
		var koko := _mahtuva(rivit[i], int(rad * 0.062), rad * 2.0)
		var p := Vector2(c.x - rad * 1.2, c.y + rad * (0.8 - (rivit.size() - 1 - i) * 0.1))
		_view.draw_string_outline(font, p, rivit[i], HORIZONTAL_ALIGNMENT_CENTER, rad * 2.4, koko, 6, Color.BLACK)
		_view.draw_string(font, p, rivit[i], HORIZONTAL_ALIGNMENT_CENTER, rad * 2.4, koko, Color(1.0, 0.92, 0.6))


## Musta maski kiikarin näkökentän ympärille: reunan monikulmio (outline, myötäpäivään) yhdistetään ruudun kehykseen.
func _mask(outline: PackedVector2Array, s: Vector2) -> void:
	# Ylä- ja alapuolisko erikseen: kumpikin on yksinkertainen monikulmio ruudun reunasta näkökentän reunaan.
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	for p in outline:
		if p.y <= s.y * 0.5 + 0.01:
			up.append(p)
		if p.y >= s.y * 0.5 - 0.01:
			dn.append(p)
	up = _sorted_x(up)
	dn = _sorted_x(dn)
	var poly_up := PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.5)])
	for i in range(up.size() - 1, -1, -1):
		poly_up.append(up[i])
	var poly_dn := PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y * 0.5)])
	for i in range(dn.size() - 1, -1, -1):
		poly_dn.append(dn[i])
	_view.draw_colored_polygon(poly_up, Color(0.01, 0.01, 0.01))
	_view.draw_colored_polygon(poly_dn, Color(0.01, 0.01, 0.01))


## Näkökentän reunan pisteet vasemmalta oikealle: ylä- tai alapuoliskon kaari (uloin piste kullakin x:llä).
func _sorted_x(pts: PackedVector2Array) -> PackedVector2Array:
	var arr := Array(pts)
	arr.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return PackedVector2Array(arr)


func _draw_rike(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.18, s.y - 250 * k, s.x * 0.64, 120 * k)  # alhaalla: vänrikin kupla jää näkyviin
	MG.box(_view, r, Color(0.55, 0.04, 0.03, 0.92), int(14 * k), int(6 * k), Color(1.0, 0.85, 0.3), 3)
	_view.draw_string(font, r.position + Vector2(0, 52 * k), "SEIS! AMMUNTA KESKEYTETTY", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(38 * k), Color(1, 0.97, 0.9))
	var ls := _wrap_lines("%s. Tulitoiminnan valvoja tulee paikalle: harjoitus hylätään." % _rike, r.size.x - 40 * k, int(17 * k))
	for i in ls.size():
		_view.draw_string(font, r.position + Vector2(0, (84 + i * 22) * k), ls[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(17 * k), Color(1, 0.9, 0.75))


## Tulosruutu: arvosana, tehtävät riveittäin ja analyysi (analyysi.gd): mikä meni hyvin ja missä on parannettavaa.
func _draw_result(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var leveys := minf(s.x - 40 * k, 860 * k)
	var teksti_w := leveys - 60 * k
	var vaalea := Color(0.95, 0.94, 0.88)
	var rivit: Array = []  # [teksti, koko, väri, väli ennen]
	for t: String in _tulos.tehtavat:
		for rivi in _wrap_lines(t, teksti_w, int(17 * k)):
			rivit.append([rivi, 17, vaalea, 0])
	for osa: Array in [["MENI HYVIN", _tulos.hyvaa, Color(0.6, 1.0, 0.55)], ["PARANNETTAVAA", _tulos.parannettavaa, Color(1.0, 0.8, 0.45)]]:
		rivit.append([osa[0], 17, osa[2], 12])
		for kohta: String in osa[1]:
			var palat := _wrap_lines(kohta, teksti_w - 18 * k, int(16 * k))
			for i in palat.size():
				rivit.append([("– " if i == 0 else "   ") + String(palat[i]), 16, vaalea, 0])
	var korkeus := 112.0
	for rivi: Array in rivit:
		korkeus += 23.0 + rivi[3]
	var tiivis := minf(1.0, (s.y / k - 60.0) / korkeus)  # pitkä analyysi tiivistyy ruudulle
	var r := Rect2(s.x * 0.5 - leveys * 0.5, maxf(12 * k, (s.y - 40 * k - korkeus * tiivis * k) * 0.5), leveys, korkeus * tiivis * k)
	MG.kentta(_view, r, k)
	var q := k * tiivis
	_view.draw_string(font, r.position + Vector2(0, 36 * q), "KERTAUSHARJOITUS: %s" % _role_name(_oma()).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(24 * q), Color(1.0, 0.88, 0.5))
	_view.draw_string(font, r.position + Vector2(0, 72 * q), "Arvosana: %s  (%d / 100)" % [grade(), int(score())], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(26 * q),
		Color(1.0, 0.6, 0.5) if grade() == "Heikko" else Color(0.6, 1.0, 0.55))
	var y := r.position.y + 104 * q
	for rivi: Array in rivit:
		y += float(rivi[3]) * q
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y), rivi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(float(rivi[1]) * q), rivi[2])
		y += 23 * q
