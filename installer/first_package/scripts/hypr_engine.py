#!/usr/bin/env python3
"""
Hyprland Lua Configuration Engine for Eclipse Shell Installer.
Handles recursive unioning, monitor/hardware preservation, modular splitting,
side-by-side staged previews, and selective replacement with bottom-of-file custom fallback.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

MODULES = [
    "monitors",
    "env",
    "autostart",
    "look",
    "animations",
    "input",
    "keybinds",
    "rules",
]

LOCALE_TO_KB_LAYOUT = {
    "en_US.UTF-8": "us",
    "ru_RU.UTF-8": "ru",
    "de_DE.UTF-8": "de",
    "es_ES.UTF-8": "es",
    "ja_JP.UTF-8": "jp",
}


def locales_to_kb_layout(locales: Optional[List[str]]) -> str:
    layouts: List[str] = ["us"]
    for loc in (locales or []):
        code = LOCALE_TO_KB_LAYOUT.get(loc)
        if not code and "_" in loc:
            code = loc.split("_", 1)[0].lower()
        if code and code not in layouts:
            layouts.append(code)
    return ",".join(layouts)


def inject_kb_layout(input_lua: str, locales: Optional[List[str]]) -> str:
    kb_str = locales_to_kb_layout(locales)
    has_multi = "," in kb_str
    updated = re.sub(
        r'(kb_layout\s*=\s*)"[^"]*"',
        rf'\1"{kb_str}"',
        input_lua,
    )
    if not has_multi:
        updated = re.sub(
            r'(kb_options\s*=\s*)"[^"]*"',
            r'\1""',
            updated,
        )
    return updated


@dataclass
class Statement:
    text: str
    category: str
    is_essential: bool = False


@dataclass
class UnifiedConfig:
    source_files: List[str] = field(default_factory=list)
    statements: List[Statement] = field(default_factory=list)
    has_legacy_conf: bool = False


def strip_lua_comments(line: str) -> str:
    in_single = False
    in_double = False
    i = 0
    while i < len(line):
        ch = line[i]
        if ch == "\\" and (in_single or in_double):
            i += 2
            continue
        if ch == "'" and not in_double:
            in_single = not in_single
        elif ch == '"' and not in_single:
            in_double = not in_double
        elif ch == "-" and not in_single and not in_double:
            if i + 1 < len(line) and line[i + 1] == "-":
                return line[:i]
        i += 1
    return line


def split_top_level_statements(lua_code: str) -> List[str]:
    statements: List[str] = []
    buf: List[str] = []
    depth = 0
    in_single = False
    in_double = False
    in_long_str = False

    for line in lua_code.splitlines(keepends=True):
        trimmed = line.strip()
        if depth == 0 and not buf and (not trimmed or trimmed.startswith("--")):
            continue

        buf.append(line)
        i = 0
        n = len(line)
        while i < n:
            ch = line[i]
            nxt = line[i + 1] if i + 1 < n else ""

            if in_long_str:
                if ch == "]" and nxt == "]":
                    in_long_str = False
                    i += 2
                    continue
                i += 1
                continue

            if in_single:
                if ch == "\\":
                    i += 2
                    continue
                if ch == "'":
                    in_single = False
                i += 1
                continue

            if in_double:
                if ch == "\\":
                    i += 2
                    continue
                if ch == '"':
                    in_double = False
                i += 1
                continue

            if ch == "-" and nxt == "-":
                break

            if ch == "[" and nxt == "[":
                in_long_str = True
                i += 2
                continue
            if ch == "'":
                in_single = True
            elif ch == '"':
                in_double = True
            elif ch in "({[":
                depth += 1
            elif ch in ")}]":
                depth = max(0, depth - 1)

            i += 1

        if depth <= 0 and buf:
            stmt = "".join(buf).strip()
            if stmt:
                statements.append(stmt)
            buf = []
            depth = 0

    if buf:
        stmt = "".join(buf).strip()
        if stmt:
            statements.append(stmt)

    return statements


def classify_statement(stmt: str) -> Tuple[str, bool]:
    clean = "\n".join(strip_lua_comments(l) for l in stmt.splitlines()).strip()
    if not clean:
        return "custom", False

    if re.search(r"\bhl\.monitor\s*\(", clean):
        return "monitors", True

    if re.search(r"\bhl\.env\s*\(", clean):
        is_hw = any(k in clean for k in ("AQ_", "WLR_", "LIBVA_", "GBM_", "NVIDIA", "XCURSOR", "HYPRCURSOR"))
        return "env", is_hw

    if re.search(r"\bhl\.on\s*\(\s*['\"]hyprland\.start['\"]", clean):
        return "autostart", False

    if re.search(r"\bhl\.(curve|animation)\s*\(", clean):
        return "animations", False

    if re.search(r"\b(hl\.define_submap|hl\.bind\w*)\s*\(", clean) or re.match(
        r"^local\s+mainMod\b", clean
    ):
        return "keybinds", False

    if re.search(r"\bhl\.(window_rule|layer_rule|workspace_rule)\s*\(", clean):
        return "rules", False

    if re.search(r"\bhl\.gesture\s*\(", clean):
        return "input", False
    if re.search(r"\bhl\.device\s*\(", clean):
        return "input", True

    if re.search(r"\bhl\.config\s*\(", clean):
        has_input = bool(re.search(r"\binput\s*=", clean))
        has_anim = bool(re.search(r"\banimations\s*=", clean))
        has_look = bool(re.search(r"\b(general|decoration|dwindle|master|scrolling|misc|layers)\s*=", clean))

        if has_input and not has_look:
            return "input", False
        if has_anim and not has_look and not has_input:
            return "animations", False
        if has_look:
            return "look", False

    return "custom", False


def resolve_lua_require(mod_name: str, base_dir: Path) -> Optional[Path]:
    rel = mod_name.replace(".", "/")
    for cand in (base_dir / f"{rel}.lua", base_dir / rel / "init.lua"):
        if cand.is_file():
            return cand.resolve()
    return None


def convert_legacy_conf_to_lua(conf_path: Path) -> List[Statement]:
    stmts: List[Statement] = []
    if not conf_path.is_file():
        return stmts

    for raw in conf_path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        if line.startswith("monitor"):
            val = line.split("=", 1)[1].strip()
            parts = [p.strip() for p in val.split(",")]
            if len(parts) >= 4:
                lua = (
                    f'hl.monitor({{\n'
                    f'    output   = "{parts[0]}",\n'
                    f'    mode     = "{parts[1]}",\n'
                    f'    position = "{parts[2]}",\n'
                    f'    scale    = "{parts[3]}",\n'
                    f'}})'
                )
                stmts.append(Statement(text=lua, category="monitors", is_essential=True))
        elif line.startswith("env"):
            val = line.split("=", 1)[1].strip()
            parts = [p.strip() for p in val.split(",", 1)]
            if len(parts) == 2:
                lua = f'hl.env("{parts[0]}", "{parts[1]}")'
                stmts.append(Statement(text=lua, category="env", is_essential=True))
    return stmts


def scan_and_union_config(hypr_dir: Path) -> UnifiedConfig:
    result = UnifiedConfig()
    visited: Set[Path] = set()
    main_lua = hypr_dir / "hyprland.lua"
    main_conf = hypr_dir / "hyprland.conf"

    def walk_lua(file_path: Path) -> None:
        resolved = file_path.resolve()
        if resolved in visited or not resolved.is_file():
            return
        visited.add(resolved)
        result.source_files.append(str(resolved))

        content = resolved.read_text(encoding="utf-8", errors="replace")
        for stmt in split_top_level_statements(content):
            req_matches = re.findall(r"""\brequire\s*\(?\s*['"]([^'"]+)['"]\s*\)?""", stmt)
            if req_matches:
                for mod in req_matches:
                    target = resolve_lua_require(mod, hypr_dir)
                    if target:
                        walk_lua(target)
                continue

            dofile_matches = re.findall(r"""\bdofile\s*\(\s*['"]([^'"]+)['"]\s*\)""", stmt)
            if dofile_matches:
                for rel in dofile_matches:
                    target = Path(rel).expanduser()
                    if not target.is_absolute():
                        target = hypr_dir / target
                    if target.is_file():
                        walk_lua(target)
                continue

            cat, essential = classify_statement(stmt)
            result.statements.append(Statement(text=stmt, category=cat, is_essential=essential))

    if main_lua.is_file():
        walk_lua(main_lua)
        for mod in MODULES:
            mod_file = hypr_dir / f"{mod}.lua"
            if mod_file.is_file() and mod_file.resolve() not in visited:
                walk_lua(mod_file)
    elif main_conf.is_file():
        result.has_legacy_conf = True
        result.source_files.append(str(main_conf.resolve()))
        result.statements.extend(convert_legacy_conf_to_lua(main_conf))
        mon_conf = hypr_dir / "monitors.conf"
        if mon_conf.is_file():
            result.source_files.append(str(mon_conf.resolve()))
            result.statements.extend(convert_legacy_conf_to_lua(mon_conf))

    return result


def render_main_hyprland_lua(extra_bottom_statements: Optional[List[str]] = None) -> str:
    lines = [
        "-- Eclipse Shell — Hyprland Master Lua Configuration",
        "-- Managed by Eclipse Installer; custom rules belong at the bottom.",
        "",
        'require("monitors")',
        'require("env")',
        'require("autostart")',
        'require("look")',
        'require("animations")',
        'require("input")',
        'require("keybinds")',
        'require("rules")',
        "",
    ]
    if extra_bottom_statements:
        lines.extend(
            [
                "----------------------------------------",
                "---- PRESERVED USER CUSTOM SETTINGS ----",
                "----------------------------------------",
                "",
            ]
        )
        for stmt in extra_bottom_statements:
            lines.append(stmt)
            lines.append("")
    return "\n".join(lines)


def apply_hypr_config(
    target_hypr_dir: Path,
    template_hypr_dir: Path,
    mode: str,
    selected_modules: List[str],
    locales: Optional[List[str]] = None,
    dry_run: bool = False,
) -> Dict[str, object]:
    unified = scan_and_union_config(target_hypr_dir)
    selected_set = {m for m in selected_modules if m in MODULES}
    if mode == "full" or selected_set == set(MODULES):
        effective_mode = "full"
        selected_set = set(MODULES)
    else:
        effective_mode = "partial"

    user_by_cat: Dict[str, List[Statement]] = {m: [] for m in MODULES}
    user_custom: List[Statement] = []
    for st in unified.statements:
        if st.category in user_by_cat:
            user_by_cat[st.category].append(st)
        else:
            user_custom.append(st)

    output_files: Dict[str, str] = {}
    if effective_mode == "full":
        for mod in MODULES:
            tpl_file = template_hypr_dir / f"{mod}.lua"
            base_text = (
                tpl_file.read_text(encoding="utf-8")
                if tpl_file.is_file()
                else f"-- {mod}.lua\n"
            )
            if mod == "input":
                base_text = inject_kb_layout(base_text, locales)
            if mod == "monitors" and user_by_cat["monitors"]:
                preserved_monitors = "\n\n".join(
                    s.text for s in user_by_cat["monitors"]
                )
                base_text = f"-- Preserved user monitor setup\n{preserved_monitors}\n"
            elif mod == "env":
                essential_envs = [
                    s.text
                    for s in user_by_cat["env"]
                    if s.is_essential and s.text.strip() not in base_text
                ]
                if essential_envs:
                    base_text = (
                        base_text.rstrip()
                        + "\n\n-- Preserved hardware/session environment\n"
                        + "\n".join(essential_envs)
                        + "\n"
                    )
            elif mod == "input":
                essential_devices = [
                    s.text
                    for s in user_by_cat["input"]
                    if s.is_essential and s.text.strip() not in base_text
                ]
                if essential_devices:
                    base_text = (
                        base_text.rstrip()
                        + "\n\n-- Preserved device calibration\n"
                        + "\n\n".join(essential_devices)
                        + "\n"
                    )
            output_files[f"{mod}.lua"] = base_text
        output_files["hyprland.lua"] = render_main_hyprland_lua()
    else:
        for mod in MODULES:
            if mod in selected_set:
                tpl_file = template_hypr_dir / f"{mod}.lua"
                base_text = (
                    tpl_file.read_text(encoding="utf-8")
                    if tpl_file.is_file()
                    else f"-- {mod}.lua\n"
                )
                if mod == "input":
                    base_text = inject_kb_layout(base_text, locales)
                if mod == "monitors" and user_by_cat["monitors"]:
                    preserved = "\n\n".join(
                        s.text for s in user_by_cat["monitors"]
                    )
                    base_text = f"-- Preserved user monitor setup\n{preserved}\n"
                output_files[f"{mod}.lua"] = base_text
            elif user_by_cat[mod]:
                body = "\n\n".join(s.text for s in user_by_cat[mod])
                output_files[f"{mod}.lua"] = (
                    f"-- Split from existing user configuration ({mod})\n\n"
                    f"{body}\n"
                )
            else:
                output_files[f"{mod}.lua"] = f"-- {mod}.lua (no user rules found)\n"

        custom_texts = [s.text for s in user_custom]
        output_files["hyprland.lua"] = render_main_hyprland_lua(
            extra_bottom_statements=custom_texts
        )

    if not dry_run:
        target_hypr_dir.mkdir(parents=True, exist_ok=True)
        tpl_scripts = template_hypr_dir / "scripts"
        if tpl_scripts.is_dir():
            dst_scripts = target_hypr_dir / "scripts"
            shutil.copytree(tpl_scripts, dst_scripts, dirs_exist_ok=True)
        for filename, content in output_files.items():
            (target_hypr_dir / filename).write_text(content, encoding="utf-8")

    return {
        "ok": True,
        "effectiveMode": effective_mode,
        "selectedModules": sorted(selected_set),
        "scannedFiles": unified.source_files,
        "preservedMonitorsCount": len(user_by_cat["monitors"]),
        "customBottomStatementsCount": len(user_custom),
        "generatedFiles": output_files if dry_run else sorted(output_files.keys()),
    }


def stage_side_by_side_preview(
target_hypr_dir: Path,
template_hypr_dir: Path,
mode: str,
selected_modules: List[str],
locales: Optional[List[str]] = None,
stage_dir: Path = Path("/tmp/eclipse-hypr-preview"),
) -> Dict[str, object]:
    if stage_dir.exists():
        shutil.rmtree(stage_dir)
    cur_dir = stage_dir / "current"
    rep_dir = stage_dir / "replacement"
    cur_dir.mkdir(parents=True, exist_ok=True)
    rep_dir.mkdir(parents=True, exist_ok=True)
    unified = scan_and_union_config(target_hypr_dir)
    user_by_cat: Dict[str, List[Statement]] = {m: [] for m in MODULES}
    user_custom: List[Statement] = []
    for st in unified.statements:
        if st.category in user_by_cat:
            user_by_cat[st.category].append(st)
        else:
            user_custom.append(st)

    current_map: Dict[str, str] = {}
    main_lua = target_hypr_dir / "hyprland.lua"
    main_conf = target_hypr_dir / "hyprland.conf"
    if main_lua.is_file():
        current_map["hyprland.lua"] = main_lua.read_text(
            encoding="utf-8", errors="replace"
        ).strip()
    elif main_conf.is_file():
        current_map["hyprland.lua"] = main_conf.read_text(
            encoding="utf-8", errors="replace"
        ).strip()
    else:
        current_map["hyprland.lua"] = "-- No existing hyprland.lua found"

    for mod in MODULES:
        if user_by_cat[mod]:
            txt = "\n\n".join(s.text for s in user_by_cat[mod])
        else:
            txt = f"-- No existing {mod} rules found in current config"
        current_map[f"{mod}.lua"] = txt
        (cur_dir / f"{mod}.lua").write_text(txt + "\n", encoding="utf-8")

    if user_custom:
        custom_txt = "\n\n".join(s.text for s in user_custom)
        current_map["custom"] = custom_txt
        (cur_dir / "custom.lua").write_text(custom_txt + "\n", encoding="utf-8")

    rep_res = apply_hypr_config(
        target_hypr_dir=target_hypr_dir,
        template_hypr_dir=template_hypr_dir,
        mode=mode,
        selected_modules=selected_modules,
        locales=locales,
        dry_run=True,
    )
    replacement_map: Dict[str, str] = rep_res.get("generatedFiles", {})  # type: ignore
    for fname, content in replacement_map.items():
        (rep_dir / fname).write_text(content, encoding="utf-8")
    return {
        "ok": True,
        "stageDir": str(stage_dir),
        "scannedFiles": unified.source_files,
        "currentModules": current_map,
        "replacementModules": replacement_map,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Eclipse Hyprland Lua Config Engine")
    parser.add_argument(
        "--target",
        default=str(Path.home() / ".config/hypr"),
        help="Target ~/.config/hypr directory",
    )
    parser.add_argument("--template", required=True, help="Repo dots/hypr template directory")
    parser.add_argument("--mode", choices=["full", "partial"], default="full")
    parser.add_argument(
        "--modules",
        default=",".join(MODULES),
        help="Comma-separated modules for partial mode",
    )
    parser.add_argument(
        "--locales",
        default="en_US.UTF-8",
        help="Comma-separated locales for kb_layout",
    )
    parser.add_argument(
        "--preview",
        action="store_true",
        help="Return generated files as JSON without writing",
    )
    parser.add_argument(
        "--stage-preview",
        action="store_true",
        help="Split current config to /tmp and return side-by-side JSON",
    )
    args = parser.parse_args()
    selected = [m.strip() for m in args.modules.split(",") if m.strip()]
    locales_list = [loc.strip() for loc in args.locales.split(",") if loc.strip()]
    if args.stage_preview:
        result = stage_side_by_side_preview(
            target_hypr_dir=Path(args.target).expanduser(),
            template_hypr_dir=Path(args.template).expanduser(),
            mode=args.mode,
            selected_modules=selected,
            locales=locales_list,
        )
        print(json.dumps(result, indent=2))
        return

    result = apply_hypr_config(
        target_hypr_dir=Path(args.target).expanduser(),
        template_hypr_dir=Path(args.template).expanduser(),
        mode=args.mode,
        selected_modules=selected,
        locales=locales_list,
        dry_run=args.preview,
    )
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
