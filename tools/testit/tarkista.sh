#!/bin/sh
# Tarkistaa kaikkien skriptien jäsennyksen ja ajaa testit ja läpipelit rinnakkain. Pelit ajetaan kiinteällä 0,05 s:n
# askeleella (--fixed-fps 20): ne eivät odota kelloa vaan laskevat peliaikaa niin nopeasti kuin ydin ehtii.
# Ajo: tools/testit/tarkista.sh   (RINNAKKAIN=4 rajaa samanaikaiset ajot; oletus: ytimien määrä)
# --pika: vain jäsennys, yksi läpipeli, valikko ja kosketusnapit (julkaisu, .github/workflows/pages.yml).
# --sulku: sulkuläpipelit. Ne eivät ole koko sarjassa: ajetaan, kun estettä (scripts/sulku.gd) muutetaan.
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
	ajot="--lapipeli=johtaja
--taukotesti
--kosketustesti"
elif [ "$1" = "--sulku" ]; then
	ajot="--lapipeli=suuntaaja --sulku
--lapipeli=laskija --sulku --korjaa
--lapipeli=laskija --sulku --vaikea
--lapipeli=laskija --sulku --myohassa
--lapipeli=laskija --sulku --huti
--lapipeli=laskija --sulku
--lapipeli=johtaja --koord --sulku
--lapipeli=johtaja --koord --sulku --vaikea"
else  # pisimmät ensin, jottei pitkä ajo jää yksin loppuun
	ajot="--lapipeli=laskija --iskut --korjaa --katso
--lapipeli=johtaja
--lapipeli=johtaja --vaikea
--lapipeli=johtaja --raskas
--lapipeli=johtaja --raskas --kauas
--lapipeli=johtaja --hj --koord --raskas
--lapipeli=laskija --raskas --iskut
--lapipeli=laskija --raskas --vastatuli
--lapipeli=johtaja --hj --koord --raskas --vastatuli --hajauta
--lapipeli=suuntaaja --raskas --koord
--lapipeli=apusuuntaaja --raskas
--lapipeli=johtaja --kauas
--lapipeli=johtaja --rike
--lapipeli=johtaja --kiikari
--lapipeli=johtaja --kiikari --vaikea
--lapipeli=johtaja --kiikari --sormet
--lapipeli=johtaja --hj --koord
--lapipeli=johtaja --hj --koord --ennakko
--lapipeli=johtaja --hj --koord --hidas --vaikea
--lapipeli=laskija --iskut --vajaa --katso
--lapipeli=johtaja --hj --koord --vajaa
--lapipeli=laskija
--lapipeli=laskija --korjaa
--lapipeli=laskija --vaikea
--lapipeli=laskija --iskut
--lapipeli=laskija --iskut --vaikea
--lapipeli=suuntaaja --koord --iskut
--lapipeli=suuntaaja
--lapipeli=suuntaaja --koord --vaikea
--lapipeli=apusuuntaaja
--lapipeli=apusuuntaaja --koord --vaikea
--lapipeli=laskija --sekoitus --korjaa
--lapipeli=laskija --muodot --katso
--lapipeli=johtaja --hj --koord --muodot
--lapipeli=suuntaaja --raskas --koord --muodot
--lapipeli=suuntaaja --sekoitus
--tuhotesti
--kiikaritesti
--taukotesti
--kosketustesti"
fi
xargs -P "$rinnakkain" -I{} sh -c 'godot --headless --fixed-fps 20 ./ -- {} > "$LOKIT/$(echo "{}" | tr -d " ").loki" 2>&1' <<EOF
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
