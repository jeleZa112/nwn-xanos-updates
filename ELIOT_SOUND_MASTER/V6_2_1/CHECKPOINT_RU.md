# ELIOT SOUND MASTER V6.2.1 — AUTO-UPDATE CHECKPOINT
Date: 2026-12-01
Status: PACKAGE_PATCH_PREPARED; WINDOWS_INSTALLER_NOT_YET_RUN

## Root cause of V6.2 SAFE_HOLD
The package static SHA manifest included `OPEN_ELIOT_SOUND_MASTER_REVIEW.html`, but `build_review()` regenerates that file during audit. A subsequent `verify_master()` therefore reported:
`MASTER_PACKAGE_SHA_DRIFT OPEN_ELIOT_SOUND_MASTER_REVIEW.html`.

## V6.2.1 fix
- Static SHA manifest now contains 297 immutable package files.
- Runtime-generated `OPEN_ELIOT_SOUND_MASTER_REVIEW.html` is excluded from immutable SHA; `verify_review_assets()` still checks local audio references and `preload=metadata`.
- `START_ELIOT_MASTER.cmd` is excluded from static SHA as the runtime launcher; updater preflight and `verify_launcher()` verify its required update call and SELFTEST gate.
- `verify_master()` explicitly rejects re-adding either runtime file to the immutable manifest.
- Package version: 6.2.1.

## Single updater integration
- Reused the user's existing `BG_VOICE_UPDATE.cmd`; no second permanent updater created.
- New updater mode: `--eliot-sound-master <package-root>`.
- ELIOT START calls the canonical existing updater at `%USERPROFILE%\Downloads\BG_VOICE_RU_TTS_READY\bg_voice_release_v2\BG_VOICE_UPDATE.cmd` (or `BG_VOICE_UPDATE_CMD` environment override).
- Separate channel manifest: `ELIOT_SOUND_MASTER_RUNTIME_MANIFEST.json` in repository `jeleZa112/nwn-xanos-updates`, branch `bg-voice-ru`.
- Manifest payload commit: `278ef310a6f00e79b54d907405e46da696e5abe3`; update-channel manifest commit: `710e74757bee23ac4b8d9ae2dac13bff045ca67f`.
- Check cadence: 6 hours, stored in the existing BG Voice progress SQLite DB (slot 3). Downloads only changed allowlisted files and verifies SHA256 and size.
- Stages all downloads before applying; manifest is written last. No automatic retry or rollback. WAV, ratings, EN/RU sources, model weights, EET, BGXAI and game files are outside the update allowlist.

## Verification performed
- Updated embedded CMD Python block compiles.
- Mocked updater integration: V6.2 package with mutated/generated review HTML updated to 6.2.1; SHA verification passed.
- Updated package SELFTEST passed with a deliberately modified review HTML, reproducing the prior failure condition.
- Final SELFTEST: `MASTER_FILES 297`, `LAUNCHER_AUTO_UPDATE 1`, `V5_PINNED 66`, `ACTING_INPUTS 13`, `PYTHON_MODULES 16`, `NEW10_WAVS 18`, `REVIEW_RATINGS 18`, `ASR_ROWS 18`, `REVIEW_AUDIO_ASSETS 41`.
- No source WAVs or game files modified in preparation/testing.

## One-time installation artifact
`ELIOT_SOUND_MASTER_V6_2_1_AUTOUPDATE_INSTALL.zip` is prepared locally. Extract it directly into the folder containing `ELIOT_SOUND_MASTER.py` and run `INSTALL_ELIOT_AUTO_UPDATE.cmd`.
The installer verifies the currently installed updater SHA against the exact uploaded source SHA `4ed3556196c29d30b25242d507086ddfd0fbc2560fefe9ebcd4673d172a86acb`, creates backup copies, and stops on mismatch.
The PowerShell installer has not been executed on the user's Windows machine; Windows runtime confirmation is still pending.
