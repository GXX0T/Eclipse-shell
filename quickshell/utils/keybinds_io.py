#!/usr/bin/env python3
import json
import os
import re
import sys

def resolve_lua_str(expr, vars_map):
    parts = [p.strip() for p in expr.split("..")]
    out = []
    for p in parts:
        if (p.startswith('"') and p.endswith('"')) or (p.startswith("'") and p.endswith("'")):
            out.append(p[1:-1])
        elif p in vars_map:
            out.append(vars_map[p])
        else:
            out.append(p)
    return "".join(out)

def parse_dsp(dsp_expr, vars_map):
    d = dsp_expr.strip()
    m = re.match(r"hl\.dsp\.exec_cmd\((.*)\)$", d)
    if m:
        return ("exec", resolve_lua_str(m.group(1), vars_map))
    if d.startswith("hl.dsp.window.close"):
        return ("killactive", "")
    if d.startswith("hl.dsp.window.float"):
        return ("togglefloating", "")
    if d.startswith("hl.dsp.window.pseudo"):
        return ("pseudo", "")
    if d.startswith("hl.dsp.window.drag"):
        return ("movewindow", "")
    if d.startswith("hl.dsp.window.resize"):
        return ("resizewindow", "")
    m = re.match(r'hl\.dsp\.window\.fullscreen\(\s*\{\s*mode\s*=\s*"([^"]+)"', d)
    if m:
        return ("fullscreen", m.group(1))
    m = re.match(r'hl\.dsp\.layout\(\s*"([^"]+)"', d)
    if m:
        return (m.group(1), "")
    m = re.match(r'hl\.dsp\.focus\(\s*\{\s*direction\s*=\s*"([^"]+)"', d)
    if m:
        return ("movefocus", m.group(1))
    m = re.match(r'hl\.dsp\.focus\(\s*\{\s*workspace\s*=\s*"?([^"\}]+)"?', d)
    if m:
        return ("workspace", m.group(1).strip())
    m = re.match(r'hl\.dsp\.window\.move\(\s*\{\s*workspace\s*=\s*"?([^"\}]+)"?', d)
    if m:
        return ("movetoworkspace", m.group(1).strip())
    m = re.match(r'hl\.dsp\.workspace\.toggle_special\(\s*"([^"]+)"', d)
    if m:
        return ("togglespecialworkspace", m.group(1))
    return ("lua", d)

def split_combo(combo_str):
    tokens = [t.strip() for t in combo_str.split("+") if t.strip()]
    if not tokens:
        return ("", "")
    if len(tokens) == 1:
        return ("", tokens[0])
    return (" ".join(tokens[:-1]), tokens[-1])

def parse_lua_file(filepath):
    if not os.path.exists(filepath):
        return []

    with open(filepath, "r", encoding="utf-8") as f:
        text = f.read()

    vars_map = {'os.getenv("HOME")': os.environ.get("HOME", "")}
    for vm in re.finditer(r'local\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*"([^"]*)"', text):
        vars_map[vm.group(1)] = vm.group(2)
    for vm in re.finditer(r'local\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*os\.getenv\("HOME"\)\s*\.\.\s*"([^"]*)"', text):
        vars_map[vm.group(1)] = os.environ.get("HOME", "") + vm.group(2)

    binds = []
    pending_comment = ""
    in_fallback_block = False

    for line in text.splitlines():
        s = line.strip()

        if 'if not pcall(require, "keybinds")' in s:
            in_fallback_block = True
            continue
        if in_fallback_block:
            if s == "end":
                in_fallback_block = False
            continue

        if s.startswith("--"):
            c = s.lstrip("-").strip()
            if (
                c
                and ":" not in c
                and "(" not in c
                and not c.startswith("Auto-generated")
                and not c.startswith("Example")
                and not c.startswith("Requires")
                and not c.startswith("See ")
                and not c.startswith("Switch workspaces")
                and not c.startswith("Move active window")
            ):
                pending_comment = c
            continue

        m = re.search(r"hl\.bind\((.*)\)\s*$", s)
        if m:
            inner = m.group(1)
            args, cur, depth, in_q, q_ch = [], "", 0, False, ""
            for ch in inner:
                if in_q:
                    cur += ch
                    if ch == q_ch:
                        in_q = False
                else:
                    if ch in ('"', "'"):
                        in_q, q_ch = True, ch
                        cur += ch
                    elif ch in ("(", "{"):
                        depth += 1
                        cur += ch
                    elif ch in (")", "}"):
                        depth -= 1
                        cur += ch
                    elif ch == "," and depth == 0:
                        args.append(cur.strip())
                        cur = ""
                    else:
                        cur += ch
            if cur.strip():
                args.append(cur.strip())

            if len(args) >= 2:
                raw_combo = resolve_lua_str(args[0], vars_map)
                disp, arg = parse_dsp(args[1], vars_map)
                opts = args[2] if len(args) >= 3 else ""

                if "key" in raw_combo or re.search(r"\bi\b", arg):
                    for idx in range(1, 11):
                        k_val = str(idx % 10)
                        c_expanded = re.sub(r"\bkey\b", k_val, raw_combo).strip()
                        mods, key = split_combo(c_expanded)
                        binds.append({
                            "mods": mods,
                            "key": key,
                            "dispatcher": disp,
                            "arg": str(idx),
                            "options": opts,
                            "description": ""
                        })
                else:
                    mods, key = split_combo(raw_combo)
                    binds.append({
                        "mods": mods,
                        "key": key,
                        "dispatcher": disp,
                        "arg": arg,
                        "options": opts,
                        "description": pending_comment
                    })
            pending_comment = ""
        elif s != "" and not s.startswith("for ") and s != "end" and not s.startswith("local key"):
            pending_comment = ""

    return binds

def read_binds(kb_path, hl_path):
    target = kb_path if os.path.exists(kb_path) else hl_path
    binds = parse_lua_file(target)
    print(json.dumps(binds))

def esc(s):
    return str(s).replace("\\", "\\\\").replace('"', '\\"')

def to_lua_dsp(disp, arg):
    d = disp.strip()
    a = arg.strip()
    if d == "exec":
        return f'hl.dsp.exec_cmd("{esc(a)}")'
    if d == "killactive":
        return "hl.dsp.window.close()"
    if d == "togglefloating":
        return 'hl.dsp.window.float({ action = "toggle" })'
    if d == "pseudo":
        return "hl.dsp.window.pseudo()"
    if d == "togglesplit":
        return 'hl.dsp.layout("togglesplit")'
    if d == "movewindow":
        return "hl.dsp.window.drag()"
    if d == "resizewindow":
        return "hl.dsp.window.resize()"
    if d == "fullscreen":
        mode = "maximized" if a == "maximized" else "fullscreen"
        return f'hl.dsp.window.fullscreen({{ mode = "{mode}", action = "toggle" }})'
    if d == "movefocus":
        return f'hl.dsp.focus({{ direction = "{esc(a)}" }})'
    if d == "workspace":
        val = a if a.isdigit() else f'"{esc(a)}"'
        return f"hl.dsp.focus({{ workspace = {val} }})"
    if d == "movetoworkspace":
        val = a if a.isdigit() else f'"{esc(a)}"'
        return f"hl.dsp.window.move({{ workspace = {val} }})"
    if d == "togglespecialworkspace":
        return f'hl.dsp.workspace.toggle_special("{esc(a or "magic")}")'
    if d == "lua":
        return a
    cmd = f"hyprctl dispatch {esc(d)} {esc(a)}".strip()
    return f'hl.dsp.exec_cmd("{cmd}")'

def write_binds(kb_path, payload_json):
    binds = json.loads(payload_json)
    os.makedirs(os.path.dirname(kb_path), exist_ok=True)
    lines = ["-- Auto-generated by Quickshell Keybind Settings", ""]
    for b in binds:
        desc = (b.get("description") or "").strip()
        if desc:
            lines.append("-- " + desc)
        mods_tokens = [m for m in b.get("mods", "").split() if m]
        key = b.get("key", "").strip()
        combo = " + ".join(mods_tokens + ([key] if key else []))
        dsp_call = to_lua_dsp(b.get("dispatcher", ""), b.get("arg", ""))
        opts = (b.get("options") or "").strip()
        if opts:
            lines.append(f'hl.bind("{esc(combo)}", {dsp_call}, {opts})')
        else:
            lines.append(f'hl.bind("{esc(combo)}", {dsp_call})')
        lines.append("")

    with open(kb_path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))

if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "read":
        read_binds(sys.argv[2], sys.argv[3])
    elif mode == "write":
        write_binds(sys.argv[2], sys.argv[3])
