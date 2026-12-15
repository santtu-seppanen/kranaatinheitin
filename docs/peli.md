# Harjoituksen kulku ja ohjaus

## Kulku

1. **Varustus.** Ryhmä on alusta asti M91-maastopuvussa ja kypärässä, suojaimet kaulalla. Kun ensimmäinen tulitehtävä alkaa, vääpeli
   komentaa "Kovapanosammunta alkaa, suojatkaa kuulonne!" ja suojaimet menevät päähän.
2. **Rooli.** Heittimenjohtaja, suuntaaja tai laskija. Muut roolit hoitaa NPC, joka toistaa komennon joskus väärin.
3. **Pystytys.** Vastin, putki, tuki, suuntain, suuntalaatta ja apukeppi paikoilleen, kuplat tasataan.
4. **Kolme tulitehtävää:** haarukointi puupinon luona, toinen suunta tynnyreillä ja kiireellinen tehtävä
   pressutaululla. Jokaisen sarjan jälkeen nähdään osumat maalissa ja kaatuneet hahmomaalit.
   Kartta-arvio maalista arvotaan joka kerta (sivu ±40 piirua, etäisyys ±110 m), joten ensimmäinen sarja osuu
   sattumanvaraisesti ja voi osua heti. Heitin on tarkka: hajonta arvotaan vain tulitehtävän ensimmäiseen
   laukaukseen, sen jälkeen osuma on siellä, minne arvot osoittavat. Pelaaja suuntaajana vaikuttaa omalla
   tarkkuudellaan; NPC-suuntaaja suuntaa käsketyt arvot tarkasti, joten silloin ratkaisevat arvot. Johtaja näkee
   osumat ja korjauksen kiikarissa (Välilyönti / KIIKARI); ruudulle niitä ei jätetä.
5. **Ruotu.** Tehtävien välissä ryhmä riviin; lopuksi mitali tai huutia arvosanan mukaan.

## Tulikomento

```
TULIKOMENTOJA! – ENSIMMÄINEN <panos> – <sivuttaissuunta> – <koro> – <N> KERTAA LATAA! – HUOMIO, TULTA!
```

Sivuttaissuunta kirjoitetaan kahtena lukuna väliviivalla ("31-50" = 3150 piirua) ja sanotaan satojen osa lukuna ja
loppuosa numero kerrallaan ("kolmekymmentäyksi-viisi-nolla"). Koro sanotaan kokonaisena ("tuhatviisikymmentä").
Suuntaaja toistaa suunnan ja koron, ammusmies panoksen ja lataaja latauksen.

### Tulikomentopöytäkirja (johtaja)

Johtajan komennot kirjataan tulikomentopöytäkirjaan: vaaka-A4-lomake, jonka taulukossa ovat korjaus (mitä muuttunut
sivu ja koro tekevät maastossa, esim. "oik. 30 / pid. 50" metreinä), panos,
perussuunta (aina 1), sivu, koro, sivu- ja korokorjaus edelliseen, valmius- ja ampumiskomento ("2 KE AM" = kaksi
kertaa ampukaa) ja a-kulutus. Ensimmäinen komento on kirjattu valmiiksi kartta-arviosta ja lähtee vasta
Enterillä. Seuraava rivi on edellisen kopio, jota korjataan: ←/→ siirtyy solusta toiseen (panos, sivu, koro, ampumiskomento), ↑/↓ muuttaa lukua (sivu ja
koro kymmenin, Shift nopeuttaa, ampumiskomento 1–5) ja Enter hyväksyy solun; viimeinen Enter antaa komennon.
Johtaja huutaa osat järjestyksessä (vanhoilla arvoilla vain muuttuneet) ja väärin toistetun korjataan heti. Komento
on "suuntaa, lataa, ampukaa": heitin ampuu, kun suuntaaja on VALMIS. Kranaatteja on 5 tulitehtävää kohden.
Kiikari toimii lomakkeen päällä. Lomakkeessa ei ole aputekstejä.

### Laskija

Laskija saa tähystyksen koordinaatteina (P = pohjoinen, I = itä, metreinä) tuliasematasolle. Taso on
koordinaattiruudukko 100 m:n viivoin, ja heitin on sen alaosassa. Ensin nuolet siirtävät neulaa (10 m, Shift 50 m) ja
Enter painaa sen koordinaattien kohtaan. Sitten ←/→ kääntää mittaria (1 piiru, Shift 10; ↑/↓ takaisin neulaan).
Mittari on kuin kenkä: viivain nousee heittimen kohdalta, ja sen pohja on puoliympyrä, joka kääntyy mukana.
Viivain käännetään neulaan kiinni; sivu luetaan puoliympyrältä tason kiinteän merkin kohdalta heittimen alta ja koro
viivaimen suoralta osalta neulan kohdalta. Enter antaa ampuma-arvot pöytäkirjaan ja johtaja huutaa ne miehistölle.
Sarjan jälkeen tähystys ilmoittaa tarkentuneet koordinaatit. Esikuvana on kranaatinheitinjoukkueen tasoryhmän laskija
ja mittarina amerikkalaisen M16/M19-ampumatason kaltainen viivain.

Luvut ja komentosanat ovat pelin omia, eivät ampumataulukoita.

## Ohjaus

| Näppäin | Toiminto |
|---|---|
| Enter (tai E) | jatka; johtajana hyväksy pöytäkirjan solu ja anna komento; suuntaajana toista komento ja VALMIS; ohita cutscene |
| ↑ / ↓ (W / S), 1–2 | roolin valinta; johtajana pöytäkirjan luku; suuntaajana korotusruuvi |
| ← / → (A / D) | johtajana pöytäkirjan solu; suuntaajana suuntaruuvi |
| J / K | suuntaajana kallistus (sivukupla; ←/→ tekee saman kuplavaiheessa) |
| Shift | nopeutus: suuntaajan rummut, putki ja kuplat; johtajan pöytäkirjan luvut |
| Välilyönti pohjassa | kiikari (johtaja) |
| Esc | ohita cutscene; muulloin taukovalikko (jatka, uusi harjoitus, ääni, koko ruutu, grafiikka, lopeta peli) |

### Puhelin

Kosketusnäytöllä (`scripts/kosketus.gd`) ruudun kulmissa on napit, jotka painavat samoja toimintoja kuin näppäimet:
nuoliristi vasemmalla, iso Enter oikealla ja tauko tilanneruudun alla. Enterin vieressä on johtajalla KIIKARI ja
NOPEA (Shift) silloin, kun pöytäkirja on auki, ja suuntaajalla NOPEA suuntauksen aikana. J/K:ta ei tarvita.
Näppäinohjeriviä ei puhelimella näytetä, ja uusi harjoitus aloitetaan taukovalikosta. Nappien kuvat ovat Kenneyn Mobile Controls -paketista (`assets/kosketus/`). Suuntaajan kupla
siirtyy kosketustilassa oikeaan yläkulmaan nuoliristin tieltä. Työpöydällä napit saa näkyviin: `godot ./ -- --kosketus`.

## Turvallisuusrikkeet

Lataus ennen kuin heitin on suunnattu ja suuntaaminen turvakulman
(27-50 … 32-50) ulkopuolelle keskeyttävät harjoituksen.

## Kehitystyökalut

```sh
tools/testit/tarkista.sh                                        # skriptit, taukovalikko, kosketusnapit ja läpipeli
godot ./ -- --lapipeli=johtaja --kuvat=/tmp/vaiheet             # koko harjoitus läpi, kuva jokaisesta vaiheesta
godot ./ -- --taukotesti                                        # taukovalikko
godot ./ -- --kosketustesti                                     # puhelimen kosketusnapit
godot ./ -- --shot=kuva.png --rooli=johtaja --etene --odota=30   # kuva annetusta kohdasta (--kirja: johtajan pöytäkirja auki)
godot ./ -- --mittaa=5                                          # ruutuaika, piirtokutsut, hahmojen asennonlaskenta
```

## Selainversio

`.github/workflows/pages.yml` vie jokaisesta mainiin viedystä muutoksesta Web-version (`export_presets.cfg`, preset
"Web") ja julkaisee sen GitHub Pagesiin: https://santtu-seppanen.github.io/kranaatinheitin/. Selaimessa Godot käyttää
Compatibility-renderöijää ja säikeetöntä vientipohjaa, koska Pages ei lähetä SharedArrayBufferin vaatimia
COOP/COEP-otsakkeita. Compatibility-renderöijää voi kokeilla paikallisesti:
`godot ./ --rendering-method gl_compatibility`.
