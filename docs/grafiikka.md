# Hahmot ja grafiikka

Peli on portattu Normipäivä-pelin heitinharjoituksesta. Siinä hahmojärjestelmä palveli koko kylää (kymmeniä asuja,
päähineitä, kampauksia, kenkiä, alastomuutta, hyllyntää ja painumia). Tässä pelissä on kuusi hahmoa, kaikki miehiä
maastopuvussa, joten järjestelmästä on jäljellä vain se osa, jota maastopuku ja armeijan varusteet tarvitsevat.

## Mitä jäi pois

| Pois | Miksi |
|---|---|
| Quaternius-hahmomallin koko haara (`setup`, vaatevarjostin, kenkäverkot, anatomia, hiusverkot) | kaikki hahmot ovat MPFB-runkoja |
| Naisrungot ja ikärungot, 9 ruumiintyyppiä → 2 (`m_norm`, `m_heavy`) | harjoituksessa ei ole muita |
| Paljaan vartalon lisäosat (`*_lisa.glb`), karvoitusmaski ja ihovarjostin | kaikki ovat puettuja; iho on vain kasvoissa ja käsissä |
| Hatut, kampaukset, hameet, rannekello, kassit | varusteina vain kypärä, kuulosuojaimet, kiikari ja heitinryhmän taisteluliivi taskuineen sekä johtajan ja laskijan sirpaleliivi (`scripts/liivi.gd`) |
| Hiusten heilahdus, rintojen ja vatsan hyllyntä, kontaktipainumat | näkyvät vain paljaalla iholla ja pitkillä hiuksilla |
| Ajoneuvokirjasto (2 900 riviä) | maalialueen sotilasajoneuvo (`_lisaa_ajoneuvo`) |
| Pelaajan sininen tuulipuku ja vaihto maastopukuun, oma kangasmateriaali (`_cloth_mat`), lenkkarit | kaikki ovat maastopuvussa alusta asti; yksi kangasmateriaali vähemmän (piirtokutsuja 425 → 417) |

Skriptejä 29 → 15, riviä noin 22 000 → 12 000, assetteja 100 MB+ → 14 MB (myös Quaterniuksen hahmomalli
jäi pois: kypärän sovitukseen tarvitut luiden lepopaikat on laskettu kerran valmiiksi, `Mpfb.Q_ORIGINS`).

## Realistinen ulkoasu

Tavoite on simulaattori, joten pelkistetyt primitiivit on korvattu tekstuureilla ja oikeilla mitoilla.

- **Tekstuurit** (`assets/maasto/`, WebP) ovat pelin omia: `tools/tekstuurit/tee_tekstuurit.py` piirtää neulaskarikkeen,
  sammalen, kuusenoksan, puut, aluskasvit, kaarnan, kiven, kankaan laskokset ja pilvet. Sama siemen antaa samat kuvat.
- **Maa** (`shaders/maasto.gdshader`): verteksiväri kertoo laikun ja tekstuuri pinnan. Karikkeen ja sammalen raja kulkee
  tekstuurin korkeuden mukaan. Sama materiaali on maastolla, maavallilla ja kranaattikuopilla (`Korpi.materiaali`).
- **Puut** (`shaders/kasvi.gdshader`): lähikuusissa havuoksat ovat kaartuvia tekstuuripintoja (`Korpi.oksisto`),
  kaukopuut ja taimet ristikkäisiä levyjä ja vinoja lappeita (`Korpi.levypuu`). Leikkausraja seuraa mipmap-tasoa,
  etteivät kaukaiset puut harvene. Lähimetsä on MultiMeshinä alueittain, joten vain näkyvä maalialue piirtyy.
- **Viholliset** (`scripts/vihollinen.gd`): MPFB-miesrunko mantteleineen, paistettuna animaatioruuduiksi
  (`tools/paista_vihollinen.tscn` -> `vihollinen.res`: seisoo, kävelee, juoksee, maassa, kuolee). Peli vaihtaa verkkoa,
  joten sotilaalla ei ole luurankoa eikä asennonlaskentaa. Noin 3 700 kolmiota hahmoa kohden.
- **Oma ryhmä**: komposiittikypärä maastokankaalla ja leukahihnalla, oliivinvihreät kuulosuojaimet, M05-puvussa
  laskokset ja lahkeissa maata (`shaders/mpfb_cloth.gdshader`), pystykaulus, hihan lippu ja reisitaskut
  (`scripts/maastopuku.gd`) sekä taisteluliivi tai sirpaleliivi (`scripts/liivi.gd`).
- **Valo**: AgX-sävytys, pilvitaivas ja aurinko takaoikealta (`AURINKO`). Sen ja aseman välissä ei kasva puita, ettei
  ryhmä jää metsän varjoon. Forward+-renderöijällä ja laadulla keski tai korkea lisäksi kontaktivarjot (SSAO), hehku ja
  lähimetsän varjot 90 m:iin; selaimessa varjot ulottuvat 40 m:iin eikä puilla ole varjoja.
- **Iskemä**: tulipallo palaa noin sekunnin, minkä jälkeen pääosassa ovat tumma multapatsas ja savu.

## Maastopuvun piirto

Alkuperäinen M91-kuvio laskettiin varjostimessa joka kuvapisteelle: neljä fbm-kutsua eli 12 kohinanäytettä per
kuvapiste, ja jokaisella hahmolla oli oma materiaalinsa. Nyt kuvio (M05) on paistettu kerran tekstuuriksi
(`looks.gd camo_texture`) ja kaikki paidat ja housut käyttävät samaa materiaalia (`camo_material`). Kuvio on
kankaan UV-alueella kerran, joten läiskien koko vastaa oikeaa kuviota, ja mipmapit poistavat kaukaa kimmeltelyn.
M05-kuvion rosoreuna vaatii 1024 × 1024 kuvapistettä; kuva on paistettu valmiiksi, joten se ei hidasta käynnistystä.

Myös iho, silmät, saappaat ja hiukset jaetaan: materiaali haetaan välimuistista avaimella (verkko, runkotyyppi,
väri), joten kuusi hahmoa ei tee 36:ta materiaalia vaan kuusi. Käyttämättömät kampaukset, kengät ja vaatekappaleet
poistetaan luurangosta kokonaan sen sijaan, että ne piilotettaisiin.

## Lavastus

- **Liikkumattomat ryhmät yhdistetään yhdeksi verkoksi** (`build.gd merge`, väri verteksivärinä): ammuslaatikot, laskijan tuliasemataso. Solmuja 1 131 → 462, piirtokutsuja 471 → 425.
- **Pirstoutuvat osat jätetään erilleen** (tynnyrit, pressutaulun palat): kranaatti rikkoo
  niistä lähimmät.
- Sekametsä (noin 1 900 puuta: mänty, kuusi ja koivu) on viisi MultiMeshiä ilman varjoja (yksi piirtokutsu per puulajin
  osa). Heitinaseman reunoilla on puita, mutta ei kameroiden, laskijan eikä suuntalaatan näkölinjalla. Taustan kuorma-auto on poistettu. Heitinkuopan ympärillä on hiekkasäkkien sijaan maavalli (yksi verkko
  verteksiväreillä), joka on edessä matala, jottei se peitä suuntaimen näkölinjaa laattaan; sivuilla ja takana on
  kumpareita (`KUMPAREET`) ja puita lähempänä. Soratiet
  ovat yksi verkko verteksiväreillä. Ampuma-alueen kyltti on poistettu.
- Samankokoiset laatikot, sylinterit ja pallot ovat yksi jaettu mesh ja sama väri yksi jaettu materiaali
  (`build.gd`), joten lavastuksen tuhannet palat eivät tee tuhansia resursseja.

## Kuusikko maaleilla ja heitinasemalla

Jokaisen maalin ympärillä on 46 m:n säteellä korpikuusikkoa (`scripts/korpi.gd`): oma tiheämpi maastoverkko
(neulaskarike, sammalmättäät, vanhat juoksuhaudat) ja 120–150 kuusta, joilla on paljas runko, kuivat oksat ja havua
vasta ylempänä. Rungot ja oksistot ovat kolme muunnosta kumpaakin, MultiMeshinä. Mättäät ja hautavallit ovat vain
kohokuviota: poterossa ja ajoneuvon kohdalla maa on tasainen, joten hahmojen ja iskemien korkeus ei muutu.

Maalin pitää näkyä, joten puuttomia tai lähes puuttomia ovat kiikarin näkölinja edessä, maalikameran suunta
etuoikealla ja tulenjohtajan katselinjat sivuilla (myös yleismetsästä). Mitattuna ruutuaika pysyi 120 fps:n katossa
(M4 Pro); maalinäkymissä on noin 250 000 kolmiota enemmän.

Heitinasemalla on sama maasto ja puusto (`korpi.gd maa(..., true)`). Edessä (suuntalaatan ja apukepin näkölinja),
ruodussa, laskijan luona ja kameroiden linjoilla se on tasaista ja avointa. Maavallien väri tulee samasta
funktiosta kuin ympäröivän maan (`Korpi.vari`). Koko näkymässä kolmioita on aseman metsän jälkeen noin 1,56
miljoonaa (ennen 0,92), ruutuaika noin 8 ms (M4 Pro).

## Paistettu maailma ja kaukomaa

**Lataus.** Maasto, metsä, aluskasvit ja animaatioiden sovitus ovat joka kerta samat, joten ne lasketaan etukäteen
(`tools/paista_maailma.tscn` -> `assets/maasto/maailma.res` ja `maailma_raskas.res`, `mpfb/*_animaatiot.res`) ja luetaan käynnistyksessä suoraan
verkoiksi ja MultiMesh-puskureiksi (`_haettu`). Ajoneuvot arvotaan, joten niiden kohdalle osuvat puut ja kasvit
piilotetaan latauksessa. Puulista katkaisua varten puretaan vasta ensimmäisellä käyttökerralla. Maan tekstuurit ovat
512 px. Mitattuna (kahden ytimen kone ilman näytönohjainta) rakennusvaiheet 2,1–2,6 s → 0,4–0,65 s.

**Maailman koko.** Kevyellä heittimellä tulitehtävät ammutaan panoksilla 0 ja 1 (enintään 840 m), joten maasto ulottuu noin 1,1 km:iin ja
metsä 950 m:iin (`MAAILMAN_REUNA`, `METSAN_REUNA`). Aseman takana metsää on vain 180 m, koska kamera ei näe kauemmas.

**Raskaan maailma.** Raskaan maalit ovat 1,5–2,7 km:n päässä, joten sillä on oma, 3 km syvä maailmansa. Sama koodi laskee sen eri
mitoilla (`_maailman_mitat`, `Raskas.MAALIT`): jyrkkenevä rinne nostaa kaukaiset maalit näkyviin etumaaston metsän yli, ja metsä on
harvempaa kauempana. Maailma vaihtuu, kun vaikeustaso valitaan (`_vaihda_maailma`). Mitattuna (M4 Pro) vaihto kestää noin 0,7 s, ja
aloitusnäkymässä on 4,1 miljoonaa kolmiota (kevyellä 2,6) ja 253 piirtokutsua (230); ruutuaika on kummallakin näytön
120 Hz:n rajalla. Puhelimella tai selaimessa raskasta ei ole mitattu.

**Kranaatin lento.** Rata on paraabeli, joka lähtee putken kulmassa: lakikorkeus on matka × tan(kulma) / 4
(`lakikorkeus`), joten pieni koro lentää korkealta ja putoaa jyrkästi. Lentoaika on pelin lyhennetty vakio. Kamera seuraa
takaviistosta yläpuolelta, ja lennon ajaksi sumu ohenee. Ilmasta näkyvää varten sektorin sivuilla on metsää
(`SIVUMETSAN_PUITA`) ja maailman reunalta jatkuu harva helma utuun asti (`_maan_helma`).

**Kaukomaa.** Väärällä panoksella kranaatti lentää jopa 5,8 km. Sitä varten ei ladata mitään etukäteen: maa
(`_kaukomaan_verkko`) ja noin 1 600 puuta (`_siirra_kaukometsa`) tehdään iskemän ympärille lennon alussa. Jos koko sarja
menee yli 150 m ohi maalista, välinäytös näyttää paikan, johon se putosi.

## Lavastuksen rakennus

Lavastus rakennetaan käynnistyksessä ja uuden harjoituksen alkaessa, joten sen hinta näkyy pelaajalle taukona:
850 → 520 ms.

- **Maasto on indeksoitu verkko:** ruudukon 16 600 kärkeä lasketaan kerran ja kolmiot viittaavat niihin. Ennen
  jokainen ruutu lisäsi kuusi omaa kärkeä SurfaceToolilla (98 000 kärkeä): 135 → 40 ms.
- Loput ajasta on hahmojen luonti (MPFB-rungot, vaatteiden sovitus) ja maastokuvion paistaminen.

## Asennonlaskenta

Hahmon asento (animaatio, IK, nivelrajat, läpimenot) laskettiin joka ruudulla jokaiselle hahmolle: 1,22 ms/ruutu
eli kolmannes koko ruutuajasta, ja siitä 0,93 ms oli läpimenotarkistus (raaja ei saa mennä vartalon läpi).
Tarkistus tehdään nyt joka ruutu vain niille raajoille, joita koodi ohjaa IK:lla, luiden ohituksilla tai otteella
— vain silloin raaja voi osua vartaloon — ja pelkkää animaatiota toistavalle hahmolle joka kuudes ruutu.
Mittaus `--mittaa`-tilassa: asennonlaskenta 1,22 → noin 1,0 ms/ruutu.

Mittaluvut ovat Apple M4 Pro, 1280 × 720, ikkunatila: noin 300 ruutua sekunnissa (3,4 ms/ruutu).

## Ote kranaatista

Panostaja ja lataaja pitävät kranaattia sylinteriotteella (`scripts/ote.gd`, tuotu Normipäivä-pelistä): sormien jaokset
sivuavat rungon pintaa ja sovitetaan hahmon verkkoon (ilman ikkunaa sovitusta ei tehdä). Oikea käsi on rungolla ylempänä
ja vasen alempana, etteivät sormet mene ristiin.

## Juoksu ja korkea polviasento

Asemaanajon juoksu ja panostajan polviasento lasketaan luustolle (`scripts/juoksu.gd`, `character.gd liiku`), ei
animaatiopaketista. `Jog_Fwd` on loikkaa, ja hitaampaan vauhtiin hidastettuna se näytti hidastetulta. Mitat 3,2 m/s vauhdissa:

| | Jog_Fwd | juoksu.gd |
|---|---|---|
| etukeno | 27–36° | 7° |
| lantion pystyliike | 25 cm | 8 cm |
| askeltiheys | 94/min | 167/min |
| olkavarsi | 80° taakse, ei eteen | 44° taakse, 22° eteen |
| kyynärpää | 77–92° | 81–107° |

Tukijalka kulkee taaksepäin hahmon vauhdilla, joten se ei liu'u; vauhdin kasvaessa pitenee askel, ei juuri tahti. Lähtökohtana
ovat juoksun yleiset mitat (etukeno 5–10°, kyynärpää noin 90°, 160–180 askelta minuutissa, tukivaihe alle 40 %).
Valikon taustalla miehistö on jo heittimellä, joten asemaanajo irrottaa aluksi kaikkien kädet ja selän (`aloita`).

## Lataus

Käynnistyksen rakennusvaiheet saa näkyviin diagnostiikka-ajossa (`LATAUS`-rivit, esim. `godot ./ -- --mittaa=1`).

- UAL-animaatioista sovitetaan MPFB-runkoon vain pelin käyttämät (`character.gd KAYTOSSA`); sovitus on GDScriptiä ja
  vei kaikilla animaatioilla ~250 ms.
- Animaatiot luetaan riisutusta tiedostosta `assets/characters/ual_kaytossa.scn` (200 kt: luuranko ja käytetyt
  animaatiot), jonka `tools/riisu_animaatiot.gd` tekee 7 Mt:n UAL-paketista. Alkuperäinen glb on viennistä pois.
- M05-maastokuvio on valmis kuva `assets/characters/maastokuvio.png` (`tools/tee_maastokuvio.gd`); paistaminen
  GDScriptillä vei ~90 ms joka käynnistyksessä.
- Hahmojen rakennus: 400 ms → 136 ms.
- MPFB-rungot luetaan riisutuista tiedostoista `assets/characters/mpfb/*_kaytossa.scn` (`tools/riisu_hahmot.gd`:
  vain käytetyt hiukset, saappaat ja pitkät vaatteet); 1,9 → 1,0 Mt kumpikin, alkuperäiset glb:t viennistä pois.
- Hahmojen tekstuurit häviöllisenä (WebP, laatu 0,7): tuodut tekstuurit 2,1 → 0,4 Mt.
- Maaston verkko: korkeus lasketaan kerran per kärki ja normaalit naapurikärjistä (ennen 4 lisäkutsua): 52 → 23 ms.
- `B.merge` kokoaa indeksoidut taulukot suoraan (ei SurfaceToolia kärki kerrallaan). Kuopan ja maalien ~35 ms on
  ensimmäisen verteksivärimateriaalin sävyttimen käännös, ei yhdistämistä.

## Heittimen putki

Putki on ontto (`_avoin_lierio`, `_putken_sisus`): suun reuna, sisäpinta tummuu mustaksi alaspäin ja kranaatti uppoaa siihen.

**Miehistö.** Suuntaaja ja hänen edessään apusuuntaaja ovat heittimen vasemmalla puolella, lataaja yksin oikealla; panostaja
(`ammusmies`) on lataajan takana laatikkopinon luona ja pitää käsiään seuraavassa kranaatissa.

- **Lataus** (`_lataaja_toimii`) on [Puolustusvoimien videon](https://youtu.be/dPIHImp_vP4?t=62) mukainen. Lataaja on koko ajan
  polvillaan ja ottaa kranaatin panostajalta selkä suorana, jottei kranaatti osu päähän. Suulla hän pitää sitä molemmin
  käsin. HUOMIO-kohdassa (`SUUSSA`) vasen käsi laskeutuu tuen poikkiputkelle, ja päästön jälkeen oikea tuen jalalle
  (`_lataajan_ote`): hän vakauttaa heitintä laukauksen ajan kasvot siihen päin. Panostaja on kyykyssä selkä suorana ja katsoo
  lataajaa. Kranaatin reitti on `_ojenna_kranaatti`, ajat vakioissa `OJENNETTU`…`SUUSSA`. Ote vaihtuu
  pehmeästi edellisestä, myös kämmenen asento (`_ote_alku`). Kierto kestää 3,2 s (`LATAUS_VALI`), ja kranaatti irtoaa
  2,8 s:n kohdalla (`PAASTO`).
- **Johtajan käsimerkit** (`_johtajan_merkki`, tila `_merkki`): käsi sivulla, ylös ja alas samaan aikaan sanojen kanssa. Kiikari
  roikkuu ammunnan ajan rinnalla.
- **Johtajan asento** (`_johtaja_polvillaan`): koordinaattimenetelmässä hän on koko ajan polvillaan. Suorasuuntauksessa hän
  polvistuu sarjan ajaksi ja nousee viimeisen laukauksen lähdettyä tähystämään kiikarilla.
- **Sormimitta** (`scripts/sormimitta.gd`): käsi on oma hahmonsa, joka seuraa kameraa ja luodaan ensikäytössä. Ranteen paikat
  (`TAVAT`) on mitattu mallin verkosta niin, että sormien leveys vastaa piirulukua.
- **Laukauksessa miehistö on suun alapuolella.** Johtaja on silloin polvillaan, ja kaikki kumartuvat (`_suojautuminen`,
  `SUOJA_KUMARRUS`). Sääntö ei ole ehdoton, eikä sitä testata.
- **Tuen jalat.** Suuntaruuvi kääntää putkea, ja jalat pysyvät maassa. Yli `JALKA_VARA` piirun (80) siirrossa apusuuntaaja ja lataaja
  nostavat jalat ja kääntävät ne putken mukana (`_siirra_jalkoja`). Suuntaaja, apusuuntaaja ja lataaja kiertävät jalkojen
  mukana (`_paikka`), joten kädet yltävät koko ampumasektorissa.
- Apusuuntaaja pitää tuen vasemmasta jalasta suuntaimen näkölinjan alapuolelta.

## Raskas heitin

Mallina on 120 KRH 92 ja vetoautona Sisu A2045. Mitat on arvioitu [Wikimedia Commonsin kuvista](https://commons.wikimedia.org/wiki/Category:120_Krh_92):
kahdeksankulmainen vastin ripalevyineen ja syvine kuulakuoppineen, suuntausviivat putkessa, pitkät iskunvaimentimet, kaksipyöräinen alusta,
jonka vetoaisa haarautuu vastimen kannatinvarsiin, sekä vihreä pressulavainen auto.

- `scripts/raskas.gd`: mitat, miehistön paikat, vastin, putken osat, alusta ja auto. Auton ohjaamo ja pressu ovat särmiöitä
  sivuprofiilista (`_sarma`) yhdessä verteksivärisessä verkossa, muut palat yhdistetään (`B.merge`). Vain pyörät ovat omia solmujaan.
- **Sama koodi suuntaa kummankin.** `_aseta_ase` vaihtaa mitat (`_putki_l`, `_jalkapaikat`, `_paikat`…) ja rakentaa heittimen uudelleen;
  kaulus, tuki ja ruuvit syntyvät samassa `_apply_heitin`-funktiossa, paksuus kertoimella `_paksuus`. Raskaan sivupyörä on suuntaimen vieressä
  vasemmalla, koska suuntaaja ei yletä paksun putken yli.
- **Asemaanajo** (`scripts/asemaanajo_raskas.gd`) perii kevyen: hahmojen kulku, askeleet, osoittaminen ja seiväs ovat samat. Auton ja alustan kulku
  lasketaan aloitettaessa taulukoksi: etuakseli ja vetosilmukka seuraavat käyrää, ja takimmainen akseli seuraa vakioetäisyydellä, joten alusta oikoo mutkissa.
  Pyörät pyörivät kuljetun matkan mukaan. Kuljetuksen ajan heittimen paikka ja putken ja tuen asento tulevat sanakirjasta `_ajossa`; tyhjä = asemassa.
- Ajouran puut piilotetaan vain käynnissä olevasta pelistä (`_raivaa_ura`), joten paistettu metsä ei muutu.
- **Tuen jalat** ovat kuljetuksessa taitettuina alaspäin putkea vasten. Putken noustessa ne riippuvat sen edessä ja avataan siitä maahan
  (`JALAT_AUKI`, `JALAT_ALAS`).
- **Lataus ja laukaisunaru.** Kranaatti putoaa putkeen heti (`PUDOTUS`) ja jää pohjalle (`_putkessa`). Johtaja pitää narun kapulaa vasemmassa
  kädessä ja antaa merkit oikealla: HUOMIO kiristää narun, TULTA on nykäisy (`_narukasi`, `_veda_narusta`). Laukaus lähtee samalla hetkellä latauksen
  alusta kuin kevyellä, joten sarjojen tahti ja pisteytys eivät muutu. Naru (`scripts/laukaisunaru.gd`) on yksi MultiMesh. Tähystäessä se on maassa
  johtajan vieressä, koska kiikari vaatii molemmat kädet.
- **Komppania** (`scripts/komppania.gd`): kolme joukkuetta omissa asemissaan, heittimet 1–3, 4–6 ja 7–9. Pelaajan heitin on 2. Paikat tulevat suunnittelukartalta (`scripts/suunnittelu.gd`), ja yleiskuvan kamera sovitetaan niihin. Muiden
  kahdeksan heittimen miehistö ja kalusto on paistettu oman ryhmän hahmoista (`tools/paista_miehisto.tscn` -> `miehisto.res`): yksi verkko
  miehistöä kohden, ei luurankoja. Heittimet, alustat, autot ja kyltit ovat MultiMesheinä. Aja paisto uudelleen, kun hahmot, raskas heitin
  tai sen lataus muuttuvat. Ruudut (`RUUDUT`) vaihtuvat latauksen ja laukauksen mukaan. Puut raivataan asemista ja 1. joukkueen heittimien välistä vain käynnissä olevasta pelistä (`poista_puu`).
- Seisova lataaja: `RASKAS_LATAAJA`. Pyrstö on suulla tavallista syvemmällä (`Raskas.PITO`), jotta hän ylettyy runkoon myös putken ollessa pystyssä.

**Linnoitteet** (`scripts/linnoitus.gd`). Korsu on maakumpu (`maasto`-materiaali), jonka edessä on hirsiseinä, ampuma-aukko ja
kattohirret. Jokainen korsu on oma solmunsa, koska täysosuma vaihtaa sen raunioksi; säkit ja piikkilangat ovat yksi yhdistetty verkko
maalia kohden.

**Suulieska** (`scripts/suuliekki.gd`). Kolme ristikkäistä tasoa putken suunnassa ja kohinasta laskettu liekin kuva, yksi yhteinen
materiaali. Sen ympärillä on hiukkasina tulipatsas, kipinät, suihkuna lähtevä savu ja maasta pölähtävä rengas (`rajahdys.gd
suupurkaus`). Komppanian yleiskuvassa purkaus on moninkertainen, koska oikeankokoinen ei erottuisi 130 m:n päästä, ja savu on
tiiviimpi, yhtenäinen patsas. Oman heittimen savu vaihtuu samankokoiseksi, kun lähikuvasta siirrytään yleiskuvaan.

**Kiinnityspiste.** Raskaan suuntain on korkeammalla, joten laatta on 1,5 m:n korkeudessa (kevyellä 1 m). Muuten kollimaattori
peittäisi laatan pallot, kun putki on pystyssä.

## Räjähdys ja viholliset

- Räjähdys (`_explosion`): tulipallo, musta savu, kipinät ja pölyrengas ovat Normipäivä-pelin lennokintorjunnasta
  (`scripts/rajahdys.gd`, CPUParticles3D), ja niiden päälle tulevat multapatsas, sirpaleet ja vaalea savupylväs. Savu ajautuu
  tuulen (`_tuuli`) mukana. Sama räjähdys on bensaroihussa ja ajoneuvon tuhossa. Materiaalit ovat jaettuja ja esilämmitettyjä.
- Vihollishahmo (`_build_jokko`, ks. Realistinen ulkoasu). Liike
  `_step_viholliset`: kävely juoksuhaudan pätkää pitkin (`korpi.gd MAALIN_HAUDAT`), vain ammuttavan ja seuraavan maalin
  hahmot. Puut, pensaat ja kivet pidetään poissa haudoista.

## Maasto ja kartta

- Maasto (`_h`): heitinasema tasainen, rinne 330 m:stä alkaen, mäkiä ja notkoja aseman takana ja sivuilla (ei
  ampumasektorissa eikä maalien tasalla, jottei tulenjohdon näkölinja peity) ja kolme järveä (`JARVET`, vesi
  `_build_water`).
- Tuliasemataso on pelkkää millimetripaperia (`_draw_ruudukko`), ei maaston karttaa.

## Sujuvuus (selain)

Selaimen Compatibility-renderöijällä nykäykset mitattiin pelin omalla ruutuaikalokilla (`--rendering-method
gl_compatibility`):

- Uuden materiaalin luonti maksoi ~130 ms, kun räjähdys loi kymmeniä kerralla. Efektien materiaalit kierrätetään
  poolista (`_fx_materiaali`), sirpaleiden värit pyöristetään palettiin, räjähdyksen valo on yksi pysyvä valo ja
  rengasverkko jaettu. Esilämmitys (`_esilammita`) luo poolit ja katsoo latauksessa koko alueen yli.
- Sirpaleiden koot pyöristetään 5 cm:iin (verkot välimuistista).
- Laukauksen ja leikkauskohtauksen nykäykset (~140 ms) poistuivat: kahden sarjan mittauksessa ei yhtään yli 40 ms:n ruutua.
- Pysähtyneen lepoasennon hahmoja (ilman IK:ta) ei lasketa uudelleen: asennonlaskenta 1,83 → 1,47 ms/ruutu.

## Hyökkäysmaasto

- **Tiet.** Jokaisella maalilla on oma hyökkäystie (`hyokkaystie`): maalialueen läpi (`Korpi.TIE`) ja esteen reittiä pitkin
  poikittaiselle metsätielle. Tiet ovat kapeita metsäteitä (`shaders/tie.gdshader`): kaksi soraista ajouraa, heinää keskellä
  ja epätasainen reuna, joka sulautuu metsänpohjaan.
- **Metsä.** Ampumasektorin puut (`_sektorin_metsa`) jäävät heittimeltä maaliin vievän näkölinjan alle (`_puun_katto`), joten
  maalit näkyvät kiikarilla. Esteessä heittimeltä ei tähystetä, joten tien varteen lisätään täysikasvuista metsää
  (`_sulun_metsa`), ja tulenjohdon edestä piilotetaan näkölinjan puut (`_raivaa_nako`).
- **Kulku.** Jalkaväki kiertää rungot, kivet ja kannot (`sulku.gd _kierra`).

## Maalialue

**Vihollissotilaat (hahmomaalit).** Talvisodan puna-armeijan jalkamies Säkylän talvi- ja jatkosotamuseon
mallinukkea 10168 mukaillen: polviin ulottuva sarkamantteli, huopikkaat, kangasvyö patruunataskuineen, reppu,
lamppu, ampujan lapaset ja pitkä kivääri M 1891/39 pistimineen. Päässä **piippalakki** (budjonovka): kartiomainen,
kärkeen nouseva kangaslakki, jonka etuläppä on käännetty ylös ja otsassa on punainen tähti. Piippalakki on se
tuntomerkki, josta maali tunnistetaan kiikarissa — teräskypärä ei siihen kelvannut. Hahmon verkko: ks. Realistinen ulkoasu.

**Ajoneuvot.** Maalialueen autot ovat Normipäivä-pelin ajoneuvomalleja (`scripts/vehicles.gd`). Malli ja sävy
arvotaan maalialueittain (paketti-, kuorma-, maasto- ja henkilöauto), jotta kohteet eivät ole keskenään
samanlaisia. `Vehicles.sotilasmaali` vaihtaa siviiliauton kiiltävän lakkapinnan himmeäksi sotilasmaaliksi ja
rekisterikilven mustaksi valkoisin kirjaimin — siviilikilven sinistä EU-kaistaa ei sotilasajoneuvossa ole.
Yli 15 m pitkä kuorma-auto siirretään kauemmas ryhmästä, ettei kori jää hahmomaalien päälle. Malli yhdistää
osansa yhdeksi verkoksi, joten auto on yksi piirtokutsu. Vaurio (`_osu_ajoneuvoon`) syntyy, kun iskemä on
lähellä korin laatikkoa (ei keskipistettä, joten myös kuorma-auton pää kelpaa): reiät osuvat verkon pintaan osuman
puolelle, paloja ja joskus pyörä irtoaa, ja läheltä keulaan osunut hajottaa moottorin: auto pysähtyy ja alkaa
savuta (`_hajota_moottori`). Perään osunut sytyttää perän, mutta auto jatkaa matkaansa. Seuraava osuma pysähtyneeseen autoon
tai palavaan perään tuhoaa sen (`_tuhoa_ajoneuvo`) kuten Normipäivän lennokin: kaksoisräjähdys, osumakohdasta
ulospäin repeytynyt ja sen ympäriltä nokeentunut kori (`pelti.gd repeama`, `shaders/noki.gdshader`; muu maali jää näkyviin), lentäviä paloja, vieriviä pyöriä ja 90 s palava hylky. Tuho on vain näkyvä eikä kaada hahmoja.
Raskaan kranaatti räjäyttää ne kerralla.
Panssari saa kipinöitä, naarmuja ja lommoja: lommo painetaan vaunun omaan verkkokopioon (`pelti.gd lommo`), jonka kolmiot jaetaan vain
osuman kohdalta, ja väri vaihtuu reunasta metalliksi ja pohjasta noeksi. Täysosuman viisi lommoa lasketaan noin 15 ms:ssa (M4 Pro). Siviiliautojen kyljissä olleet mainoskyltit on poistettu tuodusta tiedostosta.

**Maaston yksityiskohdat** (`_build_yksityiskohdat`): heinätuppaat, kanerva, pensaat, kivet, kannot, kaatuneet
rungot, vanhat kranaattikuopat ja hiekkasäkkipoterot. Jokainen laji on yksi yhdistetty verkko ja yksi MultiMesh
kaikille maaleille, eli kahdeksan piirtokutsua. Ne väistävät maamerkkiä ja ajoneuvoa, ja iskemä pyyhkii kasvit
kohdaltaan. Maaston verkon rivit ovat maalien kohdalla 11 m:n välein, jotta matalat esineet istuvat pintaan.

**Katkeavat puut.** Maalialueella on 24 puuta ryhmän takana ja etuvasemmalla (ei kiikarin, tulenjohdon eikä
maalikameran näkölinjalla). Ne ovat samoissa MultiMesheissä kuin muu metsä. Iskemä (`_katko_puut`, säde `PUU_R`)
piilottaa puun osat ja tekee tilalle tyngän ja kaatuvan latvan (`_katkaise`), kumpikin yhdeksi verkoksi yhdistettynä.
Maahan osuva latva (`_puu_maahan`) kaataa alle jäävät hahmot, sytyttää bensatynnyrin ja painaa ajoneuvon katon;
osa katkenneista latvoista ja katkeamissäteen viereisistä pystypuista syttyy (`_sytyta_puu`, enintään `PALAVIA_PUITA` yhtä
aikaa), palaa 20–35 s ja hiiltyy. Pystypuu vaihdetaan MultiMeshistä omiksi solmuiksi vasta syttyessään.

**Suora osuma hahmomaaliin** (`_hajota_hahmo`, `SUORA_HAHMOON`) hajottaa sen varusteiksi ja kankaan paloiksi; kauempana hahmo kaatuu.
Testi: `godot --headless ./ -- --tuhotesti`.

**Räjähdys ja savupilvi.** Iskemä mallinnetaan oikean kranaatin iskemän mukaan: matala ja leveä tulipallo maan
tasolla, siitä nouseva kapea ja tiivis multapatsas ja sen jatkeena korkea, vaalea savupylväs, joka levenee vasta
nokassaan sieneksi ja ajautuu tuulessa. Tulipallosta sinkoaa hehkuvia kipinäviiruja ja tummia kappaleita kaarina.
Savupylväs jää näkymään tähystykseen, joten iskemän erottaa kiikarilla kaukaakin.

**Harjoituksen johtajan oranssi takki.** Vänrikki erottuu ryhmästä oranssista huomiotakista: paidan materiaali on
`looks.gd huomiotakki_material` (sama kangasvarjostin kuin maastopuvulla, mutta yksivärinen oranssi ja hihassa
heijastinnauha), housut ovat tavallista maastokuviota. Materiaali on jaettu, ei hahmokohtainen. Takki korvaa
aiemman heijastinliivin, joka oli erillisistä paloista rakennettu kappale hahmon päällä eikä istunut vartalolle.

## Tasauskuplat

Koro- ja sivukuplan suurennos (`scripts/suuntain3d.gd`) on tehty suuntaimen ja oikeiden vesivaakojen valokuvien mukaan:
oliivinvihreä valurunko, jonka maali on kulunut (`shaders/kulunut_maali.gdshader`), kiinnitysruuvit ja lasiputki
(`shaders/lasiputki.gdshader`): neste tummuu reunoihin, rajaviivat ovat mustia renkaita ja kuplalla on tumma taittoreuna.
Kaikki lasketaan varjostimissa; valokuvia ei ole pelissä.

## Suuntain

Suuntaimen malli (`scripts/suuntain.gd`) on tehty KRH SNT:n valokuvan mukaan: kahdeksankulmainen runko, messinkirengas,
pyöristetty alakisko, harjatut asteikot ja mikrometrikiekon takana pisaranmuotoinen osoitinlevy. Palat yhdistetään
aineittain (maali, musta, metalli), joten jokaisella on oma pintansa ilman omaa piirtokutsua joka palalle. Kulunut maali on
`shaders/suuntaimen_maali.gdshader`.
