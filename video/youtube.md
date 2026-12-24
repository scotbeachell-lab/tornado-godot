# YouTube: TORNADO for the PC

Files in `out/`: `tornado_pc_video.mp4` (1920x1080, 60 fps, 2:03), `tornado_pc_short.mp4` (1080x1920, 60 fps, 30.7 s, one loop of the tune), `thumbnail.png` (1280x720, for the video).

## Video

**Title:** I rebuilt my Commodore 64 tornado for the PC (and it got out of hand)

**Description:**

My Commodore 64 demo TORNADO, remade in 3D for the PC: a bendy twister made of ray-marched smoke, lightning that burns the farm down, flying cows, and storm chasers who send 300 sensors up the funnel and come back to look at the damage. One key turns it all back into 16 colours and fat pixels.

0:00 The Commodore 64 original
0:07 The PC version
0:14 The storm chasers
0:30 The sensors
0:38 The funnel
0:46 The C64 look
0:57 The twister dies
1:09 The damage
1:41 A new twister

Free download for Linux and Windows, with source: https://github.com/scotbeachell-lab/tornado-godot
The C64 original: https://github.com/scotbeachell-lab/c64-tornado

Vibed by LunarjetmaN. Made with Godot 4; code written with Claude. The picture was recorded frame by frame from the running program, with its own sound. The C64 opening is from the VICE emulator. The storm chase is a fan homage to the film Twister and is not connected with it.

**Tags:** tornado, godot, godot engine, commodore 64, c64, demoscene, remake, ray marching, volumetric, shader, storm chasers, retro computing, indie dev

## Short

**Title:** My C64 tornado, now on PC. With storm chasers #shorts #godot #c64

**Description:**

Two chasers, one drum, 300 sensors and a flying cow. Free for Linux and Windows, with source: github.com/scotbeachell-lab/tornado-godot
Vibed by LunarjetmaN, made with Godot, code written with Claude.

#shorts #godot #gamedev #c64 #commodore64 #demoscene

## Rebuild
WORK is any scratch folder (about 6 GB). Needs `../../c64-tornado/video/out/tornado_video.mp4`, the VICE ROMs, GStreamer, and Python with numpy + Pillow.

    ./capture.sh work short 1920x2084 1846 --seed=4 --chase=0 --look=23.04,26.88
    ./capture.sh work long 1920x1080 7376 --seed=2 --chase=14 --look=46.08,53.76
    python make.py work long
    python make.py work short
    python make.py work thumb 10.2 90
