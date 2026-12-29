#!/bin/sh
# Tarkistaa kaikkien skriptien jäsennyksen ja ajaa testit ja läpipelit rinnakkain (peliaika kolminkertaisena).
# Ajo: tools/testit/tarkista.sh   (RINNAKKAIN=4 rajaa samanaikaiset ajot; oletus: jäsennys
# ytimien määrä, pelit kaksi ydintä kohti, koska peliajo odottaa enimmäkseen kelloa ja vie ytimestä noin viidenneksen)
# --pika: vain jäsennys, yksi läpipeli, valikko ja kosketusnapit (julkaisu, .github/workflows/pages.yml).
# --sulku: sulkuläpipelit. Ne epäonnistuvat satunnaisesti (läpimurto), joten ne eivät ole koko sarjassa: ajetaan pyydettäessä.
# Paluukoodi 1, jos jokin hylätään: testi ei tulosta "TESTI OK", tai lokissa on skripti- tai piirtovirhe tai
# tulitoiminnan repliikki, jolta puuttuu ääni.
if [ "$1" = "--jasenna" ]; then  # yksi skripti (tämä kutsuu itseään rinnakkain)
	# Autoloadit (Sfx, Settings) eivät ole käytössä --check-only -ajossa, joten niiden "Identifier not found"
	# ja siitä seuraava "Failed to compile depended scripts" eivät ole virheitä.
	out=$(godot --headless --check-only --script "res://$2" 2>&1 | grep -E "Parse Error|Compile Error" \
		| grep -vE "Identifier not found: (Sfx|Settings)|Failed to compile depended scripts")
	touch "$LOKIT/$(basename "$2").tarkistettu"
	[ -z "$out" ] || printf "VIRHE %s\n%s\n" "$2" "$out" > "$LOKIT/$(basename "$2").jasennys"
	exit 0
fi
cd "$(dirname "$0")/../.." || exit 1
ytimia=$(getconf _NPROCESSORS_ONLN)
rinnakkain=${RINNAKKAIN:-$ytimia}
peleja=${RINNAKKAIN:-$((ytimia * 2))}
LOKIT=$(mktemp -d)
export LOKIT
trap 'rm -rf "$LOKIT"' EXIT

ls scripts/*.gd tools/testit/*.gd | xargs -P "$rinnakkain" -I{} tools/testit/tarkista.sh --jasenna {}
vikoja=0
for f in "$LOKIT"/*.jasennys; do
	[ -e "$f" ] || continue
	cat "$f"
	vikoja=$((vikoja + 1))
done
echo "--- skriptejä tarkistettu $(ls "$LOKIT" | grep -c tarkistettu), virheitä: $vikoja"

if [ "$1" = "--pika" ]; then
	ajot="--nopeus=3 --lapipeli=johtaja
--taukotesti
--kosketustesti"
elif [ "$1" = "--sulku" ]; then
	ajot="--nopeus=3 --lapipeli=suuntaaja --sulku
--nopeus=3 --lapipeli=laskija --sulku --korjaa
--nopeus=3 --lapipeli=laskija --sulku --vaikea
--nopeus=3 --lapipeli=laskija --sulku --myohassa
--nopeus=8 --lapipeli=laskija --sulku --huti
--nopeus=3 --lapipeli=laskija --joukkue --sulku
--nopeus=3 --lapipeli=johtaja --koord --sulku
--nopeus=3 --lapipeli=johtaja --joukkue --sulku --vaikea"
else  # pisimmät ensin, jottei pitkä ajo jää yksin loppuun
	ajot="--nopeus=3 --lapipeli=laskija --joukkue --korjaa --katso
--nopeus=3 --lapipeli=johtaja
--nopeus=3 --lapipeli=johtaja --vaikea
--nopeus=3 --lapipeli=johtaja --kauas
--nopeus=3 --lapipeli=johtaja --kiikari
--nopeus=3 --lapipeli=johtaja --kiikari --vaikea
--nopeus=3 --lapipeli=johtaja --kiikari --sormet
--nopeus=3 --lapipeli=johtaja --hj --koord
--nopeus=3 --lapipeli=johtaja --hj --joukkue
--nopeus=3 --lapipeli=johtaja --hj --koord --ennakko
--nopeus=3 --lapipeli=johtaja --hj --joukkue --hidas --vaikea
--nopeus=3 --lapipeli=laskija
--nopeus=3 --lapipeli=laskija --korjaa
--nopeus=3 --lapipeli=laskija --vaikea
--nopeus=3 --lapipeli=laskija --joukkue
--nopeus=3 --lapipeli=laskija --joukkue --vaikea
--nopeus=3 --lapipeli=suuntaaja --joukkue
--nopeus=3 --lapipeli=suuntaaja
--nopeus=3 --lapipeli=suuntaaja --koord --vaikea
--nopeus=3 --lapipeli=johtaja --asema
--nopeus=3 --lapipeli=johtaja --asema --koord
--nopeus=3 --lapipeli=suuntaaja --asema
--nopeus=3 --lapipeli=apusuuntaaja
--nopeus=3 --lapipeli=apusuuntaaja --asema
--nopeus=3 --lapipeli=apusuuntaaja --koord --vaikea
--nopeus=3 --lapipeli=laskija --asema
--nopeus=3 --lapipeli=laskija --sekoitus --korjaa
--nopeus=3 --lapipeli=suuntaaja --sekoitus
--tuhotesti
--kiikaritesti
--taukotesti
--kosketustesti"
fi
xargs -P "$peleja" -I{} sh -c 'godot --headless ./ -- {} > "$LOKIT/$(echo "{}" | tr -d " ").loki" 2>&1' <<EOF
$ajot
EOF
godot --headless res://tools/paista_maailma.tscn -- --tarkista > "$LOKIT/paistettu_maailma.loki" 2>&1  # vastaako tiedosto koodia
for f in "$LOKIT"/*.loki; do
	nimi=$(basename "$f" .loki)
	if grep -q "TESTI OK" "$f" && ! grep -qE "SCRIPT ERROR|Invalid polygon|must be normalized|PUHE puuttuu" "$f"; then
		echo "OK      $nimi  $(grep -m1 "TESTI tulos" "$f" | cut -d: -f2)"
	else
		vikoja=$((vikoja + 1))
		echo "HYLÄTTY $nimi"
		grep -E "TESTI|KRH RIKE|SCRIPT ERROR|Invalid polygon|must be normalized|PUHE puuttuu" -A3 "$f" | head -30
	fi
done
echo "--- vikoja yhteensä: $vikoja"
[ "$vikoja" -eq 0 ]
