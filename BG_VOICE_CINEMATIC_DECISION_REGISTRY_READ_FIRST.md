# BG Voice RU cinematic registry — READ FIRST

**Current version:** 1.0.2 (2026-12-02)

Before any cinematic voice generation, retake, stress correction, A/B review, timeline edit, mix, or game install, read:

- `BGVOICE_CINEMATIC_DECISION_REGISTRY_V1.json` — canonical append-only decisions and SHA locks.
- `BGVOICE_CINEMATIC_DECISION_REGISTRY_V1_RU.md` — readable current projection.
- `BGVOICE_SODCIN01_SOURCE_REVIEW_V1.zip` — current read-only source review for SODCIN01, when working on that movie.
- `BGVOICE_USER_REVIEW_POLICY_20261202.md` — mandatory rule: user reviews Russian only; assistant owns all English QA.

## User review policy (mandatory)

The user has explicitly said they cannot assess English. Never ask them to listen to English audio, transcribe/correct English ASR, confirm English words or names, or rate English transcription. English source QA is the assistant's responsibility: compare/reuse independent ASR, inspect original audio, verify speakers/names/context, research ambiguities, and record internal confidence/HOLD where needed.

Show the user Russian wording and Russian voice previews only. Ask for feedback on Russian voice quality, emotion, naturalness, character fit, and Russian wording preferences. English clips/source-review ZIP are internal QA assets, not user homework. Do not treat the user's inability to assess English as a blocker.

Resolve exact `movie_id + cue_id`, inspect decision history and candidate SHA, and do not repeat accepted/protected work. Voice acceptance is separate from text, English source, stress, timeline, mix, and game-install approval. If SHA/source is unavailable, record `SHA_NOT_RECOVERED` / `HISTORY_INCOMPLETE`; never ask the user to repeat a decision already present in project history.

SODCIN01 status: all 11 cue IDs and 11 historical English ASR hypotheses are indexed; the ASR hypotheses remain unverified. The accepted G08 voice SHA and G10 rejected/retake SHAs have been recovered. The exact approved Russian narrator-subtitle text is still not recovered; local Lua strrefs are candidates only. The user cannot assess English; English source QA is assistant-owned. The user must only receive Russian text and Russian voice previews. No TTS or game install is allowed until source and text gates close.

Registry JSON SHA256: `9ba6b801d9176ecc2cf837b3a9a8ab49d62a139750931ca084ffe8b01e116275`
Source review ZIP SHA256: `aef4645ef698b4af8e277c1a35667b68fdeba77a1c56fc9f40394b6f6fd5fb21`


**Permanent RU-only user review rule:** Never ask the user to listen to English audio, transcribe English, or rate English pronunciation. The assistant owns English source/transcript/name/context QA. Every user listening page must contain Russian text and Russian audio only. English may be an internal model reference, never a user review item.