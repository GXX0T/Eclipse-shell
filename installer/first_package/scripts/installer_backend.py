#!/usr/bin/env python3
"""
Main Provisioning Backend for Eclipse Shell Installer (Stage 1).
Reads a user selection payload JSON, streams line-by-line JSON progress events,
installs packages, deploys quickshell + dotfiles + Hyprland Lua modules,
seeds shell.json, and writes the Stage 2 hand-off state.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

SCRIPT_DIR = Path(__file__).resolve().parent
FIRST_PKG_DIR = SCRIPT_DIR.parent
REPO_DIR = Path(os.environ.get("ECLIPSE_REPO_DIR", FIRST_PKG_DIR.parents[1])).resolve()
CFG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")).expanduser()

def emit(event_type: str, **payload: Any) -> None:
    msg = {"type": event_type, **payload}
    print(json.dumps(msg, ensure_ascii=False), flush=True)

def find_aur_helper() -> str | None:
    for helper in ("paru", "yay"):
        if shutil.which(helper):
            return helper
    return None

def is_pkg_satisfied(pkg_name: str) -> bool:
    """Checks if pkg_name (or a package providing it) is already installed."""
    return subprocess.run(["pacman", "-T", pkg_name], capture_output=True).returncode == 0

def run_with_stall_timeout(cmd: List[str], env: Dict[str, str], stall_seconds: int = 10) -> Tuple[int, str]:
    """Run a command, aborting if it produces no output for too long."""
    import select
    import time

    proc = subprocess.Popen(
        cmd,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        env=env,
        bufsize=1,
    )
    lines: List[str] = []
    last_activity = time.monotonic()

    assert proc.stdout is not None
    while True:
        if proc.poll() is not None:
            rem = proc.stdout.read()
            if rem:
                lines.extend(rem.splitlines())
            break

        ready, _, _ = select.select([proc.stdout], [], [], 1.0)
        if ready:
            line = proc.stdout.readline()
            if line:
                lines.append(line.rstrip())
                last_activity = time.monotonic()
        elif (time.monotonic() - last_activity) > stall_seconds:
            proc.kill()
            proc.wait()
            return -9, f"Timed out after {stall_seconds}s with no download/build progress"

    return proc.returncode or 0, "\n".join(lines[-8:])

def install_packages(manifest: Dict[str, Any], selected_pkg_ids: List[str], selected_app_ids: List[str]) -> None:
    all_entries = manifest.get("packages", []) + manifest.get("apps", [])
    wanted_ids = set(selected_pkg_ids) | set(selected_app_ids)
    required_pkgs = {
        pkg_name
        for item in all_entries
        if item.get("required")
        for pkg_name in item["pkg"].split()
    }

    pacman_pkgs: List[str] = []
    aur_pkgs: List[str] = []
    skipped_apps: List[str] = []
    build_env = dict(os.environ, PAGER="cat", GIT_PAGER="cat", LC_ALL="C.UTF-8")

    def clear_stale_db_lock() -> None:
        db_lock = Path("/var/lib/pacman/db.lck")
        if not db_lock.exists():
            return
        # Give active pacman/paru transactions up to 15 seconds to finish.
        for _ in range(15):
            pacman_running = subprocess.run(["pgrep", "-x", "pacman"], capture_output=True).returncode == 0
            paru_running = subprocess.run(["pgrep", "-x", "paru"], capture_output=True).returncode == 0
            if not pacman_running and not paru_running:
                break
            time.sleep(1)
        pacman_running = subprocess.run(["pgrep", "-x", "pacman"], capture_output=True).returncode == 0
        paru_running = subprocess.run(["pgrep", "-x", "paru"], capture_output=True).returncode == 0
        if not pacman_running and not paru_running:
            subprocess.run(["sudo", "rm", "-f", str(db_lock)], capture_output=True)

    clear_stale_db_lock()

    for item in all_entries:
        if item.get("required") or item["id"] in wanted_ids:
            for pkg_name in item["pkg"].split():
                if is_pkg_satisfied(pkg_name):
                    continue
                if item.get("source") == "aur":
                    if pkg_name not in aur_pkgs:
                        aur_pkgs.append(pkg_name)
                elif pkg_name not in pacman_pkgs:
                    pacman_pkgs.append(pkg_name)

    if pacman_pkgs:
        emit("progress", step="packages", progress=0.18, message=f"Installing {len(pacman_pkgs)} official packages...")
        sudo_cmd = ["sudo", "-A"] if os.environ.get("SUDO_ASKPASS") else ["sudo"]
        for idx, pkg in enumerate(pacman_pkgs):
            pct = 0.18 + (0.07 * (idx / max(1, len(pacman_pkgs))))
            emit("progress", step="packages", progress=round(pct, 2), message=f"Installing {pkg} ({idx + 1}/{len(pacman_pkgs)})...")
            clear_stale_db_lock()
            cmd = [*sudo_cmd, "pacman", "-S", "--needed", "--noconfirm", "--ask=4", pkg]
            rc, tail = run_with_stall_timeout(cmd, env=build_env, stall_seconds=10)
            if rc != 0:
                if pkg in required_pkgs:
                    raise RuntimeError(f"Required package '{pkg}' failed:\n{tail}")
                skipped_apps.append(pkg)
                emit("progress", step="packages", progress=round(pct, 2), message=f"Skipped {pkg} (stalled or unavailable)")

    if aur_pkgs:
        helper = find_aur_helper()
        if not helper:
            raise RuntimeError(f"AUR helper (paru/yay) required for: {', '.join(aur_pkgs)}")
        for idx, pkg in enumerate(aur_pkgs):
            pct = 0.25 + (0.25 * (idx / max(1, len(aur_pkgs))))
            emit("progress", step="packages", progress=round(pct, 2), message=f"Installing AUR package ({idx + 1}/{len(aur_pkgs)}): {pkg}...")
            cmd = [helper, "-S", "--needed", "--noconfirm", "--ask=4"]
            if helper == "paru":
                cmd.extend(["--skipreview", "--noprovides"])
            else:
                cmd.extend(["--answerclean", "None", "--answerdiff", "None", "--answeredit", "None"])
            if os.environ.get("SUDO_ASKPASS"):
                cmd.extend(["--sudoflags", "-A"])
            cmd.append(pkg)
            clear_stale_db_lock()
            rc, tail = run_with_stall_timeout(cmd, env=build_env, stall_seconds=10)
            if rc != 0:
                if pkg in required_pkgs:
                    raise RuntimeError(f"Required package '{pkg}' failed:\n{tail}")
                skipped_apps.append(pkg)
                emit("progress", step="packages", progress=round(pct, 2), message=f"Skipped {pkg} (stalled or unavailable)")

def enable_services() -> None:
    for svc in ("NetworkManager.service", "bluetooth.service", "power-profiles-daemon.service"):
        subprocess.run(["sudo", "systemctl", "enable", "--now", svc], capture_output=True)

def deploy_quickshell() -> None:
    src_qs = REPO_DIR / "quickshell"
    dst_qs = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "quickshell"
    if not src_qs.is_dir():
        raise FileNotFoundError(f"Quickshell source directory missing: {src_qs}")

    emit("progress", step="quickshell", progress=0.55, message="Deploying Eclipse Quickshell files...")
    dst_qs.mkdir(parents=True, exist_ok=True)
    shutil.copytree(
        src_qs,
        dst_qs,
        dirs_exist_ok=True,
        ignore=shutil.ignore_patterns("eclipse_installer", "__pycache__", "*.pyc", ".git"),
    )

def deploy_dotfiles(manifest: Dict[str, Any], selected_dotfile_ids: List[str]) -> None:
    wanted = set(selected_dotfile_ids)
    emit("progress", step="dotfiles", progress=0.68, message="Syncing selected dotfiles...")
    for item in manifest.get("dotfiles", []):
        if item["id"] not in wanted:
            continue
        src = REPO_DIR / item["repoRel"]
        dst = Path(item["target"]).expanduser()
        if not src.exists():
            continue
        if src.is_dir():
            dst.mkdir(parents=True, exist_ok=True)
            shutil.copytree(src, dst, dirs_exist_ok=True)
        else:
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)
        if item["id"] == "matugen" and (dst / "config.toml").is_file():
            toml_txt = (dst / "config.toml").read_text(encoding="utf-8", errors="replace")
            for m in re.finditer(r'output_path\s*=\s*["\']([^"\']+)["\']', toml_txt):
                out_parent = Path(m.group(1)).expanduser().parent
                out_parent.mkdir(parents=True, exist_ok=True)

def deploy_wallpapers() -> str | None:
    src_walls = FIRST_PKG_DIR / "wallpapers"
    dst_walls = Path.home() / "Pictures/wallpapers"
    dst_walls.mkdir(parents=True, exist_ok=True)

    emit("progress", step="wallpapers", progress=0.78, message="Copying default wallpapers to ~/Pictures/wallpapers...")
    first_wallpaper: str | None = None
    if src_walls.is_dir():
        for f in sorted(src_walls.iterdir()):
            if f.is_file() and f.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}:
                target = dst_walls / f.name
                shutil.copy2(f, target)
                if first_wallpaper is None:
                    first_wallpaper = str(target)
    return first_wallpaper

def configure_app_themes(selected_app_ids: List[str], first_wallpaper: Optional[Path]) -> None:
    emit("progress", step="themes", progress=0.80, message="Configuring Vesktop, Spicetify & Matugen themes...")
    wanted = set(selected_app_ids)

    # Enable Material-Discord.theme.css in Vesktop settings.json.
    if "vesktop" in wanted or (CFG_HOME / "vesktop").exists():
        vesktop_settings = CFG_HOME / "vesktop/settings/settings.json"
        vesktop_settings.parent.mkdir(parents=True, exist_ok=True)
        data: Dict[str, Any] = {}
        if vesktop_settings.is_file():
            try:
                data = json.loads(vesktop_settings.read_text(encoding="utf-8"))
            except (json.JSONDecodeError, OSError):
                data = {}
        enabled = data.get("enabledThemes", [])
        if not isinstance(enabled, list):
            enabled = []
        if "Material-Discord.theme.css" not in enabled:
            enabled.append("Material-Discord.theme.css")
        data["enabledThemes"] = enabled
        vesktop_settings.write_text(json.dumps(data, indent=2), encoding="utf-8")

    # Deploy Sleek user.css and configure/apply Spicetify's matugen scheme.
    if ("spotify" in wanted or shutil.which("spicetify")) and shutil.which("spicetify"):
        sleek_dst = CFG_HOME / "spicetify/Themes/Sleek"
        sleek_dst.mkdir(parents=True, exist_ok=True)
        sleek_src = REPO_DIR / "dots/matugen/spicetify-sleek"
        if sleek_src.is_dir():
            shutil.copytree(sleek_src, sleek_dst, dirs_exist_ok=True)

        opt_spotify = Path("/opt/spotify")
        if opt_spotify.is_dir():
            subprocess.run(["sudo", "chmod", "-R", "a+wr", "/opt/spotify"], capture_output=True)
        subprocess.run(["spicetify", "config", "current_theme", "Sleek", "color_scheme", "matugen"], capture_output=True)
        subprocess.run(["spicetify", "config", "inject_css", "1", "replace_colors", "1"], capture_output=True)
        subprocess.run(["spicetify", "backup", "apply"], capture_output=True)

    # Generate all configured theme files before the first reboot.
    if first_wallpaper and first_wallpaper.is_file() and shutil.which("matugen"):
        subprocess.run(["matugen", "image", str(first_wallpaper)], capture_output=True)

def deploy_hyprland(setup_mode: str, selected_hypr_modules: List[str], locales: List[str]) -> Dict[str, Any]:
    sys.path.insert(0, str(SCRIPT_DIR))
    from hypr_engine import apply_hypr_config

    emit("progress", step="hyprland", progress=0.86, message="Configuring Hyprland Lua modules...")
    target_hypr = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "hypr"
    template_hypr = REPO_DIR / "dots/hypr"
    hypr_mode = "full" if setup_mode == "full" else "partial"
    return apply_hypr_config(
        target_hypr_dir=target_hypr,
        template_hypr_dir=template_hypr,
        mode=hypr_mode,
        selected_modules=selected_hypr_modules,
        locales=locales,
        dry_run=False,
    )

def seed_shell_json_and_stage2(locales: List[str], default_wallpaper: str | None) -> None:
    emit("progress", step="finalize", progress=0.94, message="Generating shell.json and enabling Stage 2 OOBE...")

    # Ensure en_US.UTF-8 is always first and deduplicated
    ordered_locales = ["en_US.UTF-8"]
    for loc in locales:
        if loc and loc not in ordered_locales:
            ordered_locales.append(loc)

    cfg_dir = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "quickshell"
    cfg_dir.mkdir(parents=True, exist_ok=True)
    shell_json_path = cfg_dir / "shell.json"

    existing: Dict[str, Any] = {}
    if shell_json_path.is_file():
        try:
            existing = json.loads(shell_json_path.read_text(encoding="utf-8"))
        except Exception:
            existing = {}

    existing["preferredLanguagesJson"] = json.dumps(ordered_locales)
    if default_wallpaper and "wallpaper" not in existing:
        existing["wallpaper"] = default_wallpaper

    shell_json_path.write_text(json.dumps(existing, indent=2, ensure_ascii=False), encoding="utf-8")

    # Write Stage 2 hand-off state checked by quickshell/shell.qml
    state_dir = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "eclipse_installer"
    state_dir.mkdir(parents=True, exist_ok=True)
    state_path = state_dir / "state.json"
    installed_commit = subprocess.run(
        ["git", "-C", str(REPO_DIR), "rev-parse", "HEAD"],
        capture_output=True,
        text=True,
        check=True,
    ).stdout.strip()
    state_payload = {
        "stage": "stage2",
        "installedAt": __import__("datetime").datetime.now().isoformat(timespec="seconds"),
        "installedCommit": installed_commit,
    }
    state_path.write_text(json.dumps(state_payload, indent=2), encoding="utf-8")

def run_install(selection: Dict[str, Any], skip_packages: bool = False) -> None:
    manifest_path = SCRIPT_DIR / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))

    emit("progress", step="init", progress=0.05, message="Starting Eclipse Shell installation...")

    if not skip_packages:
        install_packages(
            manifest=manifest,
            selected_pkg_ids=selection.get("packages", []),
            selected_app_ids=selection.get("apps", []),
        )
        enable_services()

    deploy_quickshell()
    deploy_dotfiles(manifest=manifest, selected_dotfile_ids=selection.get("dotfiles", []))
    first_wall = deploy_wallpapers()
    configure_app_themes(
        selected_app_ids=selection.get("apps", []),
        first_wallpaper=Path(first_wall) if first_wall else None,
    )
    hypr_summary = deploy_hyprland(
        setup_mode=selection.get("setupMode", "full"),
        selected_hypr_modules=selection.get("hyprModules", []),
        locales=selection.get("locales", ["en_US.UTF-8"]),
    )
    seed_shell_json_and_stage2(
        locales=selection.get("locales", ["en_US.UTF-8"]),
        default_wallpaper=first_wall,
    )

    emit(
        "done",
        progress=1.0,
        message="Installation complete! Ready to reboot into Stage 2.",
        hyprSummary=hypr_summary,
    )

def main() -> None:
    parser = argparse.ArgumentParser(description="Eclipse Shell Stage 1 Installer Backend")
    sub = parser.add_subparsers(dest="cmd", required=True)

    sub.add_parser("manifest", help="Print manifest.json for QML UI")
    sub.add_parser("installed", help="List installed pacman/AUR package names")

    p_apply = sub.add_parser("apply", help="Apply installation from JSON payload")
    p_apply.add_argument("--payload", required=True, help="Path to JSON selection file or inline JSON")
    p_apply.add_argument("--skip-packages", action="store_true", help="Dry/sandbox test without pacman/AUR")

    args = parser.parse_args()
    if args.cmd == "installed":
        p_inst = subprocess.run(["pacman", "-Qq"], capture_output=True, text=True)
        inst_pkgs = p_inst.stdout.splitlines() if p_inst.returncode == 0 else []
        p_upd = subprocess.run(["pacman", "-Quq"], capture_output=True, text=True)
        upd_pkgs = p_upd.stdout.splitlines() if p_upd.returncode == 0 else []
        print(json.dumps({"installed": inst_pkgs, "updates": upd_pkgs}))
        return

    if args.cmd == "manifest":
        manifest_path = SCRIPT_DIR / "manifest.json"
        print(manifest_path.read_text(encoding="utf-8"))
        return

    if args.cmd == "apply":
        raw = args.payload.strip()
        if raw.startswith("{"):
            selection = json.loads(raw)
        else:
            selection = json.loads(Path(raw).expanduser().read_text(encoding="utf-8"))
        try:
            run_install(selection, skip_packages=args.skip_packages)
        except Exception as exc:
            emit("error", message=str(exc))
            sys.exit(1)
        finally:
            askpass_path = os.environ.pop("SUDO_ASKPASS", "")
            if askpass_path:
                try:
                    Path(askpass_path).unlink(missing_ok=True)
                except OSError:
                    pass

if __name__ == "__main__":
    main()
