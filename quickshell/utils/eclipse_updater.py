#!/usr/bin/env python3
"""
Eclipse Shell Self-Updater.
Reads version metadata directly from quickshell/config/EclipseManifest.qml,
compares installed vs. remote builds/commits, creates an automatic safety snapshot,
and deploys updated Quickshell + dotfile assets while preserving user settings.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
from datetime import datetime
from pathlib import Path
from typing import Any, Dict, List

REPO_URL = "https://github.com/GXX0T/Eclipse-shell.git"
GIT_HTTPS_CONFIG = ["-c", "url.https://github.com/.insteadOf=git@github.com:"]
CACHE_REPO = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "eclipse-shell"
STATE_FILE = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "eclipse_installer/state.json"
BACKUP_ROOT = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) / "eclipse-installer/backups"
CFG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))

def emit(event_type: str, **payload: Any) -> None:
    print(json.dumps({"type": event_type, **payload}, ensure_ascii=False), flush=True)

def load_state() -> Dict[str, Any]:
    if STATE_FILE.is_file():
        try:
            return json.loads(STATE_FILE.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {}

def save_state(data: Dict[str, Any]) -> None:
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    STATE_FILE.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")

def parse_eclipse_manifest(qml_path: Path) -> Dict[str, Any]:
    """Parses releaseNumber, codename, isBeta, publicBetaNumber, and buildNumber from EclipseManifest.qml."""
    if not qml_path.is_file():
        return {}
    txt = qml_path.read_text(encoding="utf-8", errors="replace")

    def get_str(prop: str, default: str = "") -> str:
        m = re.search(rf'property\s+string\s+{prop}\s*:\s*"([^"]*)"', txt)
        return m.group(1) if m else default

    def get_bool(prop: str, default: bool = False) -> bool:
        m = re.search(rf'property\s+bool\s+{prop}\s*:\s*(true|false)', txt)
        return (m.group(1) == "true") if m else default

    rel = get_str("releaseNumber", "17")
    codename = get_str("codename", "Almond")
    is_beta = get_bool("isBeta", False)
    pb = get_str("publicBetaNumber", "")
    base_date = get_str("baseBuildDate", "")

    version_label = f"{rel} {pb}".strip() if is_beta else rel
    build_number = f"{base_date}-{pb}" if (is_beta and pb) else base_date

    # Optional fun release notes inside `readonly property var releaseNotes: [ ... ]`
    notes: List[str] = []
    notes_match = re.search(r'property\s+var\s+releaseNotes\s*:\s*\[(.*?)\]', txt, re.DOTALL)
    if notes_match:
        notes = re.findall(r'"([^"]+)"', notes_match.group(1))

    summary_match = re.search(r'property\s+string\s+releaseSummary\s*:\s*"([^"]*)"', txt)
    summary = summary_match.group(1) if summary_match else ""

    return {
        "releaseNumber": rel,
        "codename": codename,
        "isBeta": is_beta,
        "publicBetaNumber": pb,
        "versionLabel": version_label,
        "buildNumber": build_number,
        "summary": summary,
        "releaseNotes": notes,
    }

def ensure_repo_synced() -> Path:
    CACHE_REPO.parent.mkdir(parents=True, exist_ok=True)
    git_env = {**os.environ, "GIT_TERMINAL_PROMPT": "0"}
    if (CACHE_REPO / ".git").is_dir():
        subprocess.run(["git", *GIT_HTTPS_CONFIG, "-C", str(CACHE_REPO), "fetch", "origin", "main"], check=True, capture_output=True, env=git_env)
        subprocess.run(["git", "-C", str(CACHE_REPO), "reset", "--hard", "origin/main"], check=True, capture_output=True)
    else:
        if CACHE_REPO.exists():
            shutil.rmtree(CACHE_REPO)
        subprocess.run(["git", *GIT_HTTPS_CONFIG, "clone", "--depth=20", REPO_URL, str(CACHE_REPO)], check=True, capture_output=True, env=git_env)
    return CACHE_REPO

def cmd_check() -> None:
    state = load_state()
    local_manifest = parse_eclipse_manifest(CFG_HOME / "quickshell/config/EclipseManifest.qml")
    current_sha = str(state.get("installedCommit", "")).strip()
    current_ver = local_manifest.get("versionLabel") or str(state.get("installedVersion", "17 PB1"))
    current_build = str(state.get("installedBuild", "")).strip() or str(
        local_manifest.get("buildNumber", "")
    ).strip()
    last_date = str(state.get("eclipseUpdatedAt", state.get("installedAt", "Recently")))

    try:
        repo = ensure_repo_synced()
        head_sha = subprocess.check_output(
            ["git", "-C", str(repo), "rev-parse", "HEAD"], text=True
        ).strip()
        short_sha = head_sha[:7]

        remote_manifest = parse_eclipse_manifest(repo / "quickshell/config/EclipseManifest.qml")
        remote_ver = remote_manifest.get("versionLabel") or short_sha
        remote_build = remote_manifest.get("buildNumber") or short_sha
        codename = remote_manifest.get("codename", "")

        cmd = ["git", "-C", str(repo), "log", "--pretty=format:%s"]
        if current_sha:
            cmd.append(f"{current_sha}..HEAD")
        else:
            cmd.extend(["-n", "6"])

        raw_logs = subprocess.run(cmd, capture_output=True, text=True)
        commits = [l.strip() for l in raw_logs.stdout.splitlines() if l.strip()]

        # Trigger updates strictly when the EclipseManifest buildNumber changes.
        has_update = bool(remote_build and current_build and remote_build != current_build)

        summary = remote_manifest.get("summary") or (
            f"Eclipse Shell {remote_ver} ({codename}) brings fresh Material 3 refinements and stability improvements."
            if codename else f"Eclipse Shell {remote_ver} update available."
        )
        highlights = remote_manifest.get("releaseNotes") or commits or ["Latest improvements from main branch"]

        if has_update and state.get("notifiedBuild") != remote_build:
            title_ver = f"{remote_ver} ({codename})" if codename else remote_ver
            send_notification(
                f"Eclipse Shell {title_ver} available",
                summary,
            )
            state["notifiedBuild"] = remote_build
            save_state(state)

        print(json.dumps({
            "ok": True,
            "hasUpdate": has_update,
            "currentVersion": current_ver,
            "currentBuild": current_build,
            "remoteVersion": remote_ver,
            "remoteBuild": remote_build,
            "codename": codename,
            "shortSha": short_sha,
            "lastUpdate": last_date,
            "summary": summary,
            "highlights": highlights,
        }, ensure_ascii=False))
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc)}))
        sys.exit(1)

def send_notification(title: str, body: str, urgency: str = "normal") -> None:
    """Sends a desktop notification via notify-send if available."""
    if not shutil.which("notify-send"):
        return
    subprocess.run(
        ["notify-send", "-a", "Eclipse Shell", "-u", urgency, title, body],
        capture_output=True,
    )

def create_pre_update_backup(target_version: str) -> Dict[str, Any]:
    """Creates a full .tar.gz + .json snapshot compatible with backup_manager.py."""
    BACKUP_ROOT.mkdir(parents=True, exist_ok=True)
    now = datetime.now()
    snap_id = now.strftime("eclipse_backup_%Y%m%d_%H%M%S")
    archive_path = BACKUP_ROOT / f"{snap_id}.tar.gz"
    meta_path = BACKUP_ROOT / f"{snap_id}.json"

    targets = [
        ("hypr", CFG_HOME / "hypr"),
        ("quickshell", CFG_HOME / "quickshell"),
        ("kitty", CFG_HOME / "kitty"),
        ("fish", CFG_HOME / "fish"),
        ("matugen", CFG_HOME / "matugen"),
        ("fastfetch", CFG_HOME / "fastfetch"),
        ("starship.toml", CFG_HOME / "starship.toml"),
    ]

    included: List[str] = []
    with tarfile.open(archive_path, "w:gz") as tar:
        for arc_name, src_path in targets:
            if src_path.exists():
                tar.add(
                    src_path,
                    arcname=arc_name,
                    filter=lambda ti: None if any(
                        p in ti.name for p in ("eclipse_installer", "__pycache__", ".git", ".save", ".bak")
                    ) else ti,
                )
                included.append(str(src_path))

    meta = {
        "id": snap_id,
        "label": f"Pre-update snapshot (before {target_version})",
        "createdAt": now.isoformat(timespec="seconds"),
        "displayTime": now.strftime("%b %d, %Y · %H:%M:%S"),
        "archivePath": str(archive_path),
        "sizeBytes": archive_path.stat().st_size if archive_path.exists() else 0,
        "includedPaths": included,
    }
    meta_path.write_text(json.dumps(meta, indent=2), encoding="utf-8")
    return meta

def cmd_update() -> None:
    try:
        emit("progress", progress=0.10, message="Fetching Eclipse Shell from GitHub...")
        repo = ensure_repo_synced()
        head_sha = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD"], text=True).strip()
        remote_manifest = parse_eclipse_manifest(repo / "quickshell/config/EclipseManifest.qml")
        remote_ver = remote_manifest.get("versionLabel") or head_sha[:7]
        remote_build = remote_manifest.get("buildNumber") or head_sha[:7]

        emit("progress", progress=0.28, message="Creating automatic safety snapshot...")
        create_pre_update_backup(remote_ver)

        emit("progress", progress=0.52, message="Updating Quickshell components & layers...")
        src_qs = repo / "quickshell"
        dst_qs = CFG_HOME / "quickshell"

        def ignore_qs_files(directory: str, entries: List[str]) -> List[str]:
            ignored: List[str] = []
            rel_dir = Path(directory).relative_to(src_qs)
            for name in entries:
                if name in ("eclipse_installer", "__pycache__", ".git") or name.endswith((".pyc", ".log", ".md")):
                    ignored.append(name)
                elif name.endswith(".json") and not (
                    rel_dir == Path("templates") and name == "colors_template.json"
                ):
                    ignored.append(name)
            return ignored

        if src_qs.is_dir():
            shutil.copytree(
                src_qs,
                dst_qs,
                dirs_exist_ok=True,
                ignore=ignore_qs_files,
            )

        emit("progress", progress=0.74, message="Updating dotfiles & Matugen templates...")
        for sub in ("matugen", "fastfetch", "kitty"):
            s = repo / "dots" / sub
            if s.is_dir():
                shutil.copytree(s, CFG_HOME / sub, dirs_exist_ok=True)

        emit("progress", progress=0.88, message="Updating core Hyprland Lua modules...")
        src_hypr = repo / "dots/hypr"
        dst_hypr = CFG_HOME / "hypr"
        if src_hypr.is_dir() and dst_hypr.is_dir():
            for core_mod in ("look.lua", "animations.lua", "keybinds.lua"):
                if (src_hypr / core_mod).is_file():
                    shutil.copy2(src_hypr / core_mod, dst_hypr / core_mod)

        state = load_state()
        state["installedCommit"] = head_sha
        state["installedVersion"] = remote_ver
        state["installedBuild"] = remote_build
        state["eclipseUpdatedAt"] = datetime.now().strftime("%B %-d, %Y")
        save_state(state)

        emit("progress", progress=0.96, message="Reloading Eclipse Shell...")
        subprocess.run(["pkill", "-USR1", "quickshell"], capture_output=True)

        emit(
            "done",
            progress=1.0,
            version=remote_ver,
            build=remote_build,
            message=f"Updated to Eclipse Shell {remote_ver}!",
        )
        send_notification(
            f"Eclipse Shell updated to {remote_ver}",
            "Your previous configuration was backed up automatically.",
        )
    except Exception as exc:
        emit("error", message=str(exc))
        sys.exit(1)

def main() -> None:
    parser = argparse.ArgumentParser(description="Eclipse Shell Updater")
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    sub.add_parser("update")
    args = parser.parse_args()

    if args.cmd == "check":
        cmd_check()
    elif args.cmd == "update":
        cmd_update()

if __name__ == "__main__":
    main()
