#!/usr/bin/env python3
"""Generic read-only release-artifact validator. No installs or network calls."""
import argparse
import hashlib
import io
import json
import pathlib
import re
import sys
import tempfile
import zipfile

MANIFEST = "DELIVERY_MANIFEST.json"
SCHEMA = "ARTIFACT_DELIVERY_MANIFEST_V1"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def safe_name(name):
    p = pathlib.PurePosixPath(name.replace("\\", "/"))
    if not name or name.startswith(("/", "\\")) or ".." in p.parts:
        return False
    if re.match(r"^[A-Za-z]:", name) or "\x00" in name:
        return False
    if any(s in ("", ".") for s in p.parts):
        return False
    return True


def inspect(path, required=(), strict=False, expected_sha256=None):
    errors, warnings = [], []
    f = pathlib.Path(path)
    if not f.is_file():
        return {"status": "HOLD", "errors": ["FILE_NOT_FOUND"], "path": str(f)}
    blob = f.read_bytes()
    file_sha = digest(blob)
    if expected_sha256 and file_sha.lower() != expected_sha256.lower():
        errors.append("ARTIFACT_SHA256_MISMATCH")
    r = {"path": str(f), "sha256": file_sha, "size": len(blob), "required": list(required)}
    if f.suffix.lower() not in (".zip",):
        if f.suffix.lower() in (".cmd", ".bat") and blob.startswith(b"\xef\xbb\xbf"):
            errors.append("WINDOWS_CMD_UTF8_BOM")
        if f.suffix.lower() == ".py":
            try:
                compile(blob, f.name, "exec")
            except (SyntaxError, ValueError) as e:
                errors.append("PYTHON_COMPILE_ERROR:" + str(e))
        r.update({"status": "HOLD" if errors else "PASS", "errors": errors, "warnings": warnings})
        return r
    try:
        with zipfile.ZipFile(io.BytesIO(blob)) as z:
            names = z.namelist()
            if len(names) != len(set(names)):
                errors.append("DUPLICATE_MEMBERS")
            bad = [n for n in names if not safe_name(n)]
            if bad:
                errors.append("UNSAFE_PATHS:" + repr(bad[:5]))
            # Validate external_attr UNIX symlink bit.
            if any(((i.external_attr >> 16) & 0o170000) == 0o120000 for i in z.infolist()):
                errors.append("SYMLINK_MEMBER")
            crc_bad = z.testzip()
            if crc_bad:
                errors.append("CRC_MISMATCH:" + crc_bad)
            contents = {n for n in names if not n.endswith("/")}
            missing = [n for n in required if n not in contents]
            if missing:
                errors.append("REQUIRED_MEMBER_MISSING:" + ",".join(missing))
            if MANIFEST not in contents:
                if strict:
                    errors.append("MANIFEST_MISSING")
                else:
                    warnings.append("NO_DELIVERY_MANIFEST")
            else:
                try:
                    man = json.loads(z.read(MANIFEST))
                    if man.get("schema") != SCHEMA:
                        errors.append("MANIFEST_SCHEMA_MISMATCH")
                    rows = man.get("files")
                    if not isinstance(rows, list) or not rows:
                        errors.append("MANIFEST_FILES_EMPTY")
                        rows = []
                    listed = set()
                    for row in rows:
                        name, sha = row["path"], row["sha256"]
                        if not isinstance(name, str) or not safe_name(name):
                            errors.append("BAD_MANIFEST_MEMBER_NAME")
                            continue
                        if name in listed:
                            errors.append("DUPLICATE_MANIFEST_ENTRY:" + name)
                        listed.add(name)
                        if name not in contents:
                            errors.append("MANIFEST_MEMBER_MISSING:" + name)
                        elif not isinstance(sha,str) or not re.fullmatch(r"[a-fA-F0-9]{64}",sha):
                            errors.append("BAD_MEMBER_SHA:" + name)
                        elif digest(z.read(name)) != sha.lower():
                            errors.append("MEMBER_SHA_MISMATCH:" + name)
                    if strict and (contents - {MANIFEST}) != listed:
                        errors.append("UNLISTED_PAYLOAD:" + ",".join(sorted((contents - {MANIFEST})-listed)[:8]))
                    for name in man.get("required", []):
                        if name not in contents:
                            errors.append("MANIFEST_REQUIRED_MISSING:" + str(name))
                except (ValueError, TypeError, KeyError, UnicodeDecodeError, RuntimeError) as e:
                    errors.append("INVALID_MANIFEST:" + repr(e))
            for n in contents:
                if n.lower().endswith((".cmd",".bat")) and z.read(n).startswith(b"\xef\xbb\xbf"):
                    errors.append("WINDOWS_CMD_UTF8_BOM:" + n)
                if n.lower().endswith(".py"):
                    try:
                        compile(z.read(n), n, "exec")
                    except (SyntaxError, ValueError) as e:
                        errors.append("PYTHON_COMPILE_ERROR:" + n + ":" + str(e))
            r["zip_crc"] = "PASS" if not crc_bad else "FAIL"
            r["member_count"] = len(names)
    except (OSError, zipfile.BadZipFile, EOFError) as e:
        errors.append("ZIP_INVALID:" + repr(e))
    r.update({"status": "HOLD" if errors else "PASS", "errors": errors, "warnings": warnings})
    return r


def self_test():
    with tempfile.TemporaryDirectory() as tmp:
        zpath = pathlib.Path(tmp) / "good.zip"
        payload = {"START_HERE.cmd": b"@echo off\r\n", "TOOLS/run.py": b"print('ok')\n"}
        manifest = {"schema": SCHEMA, "files": [
            {"path": n, "sha256": digest(b)} for n,b in payload.items()
        ], "required": list(payload)}
        with zipfile.ZipFile(zpath,"w",compression=zipfile.ZIP_STORED) as z:
            for n, b in payload.items():
                z.writestr(n,b)
            z.writestr(MANIFEST,json.dumps(manifest))
        assert inspect(zpath,strict=True)["status"]=="PASS"
        assert inspect(zpath,required=["MISSING.py"])["status"]=="HOLD"
        damaged = pathlib.Path(tmp)/"broken.zip"
        damaged.write_bytes(zpath.read_bytes().replace(b"print('ok')",b"print('no')"))
        assert inspect(damaged,strict=True)["status"]=="HOLD"
        unsafe = pathlib.Path(tmp)/"unsafe.zip"
        with zipfile.ZipFile(unsafe,"w") as z:
            z.writestr("../evil.py","print('x')")
        assert inspect(unsafe)["status"]=="HOLD"
        nomani = pathlib.Path(tmp)/"nomani.zip"
        with zipfile.ZipFile(nomani,"w") as z:
            z.writestr("a.txt","a")
        assert inspect(nomani,strict=True)["status"]=="HOLD"
        bom = pathlib.Path(tmp)/"bom.cmd"
        bom.write_bytes(b"\xef\xbb\xbf@echo off\r\n")
        assert inspect(bom)["status"]=="HOLD"
        assert inspect(zpath,expected_sha256="0"*64)["status"]=="HOLD"
    return {"selftest": "PASS", "cases": 7}


def main():
    p=argparse.ArgumentParser()
    p.add_argument("--file")
    p.add_argument("--required",action="append",default=[])
    p.add_argument("--strict",action="store_true")
    p.add_argument("--expected-sha256")
    p.add_argument("--self-test",action="store_true")
    a=p.parse_args()
    if a.self_test:
        res=self_test()
    else:
        if not a.file:
            p.error("use --file PATH or --self-test")
        res=inspect(a.file, a.required, a.strict, a.expected_sha256)
    print(json.dumps(res,ensure_ascii=False,indent=2))
    return 0 if res.get("status")=="PASS" or res.get("selftest")=="PASS" else 2


if __name__=="__main__":
    sys.exit(main())
