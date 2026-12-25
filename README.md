# PrototypeGame
A proof of concept and learning experience for Godot game design

## Controls

| Key | Action |
|---|---|
| W A S D, mouse | Move and look |
| Shift (hold) | Sprint |
| Space | Jump. Press again in the air for a double jump. |
| Ctrl or C (hold) | Crouch. At sprint speed, slide. |
| Escape | Open and close the menu. The match continues while the menu is open. |

The keys in this table are the defaults. The menu can change all of them, except Escape.

To run on a wall, jump beside it at speed and hold W. Press Space to jump off.
The movement values are in `resources/player/pilot_movement.tres`.

## Multiplayer

The server simulates the game at 128 ticks per second and has authority. The start menu can host or
join a game. The host must open UDP port 7777 for players on the internet. The game uses IPv4 only: join
with an IPv4 address or a host name.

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

## Settings

- The autoload `GameSettings` applies the settings and saves them in `user://settings.cfg`.
- The ambient occlusion option sets `ssao_enabled` in the `WorldEnvironment` of each map. Set the strength and
  radius in the map.
- A new action in the input map gets a row on the keybinds page automatically.
- A new bus in `default_bus_layout.tres` gets a volume slider automatically. Put sounds on `Music` or `Effects`.
- For a new video option, write a `ChoiceSetting` and add it in `VideoSettings`.

## Upscaling

The default mode is Quality. The renderer selects the upscaler:

- Vulkan: AMD FSR 2.2.
- Metal (Apple Silicon Macs): Apple MetalFX, temporal type.
- OpenGL: none.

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
