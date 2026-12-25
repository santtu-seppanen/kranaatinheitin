#!/bin/bash
# Kuvaa ja koostaa trailerin: tools/traileri/tee_traileri.sh [ulos.mp4]
# Tarvitsee godotin, ffmpegin ja uv:n (Python-paketit asennetaan työkansioon). Kestää noin 7 min.
# Välitiedostot (noin 5 Gt) jäävät kansioon $TYO; OTOKSET="isku sulku" kuvaa uudestaan vain nimetyt ja OTOKSET=ei
# tekee vain leikkauksen, grafiikat, puheen ja musiikin. Puhemalli ja soitinnäytteet (100 Mt) ladataan kerran.
set -e
cd "$(dirname "$0")/../.."
ULOS=${1:-export/traileri.mp4}
TYO=${TYO:-${TMPDIR:-/tmp}/krh_traileri}
PYTHON=$TYO/venv/bin/python
[ -e override.cfg ] && { echo "override.cfg on jo olemassa: siirrä se ensin"; exit 1; }
mkdir -p "$TYO" "$(dirname "$ULOS")"
trap 'rm -f override.cfg' EXIT
if [ ! -x "$PYTHON" ]; then
	uv venv -q -p 3.12 "$TYO/venv"
	uv pip install -q -p "$PYTHON" numpy piper-tts
	uv pip install -q -p "$PYTHON" --no-deps tinysoundfont  # pyaudio (suora toisto) ei ole tarpeen
fi
hae() { [ -s "$TYO/$1" ] || { curl -fL -o "$TYO/$1.osa" "$2" && mv "$TYO/$1.osa" "$TYO/$1"; }; }
PIPER=https://huggingface.co/rhasspy/piper-voices/resolve/main/fi/fi_FI/harri/medium
hae fi_FI-harri-medium.onnx.json $PIPER/fi_FI-harri-medium.onnx.json
hae fi_FI-harri-medium.onnx $PIPER/fi_FI-harri-medium.onnx
hae orkesteri.sf3 https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/MuseScore_General.sf3
# Kuva piirretään aina 1920 x 1080:nä ikkunan koosta riippumatta.
printf '[display]\nwindow/size/viewport_width=1920\nwindow/size/viewport_height=1080\nwindow/stretch/mode="viewport"\n\n[editor]\nmovie_writer/video_quality=0.95\n' > override.cfg

kuvaa() {  # otokset rinnakkain, pienet ikkunat vierekkäin
	local i=0 k
	for k in "$@"; do
		godot ./ --write-movie "$TYO/$k.avi" --fixed-fps 30 --resolution 480x270 --position "$((i % 2 * 490 + 20)),$((i / 2 * 310 + 60))" \
			-- --traileri="$k" > "$TYO/$k.log" 2>&1 &
		i=$((i + 1))
	done
	wait
	for k in "$@"; do
		grep -q '|loppu$' "$TYO/$k.log" || { echo "otos $k epäonnistui: $TYO/$k.log"; exit 1; }
	done
}
# shellcheck disable=SC2086
if [ "$OTOKSET" = ei ]; then
	:  # vain leikkaus, grafiikat ja äänet
elif [ -n "$OTOKSET" ]; then
	kuvaa $OTOKSET
else
	kuvaa asema laskenta suuntaus maisema
	kuvaa johto isku sulku saa
fi

python3 tools/traileri/leikkaa.py aikajana "$TYO"
rm -rf "$TYO/grafiikat"
godot --path . res://tools/traileri/grafiikat.tscn --resolution 320x180 -- --aikajana="$TYO/aikajana.json" --ulos="$TYO/grafiikat" > "$TYO/grafiikat.log" 2>&1 &
"$PYTHON" tools/traileri/musiikki.py "$TYO/aikajana.json" "$TYO/orkesteri.sf3" "$TYO/musiikki.wav"
"$PYTHON" tools/traileri/puhe.py "$TYO/aikajana.json" "$TYO/fi_FI-harri-medium.onnx" "$TYO/puhe.wav"
wait
python3 tools/traileri/leikkaa.py koosta "$TYO" "$ULOS"
echo "valmis: $ULOS"
