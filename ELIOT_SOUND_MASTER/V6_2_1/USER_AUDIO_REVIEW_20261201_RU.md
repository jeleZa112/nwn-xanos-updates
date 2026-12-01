# ELIOT SOUND 6.2.1 — User listening review (2026-12-01)

This record captures the user's direct listening feedback. It does not claim independent acoustic analysis or deployment approval.

| Sound ID | Candidate | What worked | Remaining issue | Classification |
|---|---|---|---|---|
| OH86185 | Exact filename not stated; recover from user's review package | Only candidate with acceptable «кое-что» | Audible accent in the utterance | Best lexical realization only; identity unresolved |
| OH85857 | `OH85857__C_SHTORM_PHONETIC` | Only acceptable «делами» | Does not preserve original voice effect | Phonetic reference only, not final voice |
| OH80870 | `NEW C_SHTORM_STRESS_DIAGNOSTIC`, mode/model `shtorm` | Only acceptable «битва проиграна» | Original voice identity still needs separate confirmation | Stress/phonetic reference only |

## What this teaches us

1. Shtorm currently provides the strongest pronunciation diagnostics for these problem words, but not necessarily the original character voice.
2. Speaker identity / original acting effect and lexical pronunciation must be scored separately. A candidate can win pronunciation and fail timbre/acting.
3. The next experiment should not be another broad comparison. It should be a narrow true Hi-Fi comparison for OH86185, OH85857, OH80870 using the original English reference WAV plus the corresponding prompt WAV and verified prompt transcript. Keep existing word-level Shtorm winners as pronunciation guides only.
4. OH86185 candidate name must be resolved from the user's review ZIP; do not guess.
5. Keep `дела́ми`, `би́тва`, `прои́грана` as dictionary forms. Preserve original cadence and avoid rushing. Do not time-stretch final WAVs.
6. Protect OH80325/OH86187 and all previous WAVs; no replacement or game installation without explicit approval.

## Status

- User feedback: received.
- Objective acoustic stress verification: not established by this note.
- True Hi-Fi voice identity: pending.
- Model fine-tuning: not performed.
- Deployment: not approved.
- Sole updater: existing `BG_VOICE_UPDATE.cmd` (ELIOT 1.1.2 / 303-file master selftest pass); no standalone generator/updater introduced.
