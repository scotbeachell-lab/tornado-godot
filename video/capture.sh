#!/bin/sh
# capture.sh WORK NAME 1920xHEIGHT FRAMES [demo flags]
# Records WORK/NAME/00000.jpg ... at 60 fps and WORK/NAME.wav. The demo runs from a fixed seed, so sound and
# picture can be recorded in separate runs, and the picture in slices side by side.
set -e
P=$(cd "$(dirname "$0")/.." && pwd); mkdir -p "$1"; W=$(cd "$1" && pwd); N=$2; R=$3; F=$4; shift 4; SLICES=${SLICES:-4}
C=$W/project_$N; rm -rf "$C" "$W/$N"; mkdir -p "$C" "$W/$N"
cp -r "$P"/*.gd "$P"/*.uid "$P"/main.tscn "$P"/project.godot "$P"/shaders "$P"/audio "$P"/art "$P"/.godot "$P"/video/grab.gd "$C"/
sed -i "/window_.*_override/d; s/^\[display\]/[autoload]\nGrab=\"*res:\/\/grab.gd\"\n\n[display]\nwindow\/size\/borderless=true/; s/viewport_height=.*/viewport_height=${R#*x}/; s/mode=\"canvas_items\"/mode=\"viewport\"/; s/aspect=\"expand\"/aspect=\"ignore\"/" "$C/project.godot"
i=0
while [ $i -lt "$SLICES" ]; do
	godot --path "$C" --resolution 480x270 --fixed-fps 60 --disable-vsync --audio-driver Dummy -- --nohelp "$@" --grab="$W/$N",$((F * i / SLICES)),$((F * (i + 1) / SLICES)) > "$W/$N.$i.log" 2>&1 &
	i=$((i + 1))
done
# sound: same run with a tiny picture, as the movie writer spends its time encoding that
cp -r "$C" "$C.s"; sed -i "/^Grab=/d; s/viewport_width=.*/viewport_width=64/; s/viewport_height=.*/viewport_height=36/" "$C.s/project.godot"
godot --path "$C.s" --resolution 64x36 --fixed-fps 60 --disable-vsync --write-movie "$W/$N.avi" --quit-after $((F + 30)) -- --nohelp "$@" > "$W/$N.sound.log" 2>&1 &
wait
python3 - "$W/$N" <<'PY'
import struct, sys, wave
b = open(sys.argv[1]+'.avi', 'rb').read(); i = b.index(b'movi')+4; out = []
while i+8 < len(b) and b[i:i+4] != b'idx1':
    s = struct.unpack('<I', b[i+4:i+8])[0]
    if b[i:i+4] == b'01wb': out.append(b[i+8:i+8+s])
    i += 8+s+(s & 1)
with wave.open(sys.argv[1]+'.wav', 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000); w.writeframes(b''.join(out))
PY
rm -rf "$C" "$C.s" "$W/$N.avi"
grep -hE "SCRIPT|SHADER" "$W/$N".*.log || true
for f in "$W/$N".?.log; do stat -c "%n finished %y" "$f"; done | cut -c1-120 > "$W/$N.times"
echo "$N: $(ls "$W/$N" | wc -l) of $F frames"
