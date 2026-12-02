# BG Voice RU cinematic registry — READ FIRST

**Current version:** 1.0.1 (2026-12-02)

Before any cinematic voice generation, retake, stress correction, A/B review, timeline edit, mix, or game install, read:

- `BGVOICE_CINEMATIC_DECISION_REGISTRY_V1.json` — canonical append-only decisions and SHA locks.
- `BGVOICE_CINEMATIC_DECISION_REGISTRY_V1_RU.md` — readable current projection.
- `BGVOICE_SODCIN01_SOURCE_REVIEW_V1.zip` — current read-only source review for SODCIN01, when working on that movie.

Resolve exact `movie_id + cue_id`, inspect decision history and candidate SHA, and do not repeat accepted/protected work. Voice acceptance is separate from text, English source, stress, timeline, mix, and game-install approval. If SHA/source is unavailable, record `SHA_NOT_RECOVERED` / `HISTORY_INCOMPLETE`; never ask the user to repeat a decision already present in project history.

SODCIN01 status: all 11 cue IDs and 11 historical English ASR hypotheses are indexed; the ASR hypotheses remain unverified. The accepted G08 voice SHA and G10 rejected/retake SHAs have been recovered. The exact approved Russian narrator-subtitle text is still not recovered; local Lua strrefs are candidates only. No TTS or game install is allowed until source and text gates close.

Registry JSON SHA256: `9ba6b801d9176ecc2cf837b3a9a8ab49d62a139750931ca084ffe8b01e116275`
Source review ZIP SHA256: `aef4645ef698b4af8e277c1a35667b68fdeba77a1c56fc9f40394b6f6fd5fb21`