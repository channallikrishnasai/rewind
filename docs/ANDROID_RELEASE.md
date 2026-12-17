# Android build and release checklist

Status on 2026-12-17: the game has **never been exported or run on a phone**. Nothing below is verified on a device.

## 1. Release blockers (must fix before Google Play)

| # | Blocker | Where | What to do |
|---|---|---|---|
| 1 | **No Android toolchain on this PC** | Editor | Install Godot 4.8 export templates (Editor > Manage Export Templates), Java 17 (OpenJDK) and the Android SDK (command-line tools, platform-tools, build-tools, a platform matching the target SDK). Godot 4.8 can set the SDK up for you. Point Editor Settings > Export > Android at both. |
| 2 | **Exports an APK, Play needs an AAB** | `export_presets.cfg` | Project > Install Android Build Template, then in the Android preset set `gradle_build/use_gradle_build=true` and `gradle_build/export_format` = AAB, export to `builds/android/rewind.aab`. Keep APK for quick side-loading tests. The `android/` folder this creates is git-ignored. |
| 3 | **Placeholder app ID** `com.example.rewind` | Android preset, `package/unique_name` | Play rejects `com.example.*`. Pick your own reverse-domain ID, e.g. `io.github.<your-github-name>.rewind`. **It can never change after the first upload.** |
| 4 | **No release signing key** | Android preset, `keystore/release*` | Create an upload key once: `keytool -genkeypair -v -keystore rewind-upload.jks -alias rewind -keyalg RSA -keysize 2048 -validity 10000`. Keep it **outside** the repo with a backup. Enter path/alias/password in the preset's Keystore section, or as `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables so they never land in `export_presets.cfg`. Turn on Play App Signing in the Play Console. |
| 5 | **Target SDK** | Android preset, `gradle_build/target_sdk` | New Play apps must target **Android 16 (API 36)** ([Google Play target API requirement](https://support.google.com/googleplay/android-developer/answer/11926878)). Open the preset in the 4.8 editor and check the shown default is 36 or higher; set it if not. Leave `min_sdk` at Godot's default. |
| 6 | **Play Console account and store listing** | Google | Your developer account ($25 one-time), privacy policy URL (the game collects nothing; still required), content rating questionnaire, data-safety form ("no data collected"), screenshots, feature graphic 1024x500, 512x512 icon (`assets/icon/icon_512.png`). New personal accounts must run a closed test (12+ testers for 14 days) before production. |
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
- No permissions requested, no network, no ads, no analytics.

## 3. First test build (side-load, no Play account needed)

1. Do blocker 1 above.
2. Turn on Developer options and USB debugging on the phone; plug it in.
3. In the editor, the Android icon appears at the top right (Remote Deploy). Click it: the game installs and starts on the phone with a debug key.
4. Or: Project > Export > Android > Export Project (debug) to `builds/android/rewind.apk`, then `adb install -r builds/android/rewind.apk`.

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
