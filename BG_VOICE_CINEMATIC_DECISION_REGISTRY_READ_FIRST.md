# BG Voice RU cinematic registry — READ FIRST

Before any cinematic voice generation, retake, stress correction, A/B review, timeline edit, mix, or game install, read:

- `BG_VOICE_CINEMATIC_DECISION_REGISTRY_V1.json` — canonical append-only decisions and SHA locks.
- `BG_VOICE_CINEMATIC_DECISION_REGISTRY_V1_RU.md` — readable projection.

Resolve exact `movie_id + cue_id`, inspect decision history and candidate SHA, and do not repeat accepted/protected work. Voice acceptance is separate from text, English source, stress, timeline, mix, and game-install approval. If SHA/source is unavailable, record `SHA_NOT_RECOVERED` / `HISTORY_INCOMPLETE`; never ask the user to repeat a decision already present in project history.

Current coverage: SODCIN01 11/11 initialized; other seven full audio tracks inventoried; INTRO15F and IWINTRO migration remains pending from latest checkpoint. This registry does not claim all 37 cue rows are migrated.
