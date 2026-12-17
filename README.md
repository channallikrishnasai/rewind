# REWIND (working title)

Mobile-first 3D time-manipulation puzzle game made with Godot 4.8. Record an attempt, rewind, and your past self replays it as a holographic "echo". Solve each room by co-operating with your past selves.

> You can't change the past. You can only play with it.

Planning and feasibility assessment: [docs/PLANNING.md](docs/PLANNING.md)

## What's in it

- **Chapter 1, "Awakening"**: 8 rooms: Wake, First Echo, Two Plates, Timing, Ascent, Chain, Three Selves, Awakening.
- **Echo system**: up to 3 echoes per room, 20 s per recording, exact replays (positions recorded every physics tick, lever pulls replayed on the same tick).
- **Puzzle pieces**: pressure plates, doors, rising bridges, toggle and timed levers, lifts, memory shards (optional collectibles with story logs).
- **Menus**: main menu, room select with progress, settings (camera, quality, touch controls), pause, room-clear screen with par.
- **Saves**: progress and settings are saved automatically.
- **Controls**: keyboard + mouse, and on-screen touch controls on phones.
- **Sound**: generated sound effects (`python tools/make_sfx.py` rebuilds them).

## Run

Open the folder in Godot 4.8 and press F5. Running from the editor unlocks every room. In an exported game, rooms unlock in order.

## Controls

| Action | Keyboard | Touch |
|---|---|---|
| Move | W A S D | left side of the screen (floating stick) |
| Jump | Space | JUMP |
| Use / pull lever | E | USE |
| Record a take | R | REC |
| Rewind | Q | REWIND |
| Clear all echoes | Backspace | CLEAR |
| Switch camera (Fixed / Orbit) | C | Settings |
| Look around (Orbit camera) | hold right mouse + drag | swipe the right side |
| Pause | Esc | II button / Back |

## How a room works

1. Press **Record**. The room resets and your moves are recorded.
2. Do part of the puzzle (stand on a plate, pull a lever, ride a lift).
3. Press **Rewind**. The room resets and your take becomes an echo that repeats it.
4. Record again with your echoes helping, or just walk through.
5. Falling into a pit cancels the current take; your earlier echoes stay.

## Tests

```
godot --headless --path . --script res://tests/run_tests.gd
```

27 tests, including every echo rule from the design doc and full playthroughs of rooms 2, 4, 5 and 8 with simulated controls. Exits 0 when all pass. Set `TEST=<part of a name>` to run only some.

Screenshots of every room (needs a window): `godot --path . --script res://tests/screenshot_rooms.gd -- <folder>`

## Building

`export_presets.cfg` has Windows and Android presets. Building needs Godot's export templates (Editor > Manage Export Templates). Android also needs Java 17 and the Android SDK, set in Editor Settings > Export > Android. Before a Play Store release, change `package/unique_name` from `com.example.rewind` and sign with your own release keystore (never commit the keystore).

## Status

Chapter 1 playable end to end on PC. Not yet tested on a real Android phone.
