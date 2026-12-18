# Android build and release checklist

Status on 2026-12-18: debug builds run on a Galaxy A23 (all 20 rooms checked); the store bundle builds and signs.

## 1. Release blockers (must fix before Google Play)

| # | Blocker | Where | What to do |
|---|---|---|---|
| 1 | ~~No Android toolchain on this PC~~ **Done 2026-12-17** | This PC | Java 17 (Temurin, `JAVA_HOME`), Android SDK at `C:\Android\Sdk` (`ANDROID_HOME`: platform-tools, build-tools 36.1.0 and 35.0.1, platforms 35 and 36), and the Godot 4.8 Android export templates (debug and release only, in `%APPDATA%\Godot\export_templates\4.8.stable`). Godot picks the paths up from the two environment variables. Godot 4.8 refuses to export without **build-tools 36.1.0**. For Gradle/AAB builds (blocker 2) also install `cmake` and the NDK version the build template asks for. |
| 2 | ~~Exports an APK, Play needs an AAB~~ **Done 2026-12-18** | `export_presets.cfg` | Two presets: **Android** (debug APK for side-loading, `builds/android/rewind-debug.apk`) and **Android AAB** (signed store bundle, `builds/android/rewind.aab`, built by `tools/export_release.ps1`). After a fresh clone: Project > Install Android Build Template (the `android/` folder is git-ignored); the Play Games plugin creates `android/build/res/values` itself. Checked: the AAB builds and signs (tested with a throwaway key). |
| 3 | ~~Placeholder app ID~~ **Done 2026-12-18** | Both Android presets, `package/unique_name` | `io.github.channallikrishnasai.rewind`. **It can never change after the first upload.** Phones with the old `com.example.rewind` test build keep it as a separate app (copy `files/progress.cfg` across with `adb shell run-as` if needed). |
| 4 | ~~Release signing key~~ **Done 2026-12-18**: upload key `%USERPROFILE%\.android-keys\rewind-upload.jks` (alias `rewind`, backup in `Documents\REWIND key backup`), SHA-1 `79:47:33:65:3C:32:EE:44:FE:C6:FF:C4:AF:24:A7:65:96:AB:3B:96` | `tools/android_upload_key.ps1`, `tools/export_release.ps1` | Run `tools\android_upload_key.ps1` once: keytool asks for a password and your name and writes `%USERPROFILE%\.android-keys\rewind-upload.jks` (outside the repo; back it up) and prints its SHA-1 for the Play Games OAuth client. Then `tools\export_release.ps1` asks for the password and builds the signed AAB; the password is passed to Godot through `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables that exist only while the script runs, never in `export_presets.cfg`. Turn on Play App Signing in the Play Console. |
| 5 | ~~Target SDK~~ **Done** | Android preset | Checked in the exported APK: `targetSdkVersion` 36 (Android 16), `minSdkVersion` 24 (Android 7.0). The Gradle build defaults to 29 (Android 10); the preset pins `gradle_build/min_sdk` = 24, checked in the APK (the Play Games plugin itself needs only 21). |
| 6 | **Play Console account and store listing** | Google | Your developer account ($25 one-time), privacy policy URL (the game collects nothing; still required), content rating questionnaire, data-safety form ("no data collected"), screenshots, feature graphic 1024x500, 512x512 icon (`assets/icon/icon_512.png`). New personal accounts must run a closed test (12+ testers for 14 days) before production. |
| 6b | **Global leaderboard (Google Play Games)**: code and plugin done 2026-12-18, needs your Play Console IDs | Play Console, `export_presets.cfg`, `scripts/core/play_games.gd` | The plugin ([godot-play-game-services](https://github.com/godot-sdk-integrations/godot-play-game-services) v3.4.0, MIT) is in `addons/` and enabled, and the Android preset uses the Gradle build. Still to do, all on your accounts: (a) Play Console: set the app up as a **game**, add Play Games Services, create a leaderboard "Chapter 1 score" (integer, higher is better). (b) Put the Play Games **project ID** in the Android preset's `godot_play_game_services/game_id` (Project > Export > Android). Until then the build still works (the plugin is patched to write a placeholder and warn), but Play Games stays off. (c) Put the **leaderboard ID** in `LEADERBOARD_ID` in `scripts/core/play_games.gd`. Until it is filled in, the game never calls Play Games. (d) Google Cloud: an Android OAuth client with the final app ID (blocker 3) and the SHA-1 of the debug key and the upload key. (e) Data-safety form: Play Games collects a player ID and gamer name. After that, the game signs in silently at start, submits the chapter score after each room clear, and the Leaderboard screen gets a "Global ranking" button. |
| 7 | **Name check** | — | "REWIND" is a working title and very common. Search the Play Store and trademarks before you commit to it. |

## 2. Already set up

- Landscape, auto-rotating between the two landscape sides (`orientation=4`, sensor landscape).
- Immersive full-screen mode; back button goes back through menus, pauses in a room, quits from the main menu.
- `arm64-v8a` only. That satisfies Play's 64-bit rule and covers almost every phone from 2017 on. Turn on `armeabi-v7a` only if you want very old 32-bit-only phones (bigger download).
- ETC2/ASTC texture compression (required on Android) is on.
- Mobile renderer, with automatic fallback to OpenGL ES 3 on phones without good Vulkan.
- App and adaptive launcher icons (`assets/icon/`, regenerate with `python tools/make_icon.py`).
- Version: `version/code=1`, `version/name="0.1.0"`. **Raise `version/code` by 1 for every upload.**
- Safe areas: on-screen buttons, joystick and HUD keep clear of notches and rounded corners (reads the phone's safe area at runtime).
- Only permission: `VIBRATE` (for the optional haptics). No network, no ads, no analytics.

## 3. First test build (side-load, no Play account needed)

1. Blocker 1 is done on this PC. Command-line debug export (run in a new terminal so `JAVA_HOME`/`ANDROID_HOME` are set):
   `godot --headless --path . --export-debug Android builds/android/rewind-debug.apk`
   First build 2026-12-17: 28 MB, signed with Godot's debug key, arm64-v8a, launcher entry present. Not yet installed on a phone.
2. Turn on Developer options and USB debugging on the phone; plug it in. `C:\Android\Sdk\platform-tools\adb.exe devices` must list it.
3. In the editor, the Android icon appears at the top right (Remote Deploy). Click it: the game installs and starts on the phone with a debug key.
4. Or: Project > Export > Android > Export Project (debug) to `builds/android/rewind.apk`, then `adb install -r builds/android/rewind-debug.apk`.

## 4. Device test checklist

Test on at least: one low-end phone (2-3 GB RAM, Mali/Adreno 5xx class), one recent phone, one phone with a notch or punch-hole, and a tablet if you have one.

**Start up**
- [ ] Icon looks right on the home screen (round and squircle masks).
- [ ] Game opens in landscape, no letterboxing, no black bars at notch.
- [ ] Main menu buttons are easy to hit; Back from main menu quits.

**Controls**
- [ ] Joystick appears where the thumb lands on the left side; walking is smooth at all angles.
- [ ] JUMP while moving works (two thumbs at once).
- [ ] REC, REWIND, USE, CLEAR each respond on the first tap; none sit under a notch or rounded corner.
- [ ] Orbit camera (Settings > Camera): swiping the right side turns the view; holding or sliding on a button does **not** turn it.
- [ ] Back button: pauses in a room, closes pause, steps back through Settings/Rooms.
- [ ] Hints name the on-screen buttons (REC, REWIND), not keyboard keys.

**Game**
- [ ] Play rooms 1-8 start to finish.
- [ ] Rewind effect plays; new echo materialises; echoes stay exactly on lifts.
- [ ] Vibration on record, rewind and room clear; Settings > Vibration Off stops it.
- [ ] Progress survives closing and reopening the app (Rooms screen shows cleared rooms).
- [ ] Leaving the app (home button) and coming back resumes without a crash.
- [ ] Settings sliders (Effects, Ambience, Camera sensitivity) drag easily with a thumb and keep their values after a restart.
- [ ] Ambience hum loops without a click; Effects/Ambience at 0 silence them.
- [ ] Screen shake Off stops the landing and rewind shake.
- [ ] Footsteps are not too loud or too frequent on the phone speaker.

**Performance** (turn on Settings > Quality to compare)
- [ ] High: steady 60 FPS on a recent phone.
- [ ] Low: steady 30 FPS on the low-end phone; phone doesn't get hot after 15 minutes.
- [ ] Rooms with three echoes plus the new facility detail (room 7, room 8) hold the target FPS on both settings.
- [ ] Debug builds show an FPS counter top right.

## 5. Release steps

1. Fix blockers 2-5.
2. Raise `version/code`.
3. Export AAB in release mode (untick "Export With Debug").
4. Upload to a Play Console internal test track, install from Play on your own phone, run section 4 again.
5. Closed test, then production.
