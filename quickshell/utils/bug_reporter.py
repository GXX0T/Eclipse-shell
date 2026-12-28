#!/usr/bin/env python3
"""
Diagnostic Collector & GitHub Issue Submitter for Eclipse Shell.
1. Collects sanitized OS, Hyprland, Quickshell, GPU, and recent log snippets.
2. Creates a GitHub issue directly via `gh` CLI or `GITHUB_TOKEN` if available;
   otherwise copies the formatted Markdown report to the Wayland clipboard (`wl-copy`)
   and opens the pre-filled GitHub New Issue page in the user's browser.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Dict

REPO_OWNER = "GXX0T"
REPO_NAME = "Eclipse-shell"
REPO_SLUG = f"{REPO_OWNER}/{REPO_NAME}"

def sanitize_text(raw: str) -> str:
    # Remove null bytes and stray control characters (keep newline & tab)
    cleaned = raw.replace("\x00", "")
    cleaned = re.sub(r"[\x01-\x08\x0b\x0c\x0e-\x1f\x7f]", "", cleaned)

    home = str(Path.home())
    user = os.environ.get("USER", "")
    out = cleaned.replace(home, "~")
    if user and len(user) > 2:
        out = re.sub(rf"/home/{re.escape(user)}\b", "~", out)
    out = re.sub(r"gh[pousr]_[A-Za-z0-9_]{20,}", "[REDACTED_TOKEN]", out)
    return out

def read_eclipse_version() -> str:
    manifest = Path.home() / ".config/quickshell/config/EclipseManifest.qml"
    if not manifest.is_file():
        return "Unknown"
    txt = manifest.read_text(encoding="utf-8", errors="replace")
    rel = re.search(r'property\s+string\s+releaseNumber\s*:\s*"([^"]*)"', txt)
    code = re.search(r'property\s+string\s+codename\s*:\s*"([^"]*)"', txt)
    beta = re.search(r'property\s+bool\s+isBeta\s*:\s*(true|false)', txt)
    pb = re.search(r'property\s+string\s+publicBetaNumber\s*:\s*"([^"]*)"', txt)
    bdate = re.search(r'property\s+string\s+baseBuildDate\s*:\s*"([^"]*)"', txt)

    is_beta = bool(beta and beta.group(1) == "true")
    ver = rel.group(1) if rel else "?"
    if is_beta and pb:
        ver = f"{ver} {pb.group(1)}"
    if code:
        ver = f"{ver} ({code.group(1)})"

    if bdate:
        build_num = f"{bdate.group(1)}-{pb.group(1)}" if (is_beta and pb) else bdate.group(1)
        ver = f"{ver} · Build {build_num}"

    return ver

def collect_diagnostics() -> Dict[str, str]:
    os_name = "Arch Linux"
    os_rel = Path("/etc/os-release")
    if os_rel.is_file():
        for line in os_rel.read_text(errors="replace").splitlines():
            if line.startswith("PRETTY_NAME="):
                os_name = line.split("=", 1)[1].strip().strip('"')
                break

    kernel = os.uname().release
    eclipse_ver = read_eclipse_version()

    def run_short(cmd: list[str]) -> str:
        if not shutil.which(cmd[0]):
            return "not installed"
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
        first = (res.stdout.strip() or res.stderr.strip()).splitlines()
        return first[0] if first else "unknown"

    raw_hypr = run_short(["hyprctl", "version"])
    m_hypr = re.search(r"Hyprland\s+[\d.]+", raw_hypr)
    hypr_ver = m_hypr.group(0) if m_hypr else raw_hypr

    raw_qs = run_short(["quickshell", "--version"])
    m_qs = re.search(r"quickshell\s+[\d.]+", raw_qs, re.IGNORECASE)
    qs_ver = m_qs.group(0).capitalize() if m_qs else raw_qs

    raw_gpu = run_short(["sh", "-c", "lspci | grep -iE 'vga|3d|display' | head -n 1"])
    gpu_clean = re.sub(r"^[0-9a-fA-F:.]+\s+[^:]+:\s*", "", raw_gpu)
    gpu_clean = gpu_clean.replace("Advanced Micro Devices, Inc. [AMD/ATI]", "AMD").replace("NVIDIA Corporation", "NVIDIA").replace("Intel Corporation", "Intel")
    gpu_clean = re.sub(r"\s*\(rev [^)]+\)$", "", gpu_clean)
    m_bracket = re.search(r"\[([^\]]+)\]", gpu_clean)
    if m_bracket and any(brand in gpu_clean for brand in ("AMD", "NVIDIA")):
        prefix = "AMD" if "AMD" in gpu_clean else "NVIDIA"
        gpu_clean = f"{prefix} {m_bracket.group(1)}"

    # Grab last 35 lines from the latest Quickshell log if available
    log_excerpt = "No recent log found."
    qs_run_dir = Path(f"/run/user/{os.getuid()}/quickshell/by-id")
    if qs_run_dir.is_dir():
        logs = sorted(qs_run_dir.glob("*/log.qslog"), key=lambda p: p.stat().st_mtime, reverse=True)
        if logs:
            lines = logs[0].read_text(encoding="utf-8", errors="replace").splitlines()[-35:]
            log_excerpt = sanitize_text("\n".join(lines))

    system_block = (
        f"- **Eclipse Shell:** {eclipse_ver}\n"
        f"- **OS:** {os_name} ({kernel})\n"
        f"- **Hyprland:** {sanitize_text(hypr_ver)}\n"
        f"- **Quickshell:** {sanitize_text(qs_ver)}\n"
        f"- **GPU:** {sanitize_text(gpu_clean)}"
    )

    return {
        "systemBlock": system_block,
        "logExcerpt": log_excerpt,
    }

def build_markdown_body(description: str, diag: Dict[str, str], app: str = "Eclipse Shell (General / Desktop)") -> str:
    clean_desc = sanitize_text(description.strip())
    return (
        "### Bug Description\n"
        f"{clean_desc}\n\n"
        "### System & Environment Info\n"
        f"- **Affected App:** {sanitize_text(app)}\n"
        f"{diag['systemBlock']}\n\n"
        "<details>\n"
        "<summary>Recent Quickshell Logs (Sanitized)</summary>\n\n"
        "```text\n"
        f"{diag['logExcerpt']}\n"
        "```\n"
        "</details>\n"
    )

def try_create_github_issue(title: str, body: str) -> str | None:
    if shutil.which("gh"):
        auth_check = subprocess.run(["gh", "auth", "status"], capture_output=True)
        if auth_check.returncode == 0:
            res = subprocess.run(
                ["gh", "issue", "create", "--repo", REPO_SLUG, "--title", title, "--body-file", "-", "--label", "bug"],
                input=body,
                capture_output=True,
                text=True,
            )
            if res.returncode == 0 and res.stdout.strip().startswith("http"):
                return res.stdout.strip().splitlines()[-1]

    token = os.environ.get("GITHUB_TOKEN", "").strip()
    if token:
        api_url = f"https://github.com{REPO_SLUG}/issues"
        payload = json.dumps({"title": title, "body": body, "labels": ["bug"]}).encode("utf-8")
        req = urllib.request.Request(
            api_url,
            data=payload,
            headers={
                "Authorization": f"token {token}",
                "Accept": "application/vnd.github+json",
                "Content-Type": "application/json",
                "User-Agent": "Eclipse-Shell-BugReporter",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=12) as resp:
                data = json.loads(resp.read().decode("utf-8"))
                if data.get("html_url"):
                    return str(data["html_url"])
        except Exception:
            pass

    return None

def copy_to_clipboard(text: str) -> bool:
    if shutil.which("wl-copy"):
        p = subprocess.run(["wl-copy"], input=text, text=True)
        return p.returncode == 0
    return False

def main() -> None:
    try:
        parser = argparse.ArgumentParser(description="Eclipse Shell Bug Reporter")
        sub = parser.add_subparsers(dest="cmd", required=True)

        sub.add_parser("preview", help="Return sanitized diagnostics JSON for preview")
        sub.add_parser("status", help="Check if automatic GitHub issue creation is available")

        p_sub = sub.add_parser("submit", help="Submit bug report to GitHub or copy + open browser")
        p_sub.add_argument("--title", required=True)
        p_sub.add_argument("--description", required=True)
        p_sub.add_argument("--mode", choices=["auto", "manual"], default="auto")
        p_sub.add_argument("--app", default="Eclipse Shell (General / Desktop)")

        args = parser.parse_args()
        diag = collect_diagnostics()

        if args.cmd == "preview":
            print(json.dumps({"ok": True, **diag}, ensure_ascii=False))
            return

        if args.cmd == "status":
            has_gh = bool(shutil.which("gh") and subprocess.run(["gh", "auth", "status"], capture_output=True).returncode == 0)
            has_tok = bool(os.environ.get("GITHUB_TOKEN", "").strip())
            print(json.dumps({"ok": True, "autoAvailable": has_gh or has_tok, **diag}, ensure_ascii=False))
            return

        if args.cmd == "submit":
            title = args.title.strip()
            full_body = build_markdown_body(args.description, diag, args.app)
            issue_url = try_create_github_issue(title, full_body) if args.mode == "auto" else None

            if issue_url:
                print(json.dumps({
                    "ok": True,
                    "mode": "created",
                    "issueUrl": issue_url,
                    "message": "Public GitHub issue created automatically!",
                }, ensure_ascii=False))
                return

            copied = copy_to_clipboard(full_body)
            encoded_title = urllib.parse.quote(title)
            new_issue_url = "https://github.com/" + REPO_SLUG + f"/issues/new?title={encoded_title}&labels=bug"

            print(json.dumps({
                "ok": True,
                "mode": "clipboard_browser",
                "issueUrl": new_issue_url,
                "copied": copied,
                "message": "Report & diagnostics copied to clipboard! Paste (Ctrl+V) in the opened GitHub tab to review and post.",
            }, ensure_ascii=False))
    except Exception as exc:
        print(json.dumps({"ok": False, "message": str(exc)}, ensure_ascii=False))

if __name__ == "__main__":
    main()
