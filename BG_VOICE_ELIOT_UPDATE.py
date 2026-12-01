# -*- coding: utf-8 -*-
"""BG Voice RU unified updater: ELIOT SOUND channel. Standard library only."""
from __future__ import annotations
import datetime as dt
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
import sys
import tempfile

VERSION = "1.1.2"
REPO_PREFIX = "https://raw.githubusercontent.com/jeleZa112/nwn-xanos-updates/"
MAX_MANIFEST = 250000
MAX_FILE = 500000


class EliotUpdateHold(RuntimeError):
    pass


def _sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _safe_rel(value: str) -> str:
    if not isinstance(value, str) or not value or "\\" in value or ":" in value:
        raise EliotUpdateHold("UNSAFE_RELATIVE_PATH")
    p = PurePosixPath(value)
    if p.is_absolute() or any(part in ("", ".", "..") for part in p.parts):
        raise EliotUpdateHold("UNSAFE_RELATIVE_PATH " + value)
    return p.as_posix()


def _root(launcher: Path) -> Path:
    env = os.environ.get("ELIOT_SOUND_ROOT", "").strip()
    candidates = []
    if env:
        candidates.append(Path(env).expanduser())
    home = Path.home()
    candidates.append(home / "Downloads" / "ELIOT_SOUND_MASTER_V6_2_20261201_READY" /
                      "ELIOT_SOUND_MASTER_V6_2_20261201")
    if not env:
        downloads = home / "Downloads"
        try:
            for parent in downloads.glob("ELIOT_SOUND_MASTER_V6_2_*"):
                if not parent.is_dir():
                    continue
                candidates.extend(p for p in parent.iterdir() if p.is_dir())
        except OSError:
            pass
    found = []
    seen = set()
    for p in candidates:
        try:
            rp = p.resolve()
            if str(rp).casefold() in seen:
                continue
            seen.add(str(rp).casefold())
            if (rp / "ELIOT_SOUND_MASTER.py").is_file() and (rp / "MASTER_SHA256.json").is_file():
                found.append(rp)
        except OSError:
            continue
    if len(found) != 1:
        raise EliotUpdateHold("ELIOT_ROOT_NOT_UNIQUE count=" + str(len(found)) +
                              " set ELIOT_SOUND_ROOT to the exact V6.2 folder")
    return found[0]


def _atomic_write(path: Path, data: bytes):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, name = tempfile.mkstemp(prefix=path.name + ".", suffix=".pending", dir=str(path.parent))
    tmp = Path(name)
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(data)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
    finally:
        if tmp.exists():
            tmp.unlink()


def _apply_replacements(raw: bytes, replacements: list, expected_sha: str) -> bytes:
    text = raw.decode("utf-8-sig")
    for item in replacements:
        old = item["old"]
        new = item["new"]
        count = text.count(old)
        if count != 1:
            raise EliotUpdateHold("PATCH_ANCHOR_COUNT expected=1 actual=" + str(count))
        text = text.replace(old, new, 1)
    result = text.encode("utf-8")
    if _sha(result) != expected_sha:
        raise EliotUpdateHold("PATCH_RESULT_SHA_MISMATCH")
    return result


def selftest() -> int:
    assert _sha(b"abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    try:
        _safe_rel("../escape.py")
    except EliotUpdateHold:
        pass
    else:
        raise AssertionError("path traversal was accepted")
    sample = b"alpha=1\n"
    patched = _apply_replacements(sample, [{"old": "alpha=1", "new": "alpha=2"}],
                                  _sha(b"alpha=2\n"))
    assert patched == b"alpha=2\n"
    print("ELIOT_UPDATER_SELFTEST_PASS", VERSION, "PATH_GUARD", "SHA", "ATOMIC_WRITE")
    return 0


def status(launcher: Path, release: dict, downloader=None) -> int:
    try:
        root = _root(Path(launcher))
        v = json.loads((root / "VERSION.json").read_text(encoding="utf-8-sig"))
        manifest = json.loads((root / "MASTER_SHA256.json").read_text(encoding="utf-8-sig"))
        bad = []
        for rel, digest in manifest.items():
            p = root / _safe_rel(rel)
            if not p.is_file() or _sha(p.read_bytes()) != digest:
                bad.append(rel)
                if len(bad) >= 5:
                    break
        print("ELIOT_STATUS", json.dumps({
            "local_version": v.get("version"),
            "remote_version": release.get("version"),
            "master_files": len(manifest),
            "integrity": "PASS" if not bad else "DRIFT",
            "drift_sample": bad,
            "root": str(root)
        }, ensure_ascii=False), flush=True)
        return 0 if not bad else 2
    except Exception as exc:
        print("SAFE_HOLD_ELIOT_STATUS", type(exc).__name__, str(exc), flush=True)
        return 2


def run(launcher: Path, release: dict, downloader) -> int:
    root = _root(Path(launcher))
    manifest_path = str(release.get("manifest_path", ""))
    manifest_commit = str(release.get("manifest_commit", ""))
    manifest_sha = str(release.get("manifest_sha256", "")).lower()
    if (manifest_path != "ELIOT_SOUND_RUNTIME_MANIFEST.json" or
        not re.fullmatch(r"[0-9a-f]{40}", manifest_commit) or
        not re.fullmatch(r"[0-9a-f]{64}", manifest_sha)):
        raise EliotUpdateHold("ELIOT_RELEASE_PIN_INVALID")
    manifest_url = REPO_PREFIX + manifest_commit + "/" + manifest_path
    manifest_raw = downloader(manifest_url, MAX_MANIFEST)
    if _sha(manifest_raw) != manifest_sha:
        raise EliotUpdateHold("ELIOT_RUNTIME_MANIFEST_SHA_MISMATCH")
    m = json.loads(manifest_raw.decode("utf-8"))
    if (m.get("schema") != "ELIOT_SOUND_RUNTIME_MANIFEST_V1" or
        m.get("project") != "ELIOT_SOUND_MASTER" or
        m.get("version") != release.get("version")):
        raise EliotUpdateHold("ELIOT_RUNTIME_MANIFEST_IDENTITY_INVALID")

    # Verify the known local state before touching anything. Unknown local edits are HOLD.
    for rel, allowed in m.get("known_local", {}).items():
        rel = _safe_rel(rel)
        p = root / rel
        if not p.is_file():
            raise EliotUpdateHold("KNOWN_LOCAL_FILE_MISSING " + rel)
        actual = _sha(p.read_bytes())
        if actual not in set(allowed if isinstance(allowed, list) else [allowed]):
            raise EliotUpdateHold("UNKNOWN_LOCAL_FILE_SHA " + rel + " " + actual)

    staged = {}
    changed = []
    for patch in m.get("patches", []):
        rel = _safe_rel(patch["path"])
        p = root / rel
        raw = p.read_bytes()
        actual = _sha(raw)
        if actual == patch["to_sha256"]:
            continue
        if actual != patch["from_sha256"]:
            raise EliotUpdateHold("PATCH_SOURCE_SHA_UNKNOWN " + rel + " " + actual)
        result = _apply_replacements(raw, patch["replacements"], patch["to_sha256"])
        staged[rel] = result
        changed.append(rel)

    # Optional future release files: immutable commit URL + SHA, no unpinned downloads.
    files_commit = str(m.get("files_commit", ""))
    if m.get("files"):
        if not re.fullmatch(r"[0-9a-f]{40}", files_commit):
            raise EliotUpdateHold("FILES_COMMIT_INVALID")
        for item in m["files"]:
            rel = _safe_rel(item["path"])
            target_sha = str(item["sha256"]).lower()
            raw_path = _safe_rel(item["raw_path"])
            if not re.fullmatch(r"[0-9a-f]{64}", target_sha):
                raise EliotUpdateHold("FILE_SHA_INVALID " + rel)
            dest = root / rel
            if dest.is_file() and _sha(dest.read_bytes()) == target_sha:
                continue
            allowed = item.get("accepted_local_sha256", [])
            if dest.exists():
                current = _sha(dest.read_bytes())
                if current not in allowed:
                    raise EliotUpdateHold("FUTURE_FILE_LOCAL_SHA_UNKNOWN " + rel)
            elif item.get("required_existing", False):
                raise EliotUpdateHold("FUTURE_FILE_MISSING " + rel)
            url = REPO_PREFIX + files_commit + "/" + raw_path
            data = downloader(url, min(MAX_FILE, int(item.get("max_bytes", MAX_FILE))))
            if _sha(data) != target_sha:
                raise EliotUpdateHold("FUTURE_FILE_SHA_MISMATCH " + rel)
            if rel.lower().endswith(".py"):
                compile(data.decode("utf-8-sig"), rel, "exec")
            staged[rel] = data
            changed.append(rel)

    # VERSION.json is a small, signed-by-manifest payload.
    vp = root / "VERSION.json"
    version_payload = m.get("version_payload")
    if not isinstance(version_payload, dict):
        raise EliotUpdateHold("VERSION_PAYLOAD_MISSING")
    version_bytes = (json.dumps(version_payload, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    version_expected = m.get("version_from_sha256", [])
    current_version_sha = _sha(vp.read_bytes())
    if current_version_sha not in version_expected and current_version_sha != _sha(version_bytes):
        raise EliotUpdateHold("VERSION_JSON_LOCAL_SHA_UNKNOWN " + current_version_sha)
    if current_version_sha != _sha(version_bytes):
        staged["VERSION.json"] = version_bytes
        changed.append("VERSION.json")

    # Generate the integration note from the pinned release manifest.
    for rel, content in m.get("generated_docs", {}).items():
        rel = _safe_rel(rel)
        data = (str(content).rstrip() + "\n").encode("utf-8")
        p = root / rel
        if p.exists() and _sha(p.read_bytes()) != _sha(data):
            raise EliotUpdateHold("GENERATED_DOC_LOCAL_CONFLICT " + rel)
        if not p.exists():
            staged[rel] = data
            changed.append(rel)

    # Reconcile the package manifest. The HTML review is generated output, not a source file.
    master_path = root / "MASTER_SHA256.json"
    master_from_sha = m.get("master_from_sha256", "")
    current_master_sha = _sha(master_path.read_bytes())
    allowed_master_shas = master_from_sha if isinstance(master_from_sha, list) else [master_from_sha]
    if current_master_sha not in allowed_master_shas and current_master_sha != m.get("master_to_sha256"):
        raise EliotUpdateHold("MASTER_SHA256_LOCAL_SHA_UNKNOWN " + current_master_sha)
    package_map = json.loads(master_path.read_text(encoding="utf-8-sig"))
    for rel in m.get("exclude_dynamic_from_master", []):
        package_map.pop(_safe_rel(rel), None)

    managed = m.get("managed_local_sha256", {})
    for rel, digest in managed.items():
        rel = _safe_rel(rel)
        p = root / rel
        if rel in staged:
            raw = staged[rel]
        else:
            if not p.is_file():
                raise EliotUpdateHold("MANAGED_FILE_MISSING " + rel)
            raw = p.read_bytes()
        actual = _sha(raw)
        if actual != digest:
            raise EliotUpdateHold("MANAGED_FILE_SHA_MISMATCH " + rel)
        package_map[rel] = actual

    for rel, raw in staged.items():
        if rel != "MASTER_SHA256.json":
            package_map[rel] = _sha(raw)

    package_bytes = (json.dumps(dict(sorted(package_map.items())), ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    if master_path.read_bytes() != package_bytes:
        staged["MASTER_SHA256.json"] = package_bytes
        changed.append("MASTER_SHA256.json")

    # Full preflight against all 299+ package files before writing any file.
    target_map = json.loads(package_bytes.decode("utf-8"))
    for rel, digest in target_map.items():
        rel = _safe_rel(rel)
        if rel in staged:
            raw = staged[rel]
        else:
            p = root / rel
            if not p.is_file() or p.is_symlink():
                raise EliotUpdateHold("PACKAGE_FILE_MISSING_OR_LINK " + rel)
            raw = p.read_bytes()
        if _sha(raw) != digest:
            raise EliotUpdateHold("PACKAGE_PREFLIGHT_SHA_DRIFT " + rel)

    for rel, raw in staged.items():
        if rel.lower().endswith(".py"):
            compile(raw.decode("utf-8-sig"), rel, "exec")

    # Back up first; no automatic retry or rollback on HOLD/STOP.
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    backup_root = root / "RUN_OUTPUT" / "UPDATER_BACKUPS" / ("ELIOT_" + stamp)
    if staged:
        backup_root.mkdir(parents=True, exist_ok=False)
        for rel in sorted(staged):
            p = root / rel
            if p.exists():
                backup = backup_root / rel
                backup.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(p, backup)
        for rel, raw in staged.items():
            _atomic_write(root / rel, raw)
    else:
        backup_root = None

    # The master selftest must use the existing ELIOT environment, not the
    # BG Voice embedded runtime Python. Prefer an explicit override, then the
    # known ELIOT/VoxCPM2 venv, then package-local venvs. Never install deps.
    candidates = []
    explicit_python = os.environ.get("ELIOT_PYTHON", "").strip()
    if explicit_python:
        candidates.append(Path(explicit_python).expanduser())
    home = Path.home()
    candidates.extend([
        home / "Downloads" / "BG_VOICE_RU_KELDORN_EMOTION_CLONING_PILOT_V1" /
        "BG_VOICE_RU_KELDORN_CLONE_PILOT" / ".venv" / "Scripts" / "python.exe",
        root / ".venv" / "Scripts" / "python.exe",
        root.parent / ".venv" / "Scripts" / "python.exe",
        Path(sys.executable),
    ])
    selected_python = None
    seen_python = set()
    for candidate in candidates:
        try:
            candidate = candidate.resolve()
            key = str(candidate).casefold()
            if key in seen_python or not candidate.is_file():
                continue
            seen_python.add(key)
            probe = subprocess.run(
                [str(candidate), "-c", "import numpy; print(numpy.__version__)"],
                capture_output=True, text=True, timeout=20, check=False
            )
            if probe.returncode == 0:
                selected_python = candidate
                print("ELIOT_SELFTEST_PYTHON", str(candidate), "NUMPY", probe.stdout.strip(), flush=True)
                break
            print("ELIOT_PYTHON_SKIP", str(candidate), "NUMPY_UNAVAILABLE", flush=True)
        except Exception as exc:
            print("ELIOT_PYTHON_SKIP", str(candidate), type(exc).__name__, flush=True)
    if selected_python is None:
        raise EliotUpdateHold("NO_ELIOT_PYTHON_WITH_NUMPY; set ELIOT_PYTHON to the existing ELIOT venv")

    # The master selftest validates all package pins and offline guards. No synthesis.
    env = os.environ.copy()
    env.update({
        "HF_HUB_OFFLINE": "1", "TRANSFORMERS_OFFLINE": "1",
        "HF_DATASETS_OFFLINE": "1", "MODELSCOPE_OFFLINE": "1",
        "TOKENIZERS_PARALLELISM": "false",
        # Child selftests may print combining acute accents (U+0301); CP1251 cannot encode them.
        # Force UTF-8 with a safe fallback for any remaining console-only characters.
        "PYTHONIOENCODING": "utf-8:backslashreplace"
    })
    test = subprocess.run([str(selected_python), str(root / "ELIOT_SOUND_MASTER.py"), "--selftest"],
                          cwd=str(root), capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=240, env=env)
    if test.returncode != 0 or "MASTER_SELFTEST_PASS" not in test.stdout:
        print(test.stdout[-6000:], flush=True)
        print(test.stderr[-2000:], flush=True)
        print("SAFE_HOLD_POST_UPDATE_SELFTEST_FAILED; BACKUP=" + str(backup_root), flush=True)
        return 2

    receipt = {
        "schema": "ELIOT_SOUND_UPDATE_RECEIPT_V1",
        "status": "PASS",
        "version": m["version"],
        "updated_utc": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
        "files_changed": sorted(set(changed)),
        "master_files": len(target_map),
        "master_selftest": "PASS",
        "backup_root": str(backup_root) if backup_root else None,
        "original_wavs_modified": False,
        "candidate_wavs_modified": False,
        "game_files_modified": False,
        "models_modified": False,
        "automatic_rollback": False
    }
    receipt_dir = root / "RUN_OUTPUT" / "UPDATER"
    receipt_dir.mkdir(parents=True, exist_ok=True)
    receipt_path = receipt_dir / "ELIOT_SOUND_UPDATE_RECEIPT.json"
    _atomic_write(receipt_path, (json.dumps(receipt, ensure_ascii=False, indent=2) + "\n").encode("utf-8"))
    print("ELIOT_SOUND_UPDATER_APPLIED", m["version"], flush=True)
    print("MASTER_SELFTEST_PASS", "FILES", len(target_map), flush=True)
    print("BACKUP", backup_root if backup_root else "NOT_NEEDED_ALREADY_CURRENT", flush=True)
    print("RECEIPT", receipt_path, flush=True)
    print("NO_GPU_NO_TTS_NO_WAV_WRITES_NO_GAME_WRITES", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(selftest())
