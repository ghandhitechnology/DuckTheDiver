# Last Migration

A 2D pixel art metroidvania for PC. The flock has gone, one egg was left behind,
and a duckling with a broken umbrella has to grow up alone in a valley people ruined.

The full plan is in [docs/DESIGN.md](docs/DESIGN.md).

## Play the test room

1. Install [Godot 4.7 or newer](https://godotengine.org/download) (the standard version, not .NET).
2. Open Godot, choose **Import**, and pick `project.godot` from this folder.
3. Press **F5**.

| Action | Keyboard | Gamepad |
|---|---|---|
| Move and aim | Arrows or WASD | Left stick or D-pad |
| Jump | Z or Space | A |
| Attack (hold to coil) | X or J | X |
| Umbrella (hold) | C or K | Right trigger or RB |
| Dash | Shift or L | B |
| Eat to heal (hold) | V or I | Y |
| Read a note, rest in the nest | Up | Up |
| Restart the room | R | Back |

## Where things are

| Folder | What is in it |
|---|---|
| `scenes/` | The room, the duckling, the mobs and the heron. Open `test_room.tscn` to move things around. |
| `scripts/` | All game code. `umbrella.gd` holds the umbrella physics and `duck_body.gd` draws the duck. Both have their tuning numbers at the top. New mobs start from `mob.gd`, and `fx.gd` holds the effects any boss can use. |
| `art/`, `audio/` | Placeholder pixel art and sounds, made by the scripts in `tools/`. |
| `tests/` | Automatic checks. Run `godot --headless --path . --fixed-fps 120 -s tests/run_tests.gd`. |
