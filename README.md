# REWIND (working title)

Mobile-first 3D time-manipulation puzzle game made with Godot 4.8. Record an attempt, rewind, and your past self replays it as a holographic "echo". Solve each room by co-operating with your past selves.

> You can't change the past. You can only play with it.

Planning and feasibility assessment: [docs/PLANNING.md](docs/PLANNING.md)
Android build, release blockers and device test checklist: [docs/ANDROID_RELEASE.md](docs/ANDROID_RELEASE.md)

## Screenshots

| | |
|---|---|
| ![Main menu](docs/screenshots/01-main-menu.jpg) | ![Gameplay](docs/screenshots/02-gameplay.jpg) |
| Main menu: the player idles while its echoes pace their loops | Third-person view in the AETERNUM facility |
| ![Recording](docs/screenshots/03-recording.jpg) | ![Rewind](docs/screenshots/04-rewind.jpg) |
| Recording starts: an energy ring at your feet, the floor lights blue | Rewind cinematic: the take runs backwards to the start, with time code |
| ![Three echoes](docs/screenshots/05-three-echoes.jpg) | ![Plate and door](docs/screenshots/06-plate-and-door.jpg) |
| Three real recorded echoes, each with its path on the floor | An echo holds the lit plate (its path dotted behind it); the door is open |
| ![Moving platform](docs/screenshots/07-moving-platform.jpg) | ![Room clear](docs/screenshots/08-room-clear.jpg) |
| Riding the lift (lit while moving, path guide beside it) | Room clear: stats and the recovered memory fragment |
| ![Settings](docs/screenshots/09-settings.jpg) | ![Mobile](docs/screenshots/10-mobile.jpg) |
| Settings: volume, sensitivity, shake, vibration, graphics | Phone layout with touch controls |
| ![Character](docs/screenshots/11-character.jpg) | ![Stride](docs/screenshots/12-stride.jpg) |
| The player beside its echo from a moment ago | Walking: planted foot flat on the floor, heel lifting behind |
| ![Room 8](docs/screenshots/room-8-awakening.jpg) | ![Rooms](docs/screenshots/13-rooms.jpg) |
| Room 8: bridge, lift and timed gate | All 20 rooms, with best echoes and memories |
| ![Leaderboard](docs/screenshots/14-leaderboard.jpg) | |
| Leaderboard: username and chapter score | |

All captured from the running game by `tests/screenshot_rooms.gd` (real recordings and rewinds, nothing staged; the title card and hint text are hidden in the showcase shots).

## What's in it

- **Chapter 1, "Awakening"**: 20 rooms. Rooms 1-8 teach one idea each: Wake, First Echo, Two Plates, Timing, Ascent, Chain, Three Selves, Awakening. Rooms 9-20 combine them and get harder: Bridge Keepers, Short Fuse, High and Low, Ferry, Cell Block, Overlap, Far Side, Countdown, Two Jobs, Dependency, Ferry Lock, Convergence. They add moving ferries over pits, locked cells, doors that need three plates at once, and one echo doing two jobs in sequence.
- **Username and leaderboard**: set a username in Settings. The Leaderboard screen shows your chapter score (100 per room, +50 at or under par, +25 per memory). On Android the score also goes to a global Google Play Games leaderboard, once the Play Console IDs are filled in (see `docs/ANDROID_RELEASE.md`, row 6b).
- **Echo system**: up to 3 echoes per room, 20 s per recording, exact replays (positions recorded every physics tick, lever pulls replayed on the same tick).
- **Puzzle pieces**: pressure plates, doors, rising bridges, toggle and timed levers, lifts, memory shards (optional collectibles with story logs).
- **Menus**: main menu, room select with progress, leaderboard, settings (camera, quality, touch controls), pause, room-clear screen with par.
- **Saves**: progress and settings are saved automatically.
- **Controls**: keyboard + mouse, and on-screen touch controls on phones.
- **Third-party**: [godot-play-game-services](https://github.com/godot-sdk-integrations/godot-play-game-services) (MIT) in `addons/`, for Play Games leaderboards.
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
godot --headless --fixed-fps 60 --path . --script res://tests/run_tests.gd
```

56 tests, including every echo rule from the design doc, full playthroughs of all 20 rooms with simulated controls, saving, and touch input (joystick, and camera swipes that start on a button being ignored). Exits 0 when all pass. Set `TEST=<part of a name>` to run only some.

Showcase screenshots and every room (needs a window): `godot --path . --script res://tests/screenshot_rooms.gd -- <folder>`

Gameplay video (needs a window): `godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 --script res://tests/record_video.gd`

## Building

`export_presets.cfg` has Windows and Android presets. See [docs/ANDROID_RELEASE.md](docs/ANDROID_RELEASE.md) for what is needed before Google Play (toolchain, AAB, app ID, signing, target SDK). App icons are generated by `python tools/make_icon.py`.

## Status

Chapter 1 playable end to end on PC. Not yet tested on a real Android phone.

Gameplay animation pass (2026-12-17):
- Walking: the gait cycle advances with distance walked, and each foot is placed by two-bone IK. A planted foot stays where it touched down (forward, sideways while turning, and with a hip twist when the body turns) while the swinging foot arcs to the next spot. Heels lift and the foot rolls over the toe; the hips drop when the feet are apart.
- Proportions: smaller helmet, neck, pelvis, slimmer shoulders, ankles with separate boots and soles.
- Transitions: walk/run blend by speed, the upper body leans into turns and when speeding up, landing crouch keeps the feet planted, feet shuffle back under the body when you stop.
- Echo sync: the animation is deterministic and restarts with the timeline, the take records whether you were on the ground each tick, and the lever reach plays on the tick the pull is applied. Echoes now match the original pose tick for tick (tested in every room).
- Rewind cinematic: the room freezes at the start, letterbox bars and a counting-down time code appear, and every echo visibly runs backwards along its path to the start; then you re-form. Any key or tap skips it; puzzle timing is untouched.
- Video: [docs/video/gameplay.mp4](docs/video/gameplay.mp4) (62 s, recorded from the real game driven by key presses): walking, running, sharp turns, stopping, a jump, the rewind cinematic, and three echoes holding three doors at once in room 7.
- Determinism: a test replays room 8 twice (echoes on a plate, a timed lever and a moving lift at once) and checks every object, platform and echo is identical on every tick.
- Tests: every room's playthrough now checks echo pose sync on every tick and that walking feet stay on the floor without sliding. Measured: echo pose difference at most 0.00004; planted-foot slide 3-6% of distance walked in straight lines and gentle curves (25-50% during sharp on-the-spot pivots, which aren't foot-locked); feet within 2 cm of the floor.

Master visual and animation upgrade (2026-12-17):
- Character: a jointed procedural rig (hips, knees, elbows, torso, head) with idle breathing, walk-to-run blend, takeoff stretch, air tuck, landing crouch, footstep sounds, and an arm reach when you use a lever. The suit glows blue while recording.
- Echoes: glitching holograms with drifting scanlines. They build up from a ring of light after a rewind, dissolve in violet when cleared, and play the reach animation only on the tick where they really pulled the lever (driven by the recorded events, nothing invented).
- Time effects: recording sends an energy ring across the floor; rewind gives a violet swirl with a colour split, a camera FOV kick and a light shake, and the floor grid pulses.
- Facility: pillars with light strips, vents, conduits with status lights, a machinery wall with AETERNUM signage, a deep lower level and reactor towers below. All visual only (no collision), so puzzles are unchanged.
- Puzzle feedback: plates glow cyan when you hold them and echo blue when an echo does; doors get frames with amber/cyan status lights; lifts get glowing edges, a path guide, and light up while moving.
- Sound: footsteps, landing, echo appear/vanish, and a looping facility hum on separate Effects and Ambience volume buses.
- UI: menu with the AETERNUM 2149 line and the idle player, fade-in screen transitions, Credits, a room clear screen with stats and a memory fragment panel, an echo counter and objective line on the HUD, and Settings with volume sliders, camera sensitivity and screen shake on/off.
- Fixed: screen shake had been moving the camera off its arm (now uses the lens offsets).

Game experience pass (2026-12-17):
- Each echo's whole path is dotted on the floor (brighter dots where it pulls a lever), so you can plan around your past selves.
- Room title card when a room starts.
- Room clear: white flash, sparks, the camera eases in.
- Levers: metal body, glowing knob and edge, animated throw with sparks.
- Phone vibration on record, rewind and room clear (Settings > Vibration; Android preset asks for the VIBRATE permission).
- Brighter facility walls for the top-down camera.

Visual upgrade, first pass (2026-12-17):
- Character: an exo-suit figure (white armour, cyan visor, glowing time-ring on the back) with a walk cycle; echoes use the same figure as blue holograms, walk the way you did, and carry a soft blue light.
- Facility look: brushed-metal wall panels with seams and a glowing trim line, metal floor tiles under the grid, a reflection sky so metal catches light, light fog, drifting dust.
- Feedback: sparks when a plate is pressed, an echo materialises or a memory is taken; doors ease open and light a cyan seam when powered; the exit beam glows and lifts particles; memory shards cast violet light.
- Main menu: live 3D backdrop with three echoes pacing loops and a slowly turning camera.
- All procedural (no imported models), CPU particles in small counts. Low quality turns off fog as well as glow and shadows. About 650 FPS uncapped on the dev PC (was about 1,000).

Recent changes (audit pass, 2026-12-17):
- Touch: on-screen controls and HUD stay inside the phone's safe area (notches, rounded corners); orbit-camera swipes that start on a button no longer turn the camera; swipe sensitivity lowered; CLEAR button enlarged.
- Hints name the on-screen buttons on phones and the keys on PC.
- Rewind effect: screen tears and washes blue for half a second; new echoes materialise from the feet up; recording start flashes orange.
- FPS counter only in debug builds.
- App and Android adaptive launcher icons.
