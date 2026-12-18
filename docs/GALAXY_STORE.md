# Publishing on Samsung Galaxy Store

No sign-up or yearly fee. Samsung keeps a share only of paid sales, and REWIND is free.

## Already done
- Signed store bundle: `builds\android\rewind.aab` (Galaxy Store accepts AAB and builds the APK itself). Rebuild with `tools\export_release.ps1`.
- Meets the technical rules: target API 36 (needs 33+), 64-bit (arm64-v8a).
- Privacy policy URL: https://github.com/channallikrishnasai/rewind/blob/main/PRIVACY.md
- Icon: `assets/icon/icon_512.png`. Screenshots: `docs/screenshots/` (01-08, 13, 14 are the best).

## Your steps
1. Sign in at https://seller.samsungapps.com with a Samsung account. Check the account's country is India first; it can't be changed later.
2. Apply for **commercial seller status** (needed even for free apps). Samsung checks:
   - your name exactly as on your government ID, matching the bank/PayPal account holder;
   - a bank account or PayPal in India;
   - an email on your own domain is preferred; with Gmail you must give a reason in the form.
   Approval takes several days. If they ask for business proof (D-U-N-S or a local registration), reply that you are an individual developer and ask what they accept.
3. **Add New Application** → Android → fill in the listing below, upload `rewind.aab`, icon and screenshots, choose countries, price Free, submit for review.

## Listing text
**Title:** REWIND

**Short description:** Record yourself, rewind time, and solve puzzles with your own echoes.

**Description:**
REWIND is a puzzle game about working with your past self.

Record a few seconds of movement, then rewind. Your recording comes back as an echo that repeats exactly what you did while you play alongside it. Use up to three echoes to hold plates, ride platforms and open doors that one person never could.

- 20 handcrafted rooms in Chapter 1, from first steps to three-echo puzzles
- Every echo replays your real recording, frame for frame
- Par scores for each room
- Touch controls built for phones, with optional haptics
- No ads, no in-app purchases, works offline

**Category:** Games → Puzzle. **Age rating:** All ages (no violence, no chat, no data collected).

**Review note (paste into "Comments to the review team"):** Free offline single-player game, no login. The Leaderboard screen shows the local score only (the Google Play Games board is not enabled in this build). No internet access is used.
