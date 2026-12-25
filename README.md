# PrototypeGame
A proof of concept and learning experience for Godot game design

## Controls

| Key | Action |
|---|---|
| W A S D, mouse | Move and look |
| Shift (hold) | Sprint |
| Space | Jump. Press again in the air for a double jump. |
| Ctrl or C (hold) | Crouch. At sprint speed, slide. |
| Escape, mouse click | Release and capture the mouse |

To run on a wall, jump beside it at speed and hold W. Press Space to jump off.
The movement values are in `resources/player/pilot_movement.tres`.

## Multiplayer

The server simulates the game at 128 ticks per second and has authority. The start menu can host or
join a game. The host must open UDP port 7777 for players on the internet.

| Option (after `--`) | Action |
|---|---|
| `--host` | Host and play immediately |
| `--join=ADDRESS` | Join a host immediately |
| `--server` | Start a server without a player. Use it with `--headless`. |
| `--port=NUMBER` | Use a different port |

Example: `godot --headless --path . -- --server --port=7777`

- The client moves its own pilot immediately and sends its commands, not its position.
- The server simulates the commands and sends the result. The client corrects a difference.
- Other pilots are shown 8 ticks (62.5 ms) in the past, so that late packets do not cause jumps.
- A new value that changes pilot movement must be in `PilotSnapshot` and `PilotCodec`.

## FSR upscaling

On Vulkan, the game uses AMD FSR 2.2 in the Quality mode. On Metal and OpenGL, FSR is off.
The autoload `Upscaling` (`scripts/video/fsr_upscaling.gd`) controls it:

```gdscript
if Upscaling.is_available():
	Upscaling.quality = FsrUpscaling.Quality.BALANCED
```

## Development

- Open the project with Godot 4.8 (standard version).
- Put tests in `tests/` with the name `test_<subject>.gd`. Each test is a `test_*` method that uses `assert()`.
- Run the tests on Linux: `GODOT=/path/to/godot bash tools/run_tests.sh .`
- GitHub Actions runs all tests on each pull request. A failed test must block the merge.
