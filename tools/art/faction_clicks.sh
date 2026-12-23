#!/usr/bin/env bash
# 12-22 faction looks: each look's button press, made from the game's own ui_click.wav (no new recording, no credits).
#   tools/art/faction_clicks.sh        writes assets/audio/sfx/ui_click_<faction>.wav; audio.json names them (SkinData "click")
# The Crown's rings a little (higher, a short bright echo); the Clans' is a thud on hide (lower, duller); the Candlewake's is
# muffled (lower, dull, a soft tail). Each is brought back to the original's peak, so the mix in audio.json stays the same.
set -eu
cd "$(dirname "$0")/../../assets/audio/sfx"
peak() { ffmpeg -hide_banner -i "$1" -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(-\{0,1\}[0-9.]*\) dB/\1/p'; }
want=$(peak ui_click.wav)
make() {  # name, filter
	ffmpeg -v error -y -i ui_click.wav -af "$2" -ar 44100 -ac 1 -c:a pcm_s16le "tmp_$1.wav"
	gain=$(python3 -c "print(round($want - ($(peak tmp_$1.wav)), 2))")
	ffmpeg -v error -y -i "tmp_$1.wav" -af "volume=${gain}dB" -ar 44100 -ac 1 -c:a pcm_s16le -bitexact "ui_click_$1.wav"
	rm "tmp_$1.wav"
}
make kingdom "asetrate=44100*1.12,aresample=44100,apad=pad_dur=0.06,aecho=0.8:0.5:22:0.3,highpass=f=300"
make beasts "asetrate=44100*0.70,aresample=44100,lowpass=f=2200,bass=g=4:f=180"
make candlewake "asetrate=44100*0.84,aresample=44100,lowpass=f=1500,apad=pad_dur=0.08,aecho=0.7:0.4:45:0.22"
for f in kingdom beasts candlewake; do echo "$f $(ffprobe -v error -show_entries stream=duration -of csv=p=0 ui_click_$f.wav) s, peak $(peak ui_click_$f.wav) dB (ui_click: $want dB)"; done
