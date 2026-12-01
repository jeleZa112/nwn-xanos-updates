@echo off
setlocal EnableExtensions
chcp 65001 >nul
set "HF_HUB_OFFLINE=1"
set "TRANSFORMERS_OFFLINE=1"
set "HF_DATASETS_OFFLINE=1"
set "MODELSCOPE_OFFLINE=1"
set "TOKENIZERS_PARALLELISM=false"
set "PY=C:\Users\Drevo\Downloads\BG_VOICE_RU_KELDORN_EMOTION_CLONING_PILOT_V1\BG_VOICE_RU_KELDORN_CLONE_PILOT\.venv\Scripts\python.exe"
set "RUACCENTPY=%USERPROFILE%\Documents\BG_VOICE_RU\FULL_PRODUCTION\VIDEO\END15FPS_S03_RUACCENT_PILOT_V1\PRIVATE_RUACCENT_CPU_ENV\Scripts\python.exe"
set "ASRPY=C:\Users\Drevo\Downloads\BG_VOICE_RU_NEXT3_ASR_ONLY_V3_20261121\BG_VOICE_RU_NEXT3_ASR_ONLY_V3\.venv_asr\Scripts\python.exe"
set "ELIOT_ASR_PY=%ASRPY%"
cd /d "%~dp0"
if not exist "%PY%" (
 echo SAFE_HOLD_LOCAL_PYTHON_ENV_NOT_FOUND
 goto hold
)
echo === ELIOT SOUND MASTER V6.2.2: OFFLINE SELFTEST ===
"%PY%" "%~dp0ELIOT_SOUND_MASTER.py" --selftest
if errorlevel 1 goto hold
:menu
echo.
echo ELIOT SOUND MASTER V6.2.2
 echo 1 - READ-ONLY AUDIT + CPU WORD TIMING/VAD + OPEN REVIEW (NO GPU)
 echo 2 - ENGLISH REFERENCE MACHINE VERIFICATION (CPU; NO LISTENING)
 echo 3 - RUSSIAN STRESS / YO DRAFT (RUACCENT CPU; HUMAN REVIEW)
 echo 4 - TARGETED RETAKE PREFLIGHT (NO GENERATION)
 echo 5 - GENERATE 8 TARGETED RETAKES (GPU; EXPLICIT CONFIRMATION)
 echo 6 - V5 LEGACY REVIEW ONLY (NO GENERATION)
 echo 7 - STATUS
 echo 8 - GENERATE 3 TRUE HIFI ACCENT + ORIGINAL IDENTITY PROBES (GPU)
 echo 0 - EXIT
set /p "CHOICE=Choose: "
if "%CHOICE%"=="1" goto audit
if "%CHOICE%"=="2" goto enasr
if "%CHOICE%"=="3" goto ruaccent
if "%CHOICE%"=="4" goto preflight
if "%CHOICE%"=="5" goto generate
if "%CHOICE%"=="6" goto v5review
if "%CHOICE%"=="7" goto status
if "%CHOICE%"=="8" goto accentprobe
if "%CHOICE%"=="0" goto end
goto menu
:audit
echo === SOURCE SHA / CPU WORD TIMING + VAD / TEMPO READ-ONLY AUDIT ===
if not exist "%ASRPY%" (
 echo SAFE_HOLD_KNOWN_ASR_CPU_ENV_NOT_FOUND_NO_DOWNLOAD
 goto hold
)
set "ELIOT_ASR_PY=%ASRPY%"
"%PY%" "%~dp0ELIOT_SOUND_MASTER.py" --audit
if errorlevel 1 goto hold
start "" "%~dp0RUN_OUTPUT\OPEN_ELIOT_SOUND_MASTER_REVIEW.html"
goto menu
:enasr
echo === ENGLISH REFERENCE MACHINE VERIFICATION V2; CPU INT8; NO ENGLISH LISTENING ===
if not exist "%ASRPY%" (
 echo SAFE_HOLD_KNOWN_ASR_ENV_NOT_FOUND_NO_DOWNLOAD
 goto hold
)
"%ASRPY%" "%~dp0RUN_EN_REFERENCE_VERIFICATION_V2.py"
if errorlevel 1 goto hold
echo ENGLISH_REFERENCE_MACHINE_GATE_COMPLETE. No English listening is required.
goto menu
:ruaccent
echo === RUACCENT CPU STRESS / YO DRAFT; NO TTS / NO GPU / NO DOWNLOAD ===
if not exist "%RUACCENTPY%" (
 echo SAFE_HOLD_EXISTING_RUACCENT_ENV_NOT_FOUND_NO_INSTALL
 goto hold
)
"%RUACCENTPY%" "%~dp0RUN_RUACCENT_TARGETED_CPU.py" --run
if errorlevel 1 goto hold
start "" "%USERPROFILE%\Documents\BG_VOICE_RU\FULL_PRODUCTION\ELIOT_SOUND\MASTER_V6\TARGETED_RETAKES_V1_1\OPEN_RUACCENT_TARGETED_REVIEW.html"
start "" notepad.exe "%USERPROFILE%\Documents\BG_VOICE_RU\FULL_PRODUCTION\ELIOT_SOUND\MASTER_V6\TARGETED_RETAKES_V1_1\RU_PRONUNCIATION_VERIFIED.json"
echo Review all three Russian lines and RUAccent suggestions; set verified=true only after dictionary/context check.
goto menu

:preflight
echo === LOCAL CHECKPOINT / SOURCE / MACHINE-EVIDENCED EN + RU PRONUNCIATION PREFLIGHT ===
"%PY%" "%~dp0ELIOT_SOUND_MASTER.py" --retake-preflight
if errorlevel 1 goto hold
goto menu
:generate
set /p "CONFIRM=Type GENERATE_TARGETED_RETAKES_8 to generate only 8 new candidates: "
if not "%CONFIRM%"=="GENERATE_TARGETED_RETAKES_8" goto menu
echo === TARGETED GPU GENERATION; OLD 18 WAVS ARE LOCKED ===
"%PY%" "%~dp0ELIOT_SOUND_MASTER.py" --run-retakes
if errorlevel 1 goto hold
start "" "%USERPROFILE%\Documents\BG_VOICE_RU\FULL_PRODUCTION\ELIOT_SOUND\MASTER_V6\TARGETED_RETAKES_V1_1\OPEN_TARGETED_RETAKES_REVIEW.html"
echo === STAGE: RUSSIAN CPU ASR INT8 (NO TORCH / NO CUDA) ===
if exist "%ASRPY%" (
  "%ASRPY%" "%~dp0RUN_TARGETED_ASR_CPU.py"
  if errorlevel 1 goto hold
) else (
  echo ASR_CPU_ENV_NOT_FOUND. Targeted WAVs and tempo report are preserved; ASR can be run later.
)
goto menu
:accentprobe
set /p "CONFIRM=Type GENERATE_ACCENT_IDENTITY_PROBE_3 to create only 3 new true Hi-Fi candidates: "
if not "%CONFIRM%"=="GENERATE_ACCENT_IDENTITY_PROBE_3" goto menu
echo === 3 CONTROLLED TRUE HI-FI PROBES: ORIGINAL EN ACTOR + NATIVE RUSSIAN DICTION; OLD WAVS LOCKED ===
"%PY%" "%~dp0ELIOT_SOUND_MASTER.py" --accent-identity-probe
if errorlevel 1 goto hold
start "" "%USERPROFILE%\Documents\BG_VOICE_RU\FULL_PRODUCTION\ELIOT_SOUND\MASTER_V6\TARGETED_RETAKES_V1_2\OPEN_ACCENT_IDENTITY_REVIEW.html"
goto menu
:v5review
echo === V5 REVIEW ONLY; NO GPU SYNTHESIS ===
"%PY%" "%~dp0ELIOT_SOUND_MASTER.py" --v5-review
if errorlevel 1 goto hold
goto menu
:status
"%PY%" "%~dp0ELIOT_SOUND_MASTER.py" --status
goto menu
:hold
echo.
echo SAFE_HOLD_OR_STOP. SAVE THIS CONSOLE. NO AUTO RETRY OR ROLLBACK.
pause
exit /b 2
:end
echo ELIOT_SOUND_MASTER_V6_2_EXIT
exit /b 0
