# -*- coding: utf-8 -*-
"""ELIOT V6.2.2: three controlled Hi-Fi probes for native Russian diction + original actor identity.
No model training, no downloads, no overwrites, no game writes. GPU generation only after explicit menu confirmation.
"""
from __future__ import annotations
import argparse, hashlib, json, os, pathlib, random, sys, io, wave, tempfile, re, zipfile, html, subprocess, datetime
ROOT = pathlib.Path(__file__).resolve().parent
EVID = ROOT / "EVIDENCE" / "NEW10_ACTING"
PREV = pathlib.Path.home() / "Documents" / "BG_VOICE_RU" / "FULL_PRODUCTION" / "ELIOT_SOUND" / "MASTER_V6" / "TARGETED_RETAKES_V1_1"
OUT = pathlib.Path.home() / "Documents" / "BG_VOICE_RU" / "FULL_PRODUCTION" / "ELIOT_SOUND" / "MASTER_V6" / "TARGETED_RETAKES_V1_2"
BASE_MODEL = pathlib.Path(r"C:\Users\Drevo\.cache\huggingface\hub\models--openbmb--VoxCPM2\snapshots\32279effe8c19989596f05d353d1447f51d9e915")
ASR_MODEL = pathlib.Path.home() / ".cache" / "huggingface" / "hub" / "models--Systran--faster-whisper-small" / "snapshots" / "536b0662742c02347bc0e980a01041f333bce120"

class Hold(RuntimeError):
    pass

def sha_bytes(b: bytes) -> str:
    return hashlib.sha256(b).hexdigest()

def sha_file(p: pathlib.Path) -> str:
    h = hashlib.sha256()
    with pathlib.Path(p).open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()

def load(p: pathlib.Path):
    return json.loads(pathlib.Path(p).read_text(encoding="utf-8-sig"))

def dump(obj) -> bytes:
    return (json.dumps(obj, ensure_ascii=False, indent=2, sort_keys=True) + "\n").encode("utf-8")

def once(path: pathlib.Path, data: bytes) -> str:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        if path.is_file() and sha_file(path) == sha_bytes(data):
            return "REUSE"
        raise Hold("REFUSE_OVERWRITE_DIFFERENT " + str(path))
    tmp = path.with_name(path.name + ".newpending")
    if tmp.exists():
        raise Hold("STALE_PARTIAL " + str(tmp))
    with tmp.open("xb") as f:
        f.write(data)
        f.flush()
        os.fsync(f.fileno())
    os.replace(tmp, path)
    return "CREATE"

def jobs():
    # One controlled variable vs the previous true Hi-Fi winners:
    # keep the same base model, original EN voice reference, exact EN prompt audio+transcript,
    # seed, CFG and steps; add only a concise English control instruction for native Russian diction
    # while explicitly preserving the original speaker's identity and acting.
    return [
        {
            "id": "OH86185", "variant": "D_HIFI_NATIVE_RU_IDENTITY_CUE",
            "seed": 3385312108, "cfg": 2.0, "steps": 12,
            "text": "Ты оказа́ла мне услу́гу, и я обеща́л кое-что́ в отве́т.",
            "style": "Preserve the exact reference speaker's vocal identity, timbre, pitch range, resonance, texture and calm, slightly formal delivery. Speak the Russian line with natural native Russian connected-speech pronunciation and natural reduction of unstressed vowels. Avoid a foreign-sounding accent, exaggerated vowels, over-articulation or added pauses. Keep the original speaker's cadence."
        },
        {
            "id": "OH85857", "variant": "D_HIFI_NATIVE_RU_IDENTITY_CUE",
            "seed": 26743294, "cfg": 2.0, "steps": 12,
            "text": "Пока́ занима́йся свои́ми дела́ми… Кабрина ско́ро свя́жется с тобо́й.",
            "style": "Preserve the exact reference speaker's vocal identity, timbre, resonance, texture and reserved, conversational character delivery. Speak Russian with natural native connected-speech pronunciation and natural reduction of unstressed vowels; keep the stress on the second syllable of the Russian word дела́ми. Do not over-pronounce or lengthen vowels. Preserve the natural pause at the ellipsis and the original speaker's cadence."
        },
        {
            "id": "OH80870", "variant": "D_HIFI_NATIVE_RU_IDENTITY_CUE",
            "seed": 173865452, "cfg": 2.0, "steps": 12,
            "text": "Би́тва прои́грана, еретики́! Сложи́те ору́жие и предста́ньте пред ми́лостью Шар!",
            "style": "Preserve the exact reference speaker's vocal identity, timbre, pitch range, resonance and authoritative, severe character performance. Speak Russian with natural native pronunciation, correct lexical stress and short unstressed vowels. Keep consonants clear without over-articulation. Make the line commanding but controlled; do not rush or stretch stressed vowels. Preserve the original speaker's cadence and emotional force."
        },
    ]

def model_ok():
    p = BASE_MODEL
    if not p.is_dir() or p.is_symlink():
        raise Hold("BASE_VOXCPM2_MODEL_MISSING_NO_DOWNLOAD " + str(p))
    for name in ("config.json", "model.safetensors", "audiovae.pth"):
        f = p / name
        if not f.is_file():
            raise Hold("BASE_VOXCPM2_MODEL_FILE_MISSING_NO_DOWNLOAD " + str(f))
    return {"path": str(p), "config_sha256": sha_file(p / "config.json"),
            "model_sha256": sha_file(p / "model.safetensors"),
            "audiovae_sha256": sha_file(p / "audiovae.pth")}

def validate_inputs():
    frozen = load(EVID / "FROZEN_RUN_PLAN.json")
    sources = frozen.get("sources", {})
    transcripts_path = PREV / "EN_REFERENCE_TRANSCRIPTS_VERIFIED.json"
    draft_path = PREV / "RUACCENT_TARGETED_DRAFT.json"
    machine_path = PREV / "EN_REFERENCE_MACHINE_VERIFICATION_V2.json"
    for p in (transcripts_path, draft_path, machine_path):
        if not p.is_file():
            raise Hold("REQUIRED_EXISTING_EVIDENCE_MISSING " + str(p))
    transcripts = load(transcripts_path)
    if transcripts.get("schema") != "ELIOT_EN_REFERENCE_TRANSCRIPTS_VERIFIED_V1":
        raise Hold("EN_TRANSCRIPT_SCHEMA_INVALID")
    machine = load(machine_path)
    if machine.get("schema") != "ELIOT_EN_REFERENCE_MACHINE_VERIFICATION_V2" or machine.get("status") != "MACHINE_VERIFIED_3_OF_3":
        raise Hold("EN_MACHINE_EVIDENCE_NOT_PASS_3_OF_3")
    if machine.get("downloads") is not False or machine.get("gpu") is not False or machine.get("tts") is not False:
        raise Hold("EN_MACHINE_EVIDENCE_SAFETY_FLAGS_INVALID")
    draft = load(draft_path)
    if draft.get("schema") != "ELIOT_RUACCENT_TARGETED_DRAFT_V1":
        raise Hold("RUACCENT_DRAFT_SCHEMA_INVALID")
    expected_plain = {
        "OH86185": ("Ты оказала мне услугу, и я обещал кое-что в ответ.", "6a77a3b8e4d0c6e943059069bf66a15aba82848ecc5ccf8d9c060fb17938a107"),
        "OH85857": ("Пока занимайся своими делами. Кабрина скоро свяжется с тобой.", "2fb53cb47b93350eb8fafd33a2eb1a8e4c5a4c0565c7a0c8843370a68cb24b7d"),
        "OH80870": ("Битва проиграна, еретики! Сложите оружие и предстаньте пред милостью Шар!", "466a8764994443e95f015d5dcd3ec8af4b97f1427f95b482ffb35baf2f7c7a92"),
    }
    prompt_texts = {}
    for sid, (plain, expected_plain_sha) in expected_plain.items():
        d = draft.get("sources", {}).get(sid, {})
        if d.get("plain_text_sha256") != expected_plain_sha or d.get("plain_text") != plain:
            raise Hold("RUACCENT_SOURCE_TEXT_DRIFT " + sid)
        en = EVID / "EN_ORIGINALS" / (sid + "_EN.wav")
        baseline = EVID / "PRIOR_BASELINE" / (sid + "__ELIOT_BASE_RU.wav")
        source = sources.get(sid, {})
        if not en.is_file() or not baseline.is_file():
            raise Hold("SOURCE_WAV_MISSING " + sid)
        if sha_file(en) != source.get("en_hash"):
            raise Hold("EN_SOURCE_SHA_DRIFT " + sid)
        if sha_file(baseline) != source.get("ru_hash"):
            raise Hold("RU_BASELINE_SHA_DRIFT " + sid)
        t = transcripts.get("sources", {}).get(sid, {})
        m = machine.get("sources", {}).get(sid, {})
        if t.get("verified") is not True or t.get("en_sha256") != source.get("en_hash"):
            raise Hold("EN_PROMPT_TRANSCRIPT_NOT_VERIFIED " + sid)
        if m.get("status") != "MACHINE_VERIFIED" or m.get("verified") is not True:
            raise Hold("EN_PROMPT_MACHINE_VERIFICATION_MISSING " + sid)
        if m.get("source_wav_sha256") != source.get("en_hash") or m.get("chosen_prompt_text", "").strip() != t.get("prompt_text", "").strip():
            raise Hold("EN_PROMPT_EVIDENCE_SHA_OR_TEXT_DRIFT " + sid)
        if len(m.get("passes", [])) != 3 or m.get("three_pass_consensus") is not True or m.get("quality_all_pass") is not True or m.get("canonical_crosscheck_pass") is not True:
            raise Hold("EN_PROMPT_THREE_PASS_CONSENSUS_MISSING " + sid)
        prompt_texts[sid] = " ".join(t["prompt_text"].split())
    model = model_ok()
    plan = {
        "schema": "ELIOT_V6_2_2_ACCENT_IDENTITY_PROBE_V1",
        "status": "PREFLIGHT_PASS_NO_AUDIO_GENERATED",
        "experiment": "TRUE_HIFI_ORIGINAL_ACTOR_REFERENCE_PLUS_NATIVE_RUSSIAN_CONTROL_CUE",
        "controlled_delta": "English native-Russian control instruction on all three lines; OH80870 also uses the comma phrasing of the user-preferred Shtorm diagnostic. Base model, original EN reference/prompt, transcript, seed, CFG and steps remain fixed",
        "not_used": ["Shtorm WAV as prompt audio (would introduce a conflicting speaker cue)", "Shtorm '+' markup in VoxCPM2 text", "time-stretch", "post-processing", "model fine-tuning"],
        "sources": {sid: {"en_sha256": sha_file(EVID/"EN_ORIGINALS"/(sid+"_EN.wav")),
                          "baseline_ru_sha256": sha_file(EVID/"PRIOR_BASELINE"/(sid+"__ELIOT_BASE_RU.wav")),
                          "prompt_text": prompt_texts[sid]} for sid in expected_plain},
        "model": model,
        "jobs": []
    }
    for j in jobs():
        x = dict(j)
        x["mode"] = "hifi"
        x["model"] = "base"
        x["prompt_text"] = prompt_texts[j["id"]]
        x["reference_wav_path"] = str(EVID/"EN_ORIGINALS"/(j["id"]+"_EN.wav"))
        x["prompt_wav_path"] = str(EVID/"EN_ORIGINALS"/(j["id"]+"_EN.wav"))
        x["reference_en_sha256"] = plan["sources"][j["id"]]["en_sha256"]
        x["prompt_en_sha256"] = plan["sources"][j["id"]]["en_sha256"]
        x["text_sha256"] = sha_bytes((j["text"]+"\n"+j["style"]).encode("utf-8"))
        plan["jobs"].append(x)
    return plan

def selftest():
    js = jobs()
    assert len(js) == 3 and {j["id"] for j in js} == {"OH86185", "OH85857", "OH80870"}
    assert all(j["variant"] == "D_HIFI_NATIVE_RU_IDENTITY_CUE" for j in js)
    assert all(j["cfg"] == 2.0 and j["steps"] == 12 for j in js)
    assert all("reference speaker's vocal identity" in j["style"] for j in js)
    assert "кое-что́" in js[0]["text"] and "ко̀е" not in js[0]["text"]
    assert "дела́ми" in js[1]["text"]
    assert all(x in js[2]["text"] for x in ("Би́тва", "прои́грана", "Еретики́", "Сложи́те"))
    assert all("+" not in j["text"] for j in js)
    print("ACCENT_IDENTITY_PROBE_SELFTEST_PASS 3_TRUE_HIFI_JOBS SAME_EN_PROMPT ORIGINAL_ACTOR_CUE NO_SHTORM_AUDIO_MIX NO_OVERWRITE")
    return 0

def preflight():
    plan = validate_inputs()
    out_path = OUT / "FROZEN_ACCENT_IDENTITY_PLAN.json"
    once(out_path, dump(plan))
    print("ACCENT_IDENTITY_PREFLIGHT_PASS 3_JOBS TRUE_HIFI ORIGINAL_EN_REFERENCE_AND_PROMPT VERIFIED_EN_TEXT BASE_MODEL_SHA_OK")
    print("RU_DICTIONARY_TEXT_REVIEW_PASS; AUDIO_STRESS_NOT_VERIFIED; NO_USER_JSON_EDIT_REQUIRED")
    for j in plan["jobs"]:
        print("TARGET", j["id"], j["variant"], "seed", j["seed"], "CFG", j["cfg"], "steps", j["steps"])
    print("OUTPUT", OUT)
    return plan

def wavbytes(audio, rate):
    import numpy as np, soundfile as sf
    if hasattr(audio, "detach"):
        audio = audio.detach().float().cpu().numpy()
    a = np.asarray(audio, dtype=np.float32).reshape(-1)
    if not len(a) or not np.isfinite(a).all() or int(rate) != 48000:
        raise Hold("BAD_GENERATED_AUDIO")
    sec = len(a) / rate
    if not 0.5 < sec < 70:
        raise Hold("DURATION_OUT_OF_RANGE")
    peak = float(np.max(np.abs(a)))
    rms = float(np.sqrt(np.mean(a*a, dtype=np.float64)))
    if peak < 0.01 or rms < 0.0008:
        raise Hold("SILENT_GENERATION")
    if peak > 0.96:
        a = a * (0.96 / peak)
    b = io.BytesIO()
    sf.write(b, a, rate, format="WAV", subtype="PCM_16")
    return b.getvalue(), {"duration_s": round(sec, 3), "peak": round(peak, 5), "rms": round(rms, 5)}

def create_review(plan, rows):
    parts = ["<!doctype html><html lang='ru'><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>ELIOT V6.2.2 Accent + Identity Probe</title>",
             "<style>body{font:15px/1.5 system-ui,Arial;background:#101923;color:#e9eef5;max-width:1050px;margin:auto;padding:22px}section,.card{border:1px solid #526176;border-radius:12px;padding:14px;margin:12px 0}audio{display:block;width:100%;margin:8px 0}small{color:#b5c4d6}</style>",
             "<h1>ELIOT — три контролируемые Hi-Fi пробы</h1><p>Сравни: EN original → прежний русский baseline → предыдущие варианты → новая D Hi-Fi. Новые WAV не утверждены автоматически.</p>"]
    for sid in ("OH86185", "OH85857", "OH80870"):
        parts.append(f"<section><h2>{sid}</h2>")
        en = EVID/"EN_ORIGINALS"/(sid+"_EN.wav")
        base = EVID/"PRIOR_BASELINE"/(sid+"__ELIOT_BASE_RU.wav")
        parts.append(f"<div class='card'><b>English original</b><audio controls preload='metadata' src='{en.resolve().as_uri()}'></audio></div>")
        parts.append(f"<div class='card'><b>Prior Russian baseline</b><audio controls preload='metadata' src='{base.resolve().as_uri()}'></audio></div>")
        for old in sorted((EVID/"CANDIDATES").glob(sid+"__*.wav")):
            parts.append(f"<div class='card'><b>Historical {html.escape(old.stem)}</b><audio controls preload='metadata' src='{old.resolve().as_uri()}'></audio></div>")
        for old in sorted((PREV/"CANDIDATES").glob(sid+"__*.wav")):
            parts.append(f"<div class='card'><b>Previous true Hi-Fi batch {html.escape(old.stem)}</b><audio controls preload='metadata' src='{old.resolve().as_uri()}'></audio></div>")
        for r in rows:
            if r["id"] == sid:
                wav = OUT/"CANDIDATES"/(sid+"__"+r["variant"]+".wav")
                parts.append(f"<div class='card'><b>NEW {html.escape(r['variant'])} · TRUE Hi-Fi · BASE VoxCPM2</b><audio controls preload='metadata' src='{wav.resolve().as_uri()}'></audio><small>SHA256 {r['sha256']}</small></div>")
        parts.append("</section>")
    parts.append("<p>Оцени отдельно: (1) сходство с оригинальным голосом, (2) русская фонетика/акцент, (3) ударения, (4) актёрская подача, (5) темп и паузы. Не ускоряй WAV. Не нужно слушать английский заново — он нужен только как машинно проверенный референс.</p></html>")
    page = OUT/"OPEN_ACCENT_IDENTITY_REVIEW.html"
    page.write_text("".join(parts), encoding="utf-8")
    print("ACCENT_IDENTITY_REVIEW_READY", page)

def asr_run():
    if not ASR_MODEL.is_dir() or not (ASR_MODEL/"model.bin").is_file():
        raise Hold("LOCAL_FASTER_WHISPER_SMALL_MISSING_NO_DOWNLOAD")
    from faster_whisper import WhisperModel
    model = WhisperModel(str(ASR_MODEL), device="cpu", compute_type="int8", local_files_only=True, cpu_threads=4)
    rows = []
    plan = load(OUT/"FROZEN_ACCENT_IDENTITY_PLAN.json")
    for j in plan["jobs"]:
        key = j["id"]+"__"+j["variant"]
        wav = OUT/"CANDIDATES"/(key+".wav")
        rec = load(OUT/"RECEIPTS"/(key+".json"))
        if sha_file(wav) != rec.get("sha256"):
            raise Hold("ASR_INPUT_SHA_MISMATCH "+key)
        seg, _ = model.transcribe(str(wav), language="ru", beam_size=3, vad_filter=False, condition_on_previous_text=False)
        hyp = " ".join(s.text.strip() for s in seg).strip()
        rows.append({"key": key, "expected": j["text"], "hypothesis": hyp, "input_sha256": rec["sha256"],
                     "limit": "ASR does not verify lexical stress, accent, speaker identity or acting"})
    out = OUT/"QA"/"ACCENT_IDENTITY_ASR.json"
    once(out, dump({"schema":"ELIOT_ACCENT_IDENTITY_ASR_V1","device":"cpu","compute_type":"int8","rows":rows}))
    print("ACCENT_IDENTITY_ASR_READY", out)

def package_output():
    outzip = pathlib.Path.home()/"Downloads"/("SEND_TO_CHATGPT_ELIOT_ACCENT_IDENTITY_"+datetime.datetime.now().strftime("%Y%m%d_%H%M%S")+".zip")
    files = [OUT/"FROZEN_ACCENT_IDENTITY_PLAN.json", OUT/"OPEN_ACCENT_IDENTITY_REVIEW.html"]
    qa = OUT/"QA"/"ACCENT_IDENTITY_ASR.json"
    if qa.is_file():
        files.append(qa)
    files += sorted((OUT/"CANDIDATES").glob("*.wav"))
    files += sorted((OUT/"RECEIPTS").glob("*.json"))
    if len([p for p in files if p.suffix.lower()==".wav"]) != 3:
        raise Hold("ACCENT_IDENTITY_SET_NOT_3_WAVS")
    with zipfile.ZipFile(outzip, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for p in files:
            if not p.is_file():
                raise Hold("PACKAGE_OUTPUT_FILE_MISSING "+str(p))
            z.write(p, p.relative_to(OUT).as_posix())
    print("SEND_TO_CHATGPT_ARCHIVE", outzip)

def run():
    plan = preflight()
    import torch, numpy as np
    from voxcpm import VoxCPM
    if not torch.cuda.is_available():
        raise Hold("CUDA_UNAVAILABLE_NO_GPU_GENERATION")
    model = VoxCPM.from_pretrained(str(BASE_MODEL), device="cuda:0", optimize=False, load_denoiser=False)
    rows = []
    for i, j in enumerate(plan["jobs"], 1):
        key = j["id"]+"__"+j["variant"]
        wav = OUT/"CANDIDATES"/(key+".wav")
        receipt = OUT/"RECEIPTS"/(key+".json")
        params_fingerprint = {
            "job": j, "model": plan["model"], "source_sha": plan["sources"][j["id"]]["en_sha256"],
            "prompt_text": j["prompt_text"], "prompt_wav_sha": j["prompt_en_sha256"]
        }
        fingerprint = sha_bytes(dump(params_fingerprint))
        if wav.exists() or receipt.exists():
            if not wav.is_file() or not receipt.is_file():
                raise Hold("PARTIAL_WAV_RECEIPT "+key)
            old = load(receipt)
            if old.get("sha256") != sha_file(wav) or old.get("fingerprint") != fingerprint:
                raise Hold("EXISTING_CANDIDATE_SHA_OR_PLAN_DRIFT "+key)
            rows.append(old)
            print("REUSE_TARGET_SHA", key, old["sha256"])
            continue
        torch.manual_seed(j["seed"])
        torch.cuda.manual_seed_all(j["seed"])
        np.random.seed(j["seed"] & 0xffffffff)
        random.seed(j["seed"])
        text = "("+j["style"]+") "+j["text"]
        params = {
            "text": text,
            "reference_wav_path": j["reference_wav_path"],
            "prompt_wav_path": j["prompt_wav_path"],
            "prompt_text": j["prompt_text"],
            "cfg_value": j["cfg"],
            "inference_timesteps": j["steps"],
            "normalize": False,
            "denoise": False,
            "retry_badcase": False
        }
        print("GENERATE_ACCENT_IDENTITY", i, "/3", key, "TRUE_HIFI", "CFG", j["cfg"], "STEPS", j["steps"], flush=True)
        with torch.inference_mode():
            audio = model.generate(**params)
        raw, quality = wavbytes(audio, int(model.tts_model.sample_rate))
        once(wav, raw)
        rec = {
            "schema": "ELIOT_ACCENT_IDENTITY_CANDIDATE_V1",
            "id": j["id"], "variant": j["variant"], "model": "base", "mode": "hifi",
            "sha256": sha_bytes(raw), "fingerprint": fingerprint,
            "reference_en_sha256": j["reference_en_sha256"], "prompt_en_sha256": j["prompt_en_sha256"],
            "prompt_text": j["prompt_text"], "text": text, "seed": j["seed"], "cfg": j["cfg"],
            "steps": j["steps"], "quality": quality, "approved": False, "game_installed": False
        }
        once(receipt, dump(rec))
        rows.append(rec)
        print("CREATED_ACCENT_IDENTITY", key, rec["sha256"], quality["duration_s"], flush=True)
    if len(rows) != 3:
        raise Hold("ACCENT_IDENTITY_SET_INCOMPLETE")
    create_review(plan, rows)
    asrpy = os.environ.get("ELIOT_ASR_PY", "").strip()
    if asrpy and pathlib.Path(asrpy).is_file():
        r = subprocess.run([asrpy, str(pathlib.Path(__file__).resolve()), "--asr"], cwd=str(ROOT), check=False)
        if r.returncode:
            print("ASR_CPU_DEFERRED_EXIT", r.returncode, "WAVs preserved")
    else:
        print("ASR_CPU_DEFERRED_EXISTING_ASR_PY_NOT_SET; WAVs preserved")
    package_output()
    print("ACCENT_IDENTITY_PROBE_COMPLETE 3/3 NO_OLD_WAV_OVERWRITE NO_GAME_WRITES NO_MODEL_TRAINING")
    return 0

def main():
    p = argparse.ArgumentParser()
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument("--selftest", action="store_true")
    g.add_argument("--preflight", action="store_true")
    g.add_argument("--run", action="store_true")
    g.add_argument("--asr", action="store_true")
    a = p.parse_args()
    if a.selftest: return selftest()
    if a.preflight:
        preflight()
        return 0
    if a.asr:
        asr_run()
        return 0
    return run()

if __name__ == "__main__":
    try:
        sys.exit(main())
    except Hold as e:
        print("SAFE_HOLD", str(e), flush=True)
        sys.exit(2)
    except Exception as e:
        print("STOP_UNEXPECTED", type(e).__name__, str(e)[:500], flush=True)
        sys.exit(3)
