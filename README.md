# Kranaatinheitin

Kevyen kranaatinheittimen kertausharjoitus: reserviläinen astuu Kainuun kankaalle, valitsee roolin
(heittimenjohtaja tai suuntaaja) ja ampuu kolme tulitehtävää. Peli alkaa suoraan heittimeltä.

Pelaa selaimessa: https://santtu-seppanen.github.io/kranaatinheitin/

Peli on Godot 4.7 -projekti. Käynnistys:

```sh
godot ./
```

Ensimmäisellä kerralla ja aina kun pull tuo uusia kuvia tai ääniä, aja ensin `godot --headless --import` (muuten maasto näkyy valkoisena).

- **Johtaja** antaa tulikomennot (panos, sivuttaissuunta, koro, lataus, tulta) ja korjaa tulta kiikarista.
- **Suuntaaja** suuntaa heittimen kollimaattorilla: keltainen viiva, suuntalaatta ja apukeppi
  symmetriaan, kuplat keskelle.
- Turvallisuusrikkeet (lataus ennen suuntausta, suunta turvakulman ulkopuolelle)
  keskeyttävät harjoituksen.
- **Joukkueena**: koordinaattimenetelmässä laskijan arvoilla voi ampua kolme heitinryhmää, joista kaksi on tietokoneen ohjaamia.
- **Tulimuodot**: koordinaattimenetelmässä arvotaan joka tehtävään esim. isku, este, tuloaika tai yhteislaukaus.
- **Merkit**: heittimenjohtajana näytät itse LATAA, HUOMIO ja TULTA käskyn mukaiseen aikaan.
- Vaikeustaso valitaan alussa: **tutustuminen** (opastettu), **vaikea kevyt** (helpotukset pois) tai **vaikea raskas** (sama kuorma-auton vetämällä 120 mm:n heittimellä).

Pelin kulku, komentosanat ja ohjaus: `docs/peli.md`. Grafiikan ja hahmojen ratkaisut: `docs/grafiikka.md`.

Peli on portattu [Normipäivä](https://github.com/santtu-seppanen/normipaiva-vaala) -pelin
heitinharjoituksesta omaksi pelikseen; hahmo- ja grafiikkakoodista on tähän mukana vain maastopuvut ja
armeijan varusteet. Lisenssit: `docs/tekijanoikeudet.md`.
