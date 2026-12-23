# Last Migration

A 2D pixel art metroidvania for PC. The flock has gone, one egg was left behind,
and a duckling with a broken umbrella has to grow up alone in a valley people ruined.

The full plan is in [docs/DESIGN.md](docs/DESIGN.md).

## Play

1. Install [Godot 4.7 or newer](https://godotengine.org/download) (the standard version, not .NET).
2. Open Godot, choose **Import**, and pick `project.godot` from this folder.
3. Press **F5**.

Your journey is saved at every nest and every door. To try one room by itself, open it in `scenes/` and
press **F6**. Nothing is saved then.

To make a version that runs without Godot, for Windows, Mac, Linux or the browser:

```bash
python3 tools/build.py ../build
```

| Action | Keyboard | Gamepad |
|---|---|---|
| Move and aim | Arrows or WASD | Left stick or D-pad |
| Jump | Z or Space | A |
| Attack (hold to coil) | X or J | X |
| Umbrella (hold) | C or K | Right trigger or RB |
| Dash | Shift or L | B |
| Umbrella as a boat (hold, on water) | Down + C | Down + RT |
| Eat to heal (hold) | V or I | Y |
| Read a note, rest in the nest | Up | Up |
| Pause | Esc | Start |
| Start the room again | R | Back |

## Where things are

| Folder | What is in it |
|---|---|
| `scenes/` | The rooms, the duckling and the bosses. `warm_place.tscn` is where a new game begins. `test_room.tscn` is only for trying things out and for the tests. |
| `tools/rooms/` | The rooms of the swamp and the city, as short layout files. Change one and run it again to write its scene. `kit.py` explains how. |
| `scripts/` | All game code. `umbrella.gd` holds the umbrella physics and `duck_body.gd` draws the duck. Both have their tuning numbers at the top. New mobs start from `mob.gd`, where you also say what they hunt and what they fear, `fx.gd` holds the effects any boss can use, and `stage_boss.gd` puts dusk, a storm and an entrance around one. Rooms start from `room.gd`, `swamp_room.gd` adds the siren and the black rain, and `dark.gd` lights the ones without a sun. `house.gd` builds a whole house from a few settings, and `furniture.gd` holds everything you can put in it. |
| `art/`, `audio/` | Pixel art and sounds, made by the scripts in `tools/`. |
| `music/`, `tools/music/` | The soundtrack, and its scores as Python files. `orchestra.py` explains how to play them. `scripts/music.gd` decides what you hear. |
| `tests/` | Automatic checks. Run `godot --headless --path . --fixed-fps 120 -s tests/run_tests.gd`. |

## Credits

The orchestra is played on two free sets of recorded instruments, both under the MIT licence:
MuseScore General by S. Christian Collins and FluidR3 GM by Frank Wen.
