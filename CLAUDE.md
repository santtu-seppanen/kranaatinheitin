# Kranaatinheitin: ohjeet Claudelle

## Dokumentaatio

README on lyhyt esittely. Pelin kulku, komennot ja ohjaus ovat `docs/peli.md`:ssä, hahmo- ja grafiikkaratkaisut
`docs/grafiikka.md`:ssä ja lisenssit `docs/tekijanoikeudet.md`:ssä. Uusi ominaisuus kuvataan `docs/`-tiedostoon;
README:hen korkeintaan rivi.

## Skriptien lataus

Ei `class_name`-luokkia: skriptit ladataan `preload`:lla (`const B := preload("res://scripts/build.gd")`).
`class_name` vaatii editorin luokkalistan (`.godot/`, ei gitissä), joten suoraan ajettuna (`godot ./`) peli ei käänny.

## Hahmot ja grafiikka

Tässä pelissä on vain maastopuvut ja armeijan varusteet. Älä tuo takaisin siviiliasuja, päähineitä, kampauksia
tai muita hahmojärjestelmän osia, jotka on karsittu (ks. `docs/grafiikka.md`), ellei peli oikeasti tarvitse niitä.

- **Jaetut materiaalit ja meshit.** Uusi vaate tai varuste käyttää jaettua materiaalia (`looks.gd camo_material`,
  `character.gd` materiaalivälimuisti) ja `build.gd`:n jaettuja primitiivejä, ei omaa materiaalia per hahmo.
- **Liikkumaton ryhmä yhdistetään** (`B.merge`), ellei sen palojen tarvitse liikkua tai pirstoutua erikseen.
- **Mittaa ennen ja jälkeen.** `godot ./ -- --mittaa=5` tulostaa ruutuajan, piirtokutsut, solmut ja hahmojen
  asennonlaskennan. Älä sano optimointia optimoinniksi mittaamatta.
- **Maailma on paistettu.** Maasto, metsä ja kasvit luetaan tiedostoista `assets/maasto/maailma.res` (kevyt) ja `maailma_raskas.res`. Kun muutat niitä
  (`korpi.gd`, `_laske_metsa`, `_laske_yksityiskohdat`, `_h`...) tai hahmojen animaatioita, aja
  `godot --headless res://tools/paista_maailma.tscn`; `tarkista.sh` hylkää vanhentuneen tiedoston.
- **Katso kuva.** `godot ./ -- --shot=kuva.png --rooli=johtaja --etene --odota=30` ja katso kuva ennen kuin työ on
  valmis.

## Testit

`tools/testit/tarkista.sh` ajaa kaikki (ilman ikkunaa, --headless): skriptien jäsennystarkistuksen (pelkkä `godot ./` käynnistyy, vaikka jossakin
skriptissä olisi jäsennysvirhe, joten tätä ei voi jättää väliin), taukovalikon, kosketusnappien ja tuhoutumisen testit sekä läpipelit eri rooleissa varustuksesta
tulosruutuun. Aja se ennen kuin viet työn mainiin: julkaisu (GitHub Pages) ajaa vain
pikatestin (`tarkista.sh --pika`), joten koko sarjaa ei ajeta muualla. Kuvat jokaisesta vaiheesta:
`godot ./ -- --lapipeli=johtaja --kuvat=/tmp/vaiheet`.

## GitHub-tunnus

Tässä repossa käytetään aina GitHub-tunnusta `santtu-seppanen`, ei koneen muita tunnuksia (push antaa muuten 403). Älä vaihda
koneen aktiivista tunnusta (`gh auth switch`), koska se vaikuttaa muihin repoihin. Uudessa kloonissa tunnus asetetaan vain repolle:

```sh
git config --local --replace-all credential.https://github.com.helper ""
git config --local --add credential.https://github.com.helper '!f() { test "$1" = get && echo username=santtu-seppanen && echo "password=$(gh auth token -u santtu-seppanen)"; }; f'
```

`gh`-komennot (PR:t, issuet): `GH_TOKEN=$(gh auth token -u santtu-seppanen) gh ...`
