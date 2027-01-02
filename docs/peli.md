# Harjoituksen kulku ja ohjaus

## Kulku

1. **Varustus.** Ryhmä on alusta asti M05-maastopuvussa ja kypärässä, suojaimet kaulalla. Kun ensimmäinen tulitehtävä alkaa, vänrikki
   komentaa "Kovapanosammunta alkaa, suojatkaa kuulonne!" ja suojaimet menevät päähän.
2. **Vaikeustaso, menetelmä ja rooli.** Ensin vaikeustaso (tutustuminen, vaikea kevyt tai vaikea raskas), sitten suorasuuntaus
   tai koordinaattimenetelmä ja lopuksi heittimenjohtaja, suuntaaja, apusuuntaaja tai (koordinaattimenetelmässä)
   laskija.
   Valinta tehdään ←/→ ja vahvistetaan Enterillä, tai napautetaan (klikataan) korttia. Muut roolit hoitaa NPC-miehistö, joka toimii oikein:
   harjoituksen virheet tulevat pelaajan omista komennoista ja suuntauksesta.
3. **Asemaanajo** (`scripts/asemaanajo.gd`). Alkuvalikossa tuliasema on tyhjä. Kun harjoituksen johtaja käskee asemaan,
   heittimen johtaja ja panostaja juoksevat ensin: johtaja osoittaa vastimen paikan, ja panostaja
   asettuu sen kohdalle korkeaan polviasentoon rintama perussuuntaan. Koordinaattimenetelmässä johtaja lähtee sitten viemään puna-valkoista kiinnityspisteseivästä
   etumaastoon, siirtyy sivuttain kohdalle ja iskee sen maahan; suorasuuntauksessa hän siirtyy paikalleen. Apusuuntaaja
   tuo vastimen, jolloin panostaja väistyy, ja lyö sen paikalleen, suuntaaja tuo tuen ja antaa sen apusuuntaajalle, ja
   lataaja tuo putken vastimeen ja tukeen. Laatta ja apukeppi (vain koordinaattimenetelmä) tulevat näkyviin
   tulitehtävän alkaessa ja suuntain ensimmäisessä suuntauksessa. Ryhmä tietää tehtävänsä: asemaanajossa ei puhuta
   alun käskyn jälkeen, ja vaiheet kerrotaan vain tekstinä. Suuntaaja lähtee vasta, kun vastin on lyöty paikalleen. Kestää 18 s, koordinaattimenetelmässä 23 s; Enter
   ohittaa. Raskaalla heittimellä asemaanajo on toinen, ks. [Raskaan heittimen asemaanajo](#raskaan-heittimen-asemaanajo).
4. **Kolme tulitehtävää:** haarukointi puupinon luona, toinen suunta tynnyreillä ja kiireellinen tehtävä
   pressutaululla. Jokaisen sarjan jälkeen nähdään osumat maalissa ja kaatuneet hahmomaalit.
   Suorasuuntauksessa aloitetaan aina peruslukemista (ks. Suorasuuntauksen aloitus). Koordinaattimenetelmässä kartta-arvio
   maalista arvotaan joka kerta (sivu ±40 piirua, etäisyys ±110 m), joten ensimmäinen sarja osuu
   sattumanvaraisesti ja voi osua heti. Kerta-ammunnassa kranaatti putoaa ampuma-arvojen osoittamaan kohtaan, ja
   vain suuntauksen virheet vaikuttavat. Tehoammunnassa (vähintään 2 kranaattia) jokaisella kranaatilla on lisäksi
   satunnaishajonta (keskihajonta 8 m etäisyydessä ja 3 piirua sivussa). Pelaaja suuntaajana vaikuttaa omalla
   tarkkuudellaan; NPC-suuntaaja suuntaa käsketyt arvot tarkasti, joten silloin ratkaisevat arvot. Johtaja näkee
   osumat kiikarissa (Välilyönti / KIIKARI); ruudulle niitä ei jätetä. Kiikari on johtajan ja laskijan käytössä koko
   tulitehtävän ajan, myös kranaatin lennon aikana — silloin kiikarinäkymä korvaa kranaatin seurantakameran.
   Kun sarja on lähtenyt putkesta, näkymä siirtyy maalialueelle, ja iskemät nähdään niiden tapahtuessa.
   Jos pelaaja kuitenkin pitää kiikaria silmillä iskemän hetkellä, hän näkee ja kuulee räjähdyksen silloin — eikä
   sitä näytetä enää uudelleen maalialueella. Kranaatti räjähtää siis vain kerran. Suorasuuntauksessa tähystys kertoo iskemästä
   vain, montako metriä se oli lyhyt tai pitkä — sivun johtaja mittaa ja korjauksen laskee itse pöytäkirjaan. Tulitehtävässä on 6 kranaattia: osuman jälkeen tehoammunta
   jatkuu, kunnes viimeinenkin on ammuttu. Tehtävä päättyy aiemmin, jos kaikki maalialueella ovat kaatuneet toisen
   tuliannoksen (sarjan) jälkeen tai myöhemmin. Esteessä kranaatteja on 15.
   Tuuli (0–7 m/s, suunta satunnainen) kuljettaa räjähdysten savua. Iskemiin tuuli ja lämpötila vaikuttavat vain
   sääsanoman tehtävissä (ks. Sääsanoma), joissa ne voi laskea ampuma-arvoihin. Maalialueet ovat korpikuusikkoa: sammalmättäitä, vanhoja juoksuhautoja ja paljaita
   runkoja. Viholliset (vanhan neuvostotyylin jalkaväkeä, pelin
   omia tyyliteltyjä hahmoja) ovat hajallaan juoksuhaudoissa (siksak-etuhauta, takahauta ja yhdyshaudat; ammuslaatikot hautojen päissä, maamerkki
   takana, ajoneuvo vieressä), liikkuvat hautaa pitkin ja kaatuvat osumasta; lähelle osunut räjähdys saa eloonjääneet
   juoksemaan hautaa pitkin poispäin, joten tehoammunnan on tultava nopeasti. Maalialueiden ympärillä kasvaa kuusikko
   noin 170 m:n säteellä; näkölinja heittimelle on auki, ja tulenjohtajan sivulinjoilla on vain taimikkoa. Jokaisella maalialueella
   on sotilasajoneuvo (paketti-, maasto-, henkilö- tai kuorma-auto). Lähelle osunut kranaatti vaurioittaa ne
   osuman puolelta (reikiä, irtopaloja, joskus pyörä). Moottoriosuma
   pysäyttää auton savuamaan, peräosuma sytyttää perän mutta auto jatkaa matkaansa, ja seuraava osuma räjäyttää sen.
   Suora osuma hajottaa myös vihollishahmon.
   Puut katkeavat keskeltä, kun kranaatti tai bensaräjähdys osuu lähelle: latva kaatuu iskemästä poispäin ja tynkä jää. Osa puista syttyy palamaan.
   Kaatuva puu kaataa alle jäävät viholliset ja sytyttää bensatynnyrit.
   Kranaatti valuu putkeen ("suuih") ja lähtee ("pum"); räjähdys kuuluu läheltä, kun kamera seuraa kranaattia, ja
   heittimelle viiveellä (ääni kulkee noin 340 m/s); kuulosuojaimet vaimentavat. Ääneen puhutaan
   vain heittimenjohtajan komento-osat (tulikomentoja, panos, perussuunta, sivu, koro, komento) ja jokaiselle kranaatille
   LATAA, HUOMIO ja TULTA sekä harjoituksen johtajan käskyt "Heitinryhmä, asemaan!" ja "Kovapanosammunta alkaa, suojatkaa kuulonne!", rauhallisesti ja nopeasti.
   Heittimenjohtajana kuulet laskijan ampuma-arvot ja joukkueenjohtajan ampumiskomennon. Laskijana kuulet tulenjohdolta
   radiolla tulikomennon: "tulikomentoja", maalin koordinaatit numeroina ja NATO-aakkosin ("kolme viisi Whiskey, November Mike, ...") ja korjaukset
   ("vasemmalle kolmekymmentä, jatka neljäkymmentä") ja viimeisenä ampumiskomento. Taso aukeaa itsestään, kun radiosta kuuluu "tulikomentoja". Ilmoitus katkeaa, kun ryhmälle aletaan komentaa;
   muut repliikit ovat puhekuplissa. Sivu ja koro kootaan kahdesta äänitteestä (`scripts/komennot.gd`, äänet
   `tools/aanet/tee_komennot.py`). Suuntaaja katsoo
   heittimen takaa suuntaimen yli: putki on oikealla, KRH SNT -suuntain (`scripts/suuntain.gd`) sen vasemmalla puolella ja
   apusuuntaaja vasemmalla. Rummut käännetään samassa kuvassa, ja asteikot kääntyvät lukemien mukana. Kollimaattori ei
   suurenna: keltainen viiva näkyy mustan laatikon ikkunassa, ja sitä verrataan laattaan ja apukeppiin suuntaimen yli
   (→ vie putkea ja viivaa oikealle). Kuplat ovat suurennettuina vasemmassa alakulmassa, lasiputket kuluneessa oliivinvihreässä rungossa kuten oikeassa suuntaimessa. Apusuuntaaja katsoo heitintä tuen puolelta ryhmä paikoillaan: korkokampi (pylvään
   vaihteessa) ja sivukampi (tanko pylvään alapäästä jalkaan) on ympyröity, kampien kääntö liikuttaa putkea ja
   suuntainta (liioiteltuna), ja kuplat näkyvät suurennettuina vasemmalla.

   | Rooli | Säätimet | Tietokoneen ohjaama pari |
   |---|---|---|
   | suuntaaja | suuntaimen sivu ja koro (←→, ↑↓), sitten suuntakampi (←→), jolla kollimaattori tähdätään; Enter | apusuuntaaja tasaa kuplat |
   | apusuuntaaja | korkokampi (↑↓) ja sivukampi (←→), joilla kuplat tuodaan keskelle; Enter. Näkymä on hänen silmistään tuen edestä: vuorossa oleva kampi hehkuu (korkokampi heti, sivukampi vasta, kun suuntaaja on puolivälissä ja kysyy "Onko?"; vaikealla vain käännettäessä), ja kuplat ovat suurennettuina suuntaimen vieressä edestä katsottuna, sivu vasemmalla ja koro oikealla | suuntaaja kääntää rummut (ensin sivu heti sen kuultuaan, sitten koro) ja suuntakammen |

   Kun rummut ovat oikein, niihin ei enää palata: jäljellä on suuntaus yhdessä apusuuntaajan
   kanssa. Rumpujen merkintä ei liikuta heitintä. Se liikkuu vasta tähtäyksen jälkeen, kun putkea siirretään kammella.
   Suuntaaja kääntää putken puoliväliin ja kysyy "Onko?". Apusuuntaaja tasaa ensin sivukuplan ja sitten korokuplan ja
   kuittaa kummankin erikseen: "On – on!". Jos kupla ei ole keskellä, hän on siitä hiljaa. Suoristus siirtää putken loput (puolivälisääntö). Katse kääntyy
   kollimaattorin mukana, joten viiva pysyy laatikossa ja jäljellä oleva matka näkyy maastossa; tutustumistasolla lähtö ja
   kohde on merkitty. Suuntaus kelpaa 5 piirun tarkkuudella (vaikealla 3), ja ohi mennyttä saa korjata viisi kertaa;
   suuressa siirrossa suuntaaja käskee siirtää jalat.

   Jos laatta tai apukeppi on kuvan ulkopuolella, reunan nuoli näyttää sen suunnan. Aloitusnäkymässä näkyy koko
   heitinasema: maavallin sisällä heittimenjohtaja, suuntaaja, lataaja ja panostaja, jonka vieressä ammuslaatikon
   kannella on tulitehtävän 6 kranaattia panostettuna pinossa (kranaatti häviää, kun panostaja ottaa sen; esteessä
   kansi täytetään, kun se on tyhjä). Laskija seisoo
   tuliasematasonsa ääressä vallin ulkopuolella huutomatkan päässä, ja harjoituksen johtaja (vänrikki,
   oranssi huomiotakki) seuraa tilannetta laskijan vieressä.
   Nimetyt henkilöt näkyvät sukunimellä, ja nimen perässä on arvomerkki: harjoituksen johtaja on vänrikki (yksi
   ruusuke), heittimenjohtaja ja laskija alikersantteja (kaksi kulmaa), suuntaaja korpraali (yksi kulma) ja muut
   heitinmiehiä (ei merkkiä).
5. **Tulos.** Tulitehtävästä jatketaan suoraan seuraavaan. Harjoituksen lopuksi tulosruutu näyttää arvosanan, tulitehtävät
   riveittäin ja analyysin (`scripts/analyysi.gd`): mikä meni hyvin ja missä on parannettavaa. Havainnot lasketaan
   mitatuista luvuista: haarukointiin menneet kranaatit, vaikutus maalissa, kirjausvirheet, merkkien ajoitus ja esteet,
   suuntaajalla ja apusuuntaajalla sivu- ja korovirhe, hylätyt ja toistetut suuntaukset sekä ajat. Laskijalla on
   sääsanoman laskemiseen 4 minuuttia lisäaikaa, ja yliaika vie enintään 20 pistettä.

   Puhekuplissa on vain komennot, toistot ja ilmoitukset. Muu palaute (esim. miksi suuntaus ei kelpaa)
   on tekstinä kerrontalaatikossa.

## Tulimuodot

Koordinaattimenetelmässä jokaisen tulitehtävän alussa arvotaan tulimuoto.
Suuntaajalla ja laskijalla se on **normaali** (haarukointi ja tehoammunta), **isku**, **peite**, **ryöppy** tai kevyellä **este**, ja
vänrikki ilmoittaa muun kuin normaalin tehtävän alussa. Heittimenjohtajalla kolme tehtävää saavat kukin eri muodon, ja joukkueenjohtaja
ilmoittaa komento-osan:

| Tulimuoto | Komento-osa | Milloin TULTA |
|---|---|---|
| normaali, este | AMPUKAA | heti, kun kranaatti on suulla |
| isku | AMPUKAA | heti, kun kranaatti on suulla; viimeinen yhteislaukauksena harjoituksen johtajan "TULTA"-komennosta |
| peite | AMPUKAA | kuten isku |
| ryöppy | AMPUKAA | heti, kun kranaatti on suulla; ei yhteislaukausta lopuksi |
| tuloaika | TULO ja kellonaika, AMPUKAA ("TULO 12.04.35, KOLME KERTAA AMPUKAA") | tuloaika − laskijan ilmoittama lentoaika (kello tilanneruudussa) |
| yhteislaukaus | LATAA | ensimmäinen laukaus joukkueenjohtajan "TULTA"-komennosta, loput heti, kun ehdit komentaa |

Suorasuuntauksessa on vain normaali.

Osuman jälkeen **peitteessä** ammutaan sama määrä kuin iskussa (4 kranaattia putkea kohti), mutta laukaukset jakautuvat tasaisesti 75 m
leveälle ja 28 m syvälle alalle, jolla vihollinen makaa hajallaan. **Ryöppy** on 3 nopeaa kranaattia putkea kohti suojautumatonta
vihollista vastaan: hahmot seisovat hautojen ulkopuolella ja juoksevat hautoihin ensimmäisestä räjähdyksestä.

Muodot ovat samat kevyellä ja raskaalla. Lähde on Pasi Kesselin *Tykistö taistelee tulellaan*
([Doria](https://www.doria.fi/handle/10024/144136)), joka kertoo ohjesääntöjen historiasta: tuli-isku on 100 × 100 m ja 60 s, tulipeite
100 × 300 m samalla laukausmäärällä ja enintään 2 min, tulieste 300 × 300 m kaksinkertaisella määrällä. Tykistön ja heittimistön
tulimuodot ovat samat, vain laukausmäärä vaihtelee. Tuliryöppy hyväksyttiin 1990-luvulla tulilajiksi suojautumatonta vihollista vastaan.
Nykyisiä laukausmääriä ei löytynyt julkisista lähteistä, joten pelin määrät ja peitteen ala (neljäsosa mitoista) ovat pelin omia.

Tuloajan muoto ("TULO 13:15 4 KE AM": ensimmäiset iskemät maalissa tasan silloin) on harrastajalähteestä
([Tulenjohdon perusteita tarkka-ampujalle](http://oppejatarkka-ammunnasta.blogspot.com/2016/04/tulenjohdon-perusteita-tarkka-ampujalle.html)),
ei virallisesta ohjeesta.

## Heittimenjohtajan merkit

**LATAA** tulee jokaiselle kranaatille itsestään: kun suuntaaja on VALMIS, ryhmä vie
kranaatin putken suulle ja pitää sen siinä TULTA-merkkiin asti. Liian aikaiseen merkkiin lataaja vastaa "Ei vielä!". Heittimenjohtajana annat merkit **HUOMIO** ja **TULTA**,
kumpikin Enterillä. Annat ne jokaiselle laukaukselle niin nopeasti kuin ehdit (esteen ensimmäisen sekuntikellon mukaan). Iskun viimeinen
laukaus on yhteislaukaus. Yhteislaukaustehtävässä vain ensimmäinen laukaus on yhteislaukaus.

**Yhteislaukaus** käskee aina joukkueen- tai harjoituksenjohtaja (vänrikki), myös kun pelaaja on laskija tai suuntaaja:
kun kranaatti on suulla, vänrikki komentaa "HUOMIO!", kaikki heittimet huutavat "HUOMIO!", ja vasta sitten tulee
"TULTA!", jonka kaikki toistavat. Heittimenjohtajana huudat oman heittimesi HUOMIO:n ja TULTA:n Enterillä; TULTA ei
tule, ennen kuin olet huutanut HUOMIO.
Sarjan jälkeen johtaja ilmoittaa joukkueenjohtajalle esim. "TOINEN AMPUNUT KOLME KERTAA". Iskua ei voi johtajana
ohittaa.

Ajoitusvirhe vähentää tehtävän pisteitä, ja syy näkyy tekstinä. Sallittu poikkeama (tutustuminen / vaikea): AMPUKAA
4 / 2,5 s kranaatin ehdittyä suulle, tuloaika ±4 / ±2 s, yhteislaukaus ±1 / ±0,6 s. Esteessä TULTA-merkki
pysäyttää sekuntikellon. Tutustumistasolla ohjerivi näyttää seuraavan merkin nimen, mutta ei hetkeä. Luvut ovat pelin
omia.

## Sekuntikello

**Tutustumistasolla ei ole aikarajoja**: kello näyttää vain kuluneen ajan, eikä hitaus vähennä pisteitä (esteessä ja
tuloajassa hetki tulee silti tehtävästä itsestään). Alla olevat ajat koskevat vaikeaa tasoa.

Kello mittaa aikaa komennon alusta. Vihreä sektori on tavoiteaika ja punainen sen ylitys. Esteessä ja
tuloajassa korjauskomennon aika lyhenee samalla siirtosäännöllä kuin suuntaajalla: pieni siirto enintään 15 s. Ilman
tavoiteaikaa koko kehä on vihreä. Laskijalla kello on aina tuliasematason vieressä ja heittimenjohtajalla pöytäkirjan vieressä ja
ampumanäkymässä, suorasuuntauksessa myös suuntaajalla. Puhelimella heittimenjohtajan kello on samassa kohdassa kuin laskijan.

| Tilanne | Tavoiteaika | Kello pysähtyy |
|---|---|---|
| este | hetki, jolloin este vielä ehtii | laskijan komento, VALMIS tai TULTA |
| tuloaika (johtaja) | TULTA-hetki: tuloaika − lentoaika | TULTA |
| suorasuuntaus, johtaja | 47 s tulitehtävän ensimmäiselle komennolle, 34 s toiselle, siitä eteenpäin 29 s (miehistön työ vie 9–12 s); alkaa alusta joka tehtävässä | ensimmäinen TULTA |
| suuntaaja ja apusuuntaaja | siirron suuruuden mukaan: 12 s + 1 s / 15 piirua sivua + 1 s / 50 piirua koroa, enintään 45 s (20/20 → 14 s, 120/80 → 22 s, 350/200 → 39 s) | VALMIS |
| muut | ei ole | laskijan komento tai TULTA |

Johtajalle kello näyttää myös, montako sekuntia suuntaus valmistui ajoissa tai myöhässä (viimeistään 3 s ennen
TULTA-hetkeä, jotta kranaatti ehtii suulle). **Toiminnan nopeus** pisteytetään suorasuuntauksessa: johtajalta lähtee
piste jokaisesta tavoiteajan ylittäneestä sekunnista (enintään 20 komentoa kohti), ja suuntaajalta kaksi.

## Isku

Iskutehtävässä
maalialueelle tulee 18 hahmomaalia lisää (yhteensä 24), ja osuman jälkeen ei ammuta tehoammuntaa jäljellä olevilla
kranaateilla vaan **isku**. Muuten ammutaan tavallinen tehoammunta. Rauhan
aikana se on 4 kranaattia putkea kohti (oikeasti 18), koordinaattimenetelmässä kolmelta putkelta 12.
Isku ammutaan tulitehtävän 6 kranaatista: jos haarukointiin on mennyt yli 2, isku on vajaa ja siinä ammutaan kaikki
jäljellä olevat, viimeinen aina yhteislaukauksena (yksikin kranaatti ammutaan yhteislaukauksena). Jos vasta kuudes
kranaatti osuu, iskua ei ammuta.
Aikarajaa ei ole: muut kuin viimeinen ammutaan niin nopeasti kuin pystytään ja viimeinen yhteislaukauksena harjoituksen
johtajan käskystä "TULTA". Heittimenjohtajana annat jokaisen laukauksen merkit itse.
Viimeisen yhteislaukauksen jälkeen näytetään putken suu, sitten kranaatit taivaalla ja lopuksi iskemät
maalialueella (ellei asetuksissa ole valittu, ettei maalialuetta näytetä). Tulitehtävä päättyy iskuun. Enter pohjassa ohittaa ammunnan.
Iskun kesto ei kerrytä
aikapisteiden vähennystä.

## Tulikomento

```
tehtävä        – panos       – perussuunta – sivu                       – koro                    – komento
TULIKOMENTOJA! – ensimmäinen – kaksi       – kolmekymmentäyksi yksi nolla – viisisataakaksikymmentä – kerran ampukaa!
```

Puhutaan vain numerot: osien nimiä (panos, perussuunta, sivu, koro) ei sanota, koska osa selviää komennon rakenteesta.
Komento annetaan kokonaan, kun jokin arvo muuttuu. Jos arvot eivät muutu, tulenjohto, laskija ja heittimenjohtaja
sanovat vain TULIKOMENTOJA ja ampumiskomennon, esim. "TULIKOMENTOJA – ESTE, AMPUKAA". Laskija ilmoittaa ampuma-arvot heittimenjohtajalle samassa
järjestyksessä ("nollas – kaksi – ..."). Komennon jälkeen jokaiselle
kranaatille komennetaan LATAA, HUOMIO ja TULTA.

Sivuttaissuunta kirjoitetaan kahtena lukuna väliviivalla ("31-50" = 3150 piirua) ja sanotaan satojen osa lukuna ja
loppuosa numero kerrallaan ("kolmekymmentäyksi-viisi-nolla"). Koro sanotaan kokonaisena ("viisisataakymmenen"). Piiru on 1/6000 ympyrää. Koro on piiruina pystysuorasta:
pieni koro = putki pystyssä, suuri koro = matalampi putki, joka ampuu kauemmas (pelin arvot 200–750; 750 = 45° =
suurin kantama).
Ryhmä ei toista komentoja; muu toiminta ("Onko?", "On – on!", "VALMIS!") näkyy puhekuplissa.

**AMPUKAA** tarkoittaa, että ammutaan niin nopeasti kuin pystytään, **LATAA**, että ladataan ja odotetaan lupaa.
Johtaja antaa laukaisun myös kädellä, polvillaan: **LATAA** oikea käsi sivulla, **HUOMIO** käsi ylös, kun kranaatti on suulla
ja miehistö valmis (siihen asti lataaja pitää kranaattia molemmin käsin, ja vasta nyt vasen käsi laskeutuu tuelle), ja **TULTA** käsi alas, jolloin lataaja päästää kranaatin ja
tukee heitintä molemmin käsin. Koordinaattimenetelmässä johtaja pysyy polvillaan, suorasuuntauksessa hän nousee sarjan
jälkeen tähystämään. Komennot annetaan jokaiselle laukaukselle
(ks. Heittimenjohtajan merkit).

### Tulikomentopöytäkirja (johtaja)

Johtajan komennot kirjataan tulikomentopöytäkirjaan: vaaka-A4-lomake, jonka taulukossa ovat korjaus (mitä muuttunut
sivu ja koro tekevät maastossa, esim. "oik. 30 / pid. 50" metreinä), panos,
perussuunta (1 tai 2; suorasuuntauksessa aina 1), sivu, koro, sivu- ja korokorjaus edelliseen, valmius- ja ampumiskomento ("2 KE AM" = kaksi
kertaa ampukaa) ja a-kulutus. Ensimmäinen komento on kirjattu valmiiksi peruslukemista ja lähtee vasta
Enterillä. Seuraava rivi on edellisen kopio, jota korjataan: ←/→ siirtyy solusta toiseen (panos, perussuunta, sivu, koro, ampumiskomento), ↑/↓ muuttaa lukua (sivu ja
koro piiru kerrallaan, Shift 10 piirua, ampumiskomento 1–5; koordinaattimenetelmässä ampumiskomento tulee joukkueenjohtajalta
eikä sitä muuteta) ja Enter hyväksyy solun; viimeinen Enter antaa komennon.
Johtaja sanoo kaikki osat järjestyksessä. Komento
on "suuntaa, lataa, ampukaa": heitin ampuu, kun suuntaaja on VALMIS. Kranaatteja on 6 tulitehtävää kohden.
Kiikari toimii lomakkeen päällä. Lomakkeessa ei ole aputekstejä.

Myös laskijan komennot kirjataan pöytäkirjaan. Painikkeella Pöytäkirja (P, puhelimella KIRJA) tehtävän annetut komennot
saa näkyviin: laskijalla koko tehtävän ajan, johtajalla komennon antamisen jälkeen. Enter tai sama painike sulkee.

### Vaikeustaso: tutustuminen, vaikea kevyt tai vaikea raskas

**Tutustuminen** on opastettu: pöytäkirjassa näkyy korjaus metreinä, sarjan iskemät näytetään välinäytöksessä
tilastoineen ja suuntaajalle näytetään kollimaattorikuvan mitatut välit ja tarkkuusprosentti. Tehoammunnassa
vanhoilla arvoilla heitintä ei suunnata uudestaan: suuntaaja ilmoittaa suoraan VALMIS.

**Vaikea** vastaa oikeaa harjoitusta: pöytäkirjan korjaussarakkeessa on metrien sijaan vain **OILI** (sivua lisätty,
oikealle) tai **VAPO** (sivua vähennetty, vasemmalle), tarkkuuslukema ja sarjan tilasto ovat poissa, ja heitin
suunnataan joka laukaukselle. Tasausruuvi kiertää heitintä hieman myös sivussa, joten suuntaus ja tasaus toistetaan
vuorotellen, kunnes kumpikin on kohdallaan.

**Vaikea kevyt** ammutaan samalla 81 mm:n heittimellä kuin tutustuminen. **Vaikea raskas** on sama vaikea harjoitus 120 mm:n
heittimellä (120 KRH 92:n mukaan), jonka kuorma-auto vetää asemaan. Säännöt ja komennot ovat samat; näissä on eroa:

- Asemaanajo on oma kohtauksensa (alla).
- Heitin kuuluu kranaatinheitinkomppaniaan: kolme joukkuetta omissa asemissaan, kussakin kolme heitintä (1–3, 4–6 ja 7–9). Sinun heittimesi
  on numero 2. Koordinaattimenetelmässä suunnittelet ensin joukkueiden paikat kartalla (alla). Ensimmäisen tulitehtävän alussa näkyy yleiskuva, jossa heittimet on numeroitu, ja asemissa on numerokyltit.
  Kuka ampuu, riippuu menetelmästä (ks. Heitinjoukkue ja komppania).
- **Maalit ovat kaukana ja linnoitettuja** (`scripts/linnoitus.gd`): tukikohta 2 100 m:n, etuvartio 1 500 m:n ja komentopaikka 2 700 m:n
  päässä. Juoksuhautojen lisäksi niissä on 2–4 hirsikorsua maakumpujen alla, säkkirintasuoja ja kaksi piikkilankaestettä. Korsu
  sortuu vain täysosumasta; sortuneet näkyvät sarjan tilastossa ja tulosruudussa, mutta eivät
  vaikuta pisteisiin.
- Estettä ei ammuta: tulimuodot ovat muut (ks. Tulimuodot).
- Suorasuuntaus alkaa maalin panoksella (2 tai 3), ja korotaulukossa ovat panokset 2–4 ja etäisyydet 1 000–3 000 m. Maamerkki on maalin
  suunnassa 620 m:n päässä, ja kiikari suurentaa kaksi kertaa enemmän kuin kevyellä.
- Tuliasemataso on millimetripaperilla mittakaavassa **1:20 000**: 1 mm = 20 m, 5 mm = 100 m ja 1 cm = 200 m (arkki noin
  26 × 20 cm, 3,2 kertaa kevyen tasoa laajempi maastossa). Neulaa asetettaessa tasosta näkyy neulan mukana siirtyvä osa, jossa
  neula siirtyy 10 m eli puoli milliä (Shift 100 m), ja mittarilla koko arkki, jossa ruutuluvut ovat kilometriviivoilla.
- Kantamat panoksittain ovat 750, 840, 1 700, 2 900, 4 900 ja 7 300 m (koro 750). Lento kestää noin 25–40 s.
- Lataaja ottaa kranaatin rintaansa vasten, punnertaa sen siitä suulle ja pudottaa heti putkeen. Kranaatti ei lähde itsestään: **johtaja laukaisee
  vetämällä laukaisunarusta** TULTA-merkillä. HUOMIO-merkin voi antaa, kun kranaatti on kolahtanut putken pohjalle.
- Hahmomaalit kaatuvat 12 m:n säteellä iskemästä (kevyellä 8 m). Räjähdys on isompi, katkaisee puita laajemmalta ja kuuluu
  matalampana.

#### Raskaan heittimen asemaanajo

`scripts/asemaanajo_raskas.gd`. Kuorma-auto ajaa soratietä aseman taakse heitin kuljetusalustalla perässään ja pysähtyy, ja ryhmä hyppää
lavalta. Johtaja osoittaa vastimen paikan ja panostaja polvistuu sen kohdalle kuten kevyellä. Suuntaaja irrottaa
alustan koukusta, ja auto ajaa pois. Suuntaaja ja lataaja työntävät heittimen vastin edellä poteroon. He nostavat vetoaisan
ylös, jolloin vastin laskeutuu maahan, ja apusuuntaaja lyö sen paikalleen. Apusuuntaaja ja panostaja nostavat putken pystyyn ja
kallistavat sen eteen. Tuen jalat ovat taitettuina alaspäin putkea vasten, ja ne avataan siitä maahan. Lopuksi alusta vedetään poteron taakse, johon se jää harjoituksen ajaksi.
Koordinaattimenetelmässä johtaja lähtee viemään seivästä, kun heitintä työnnetään, ja iskee sen maahan putken noston jälkeen. Kestää 30 s, koordinaattimenetelmässä 33 s; Enter ohittaa.

**Piirukiikari tai sormimitta** (F, puhelimella napissa on seuraava mittatapa) vaihtuu milloin tahansa tähystäessä, ja
valinta pysyy. Järjestys on kiikari, yksi sormi (30 piirua) ja kolme sormea (100 piirua). Maalin etäisyys näkyy
kummassakin koko ajan. Sormimitassa kiikari putoaa
kaulalle ja maalia katsotaan paljain silmin suoran käden yli: sivupoikkeama arvioidaan käden leveydestä. Toimii
kummallakin vaikeustasolla; H näyttää vaikealla vihjeen myös sormitilassa.

**Laserkiikari.** Kiikarin ja tulenjohdon näkymässä on vain piiruasteikko ja laserin mittaama etäisyys punaisella näytöllä
(5 m:n tarkkuus); tilanneruutu on silloin piilossa. Asteikon viivat ovat 10 piirun ja pisteet 5 piirun välein ristikon
keskeltä, kuten sotilaskäytön laserkiikareissa (Vectronix Vector). Piiru on 1/6000 ympyrästä eli noin 1 m kilometrin
päässä: leveys (m) = piirut × etäisyys (km). Kun iskemä näkyy 40 piirua maalista oikealle 500 m:n päässä, se on 20 m sivussa,
ja sivukorjaus tulee suoraan piiruina.

**Suorasuuntauksen aloitus.** Kummallakin tasolla aloitetaan heittimen peruslukemista: sivu 30-00, koro 500.
Johtaja osoittaa paikan ja etäisyyden ("Vihollinen ison männyn kohdalla, 600 m!"), ja ryhmä suuntaa heittimen
siihen peruslukemilla. 30-00 osoittaa siis maamerkkiin, josta maali on 20–30
piirua sivussa. Tulikomennossa sivu on aluksi aina 30-00, ja
johtaja määrää koron etäisyyden mukaan. Maamerkki (iso mänty, iso kivi tai
kelo, `MAAMERKIT`) näkyy suuntaimesta aina, vaikka vihollinen ei näkyisi. Suuntaajana se on korostettu suuntaimessa:
siihen suunnataan ensin peruslukemilla ja sen jälkeen jokainen korjaus. Kiinnityspistettä (laatta ja apukeppi) ei
viedä asemaan suorasuuntauksessa lainkaan. Johtajan
pöytäkirjan alla on suorasuuntauksessa kummallakin tasolla korotaulukko: ampumaetäisyys ja sen koro panoksilla 0–2. Panoksella 0 koro on sama kuin etäisyys metreinä; muiden panosten luvut
ovat pelin omia. Taulukkoa luetaan kiikarin tai sormimitan näyttämällä maalin etäisyydellä. Iskemistä kerrotaan vain
pituusvirhe: vaikealla karkea arvio ("Iskemät noin 100 m lyhyet", 50 m:n tarkkuus), tutustumisessa 10 m:n
tarkkuudella.

Vaikealla kiikari ei kerro poikkeamaa valmiina, vaan se mitataan: pidä ristikko maalissa ja lue asteikolta, montako piirua
iskemä on sivussa. Korjaus on saman verran vastakkaiseen suuntaan. Koordinaattimenetelmässä katsotaan tulenjohdon
paikalta, ja laser mittaa sen, kumpi on lähempänä ristikkoa, maali vai iskemä (enintään 10 piirun päässä, muuten "----"): käännä
ristikko ensin maaliin ja sitten iskemään; lukemien ero on etäisyysvirhe. H (puhelimella VIHJE)
näyttää kiikarissa oikean sivun ja koron sekä muutoksen edelliseen komentoon.

### Maalialueen näyttäminen

Sarjan iskemät näytetään maalialueella kaikissa pelimuodoissa. Taukovalikon "Älä näytä maalialuetta" poistaa näytön:
iskemä näkyy ja kuuluu vain sillä hetkellä kun se tapahtuu, joten se on tähystettävä kiikarista
(koordinaattimenetelmässä tulenjohto ilmoittaa sen).

### Menetelmä: suorasuuntaus tai koordinaattimenetelmä

Roolin valintaa ennen valitaan menetelmä. Suorasuuntauksessa johtaja tähystää itse kiikarilla (Välilyönti / KIIKARI)
ja roolit ovat johtaja, suuntaaja ja apusuuntaaja. Koordinaattimenetelmässä heittimenjohtaja ei tähystä eikä korjaa: tulenjohto (TJ)
ilmoittaa paikkansa (noin 300 m maalin sivulla) ja maalin koordinaatit, ja laskija korjaa tulen. Pelattavat roolit ovat
heittimenjohtaja, suuntaaja, apusuuntaaja ja laskija. Heittimenjohtajana laskija huutaa sinulle ampuma-arvot, ja kirjaat ne
pöytäkirjaan (väärin kirjattu arvo on komentovirhe). Ampumiskomennon ja tulimuodon antaa joukkueenjohtaja eli
harjoituksen johtaja (vänrikki Kyllönen), joten niitä et päätä itse. Annat komennon ryhmälle ja näytät merkit; muissa rooleissa johtaja on NPC. Laskijalla on kiikarin tilalla TJ-nappi,
josta näkee, mitä tulenjohto näkee.

### Heitinjoukkue ja komppania

Suorasuuntauksessa ampuu aina vain oma heitin, myös tehoammunnassa ja raskaalla.

Koordinaattimenetelmässä laskijan arvoilla ampuu joukkue, kolme heitinryhmää. Pelaajan ryhmä on 2. ryhmä keskellä; 1. ja 3. ryhmä ovat tietokoneen ohjaamia, 20 m vasemmalla ja
oikealla kuvan ulkopuolella. Ne ampuvat jokaisella komennolla yhtä monta kranaattia samalla panoksella, sivulla ja
korolla, joten iskemät ovat maalissa 20 m:n välein rinnakkain. Pelaajan suuntausvirhe vaikuttaa vain oman ryhmän iskemään.
Maalinäkymässä (ja TJ:n näkymässä) näkyvät kaikkien ryhmien iskemät, välinäytöksessä ryhmän numerolla merkittyinä.
Lentonäkymään on merkitty kaikki kolme heitintä ja kunkin kranaatin viereen sen heittimen numero. TJ
korjaa iskemien keskipisteestä, ja tehoammuntaan siirrytään, kun keskipiste on alle 15 m maalista. Tilanneruutu kertoo, mitä
ryhmät 1 ja 3 tekevät. Kunkin ryhmän laukaus lähtee satunnaisella viiveellä, joten iskemien järjestys ja välit vaihtelevat.

**Raskaalla** koordinaattimenetelmässä ampuu koko komppania: jokainen yhdeksästä heittimestä ampuu jokaisen tulikomennon (paitsi vastatulessa menetetyt).
1. joukkue (heittimet 1–3) ampuu laskijan arvoilla. 2. ja 3. joukkueella on omat sivunsa ja koronsa, jotka peli laskee niiden asemista
ja siirtää hieman sivuun maalista (20 m taakse ja eteen, 12 m sivulle), jotta tuli leviää. Iskemien keskipiste pysyy käsketyssä
pisteessä, joten TJ:n korjaukset toimivat samoin kuin joukkueella. Tilanneruutu näyttää joukkueiden arvot komennon jälkeen. Oma
laukaus nähdään läheltä, ja 0,8 s:n päästä siirrytään yleiskuvaan, jossa muut ampuvat: suista purkautuu tulenlieska ja kranaatit nousevat vanoineen.
Lentoratanäkymään siirrytään vasta, kun viimeinenkin on lähtenyt. Iskemät on numeroitu heittimen numerolla.

#### Vastatykistö ja vaihtoasema

`scripts/vastatykisto.gd`, vain raskaalla koordinaattimenetelmässä. Kun samasta asemasta on ammuttu **5 minuuttia**
ensimmäisestä laukauksesta, vihollinen vastaa tulella. Tilanneruudun rivi näyttää ajan ("Asemassa ammuttu 3.20 / 5.00") ja
muuttuu punaiseksi kolmen neljäsosan jälkeen, jolloin vänrikki myös varoittaa. Vastatuli ei keskeytä komentoa eikä
ammuntaa: se tulee seuraavan sarjan iskemien jälkeen. Harjoituksen viimeisen sarjan jälkeen sitä ei enää tule.

- **Osuma-alue** on 150 m 1. joukkueen (pelaajan) asemasta. Jokainen joukkue, jonka keskikohta on alueella, kärsii:
  se menettää yhden heittimen (1, 4 ja 7, toisella kerralla 3, 6 ja 9; joukkueen keskimmäinen säilyy), joka ei enää
  ammu. Kartalla valitut välit siis ratkaisevat, kärsiikö yksi, kaksi vai kolme joukkuetta.
- **Pisteet:** 5 pisteen vähennys jokaista kärsinyttä joukkuetta kohti, ja tulosruudun analyysi kertoo vastatulesta.
- **Vaihtoasema:** komppania siirtyy heti, ja oma heitin ajetaan asemaan kuten alussa (Enter ohittaa). Maasto ja
  koordinaatit ovat pelissä samat kuin edellisessä asemassa, joten tulitehtävä jatkuu samoilla arvoilla, ja 5 minuuttia
  alkaa alusta seuraavasta laukauksesta.

Luvut ovat pelin omia.

#### Tuliasemien suunnittelu

Raskaalla koordinaattimenetelmässä roolin valinnan jälkeen, ennen asemaanajoa, avautuu kaksi karttaa. Yleiskartalla näkyvät maalialueet
(1,5–2,7 km:n päässä), tiet, järvet ja punaisina katkoviivoina tiet, joita maaliosastot voivat edetä kohti asemaa. Sijoituskartalla on
heitinasemien alue: 1. joukkue on paikallaan, ja sijoitat ensin 2. ja sitten 3. joukkueen nuolilla (Shift nopeammin) tai napauttamalla
sijoituskarttaa; Enter siirtyy seuraavaan ja lopuksi asemaanajoon. Punainen ympyrä 1. joukkueen ympärillä on vastatulen
osuma-alue, ja sivupaneeli kertoo, montako joukkuetta vastatuli koskisi.

- Joukkueiden väli on enintään 300 m. Verrokkina on Yhdysvaltain FM 7-90:n hajautettujen heitinjaosten etäisyys; lukua ei ole
  tarkistettu lähteestä.
- Väli on vähintään 70 m, eikä joukkue saa olla 1. joukkueen edessä maaleihin päin (pelin omat rajat).
- Asemat rakentuvat valittuihin paikkoihin. Joukkue, jolta maali on liian kaukana tai lähellä käsketylle panokselle, ampuu omalla
  panoksellaan, ja tilanneruutu kertoo sen.

### Este

Este on koordinaattimenetelmän tulimuoto (ks. Tulimuodot). Vihollisryhmä (12 hahmoa) nousee juoksuhaudoista ja juoksee syöksyin kohti heitintä (`scripts/sulku.gd`). Komennot kulkevat
kuten muissakin koordinaattimenetelmän tehtävissä, ja kaikki kolme ryhmää ampuvat esteen. Ero on ajassa:

- **Ennakko.** TJ johtaa tulen reitin pisteeseen, johon ryhmä ehtii ennakkoajan kuluttua (laskijalla 49 s, vaikealla 42 s;
  heittimenjohtajalla 52 ja 45 s, suuntaajalla 70 ja 62 s). Ensin tulevat esteen koordinaatit, sitten korjaukset (TUKOM) edellisen esteen iskemistä
  seuraavaan ennakkopisteeseen. Tilanneruutu näyttää ryhmän etäisyyden ja jäljellä olevan ajan.
- **Sekuntikello.** Vain pelaajan aika ratkaisee. Kello lähtee TJ:n ilmoituksesta ja pysähtyy laskijan komentoon
  (suuntaajalla VALMIIseen). Vihreä sektori on aika, jossa este ehtii ajoissa (ks. Sekuntikello).
- **Laukaus.** Este on 3 kranaattia, ja se ammutaan heti, kun pelaaja on valmis: miehistö ei odota. Heittimenjohtajana komennat myös toisen ja kolmannen laukauksen itse, ja ryhmä etenee sillä välin. Ajoissa valmistunut
  este osuu ryhmään. Miehistön aika on vakio, joten peli kuljettaa ryhmän sen aikana esteeseen, vaikka pelaaja olisi
  etuajassa. Lentoaika lisätään TJ:n ennakkoon.
- **Myöhästyminen.** Myöhästynyt este ammutaan silti, ja se putoaa myöhästymisen verran ryhmän taakse. TJ korjaa
  iskemistä uuteen esteeseen ja antaa 10 s pidemmän ennakon (enintään +30 s).
- **Panos.** Alle noin 350 m:n panos 1 ei enää sovi, vaan on vaihdettava panokseen 0.
- **Loppu.** Hyökkäys on torjuttu, kun 75 % ryhmästä on kaatunut. Virheetön suoritus estää läpimurron aina: jos yksikään
  este ei ole myöhästynyt ja viimeisin osui ryhmään (15 m), hyökkäys pysähtyy, kun uudelle esteelle ei ole enää täyttä
  ennakkoa tai kranaatteja, vaikka hajonta olisi säästänyt osan ryhmästä. Muuten tehtävä epäonnistuu, jos ryhmä pääsee 200 m:n päähän
  (läpimurto) tai 15 kranaattia loppuu. Laskija saa torjutusta 70–100 pistettä sen mukaan, kuinka kauas hyökkäys pysähtyi,
  ja muuten enintään 60.

Ryhmä makaa suojassa iskemien jälkeen seuraavaan komentoon asti, joten kello käy vain komennon, suuntauksen ja ammunnan
aikana. Vaikealla syöksyt ovat pidempiä. Sääsanomaa ei ole. Luvut ovat pelin omia.

### Hyökkäyksen ajoneuvot ja maasto

Iskussa ja esteessä jalkaväen mukana on kaksi panssarivaunua ja kuorma-auto (`scripts/vaunut.gd`). Iskussa ne ovat
ryhmittyneinä maalialueella, esteessä panssarit ajavat hyökkäystietä ja jalkaväki etenee metsässä sen kummallakin puolella: toinen vaunu hieman
edellä, toinen rinnalla sivustaa suojaamassa ja kuorma-auto perässä. Tielle jääneet hylyt kierretään. Lähiosuma
pysäyttää kuorma-auton (moottori) tai sytyttää sen perän (auto jatkaa), ja toinen räjäyttää sen, mutta panssari jatkaa matkaansa: sirpaleet kilisevät kyljestä ja
jättävät naarmuja, ja läheltä osunut kranaatti painaa lommon. Raskaan kranaatti räjäyttää kaikki panssaroimattomat ajoneuvot
kerralla, kun se osuu enintään 4,5 m:n päähän korista, ja lommottaa panssarin selvästi syvemmin. Ajoneuvot eivät vaikuta pisteisiin eivätkä siihen, milloin hyökkäys on torjuttu.

### Kranaatin lento

Lentoaika lasketaan korosta ja etäisyydestä (paraabeli ilman ilmanvastusta, 600 m:ssä noin 16 s). Lento näytetään
kaukaa sivulta takaviistosta niin, että heitin ja maali ovat kuvassa; kaikkien heittimien kranaatit näkyvät taivaalla
suurennettuina. Lento näytetään kokonaan, ja maalialueelle siirrytään,
kun ensimmäinen kranaatti on kohteessa (sarjassa kuitenkin vasta, kun kaikki kranaatit ovat lähteneet). Enter pohjassa ohittaa
loppulennon. Iskun aiemmat kranaatit eivät putoa ennen viimeistä laukausta. Kiikarissa ja
tulenjohdon näkymässä kranaatit ovat aina oikeassa koossa. Aika ei kulu pelaajan
suoritukseen silloin, kun kranaatit ovat ilmassa.

### Laskija

Laskija merkitsee tasolle tulenjohdon paikan ja maalin koordinaatit MGRS-ruutukoordinaatteina (vyöhyke, 100 km:n
ruutu ja itä/pohjoinen 10 m:n tarkkuudella, esim. "35W NM 3501 1975"); kartan ruutuviivat ovat 100 m:n (raskaalla 200 m:n) välein ja
numeroitu MGRS:n päänumeroin. Koordinaatti on
10 m:n ruudun lounaiskulma (ylimääräiset numerot katkaistaan), ja TJ:n ilmoittamat sekä tasolle asetettavat pisteet ovat
tällä ruudulla. Taso on
koordinaattiruudukko 100 m:n viivoin, ja heitin on sen alaosassa. Ensimmäinen komento: nuolet siirtävät neulaa
(10 m, Shift 50 m) ja Enter painaa sen maalin kohtaan. Mittari odottaa sivulla (itään käännettynä) kummankin perussuunnan sektorin ulkopuolella, ja sen viivain kääntyy neulan kautta vasta silloin. Sitten ←/→ hienosäätää mittaria (1 piiru, Shift 10) ja ↑/↓
valitsee panoksen. Mittari on "saapas": viivain nousee heittimen kohdalta, ja sen pohja on puoliympyrä, joka kääntyy
mukana. Viivaimessa on jokaisella panoksella oma koroasteikko kantama-alueellaan peräkkäin: panos 0 lähimpänä, sitten
1, 2...; parilliset vasemmassa ja parittomat oikeassa laidassa, jolloin vierekkäiset limittyvät (panos 2 panoksen 0 sisäpuolella).
Viivain käännetään neulaan kiinni; sivu luetaan puoliympyrältä tason kiinteän merkin kohdalta heittimen alta, ja koro
valitun panoksen asteikosta neulan kohdalta (lukuikkuna "P1: 480"; "ei kanna", jos panoksen asteikko ei ulotu).
Enter antaa panoksen, sivun ja koron pöytäkirjaan (sivu ja
koro 1 piirun tarkkuudella).

**Perussuunnat.** Tasolla on kaksi perussuuntaa: PS 1 (kartalla 56-00) ja PS 2 (4-00). Kummallakin on oma ampumasektori (sivu
25-00 … 35-00) ja oma lukumerkki mittarin pohjan alla, ja sivu 30-00 osoittaa aina omaan perussuuntaan. Sektorit limittyvät 2-00:
käytetään sitä perussuuntaa, jonka sektorissa ollaan keskemmällä. Maalin koordinaatit ratkaisevat, kumpaan perussuuntaan tulitehtävä
tulee; kolmessa tehtävässä kumpikin on ainakin kerran. Lukuikkuna näyttää perussuunnan ja sivun ("PS 2  30-43"). Väärä
perussuunta samoilla arvoilla vie iskemän 8-00 sivuun. Heitin on käännetty tehtävän perussuuntaan ennen komentoa, eikä kääntöä
näytetä; maasto on kummassakin suunnassa sama. Suorasuuntauksessa on vain perussuunta 1 (maamerkki).

Panoksia on 0–5;
suurin kantama (koro 750) 750, 840, 1 500, 2 200, 4 000 ja 5 800 m (kukin panos kattaa 38–100 % omastaan) (81 KRH 71:n kantama on noin 100–5 800 m;
panostaulukkoa ei ole julkisesti, luvut ovat pelin omia).

Taso on millimetripaperia (viivat 10, 50 ja 100 m:n välein, raskaalla 20, 100 ja 200 m:n), johon on piirretty vain perussuunnat ja ampumasektorit: ei karttamerkintöjä
eikä värejä. Tason vieressä olevassa tietolaatikossa ovat heitin ja sen koordinaatit (Hoikankangas), perussuunnat, TJ:n paikka
ja tähystyssuunta, maalin koordinaatit sekä kranaattien määrä (FM 23-91, 4-3).

Myös TJ:n näkymän havainto ("oikealle", "pitkäksi") on tulenjohdon katselinjasta, ei heittimeltä.

Korjaus on suorakulmainen kuten FM 23-91:ssä: pituus tähystyslinjaa pitkin ja sivu kohtisuoraan sitä vastaan, piirut
metreiksi tähystysetäisyydellä (tietolaatikossa).

#### Sääsanoma

Toisessa tulitehtävässä laskija saa ennen komentoa ballistisen sääsanoman **METB3** (STANAG 4061): otsikko
(`METB3Q LaLaLaLoLoLo`, `YYGoGoGoG hhhPPP`) ja rivit 00–06 muodossa `ZZddff TTTDDD` (rivi, tuulen suunta satoina
NATO-piiruina, nopeus solmuina, ilman lämpötila ja tiheys prosentteina normaalista, ensimmäinen 1 jätetty pois).
Taulukkokantamat on laadittu standardi-ilmakehälle (merenpinnalla +15 °C ja 1013,25 hPa). Sanoma ilmoittaa
poikkeaman suoraan prosentteina normaalista, joten taulukosta näkee ilman fysiikan kaavoja, montako metriä kranaatti
lentää pidemmälle tai lyhyemmälle; lomake näyttää sen kunkin arvon alla.

Korjaus lasketaan käsin kuten FM 23-91:n kohdassa 4-6 (lomake DA 2601-1), ↑/↓ siirtää kursoria ja ←/→ muuttaa
lukemaa (Shift 10-kertaisesti):

1. rivi ampumataulukosta matkan ja panoksen mukaan (koko maalialueelle: perussuunta, 600 m, panos 1)
2. tuulen suunta ampumasuuntaan = sanoman suunta − ampumasuunta (tarvittaessa +64)
3. sivu- ja pituustuuli = 1 solmun komponentit × tuulen nopeus
4. lämpötila ja tiheys sanomasta sellaisinaan (sääasema on heittimen korkeudella)
5. lähtönopeuden muutos DV ruudin lämpötilasta
6. sivukorjaus = sivutuuli × yksikkökorjaus; matkakorjaus = pituustuulen, lämpötilan, tiheyden ja DV:n erot
   normaaliin × yksikkökorjaukset, yhteenlaskettuina (kukin pyöristettynä metriin)

Sää muuttuu hitaasti, joten korjaus on valmis korjausvektori koko sektorille: seuraavassa tulitehtävässä laskentaa ei
toisteta, ellei perussuunta vaihdu. Silloin sama tuuli tulee eri kulmasta, ja korjaus lasketaan samasta sanomasta uudestaan. Tasolla sininen rengas näyttää neulan pisteen siirrettynä korjauksen verran, ja mittarin viivain kulkee sen kautta.

Korjaus kirjataan tason tietolaatikkoon ja ampuma-arvot luetaan mittarilla sinisen renkaan kohdalta, ei alkuperäisen neulan.
H (puhelimella VIHJE) avaa erillisen ohjelomakkeen: kursorin kohdan ohje sanoman omilla luvuilla ja sanoman lukuohje.
Kummallakin tasolla sanomasta ja taulukoista on korostettu ne numerot, joista kohta luetaan, ja sanoman vieressä on
kenttien selitteet (ZZ, dd, ff, TTT, DDD). Sanoman rivi valitaan lomakkeelle merkityn rivin mukaan.
Tutustumistasolla ohjelomake kertoo myös oikean arvon, ja väärällä arvolla ei pääse eteenpäin (syy ja oikea arvo näkyvät
punaisella). Vaikealla ei ole oikeita arvoja eikä tarkistusta. Sää on kesäsää: ilma ja ruuti ovat plussan puolella. Sanoman muoto ja laskennan vaiheet ovat standardin mukaiset;
taulukoiden luvut ovat pelin omia. Sivukorjaus saadaan suoraan pelin piiruina (6000), ja karttapohjoisen ja
tosipohjoisen eroa ei huomioida.

Sarjan jälkeen TJ korjaa omasta suunnastaan korjauskomennolla, esim. "TUKOM V30 J40": sivu (O = oikealle, V =
vasempaan) piiruina TJ:n katselinjasta 10 piirun tarkkuudella ja pituus (J = jatka, L = lyhennä) metreinä katselinjaa
pitkin 10 m:n tarkkuudella (tehoa, kun osuma on alle 15 m maalista); otsikossa myös korjausneliön nykyinen
suunta: neliö käännetään tietolaatikon tähystyssuuntaan. Korjaukseen käytetään **korjausneliötä**: läpinäkyvä korjauspaperi, joka keskeistetään korjattavaan pisteeseen ja
suunnastetaan tulenjohdolta maaliin. Ruudukon akselit ovat TJ:n komennon akselit — katselinjan suunnassa pituus
metreinä (J/L) ja sitä vastaan sivu piiruina (O/V); viivat 50 m:n ja 50 piirun välein, luvut 100:n välein, ja
sivuviivojen väli maastossa riippuu TJ:n etäisyydestä maaliin. Tarkemmat korjaukset arvioidaan silmämääräisesti.
Korjaus lähtee ammuttujen arvojen mukaisesta paikasta: neula siirtyy sinne, vaikka viivain olisi käännetty siitä irti.
Korjattaessa taso zoomaa iskemään (vanha neula keskellä; mittarivaiheessa koko taso).
Korjattavan pisteen kohdalle piirretään ruutu: siitä korjataan. Neliö on valmiiksi laskettu suunnilleen
katselinjan suuntaan, ja laskija viimeistelee suunnastuksen (←/→ 10 piirua, Shift 100), Enter; siirtää neulan korjauksen verran (nuolet ruudun suuntiin, mutta ←/→
neliön viivoja pitkin suorassa 10 piirua ja ↑/↓ 10 m, Shiftillä 50, tai hiirellä: painallus tai veto kartalla), Enter; ja lukee uudet arvot mittarilta.
Jos pelaaja on suuntaaja, NPC-laskija tekee saman tarkasti.

Luvut ja komentosanat ovat pelin omia, eivät ampumataulukoita.

## Ohjaus

| Näppäin | Toiminto |
|---|---|
| Enter (tai E) | jatka; vahvista valinta; johtajana hyväksy pöytäkirjan solu ja anna komento; suuntaajana seuraava komennon osa ja VALMIS. Kranaatin lento, iskemien katselu, isku, tulosruutu ja turvallisuusrike ohitetaan pitämällä pohjassa 0,8 s (puhelimella PIDÄ): napautus ei ohita palautetta vahingossa |
| Askelpalautin (puhelimella TAKAISIN) | takaisin edelliseen: alkuvalinnat (roolin valintaan vielä ennen ensimmäistä komentoa), laskijan suunnastus, neula, mittari ja sääsanoma, johtajan pöytäkirjan solu ja suuntaajan ruuvivaihe; annettua komentoa ei voi perua |
| ↑ / ↓ (W / S) | johtajana pöytäkirjan luku; suuntaajana koro; apusuuntaajana korkokampi |
| ← / → (A / D) | vaikeustason, menetelmän ja roolin valinta; johtajana pöytäkirjan solu; suuntaajana sivu ja suuntakampi; apusuuntaajana sivukampi |
| Shift | lukemat (pöytäkirja, suuntaajan rummut, laskijan mittari): 10 piirua painalluksella, korjausneliön suunnastuksessa 100, ilman 1; suuntauksessa putki rullaa nopeasti laatalle, ilman Shiftiä tähdätään tarkasti |
| hiiren rulla tai veto tekstin päällä, ↑/↓ tehtävän kuvauksessa | vieritä pitkää kerrontatekstiä (vierityspalkki näkyy, kun teksti ei mahdu) |
| Välilyönti pohjassa | kiikari (johtaja, laskijalla TJ:n näkymä); ←/→ kääntää sitä enintään 200 piirua maalista, Shift nopeasti |
| P | tulikomentopöytäkirja näkyviin tai pois (johtaja, laskija) |
| F (kiikarissa) | mittatapa: kiikari, 1 sormi, 3 sormea, nyrkki (johtaja, suorasuuntaus) |
| H (kiikarissa, vaikea) | vihje oikeasta korjauksesta näkyviin tai pois |
| H (sääsanomassa) | laskennan ohjelomake auki tai kiinni |
| Esc | taukovalikko, myös lennon ja iskemien aikana (jatka, uusi harjoitus, ääni, koko ruutu, grafiikka, maalialueen näyttö, lopeta peli; selaimessa ei lopetusta) |

### Puhelin

Puhelinta pelataan vaaka-asennossa. Pystyssä ruudulla on vain kehotus "Käännä puhelin vaakaan", ja harjoitus on
tauolla, kunnes puhelin käännetään.

Kosketusnäytöllä (`scripts/kosketus.gd`) ruudun kulmissa on napit, jotka painavat samoja toimintoja kuin näppäimet:
nuoliristi vasemmalla, iso Enter oikealla ja tauko tilanneruudun alla. Enterin vieressä on johtajalla KIIKARI (pidettäessä nuolet kääntävät sitä, ja vaikealla viereen tulee VIHJE, ja suorasuuntauksessa sormimitan nappi) ja
NOPEA (Shift) silloin, kun pöytäkirja on auki, ja suuntaajalla NOPEA suuntauksen aikana. J/K:ta ei tarvita.
Näppäinohjeriviä ei puhelimella näytetä, ja uusi harjoitus aloitetaan taukovalikosta. Nappien kuvat ovat Kenneyn Mobile Controls -paketista (`assets/kosketus/`). Työpöydällä napit saa näkyviin: `godot ./ -- --kosketus`.

## Turvallisuusrikkeet

Lataus ennen kuin heitin on suunnattu ja suuntaaminen turvakulman
(ampumasektori: käsketty perussuunta ± 500 piirua, sivu 25-00 … 35-00) ulkopuolelle keskeyttävät harjoituksen.

## Kehitystyökalut

```sh
tools/testit/tarkista.sh                                        # skriptit, taukovalikko, kosketusnapit ja läpipeli
tools/testit/tarkista.sh --sulku                                # esteläpipelit, kun estettä muutetaan
godot ./ -- --lapipeli=johtaja --kuvat=/tmp/vaiheet             # koko harjoitus läpi, kuva jokaisesta vaiheesta
godot ./ -- --lapipeli=johtaja --vaikea                         # läpipeli vaikealla tasolla
godot ./ -- --lapipeli=johtaja --raskas                         # läpipeli raskaalla heittimellä (vaikea taso)
godot --headless ./ -- --lapipeli=suuntaaja --nopeus=3          # suuntaajana, kolminkertaisella nopeudella; muut muunnelmat (--kiikari, --huti, --katso, --rike, --uusi) lapipeli.gd:ssä
godot --headless ./ -- --tuhotesti                              # ajoneuvot vaurioituvat ja puut katkeavat
godot --headless ./ -- --kiikaritesti                           # kiikarin kääntö, vaikean tason lukemat ja vihje, hajonta
godot ./ -- --taukotesti                                        # taukovalikko
godot ./ -- --kosketustesti                                     # puhelimen kosketusnapit
godot ./ -- --shot=kuva.png --rooli=johtaja --etene --odota=30   # kuva annetusta kohdasta (--vaikea: vaikea kevyt, --raskas: vaikea raskas, --sormet[=1–3]: sormimitta, --kirja: pöytäkirja/taso auki, --koord: koordinaattimenetelmä, --sulku: este, --tj: TJ/kiikari)
godot ./ -- --shot=kuva.png --rooli=johtaja --etene --rajahdys    # kuva iskemästä (iskemän hetkeä ei voi ajoittaa --odota-sekunneilla)
godot ./ -- --mittaa=5                                          # ruutuaika, piirtokutsut, hahmojen asennonlaskenta
```

## Traileri

`tools/traileri/tee_traileri.sh` kuvaa pelistä noin kahden minuutin trailerin (`export/traileri.mp4`, ei gitissä): asemaanmeno,
laskenta, johtaminen, suuntaus ja tulikomennot (kerran ampukaa, neljä kertaa ampukaa, isku, este) vaikutuksineen.

- `kuvaaja.gd` ajaa oikeaa peliä ohjatuin kameroin (`godot ./ -- --traileri=isku`) Godotin videotallennukseen ja tulostaa
  leikkausmerkit. Lähikuvissa putken suusavua on ohennettu ja lentoaikaa kelattu; muuten kuva on pelistä.
- `leikkaa.py` sisältää leikkauslistan, tekstit ja puhutut käskyt (`PUHE`): rytmiä, tekstejä ja repliikkejä muutetaan siellä.
- `puhe.py` puhuu käskyt matalalla miesäänellä (Piper, Harri). Puhekuplia ei näytetä; johtamisen ja suuntauksen repliikkien ajat
  tulevat pelistä. Yhden sanan käskyt jäävät synteesissä epäselviksi, joten käytetään pidempiä ("Huomio, tulta!").
- `grafiikat.gd` piirtää tekstit MPK:n verkkosivujen (mpk.fi) ilmeellä: `#2a385f`, `#da7f1d`, `#f0f2f7`, Open Sans, viistot
  leikkaukset. MPK:n logoa ei käytetä.
- `musiikki.py` on orkesterisävellys, jonka osat ja iskut osuvat leikkauksiin (soittimet MuseScore Generalin näytteitä).

## Selainversio

`.github/workflows/pages.yml` vie jokaisesta mainiin viedystä muutoksesta Web-version (`export_presets.cfg`, preset
"Web") ja julkaisee sen GitHub Pagesiin: https://santtu-seppanen.github.io/kranaatinheitin/. Selaimessa Godot käyttää
Compatibility-renderöijää ja säikeetöntä vientipohjaa, koska Pages ei lähetä SharedArrayBufferin vaatimia
COOP/COEP-otsakkeita. Compatibility-renderöijää voi kokeilla paikallisesti:
`godot ./ --rendering-method gl_compatibility`.

## Lähteet

Pelin roolit ja menettelyt perustuvat julkisiin lähteisiin; luvut ja komentosanat ovat pelin omia, eivät
ampumataulukoita:

- Ryhmän tehtävät (heittimenjohtaja, suuntaaja, apusuuntaaja, lataaja, panostaja, ammusmiehet): suuntaaja asettaa
  arvot suuntaimelle ja suuntaa heittimen, apusuuntaaja tasaa kuplat ([Wikipedia: Kranaatinheitinryhmä](https://fi.wikipedia.org/wiki/Kranaatinheitinryhm%C3%A4)).
  Asemaanajon kantojako (apusuuntaaja tuo vastimen ja ottaa tuen vastaan) on pelin oma: ainoa löytynyt julkinen
  lähde ([Wikipedia: Ryhmä](https://fi.wikipedia.org/wiki/Ryhm%C3%A4_(Suomen_puolustusvoimat))) antaa apusuuntaajalle
  putken, suuntaajalle tuen ja lataajalle vastimen. Suurissa sivun muutoksissa apusuuntaaja ja lataaja siirtävät tuen jalkoja.
- Laskija (tasoryhmä) muuntaa tulenjohdon korjaukset ampuma-arvoiksi; "saapas" eli kulmaviivain, sivu kaarelta ja koro
  suoralta asteikolta; sivun peruslukema 30-00 kiinnityspisteen ollessa edessä
  ([maanpuolustus.net, Kranaatinheittimistö](https://maanpuolustus.net/threads/kranaatinheittimist%C3%B6.3673/page-136)).
- Peruslukemat: sivu 30-00, kun seiväs on putken edessä, on samassa keskustelussa
  ([s. 122](https://maanpuolustus.net/threads/kranaatinheittimist%C3%B6.3673/page-122)). Koron peruslukemalle 500
  ei löytynyt julkista lähdettä; se mahtuu 81 Krh/32:n koroasteikolle 0–750 piirua
  ([Pohjan Prikaatin kilta](http://www.pohjanprikaatinkilta.fi/PohPr/aseet/Krh.htm)).
- Korjauskomento TUKOM O/V (piirua) J/L (m) n KE AM, pienimmät korjaukset 10 piirua ja 10 m (tulenjohdon lyhenteet,
  esim. [Oppeja tarkka-ammunnasta](http://oppejatarkka-ammunnasta.blogspot.com/2016/04/tulenjohdon-perusteita-tarkka-ampujalle.html)).
- MGRS-koordinaatin numerot katkaistaan, ei pyöristetä: [NGA.STND.0037 2.0.0](http://www.legallandconverter.com/files/NGA.STND.0037_2.0.0_GRIDS.pdf)
  (kolmannen osapuolen kopio).
- Korjaus piirretään tasolle tähystyssuunnan mukaan viimeksi ammutuista arvoista (sivu kohtisuoraan, pituus pitkin):
  [FM 23-91 Mortar Gunnery](https://www.bits.de/NRANEU/others/amd-us-archive/FM23-91(00).pdf), luku 12 (Yhdysvaltain
  menetelmä; pelin vertailukohta, koska suomalaista laskijan ohjetta ei löytynyt julkisena).
- Sääsanoman muoto (METB3, STANAG 4061): [FM 3-09.15](https://www.globalsecurity.org/military/library/policy/army/fm/3-09-15/fm-3-09-15.pdf),
  liite A; laskenta käsin: [FM 23-91](https://www.bits.de/NRANEU/others/amd-us-archive/FM23-91(00).pdf), kohta 4-6.
- Iskun ammusmäärä, kesto ja viimeinen yhteislaukaus: virallista julkista ohjetta ei löytynyt. Luvut ovat
  harrastajalähteistä: [LDD Kyllikki, epäsuora tuli](https://kyllikki.fi/?p=tactics_ofp_epasuoratuli) (81 krh:
  18 kranaattia / putki / 60 s, 17 pikatulena) ja
  [maanpuolustus.net, Kranaatinheittimistö](https://maanpuolustus.net/threads/kranaatinheittimist%C3%B6.3673/page-109)
  (kesto minuutti, viimeinen yhteislaukauksena). Pelin isku on lyhyempi (4 kranaattia putkea kohti), eikä sillä ole aikarajaa.
- 81 KRH 71: kantama noin 100–5 800 m ([Wikipedia](https://en.wikipedia.org/wiki/81_KRH_71_Y)).
- Raskas laukaistaan narusta, kevyt laukeaa kranaatin pudotessa pohjaan ([Kaleva](https://www.kaleva.fi/faktaa-kranaatinheittimista/2005700)).
- 120 KRH: noin 500 kg, 12–15 ls/min ja 0,25–7,5 km Puolustusvoimien esittelykyltissä
  ([kuva Wikimedia Commonsissa](https://commons.wikimedia.org/wiki/Category:120_Krh_92)). Panosten kantamat ovat pelin omia.
  Raskaan asemaanajon työnjaosta ei löytynyt julkista ohjetta: kuka tekee mitäkin, on pelin oma. Se, että vastin on alustan
  perässä ja laskeutuu aisaa nostettaessa, on päätelty kuvien rakenteesta.
