# Harjoituksen kulku ja ohjaus

## Kulku

1. **Varustus.** Ryhmä on alusta asti M91-maastopuvussa ja kypärässä, suojaimet kaulalla. Kun ensimmäinen tulitehtävä alkaa, vääpeli
   komentaa "Kovapanosammunta alkaa, suojatkaa kuulonne!" ja suojaimet menevät päähän.
2. **Rooli.** Heittimenjohtaja tai suuntaaja. Toisen roolin hoitaa NPC, joka toistaa komennon joskus väärin.
3. **Pystytys.** Vastin, putki, tuki, suuntain, suuntalaatta ja apukeppi paikoilleen, kuplat tasataan.
4. **Kolme tulitehtävää:** haarukointi puupinon luona, toinen suunta tynnyreillä ja kiireellinen tehtävä
   pressutaululla. Jokaisen sarjan jälkeen nähdään osumat maalissa ja kaatuneet hahmomaalit.
5. **Ruotu.** Tehtävien välissä ryhmä riviin; lopuksi mitali tai huutia arvosanan mukaan.

## Tulikomento

```
TULIKOMENTOJA! – ENSIMMÄINEN <panos> – <sivuttaissuunta> – <koro> – <N> KERTAA LATAA! – HUOMIO, TULTA!
```

Sivuttaissuunta kirjoitetaan kahtena lukuna väliviivalla ("31-50" = 3150 piirua) ja sanotaan satojen osa lukuna ja
loppuosa numero kerrallaan ("kolmekymmentäyksi-viisi-nolla"). Koro sanotaan kokonaisena ("tuhatviisikymmentä").
Suuntaaja toistaa suunnan ja koron, ammusmies panoksen ja lataaja latauksen. Väärän toiston korjaa antamalla saman
komennon uudelleen.

Luvut ja komentosanat ovat pelin omia, eivät ampumataulukoita.

## Ohjaus

| Näppäin | Toiminto |
|---|---|
| Enter (tai E) | jatka, anna valittu komento (johtaja), toista komento ja VALMIS (suuntaaja), ohita cutscene |
| ↑ / ↓ (W / S), 1–0 | roolin tai komennon valinta (numerot suoraan); suuntaajana korotusruuvi |
| ← / → (A / D) | johtajana valitun luvun muutos; suuntaajana suuntaruuvi |
| J / K | johtajana sivuttaissuunnan satojen osa ±1; suuntaajana kallistus (sivukupla) |
| Shift | hienosäätö (±1, ruuvit hitaasti) |
| Välilyönti pohjassa | kiikari (johtaja) |
| Esc | ohita cutscene; muulloin taukovalikko (jatka, uusi harjoitus, ääni, koko ruutu, grafiikka, lopeta peli) |

### Puhelin

Kosketusnäytöllä (`scripts/kosketus.gd`) ruudun kulmissa on napit, jotka painavat samoja toimintoja kuin näppäimet:
nuoliristi vasemmalla, iso Enter oikealla ja tauko tilanneruudun alla. J, K, Shift ja Välilyönti (kiikari) ovat
Enterin ympärillä kaarella, kukin aina samalla paikallaan, ja näkyvät vain vaiheessa, jossa niitä tarvitaan. Napeissa
on näppäimen nimi, joten vihjerivi pätee sellaisenaan. Numeropikanäppäimiä ei ole: komento valitaan nuolilla, ja uusi
harjoitus aloitetaan taukovalikosta. Nappien kuvat ovat Kenneyn Mobile Controls -paketista (`assets/kosketus/`). Suuntaajan kupla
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
godot ./ -- --shot=kuva.png --rooli=johtaja --etene --odota=30   # kuva annetusta kohdasta
godot ./ -- --mittaa=5                                          # ruutuaika, piirtokutsut, hahmojen asennonlaskenta
```

## Selainversio

`.github/workflows/pages.yml` vie jokaisesta mainiin viedystä muutoksesta Web-version (`export_presets.cfg`, preset
"Web") ja julkaisee sen GitHub Pagesiin: https://santtu-seppanen.github.io/kranaatinheitin/. Selaimessa Godot käyttää
Compatibility-renderöijää ja säikeetöntä vientipohjaa, koska Pages ei lähetä SharedArrayBufferin vaatimia
COOP/COEP-otsakkeita. Compatibility-renderöijää voi kokeilla paikallisesti:
`godot ./ --rendering-method gl_compatibility`.
