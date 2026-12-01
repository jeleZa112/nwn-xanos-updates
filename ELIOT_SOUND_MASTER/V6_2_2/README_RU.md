# ELIOT SOUND MASTER 6.2.2 — controlled accent + actor identity probe

This release adds one controlled three-line true Hi-Fi experiment to the existing BG Voice single-updater channel.

- Existing original English actor WAV is passed to both `reference_wav_path` and `prompt_wav_path`, with its machine-verified English transcript.
- Base VoxCPM2 Hi-Fi remains the synthesizer. Shtorm remains a pronunciation diagnostic only; its WAV and plus-markup are not fed into base VoxCPM2.
- Three new variants use the same seed, CFG 2.0 and 12 steps as the previous true Hi-Fi comparison; the only intended change is a concise English control instruction asking for native Russian connected speech while preserving the reference speaker's identity and acting.
- Outputs go to a new `TARGETED_RETAKES_V1_2` directory. Previous 18 candidates, previous 8 candidates, protected voices and game files are not overwritten.
- Generation requires explicit confirmation in `START_ELIOT_MASTER.cmd`, menu option 8.
- The only updater remains `BG_VOICE_UPDATE.cmd`; no second updater or standalone launcher is added.
- The generated Russian WAVs remain unapproved until phonetic QA and user listening.

