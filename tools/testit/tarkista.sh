#!/bin/sh
# Tarkistaa kaikki skriptit (jäsennys ja varoitukset) ja ajaa taukovalikon, kosketusnappien, tuhoutumisen (ajoneuvot, puut) ja läpipelin
# (johtaja ja laskija, kumpikin tutustumis- ja vaikealla tasolla) testit.
# Ajo: tools/testit/tarkista.sh
set -e
cd "$(dirname "$0")/../.."
vikoja=0
for f in scripts/*.gd tools/testit/*.gd; do
	# Autoloadit (Sfx, Settings) eivät ole käytössä --check-only -ajossa, joten niiden "Identifier not found"
	# ja siitä seuraava "Failed to compile depended scripts" eivät ole virheitä.
	out=$(godot --headless --check-only --script "res://$f" 2>&1 \
		| grep -E "Parse Error|Compile Error" \
		| grep -vE "Identifier not found: (Sfx|Settings)|Failed to compile depended scripts" || true)
	if [ -n "$out" ]; then
		echo "VIRHE $f"
		echo "$out"
		vikoja=$((vikoja + 1))
	fi
done
echo "--- skriptit tarkistettu, virheitä: $vikoja"
echo "--- taukovalikko"
godot --headless ./ -- --taukotesti 2>&1 | grep -E "TESTI|SCRIPT ERROR" || true
echo "--- kosketusnapit"
godot --headless ./ -- --kosketustesti 2>&1 | grep -E "TESTI|SCRIPT ERROR" || true
echo "--- ajoneuvot ja puut"
godot --headless ./ -- --tuhotesti 2>&1 | grep -E "TESTI|SCRIPT ERROR" || true
echo "--- läpipeli (johtaja)"
godot --headless ./ -- --lapipeli=johtaja 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR" || true
echo "--- läpipeli (laskija)"
godot --headless ./ -- --lapipeli=laskija 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR" || true
echo "--- läpipeli (laskija, TJ:n korjauksin)"
godot --headless ./ -- --lapipeli=laskija --korjaa 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR" || true
echo "--- läpipeli (johtaja, vaikea)"
godot --headless ./ -- --lapipeli=johtaja --vaikea 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR" || true
echo "--- läpipeli (laskija, vaikea)"
godot --headless ./ -- --lapipeli=laskija --vaikea 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR" || true
echo "--- läpipeli (suuntaaja)"
godot --headless ./ -- --lapipeli=suuntaaja --nopeus=3 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR" || true
echo "--- läpipeli (suuntaaja, vaikea, koordinaattimenetelmä)"
godot --headless ./ -- --lapipeli=suuntaaja --koord --vaikea --nopeus=3 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR" || true
echo "--- läpipeli (johtaja, kiikari silmillä; eri virheet ja niiden määrät)"
godot --headless ./ -- --lapipeli=johtaja --kiikari --nopeus=3 2>&1 | grep -E "TESTI|KRH RIKE|SCRIPT ERROR|Invalid polygon" | sort | uniq -c || true
