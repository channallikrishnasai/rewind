# REWIND — Planning & Feasibility Assessment

> **Status (2026-12-17):** M0–M4 done, M6 partly done, M7 done for Chapter 1 (8 rooms), M5 code done
> (touch controls, Android preset) but not yet exported or tested on a phone. Decisions taken:
> camera Fixed by default + Orbit option; echoes not solid; echo limit blocks new takes
> (Clear resets); 20 s takes; no physics crates; frames stored as packed arrays (no per-frame
> TimelineFrame objects); recording samples after the player moves so echoes ride lifts exactly.

*Working title. See §12: the name needs a trademark / Play Store check before you spend money on art or a store page.*

---

## 1. Pitch

A short, mobile-first 3D puzzle game. You record a few seconds of action, rewind, and your past attempt replays as a blue holographic "echo" while you act alongside it. Every puzzle is solved by co-operating with yourself. Setting: AETERNUM facility, 2149; you are Subject 001 with no memory.

> *You can't change the past. You can only play with it.*

**Honest take:** the core idea is good and proven. Braid, *The Talos Principle*'s time recorders, *Timelie*, *We Were Here*-style co-op-with-yourself puzzles, and many jam games use it. That means two things: (a) it works, players get it fast; (b) it is *not* novel by itself. What will make it stand out is level design quality and how clean it feels on a phone, not the mechanic. Nobody can promise it will sell. Treat v1 as "ship a polished small game", not "go viral".

## 2. Gameplay loop

**Moment to moment (one attempt, ~5–20 s):**
1. Look at the room (exit is locked; plates, doors, platforms visible).
2. Tap **Record**. A timer starts (cap e.g. 20 s).
3. Move, jump, press things.
4. Tap **Rewind**. World resets to the room's start state; your recording becomes Echo 1.
5. Play again: Echo 1 replays exactly while you do the second part.
6. Exit opens → room complete.

**Per level:** 1 room = 1 puzzle, 1–4 minutes. Show echo count used vs. par (e.g. "solved with 2 echoes, par 2") for replay value. No fail state except "rewind and try again".

**Meta:** levels unlock in sequence; short story fragments (terminal logs, 2–3 lines) between rooms. That is enough story for v1.

## 3. Echo system breakdown

Key decision: **record inputs + explicit events, replay them deterministically against a world that is reset to a known state** — but **also store the player's transform every physics tick** and use it to drive the echo body. Why both:

- Pure input replay drifts (floating point, frame timing, physics contacts). One drifted centimetre = echo misses the plate = puzzle feels broken.
- Pure transform playback (what you call "naive interpolation") ignores the world: if an echo "stood on a plate" but the plate only triggers on physics overlap, it may not fire.

So: **echo position comes from recorded transforms (authoritative), echo interactions come from recorded events re-fired at the same tick.** Plates still detect echo bodies by overlap so "echo stands on plate" works naturally.

| Class | Job |
|---|---|
| `TimelineFrame` (Resource/struct) | tick index, position, rotation (yaw), animation state, on_floor |
| `TimelineEvent` | tick, type (`INTERACT`, `JUMP`, `PICKUP`…), target object ID |
| `TimelineData` | array of frames + events for one recording, length in ticks |
| `TimelineRecorder` | samples the player every `_physics_process` tick while recording; logs events |
| `EchoController` | a ghost body that plays one `TimelineData`: sets transform per tick, fires events on the target via the world |
| `EchoManager` | owns the list of echoes, enforces max 3 (drop oldest or block — decide §12), spawns / frees them |
| `TemporalWorld` | global tick clock (autoload or level node); `reset_to_start()`; lookup by stable ID |
| `TemporalInteractable` | base class: `temporal_id`, `capture_start_state()`, `restore_start_state()`, `apply_event()` |
| `TemporalState` | enum/state for the loop: `IDLE`, `RECORDING`, `REPLAYING`, `REWINDING` |

**Reset rules (explicit per type):**
- **Door:** computed from its inputs each tick (no own state). Reset = nothing.
- **Pressure plate:** pressed = "any player/echo body overlapping now". Reset = clear overlaps.
- **Switch/lever:** toggled by `INTERACT` events. Reset = initial value.
- **Moving platform:** position = pure function of `world_tick` (`path.sample(tick)`), never physics-driven. Reset = tick 0. This is what makes echoes on platforms solvable.
- **Collectible:** picked state reset on rewind; only "banked" on level complete.
- **Physics objects (crates):** **cut from v1** (see §5). If added later, make them kinematic and carried, not simulated.

**Stable IDs:** each interactable gets a `temporal_id: StringName` export, auto-filled from its node path at `_ready()` and validated as unique by the level on load (assert in debug).

**Interrupted recording:** recorder writes into a *new* `TimelineData`; it is only handed to `EchoManager` on a clean Rewind. Cancel/death/pause = discard. Earlier echoes are never mutated.

## 4. Technical architecture

- **Godot 4 (latest stable), typed GDScript, Mobile renderer** (not Forward+; Compatibility as fallback for very old GPUs).
- **Fixed physics tick 60 Hz** is the timeline clock. Rendering may run at 30 FPS; the timeline doesn't care.
- **Autoloads:** `TemporalWorld` (clock, ID registry, reset), `GameState` (progress/save), `Settings`. Keep it to these three.
- **Scenes:** `Player.tscn`, `Echo.tscn` (shares mesh, different material, no input), one `.tscn` per level, interactables as small reusable scenes.
- **Signals for wiring** (plate → door) set in the editor, not hardcoded.
- **Save:** one `ConfigFile` / JSON in `user://` (levels completed, settings). No cloud.
- **Tests:** a tiny headless test runner (`godot --headless --script res://tests/run_tests.gd`) that loads each test scene, simulates N ticks with scripted input, and asserts. No addon needed at first; GUT can be added later if it grows.

## 5. Hardest technical challenges

1. **Echo ↔ world consistency.** Getting "echo stands on plate while platform moves" to work every time. Mitigated by: transform playback + tick-driven platforms + overlap plates.
2. **Player vs. echo collision.** Can you stand on your echo? Huge design + bug surface. **Recommendation v1: echoes are not solid to the player** (they still press plates). Revisit later as a deliberate mechanic.
3. **Physics determinism.** Godot physics (Jolt or default) is not reliably deterministic across runs/devices. Physics-replayed crates would desync. **Cut from v1.**
4. **Paradoxes.** Echo 1 opened a door you later close with Echo 2, etc. Rule: the world is a pure function of (start state + all echo events + live player). Keep interactions simple so this rule stays easy.
5. **Touch camera in third person.** Swipe-to-orbit + joystick + 4 buttons on a phone is a lot of thumbs. See §6/§12.

## 6. Mobile performance strategy

- Mobile renderer, baked lighting (LightmapGI) or one directional light + unshaded/emissive materials. The neon-on-navy look is *cheap* if you lean into emission and skip real-time shadows.
- Echo look: unshaded transparent material + fresnel rim shader; no per-echo lights. Max 3 echoes keeps draw calls trivial.
- Glow: 1 cheap glow pass, toggled off on "Low" quality.
- Rooms are small and enclosed → no LOD/streaming needed.
- Target: lock 30 FPS by default, 60 option. Test on a real cheap Android from Milestone 1, not Milestone 5.
- Your Intel Arc iGPU laptop is fine for Godot dev; it is *not* a proxy for a low-end phone.

## 7. Realistic MVP scope

The doc asks for 5 chapters / 15–20 levels. For a solo, early-stage developer that is a multi-year project once art, audio, testing, and store work are counted. **Recommended v1:**

- **1 chapter, 8–10 short rooms**, each teaching one idea.
- Mechanics: walk, jump, record, rewind, plates, doors, levers, moving platforms. **No** combat, crates, enemies, or physics puzzles.
- 3 echoes max.
- Simple story via text logs; no voice, no cutscenes.
- Art: blocky sci-fi kit (primitives + 1 trim material), stylised capsule-ish player. Animation: idle/walk/jump only.
- Ship on Android (+ Windows build for free). Then watch retention data before making chapter 2.

**Camera recommendation:** use a **fixed or semi-fixed angled camera per room** (3/4 isometric-ish, optional small swipe rotate in 90° steps). Reasons: puzzle readability (you must see all plates at once), thumb load, fewer camera-clipping bugs. A free third-person orbit camera is the single biggest "unsuited to mobile" item in the doc.

## 8. First level — "Awakening" (5 rooms, ~5 minutes)

1. **Wake** — walk, jump to exit. Teaches controls. No echoes.
2. **First echo** — one plate holds the door open; when you step off, it closes. Record yourself standing on the plate, rewind, walk through while the echo holds it.
3. **Two plates** — door needs plates A and B held at once, and the exit is past the door, so you can't stand on either. Echo 1 on A, Echo 2 on B, you walk through. Teaches multiple echoes.
4. **Timing** — a lever opens a gate for 3 s; the gate is far from the lever. Echo pulls lever at the right moment while you're near the gate. Teaches timing.
5. **Platform** — moving platform carries the echo to a high plate that lowers a bridge. Teaches that the world resets identically each rewind.

Each room is a test scene from your required list, which is convenient: the level doubles as the integration test.

## 9. Project folder structure

```
rewind/
  project.godot
  addons/                  # empty until needed
  assets/
    materials/ meshes/ shaders/ audio/ fonts/
  scenes/
    player/  echo/  interactables/  levels/  ui/
  scripts/
    temporal/              # TimelineFrame, TimelineData, TimelineEvent, TimelineRecorder,
                           # EchoController, EchoManager, TemporalWorld, TemporalInteractable, TemporalState
    player/  interactables/  ui/  core/
  tests/
    run_tests.gd           # headless runner
    scenes/                # one .tscn per required test
  docs/
    PLANNING.md
  export_presets.cfg       # added at Milestone 5
  .gitignore  .gitattributes
```

## 10. Milestone checklist (small and testable)

- **M0 Foundation** — Godot installed, project created (Mobile renderer, 60 Hz physics, input map for WASD/Space/E/R), folder structure, git repo, headless test runner that runs and passes one trivial test. *Done when:* `godot --headless --script res://tests/run_tests.gd` exits 0.
- **M1 Player** — capsule player, move/jump, fixed camera, PC input. *Done when:* you can walk around a grey box room; on-screen FPS counter.
- **M2 Temporal core** — recorder, timeline data, echo playback, rewind resets player, max 3 echoes, interrupted-recording safety. *Tests:* echo repeats movement; limit enforced; interrupted recording; echoes cleaned up.
- **M3 Interactions** — plate, door, lever, moving platform with reset rules. *Tests:* echo activates plate; two echoes two plates; echo on platform; rewind restores world.
- **M4 "Awakening"** — 5 rooms above, level select of 1, completion screen.
- **M5 Android** — touch controls, export to a real phone, measure FPS. *Done when:* APK runs at ≥30 FPS on the cheapest phone you can borrow.
- **M6 Visual polish** — echo shader, glow, palette, sound effects, juice.
- **M7 Content** — remaining rooms to reach 8–10.
- **M8 Release prep** — Play Console account, AAB signing, privacy policy, store listing, closed testing (Google currently requires a closed test with a minimum number of testers for new personal accounts before production — check current rules).

## 11. Technical risks

| Risk | Likelihood | Mitigation |
|---|---|---|
| Echo desync / flaky puzzles | High | Transform playback, tick-driven platforms, headless tests per mechanic |
| Touch controls feel bad | High | Fixed camera; test on a phone at M1–M2, not M5 |
| Scope creep (chapters, crates, story) | Very high | §7 cut list; one chapter first |
| Android export setup pain (SDK, JDK, keystore) | Medium | Do a "hello world" export early (can pull a mini-export into M1) |
| Low-end GPU perf | Medium | Mobile renderer, baked/emissive look, Low preset |
| Name/trademark conflict | Medium | Check before branding (§12) |
| Burnout on a long solo project | High | Small milestones, playable build every week |

## 12. Decisions to finalize before implementation

1. **Name.** "Rewind" is a common word; many apps/games use it. Search the Play Store, USPTO TESS / EUIPO / your country's register (class 9 & 41), and check domain/handles. Consider a distinct name (e.g. with a subtitle) before art/store work. *(Not legal advice.)*
2. **Camera:** fixed/semi-fixed per room (recommended) vs. free third-person orbit.
3. **Echo limit behaviour at 3:** block new recordings until reset, or overwrite oldest? (Recommend: block + "Reset room" button — clearer for puzzles.)
4. **Is the echo solid?** Recommend no for v1.
5. **Recording cap length:** 15 s or 20 s?
6. **Does Rewind reset the player to the room start?** (Recommend yes, always.)
7. **Physics crates:** cut from v1? (Recommend yes.)
8. **MVP size:** 1 chapter, 8–10 rooms?
9. **Godot version pin:** install current 4.x stable and pin it; don't upgrade mid-project.
10. **Renderer:** Mobile (recommended) vs. Compatibility.
