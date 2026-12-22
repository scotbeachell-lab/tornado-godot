# TORNADO for the PC

A Godot 4.8 remake of the Commodore 64 demo [c64-tornado](https://github.com/scotbeachell-lab/c64-tornado): the same scene, rope sway, debris orbits and tune, in 3D.

![The twister lifts 300 sensors](docs/twister.jpg)
![The chasers survey the damage](docs/survey.jpg)
![The C64 look](docs/c64.jpg)

- Play: download the Linux or Windows build from [Releases](https://github.com/scotbeachell-lab/tornado-godot/releases). It needs a graphics card with Vulkan. From source: `godot --path .`
- Build: `godot --headless --export-release Linux` / `Windows` (needs the 4.8 export templates; create the `export/` folders first).

## Keys
T: send in the storm chasers (also happens by itself). C: C64 look and SID-style sound. K: another cow (hold for a herd). L: lightning. Drag: look round. Wheel: zoom. R: reset view.
M: mute. F: full screen. H: help. Esc: quit.

## How it works
- `shaders/storm.gdshader`: funnel, dust and clouds, ray-marched in one full-screen pass that respects the depth buffer. Shape from the C64 width table.
- `shaders/c64.gdshader`: 160x200 pixels, ordered dither, C64 palette, scanlines; double horizontal resolution in the border strip.
- `main.gd` runs the scene, `props.gd` builds the farm and debris from primitives, `overlay.gd` is the scroller (text at the top).
- `tools/audio.py` renders all audio (needs numpy) from the C64 note tables: an HD and a SID-style mix of equal length that play in step.
- The funnel's bend is `rope()` in `shaders/rope.gdshaderinc` and its twin `centre()` in `main.gd`: change both together.
- The herd: `settle()` puts a random animal or tree in the field, `pick_up()` sends one up every 1-3 s; animals are flung off over the horizon at the top, trees and wreckage vanish into the cloud; `HERD` and `AIRBORNE` set the numbers.

- Lightning: `strike()` picks a building, tree or patch of crops. `damage.gd` chars, collapses and (after 42 s) restores buildings, `fire.gd` is one fire, `shaders/scorch.gdshaderinc` the burnt crops, `tools/fire_audio.py` the crackle.
- The chase: `chase.gd` runs the truck, the DOROTHY drum and the 300 sensors on one clock (`t`); `hud.gd` draws the laptop from the real sensor positions; `lure` pulls the funnel's foot onto the drum. `power` (0-1) is the life of the twister: it dies after the release, things in the air come down, the crew surveys the damage, and a new one forms. `tools/chase_audio.py` makes its sounds.

## Tests
`--chase=0` starts the chase at that second. `--herd --quick` makes the herd leave after 5 s. `--hit=Barn,Silo,Pump,BigTree,Tree,Field` strikes those in turn.
`godot --path . -- --shot=/tmp/a.png --at=6 [--c64] [--strike] [--cows] [--yaw=70]`, `-- --bench`, `-- --keys`,
`--fixed-fps 30 --path . -- --herd` (90 simulated seconds of pick-ups), and `--run` with `--shot` to simulate from the start.

MIT, see [LICENSE](LICENSE). Built with the [Godot Engine](https://godotengine.org/license) (MIT). The storm chase is a fan homage to the film *Twister* and is not connected with it.
