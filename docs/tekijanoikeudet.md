# Tekijänoikeudet ja lisenssit

- Koodi, maisema ja pelin sisältö: tehty tätä peliä varten (portattu
  [Normipäivä](https://github.com/santtu-seppanen/normipaiva-vaala) -pelistä, sama tekijä).
- Hahmot: [MakeHuman](https://makehumancommunity.org) ja MPFB 2 (Blender-laajennus, koodi GPL, käytössä vain
  työkaluna). Rungot, vaatteet, hiukset, kengät ja tekstuurit (`assets/characters/mpfb/`) ovat MakeHumanin
  system assets -paketista, lisenssi **CC0**.
- Animaatiot (ja luiden lepopaikkojen vertailumalli): [Quaternius](https://quaternius.com) — Universal Base
  Characters ja Universal Animation Library, **CC0** (lisenssit kansiossa `assets/characters/`).
- Äänet: CC0- ja public domain -äänitteitä OpenGameArtista, Kenneyltä ja Wikimedia Commonsista
  (lähteet: `assets/sounds/LICENSE.md`).
- Trailerin musiikki (`tools/traileri/musiikki.py`): sävelletty tätä peliä varten, **CC0**. Soitinnäytteet: MuseScore General
  -soundfont (S. Christian Collins; pohjana Frank Wenin FluidR3), **MIT**.
- Trailerin puhe (`tools/traileri/puhe.py`): [Piper](https://github.com/OHF-Voice/piper1-gpl) (GPL, vain työkaluna), ääni fi_FI-harri, jonka
  opetusaineisto on **CC0**. Näytteitä ja äänimallia ei ole repossa.
- Kosketusnappien kuvat (`assets/kosketus/`): [Kenney](https://kenney.nl) — Mobile Controls 1.0
  ([OpenGameArt](https://opengameart.org/content/onscreen-controls-8-styles)), **CC0** (lisenssi kansiossa).
- Nuolimerkit ←↑→↓ (`assets/fonts/nuolet.ttf`): [DejaVu Sans](https://dejavu-fonts.github.io) Bold, vain nuolet
  leikattuna; Bitstream Vera -lisenssi (vapaa, lisenssi `assets/fonts/DejaVu-LICENSE.txt`). Godotin oletusfontista
  (Open Sans) nuolet puuttuvat.

## Lähteet ja tuodut osat

- Ajoneuvomallit (`scripts/vehicles.gd`) ovat peräisin saman tekijän [Normipäivä](https://github.com/santtu-seppanen/normipaiva-vaala)
  -pelistä, tähän peliin armeijan väreillä maalattuina; siviiliautojen mainoskyltit on poistettu.
- Maalialueen vihollissotilaan asu ja varustus on mallinnettu Säkylän talvi- ja jatkosotamuseon mallinuken 10168
  ("Talvisodan venäläinen sotilas") julkisen kuvauksen mukaan: https://sakylantalvijajatkosotamuseo.fi/kuva/mallinuket/
  Hahmo on pelin oma tyylitelty malli, ei kopio.
- Raskas heitin, sen kuljetusalusta ja vetoauto (`scripts/raskas.gd`) on mallinnettu Wikimedia Commonsin valokuvien mukaan
  ([120 Krh 92](https://commons.wikimedia.org/wiki/Category:120_Krh_92), kuvaaja MKFI, CC BY-SA 4.0). Kuvia käytettiin vain
  katselumallina: niitä tai niistä tehtyjä tekstuureja ei ole pelissä.

Maaston, puiden, kankaan ja taivaan tekstuurit (`assets/maasto/`) on tehty pelin omalla ohjelmalla
(`tools/tekstuurit/tee_tekstuurit.py`), eikä niissä ole kolmannen osapuolen aineistoa.
