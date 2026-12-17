# REWIND (working title)

Mobile-first 3D time-manipulation puzzle game made with Godot 4.8. Record an attempt, rewind, and your past self replays it as an "echo" you co-operate with.

> You can't change the past. You can only play with it.

Planning and feasibility assessment: [docs/PLANNING.md](docs/PLANNING.md)

## Run

Open the folder in Godot 4.8 and press Play.

## Tests

```
godot --headless --path . --script res://tests/run_tests.gd
```

Exits 0 when all tests pass.

## Controls (PC)

| Action | Key |
|---|---|
| Move | W A S D |
| Jump | Space |
| Interact | E |
| Record | R |
| Rewind | Q |
| Switch camera (Fixed / Orbit) | C |
| Look around (Orbit camera) | Hold right mouse + drag |

## Status

Milestone 1 (player + camera) done: walk, jump, Fixed camera by default, Orbit camera as an option (saved between runs). Next: Milestone 2, the echo system.
