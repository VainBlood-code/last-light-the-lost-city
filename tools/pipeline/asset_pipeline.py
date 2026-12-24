"""Automatic asset validation and import pipeline for LAST LIGHT: THE LOST CITY.

1. Scans assets/ for GLB, PNG, and OGG files.
2. Validates binary headers & non-empty integrity.
3. Supports backing up existing assets before overwrite.
4. Runs Godot 4.8 headless import & validation script.
"""
import json
import os
import shutil
import struct
import subprocess
import sys

ASSETS_DIR = "assets"
BACKUP_DIR = ".backups"
GODOT_EXE = os.path.abspath("Godot_v4.8-stable_win64_console.exe")


def backup_file(path: str) -> None:
    if os.path.exists(path):
        rel = os.path.relpath(path, ".")
        dest = os.path.join(BACKUP_DIR, rel)
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        shutil.copy2(path, dest)


def validate_glb(path: str) -> tuple[bool, str]:
    size = os.path.getsize(path)
    if size < 12:
        return False, "File too small"
    with open(path, "rb") as f:
        magic, version, length = struct.unpack("<4sII", f.read(12))
    if magic != b"glTF":
        return False, f"Invalid GLB magic: {magic!r}"
    return True, f"glTF v{version} ({size} bytes)"


def validate_png(path: str) -> tuple[bool, str]:
    size = os.path.getsize(path)
    with open(path, "rb") as f:
        sig = f.read(8)
    if sig != b"\x89PNG\r\n\x1a\n":
        return False, "Invalid PNG header"
    return True, f"PNG ({size} bytes)"


def validate_ogg(path: str) -> tuple[bool, str]:
    size = os.path.getsize(path)
    with open(path, "rb") as f:
        sig = f.read(4)
    if sig != b"OggS":
        return False, "Invalid OGG header"
    return True, f"OGG ({size} bytes)"


def scan_assets() -> dict:
    report = {"ok": [], "failed": []}
    for root, _, files in os.walk(ASSETS_DIR):
        for name in sorted(files):
            if name.endswith(".import"):
                continue
            path = os.path.join(root, name)
            ext = os.path.splitext(name)[1].lower()
            if ext == ".glb":
                ok, msg = validate_glb(path)
            elif ext == ".png":
                ok, msg = validate_png(path)
            elif ext == ".ogg":
                ok, msg = validate_ogg(path)
            else:
                continue
            entry = {"path": path.replace("\\", "/"), "detail": msg}
            (report["ok"] if ok else report["failed"]).append(entry)
    return report


def run_godot_validation() -> int:
    if not os.path.exists(GODOT_EXE):
        print("Godot executable not found:", GODOT_EXE)
        return 1
    print("\n--- Running Godot Headless Import ---")
    subprocess.run([GODOT_EXE, "--headless", "--import", "--quit"], check=False)
    print("\n--- Running Godot Asset Validation ---")
    res = subprocess.run(
        [GODOT_EXE, "--headless", "--script", "res://tools/pipeline/validate_godot_assets.gd"],
        check=False,
    )
    return res.returncode


def main() -> int:
    report = scan_assets()
    print(f"Asset integrity scan: {len(report['ok'])} OK, {len(report['failed'])} FAILED")
    for item in report["failed"]:
        print(f"  [FAIL] {item['path']}: {item['detail']}")
    if report["failed"]:
        return 1
    os.makedirs(os.path.join("docs"), exist_ok=True)
    with open(os.path.join("docs", "asset_scan_report.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    return run_godot_validation()


if __name__ == "__main__":
    sys.exit(main())
