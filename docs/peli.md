# Harjoituksen kulku ja ohjaus

## Kulku

1. **Varustus.** Ryhmä on alusta asti M91-maastopuvussa ja kypärässä, suojaimet kaulalla. Kun ensimmäinen tulitehtävä alkaa, vääpeli
   komentaa "Kovapanosammunta alkaa, suojatkaa kuulonne!" ja suojaimet menevät päähän.
2. **Rooli.** Heittimenjohtaja tai suuntaaja. Toisen roolin hoitaa NPC, joka toistaa komennon joskus väärin.
3. **Pystytys.** Vastin, putki, tuki, suuntain, suuntalaatta ja apukeppi paikoilleen, kuplat tasataan.
4. **Kolme tulitehtävää:** haarukointi puupinon luona, toinen suunta tynnyreillä ja kiireellinen tehtävä
   pressutaululla. Jokaisen sarjan jälkeen nähdään osumat maalissa ja kaatuneet hahmomaalit.
   Kartta-arvio maalista arvotaan joka kerta (sivu ±40 piirua, etäisyys ±110 m), joten ensimmäinen sarja osuu
   sattumanvaraisesti ja voi osua heti; laukauksilla on lisäksi hajontaa, joten korjaukset vaihtelevat. Johtaja näkee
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

Johtajan komento kirjoitetaan muistivihkoon, joka avautuu koko ruudulle. Vasemmalla sivulla on maali, kartta-arvio
ja tämän maalin aiemmat komennot allekkain, oikealla uusi komento. Sen luvut on kirjattu valmiiksi: ensimmäisellä
kerralla kartta-arvio, sitten edellinen komento. ↑/↓ valitsee kentän (panos, sivu, koro, lataus), ←/→ muuttaa sitä
(sivu ja koro kymmenin, pohjassa pidettäessä nopeasti) ja Enter antaa komennon: johtaja huutaa osat järjestyksessä,
ja vanhoilla arvoilla ammuttaessa vain muuttuneet. Vihko sulkeutuu, ja kun suuntaaja on ilmoittanut VALMIS, Enter
antaa HUOMIO, TULTA!. Jos joku toisti komennon väärin, Enter antaa ensin korjauksen. Kiikari toimii vihkon päällä.

Luvut ja komentosanat ovat pelin omia, eivät ampumataulukoita.

## Ohjaus

| Näppäin | Toiminto |
|---|---|
| Enter (tai E) | jatka; johtajana anna komento, korjaus ja tuli; suuntaajana toista komento ja VALMIS; ohita cutscene |
| ↑ / ↓ (W / S), 1–2 | roolin valinta; johtajana vihkon kenttä; suuntaajana korotusruuvi |
| ← / → (A / D) | johtajana kentän arvo; suuntaajana suuntaruuvi |
| J / K | suuntaajana kallistus (sivukupla; ←/→ tekee saman kuplavaiheessa) |
| Shift | suuntaajan nopeutus (rummut, putki ja kuplat) |
| Välilyönti pohjassa | kiikari (johtaja) |
| Esc | ohita cutscene; muulloin taukovalikko (jatka, uusi harjoitus, ääni, koko ruutu, grafiikka, lopeta peli) |

### Puhelin

Kosketusnäytöllä (`scripts/kosketus.gd`) ruudun kulmissa on napit, jotka painavat samoja toimintoja kuin näppäimet:
nuoliristi vasemmalla, iso Enter oikealla ja tauko tilanneruudun alla. Enterin vieressä on johtajalla KIIKARI ja
suuntaajalla suuntauksen aikana NOPEA (Shift). J/K:ta ei tarvita, koska luvut ja korjaukset ovat kymmenissä.
Näppäinohjeriviä ei puhelimella näytetä, ja numeropikanäppäimiä ei ole: komento valitaan nuolilla, ja uusi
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
godot ./ -- --shot=kuva.png --rooli=johtaja --etene --odota=30   # kuva annetusta kohdasta (--kirja: johtajan vihko auki)
godot ./ -- --mittaa=5                                          # ruutuaika, piirtokutsut, hahmojen asennonlaskenta
```

## Selainversio

`.github/workflows/pages.yml` vie jokaisesta mainiin viedystä muutoksesta Web-version (`export_presets.cfg`, preset
"Web") ja julkaisee sen GitHub Pagesiin: https://santtu-seppanen.github.io/kranaatinheitin/. Selaimessa Godot käyttää
Compatibility-renderöijää ja säikeetöntä vientipohjaa, koska Pages ei lähetä SharedArrayBufferin vaatimia
COOP/COEP-otsakkeita. Compatibility-renderöijää voi kokeilla paikallisesti:
`godot ./ --rendering-method gl_compatibility`.
