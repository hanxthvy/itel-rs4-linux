#!/bin/sh
# push-audio.sh [file] [detik] - kirim audio ke HP dan putar di speaker.
# Tanpa argumen: bikin tone 60 Hz 10 detik, kirim, putar, hapus.
set -e
H=${HP:-root@10.15.19.82}
F=${1:-}
D=${2:-10}

if [ -z "$F" ]; then
	F=/tmp/repro-$$.wav
	python3 - "$F" "$D" <<'PY'
import math, struct, sys, wave
path, dur = sys.argv[1], float(sys.argv[2])
w = wave.open(path, 'wb')
w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000)
n = int(48000 * dur)
for i in range(n):
    v = int(12000 * math.sin(2 * math.pi * 60 * i / 48000))
    w.writeframesraw(struct.pack('<hh', v, v))
w.close()
PY
fi

case "$F" in
	*.wav|*.WAV) AW="aplay -q" ;;
	*) AW="aplay -q -t raw -f S16_LE -r 48000 -c 2" ;;
esac

scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "$F" "$H":/tmp/play.wav
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes "$H" "
	amixer -c 0 cset "name=Speaker PCM Playback Volume" 90% >/dev/null 2>&1
	amixer -c 0 sset "Ext_Speaker_Amp" on >/dev/null 2>&1
	amixer -c 0 sset 'I2S3_CH1 DL1_CH1' on >/dev/null 2>&1
	$AW /tmp/play.wav; echo 'selesai putar'
"
