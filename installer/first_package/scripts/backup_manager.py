#!/usr/bin/env python3
"""
Snapshot Backup & Restore Manager for Eclipse Shell Installer.
Stores compressed tarballs and JSON metadata in ~/.local/share/eclipse-installer/backups/.
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import os
import shutil
import tarfile
from datetime import datetime
from pathlib import Path
from typing import Dict, List

BACKUP_ROOT = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) / "eclipse-installer/backups"

DEFAULT_TARGETS = [
    ("hypr", Path.home() / ".config/hypr"),
    ("quickshell", Path.home() / ".config/quickshell"),
    ("kitty", Path.home() / ".config/kitty"),
    ("fish", Path.home() / ".config/fish"),
    ("matugen", Path.home() / ".config/matugen"),
    ("fastfetch", Path.home() / ".config/fastfetch"),
    ("starship.toml", Path.home() / ".config/starship.toml"),
]

IGNORE_PATTERNS = (
    "*.save",
    "*.save.*",
    "*.bak",
    "*.swp",
    "__pycache__",
    "*.pyc",
    ".git",
    "eclipse_installer",
)

def is_ignored(name: str) -> bool:
    return any(fnmatch.fnmatch(name, pat) for pat in IGNORE_PATTERNS)

def ensure_dir() -> Path:
    BACKUP_ROOT.mkdir(parents=True, exist_ok=True)
    return BACKUP_ROOT

def add_path_safely(tar: tarfile.TarFile, src: Path, arcname: str, skipped: List[str]) -> bool:
    """Recursively adds files to tar while skipping ignored or unreadable files."""
    if is_ignored(src.name):
        return False

    if not os.access(src, os.R_OK):
        skipped.append(str(src))
        return False

    if src.is_symlink() or src.is_file():
        try:
            tar.add(src, arcname=arcname, recursive=False)
            return True
        except (PermissionError, OSError):
            skipped.append(str(src))
            return False

    if src.is_dir():
        if not os.access(src, os.X_OK):
            skipped.append(str(src))
            return False
        try:
            tar.add(src, arcname=arcname, recursive=False)
        except (PermissionError, OSError):
            skipped.append(str(src))
            return False

        added_any = True
        try:
            entries = sorted(src.iterdir(), key=lambda p: p.name)
        except (PermissionError, OSError):
            skipped.append(str(src))
            return False

        for child in entries:
            add_path_safely(tar, child, f"{arcname}/{child.name}", skipped)
        return added_any

    return False

def create_backup(label: str = "Pre-install snapshot") -> Dict[str, object]:
    root = ensure_dir()
    now = datetime.now()
    snap_id = now.strftime("eclipse_backup_%Y%m%d_%H%M%S")
    archive_path = root / f"{snap_id}.tar.gz"
    meta_path = root / f"{snap_id}.json"

    included: List[str] = []
    skipped: List[str] = []

    try:
        with tarfile.open(archive_path, "w:gz") as tar:
            for arc_name, src_path in DEFAULT_TARGETS:
                if src_path.exists():
                    if add_path_safely(tar, src_path, arc_name, skipped):
                        included.append(str(src_path))
    except Exception as exc:
        if archive_path.exists():
            archive_path.unlink()
        return {"ok": False, "error": str(exc)}

    size_bytes = archive_path.stat().st_size if archive_path.exists() else 0
    meta = {
        "id": snap_id,
        "label": label,
        "createdAt": now.isoformat(timespec="seconds"),
        "displayTime": now.strftime("%b %d, %Y · %H:%M:%S"),
        "archivePath": str(archive_path),
        "sizeBytes": size_bytes,
        "includedPaths": included,
        "skippedPaths": skipped,
    }
    meta_path.write_text(json.dumps(meta, indent=2), encoding="utf-8")
    return {"ok": True, "backup": meta}

def list_backups() -> Dict[str, object]:
    root = ensure_dir()
    items: List[Dict[str, object]] = []
    for meta_file in sorted(root.glob("eclipse_backup_*.json"), reverse=True):
        try:
            data = json.loads(meta_file.read_text(encoding="utf-8"))
            if Path(data.get("archivePath", "")).is_file():
                items.append(data)
        except Exception:
            continue
    return {"ok": True, "backups": items}

def restore_backup(snap_id: str) -> Dict[str, object]:
    root = ensure_dir()
    meta_file = root / f"{snap_id}.json"
    archive_file = root / f"{snap_id}.tar.gz"
    if not archive_file.is_file():
        return {"ok": False, "error": f"Backup archive not found: {snap_id}"}

    target_map = {name: path for name, path in DEFAULT_TARGETS}
    restored: List[str] = []

    with tarfile.open(archive_file, "r:gz") as tar:
        top_entries = {member.name.split("/", 1)[0] for member in tar.getmembers() if member.name}
        for top in top_entries:
            dest = target_map.get(top)
            if dest and dest.exists():
                if dest.is_dir():
                    shutil.rmtree(dest)
                else:
                    dest.unlink()
        tar.extractall(path=Path.home() / ".config", filter="data")
        for top in sorted(top_entries):
            if top in target_map:
                restored.append(str(target_map[top]))

    if meta_file.is_file():
        try:
            meta = json.loads(meta_file.read_text(encoding="utf-8"))
        except Exception:
            meta = {"id": snap_id}
    else:
        meta = {"id": snap_id}

    return {"ok": True, "restoredPaths": restored, "backup": meta}

def delete_backup(snap_id: str) -> Dict[str, object]:
    root = ensure_dir()
    removed = False
    for ext in (".tar.gz", ".json"):
        p = root / f"{snap_id}{ext}"
        if p.is_file():
            p.unlink()
            removed = True
    return {"ok": removed, "deletedId": snap_id}

def main() -> None:
    parser = argparse.ArgumentParser(description="Eclipse Installer Backup Manager")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_create = sub.add_parser("create")
    p_create.add_argument("--label", default="Pre-install snapshot")

    sub.add_parser("list")

    p_restore = sub.add_parser("restore")
    p_restore.add_argument("--id", required=True)

    p_delete = sub.add_parser("delete")
    p_delete.add_argument("--id", required=True)

    args = parser.parse_args()
    if args.cmd == "create":
        res = create_backup(args.label)
    elif args.cmd == "list":
        res = list_backups()
    elif args.cmd == "restore":
        res = restore_backup(args.id)
    elif args.cmd == "delete":
        res = delete_backup(args.id)
    else:
        res = {"ok": False, "error": "Unknown command"}

    print(json.dumps(res, indent=2))

if __name__ == "__main__":
    main()
