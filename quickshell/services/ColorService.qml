// services/ColorService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    readonly property string thumbPath: "/tmp/quickshell_matugen_thumb.jpg"
    readonly property string colorsJsonPath: Quickshell.shellDir + "/colors.json"
    property string lastSourcePath: ""

    property string colorSourceMode: Config.colors.colorSourceMode ?? "wallpaper"
    property string paletteStyle: Config.colors.paletteStyle ?? "bright"
    property string basicColorHex: Config.colors.basicColorHex ?? ""
    property string colorContrast: Config.colors.colorContrast ?? "default"

    readonly property var styleConfigs: ( {
        "neutral": {
            scheme: "scheme-neutral",
            contrast: 0.0,
            accentChroma: 1.0,
            accentMinChroma: 0.0,
            surfaceChroma: 1.0,
            surfaceMinChroma: 0.0,
            contrastBoost: 0.0
        },
        "soft": {
            scheme: "scheme-tonal-spot",
            contrast: 0.0,
            accentChroma: 0.92,
            accentMinChroma: 0.0,
            surfaceChroma: 1.15,
            surfaceMinChroma: 0.05,
            contrastBoost: 0.0
        },
        "bright": {
            scheme: "scheme-tonal-spot",
            contrast: 0.0,
            accentChroma: 1.55,
            accentMinChroma: 0.2,
            surfaceChroma: 4.2,
            surfaceMinChroma: 0.08,
            contrastBoost: 0.0
        },
        "bold": {
            scheme: "scheme-rainbow",
            contrast: 0.40,
            accentChroma: 1.35,
            accentMinChroma: 0.12,
            surfaceChroma: 0.4,
            surfaceMinChroma: 0.0,
            contrastBoost: 0.02
        }
    })

    readonly property var activeStyleConfig: styleConfigs[paletteStyle] ?? styleConfigs["bright"]
    readonly property string resolvedSchemeType: activeStyleConfig.scheme

    readonly property real resolvedContrast: {
        if (colorContrast === "medium") return 0.5;
        if (colorContrast === "high") return 1.0;
        return activeStyleConfig.contrast ?? 0.0;
    }

    signal paletteUpdated()

    Connections {
        target: DisplayService
        function onDarkThemeChanged() {
            regenerate(lastSourcePath || WallpaperService.currentWallpaper);
        }
    }

    Process {
        id: matugenProc
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.paletteUpdated();
            }
        }
    }

    Timer {
        id: regenTimer
        interval: 180
        onTriggered: root.regenerate(root.lastSourcePath || WallpaperService.currentWallpaper)
    }

    onColorSourceModeChanged: {
        if (Config.colors.colorSourceMode !== colorSourceMode) {
            Config.colors.colorSourceMode = colorSourceMode;
            Config.save();
        }
    }

    onPaletteStyleChanged: {
        if (Config.colors.paletteStyle !== paletteStyle) {
            Config.colors.paletteStyle = paletteStyle;
            Config.save();
        }
    }

    onBasicColorHexChanged: {
        if (Config.colors.basicColorHex !== basicColorHex) {
            Config.colors.basicColorHex = basicColorHex;
            Config.save();
        }
    }

    onColorContrastChanged: {
        if (Config.colors.colorContrast !== colorContrast) {
            Config.colors.colorContrast = colorContrast;
            Config.save();
        }
        regenTimer.restart();
    }

    function isVideo(path) {
        if (!path) return false;
        const lower = path.toLowerCase();
        return lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv") || lower.endsWith(".mov");
    }

    function setPaletteStyle(styleId) {
        colorSourceMode = "wallpaper";
        paletteStyle = styleId;
        basicColorHex = "";
        regenerate(lastSourcePath || WallpaperService.currentWallpaper);
    }

    function setBasicColor(hex) {
        if (!hex) return;
        colorSourceMode = "basic";
        basicColorHex = hex;
        regenerate(lastSourcePath || WallpaperService.currentWallpaper);
    }

    readonly property string postProcessCmd:
    "if [ -f \"$COLORS_JSON\" ]; then " +
    "  python3 -c 'import json, math, os, re, sys\n" +
    "p, a_cm, a_min, s_cm, s_min, c_boost, is_dark = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5]), float(sys.argv[6]), (sys.argv[7] == \"dark\")\n" +
    "data = json.load(open(p))\n" +
    "def srgb_to_lin(c): return c/12.92 if c <= 0.04045 else ((c+0.055)/1.055)**2.4\n" +
    "def lin_to_srgb(c): return max(0.0, min(1.0, 12.92*c if c <= 0.0031308 else 1.055*(c**(1.0/2.4))-0.055))\n" +
    "def rgb_to_oklch(hx):\n" +
    "  h = hx.lstrip(\"#\")\n" +
    "  r,g,b = [srgb_to_lin(int(h[i:i+2],16)/255.0) for i in (0,2,4)]\n" +
    "  l = 0.4122214708*r + 0.5363325363*g + 0.0514459929*b\n" +
    "  m = 0.2119034982*r + 0.6806995451*g + 0.1073969566*b\n" +
    "  s = 0.0883024619*r + 0.2817188376*g + 0.6299787005*b\n" +
    "  l_, m_, s_ = math.copysign(abs(l)**(1/3), l), math.copysign(abs(m)**(1/3), m), math.copysign(abs(s)**(1/3), s)\n" +
    "  L = 0.2104542553*l_ + 0.7936177850*m_ - 0.0040720468*s_\n" +
    "  a = 1.9779984951*l_ - 2.4285922050*m_ + 0.4505937099*s_\n" +
    "  b2 = 0.0259040371*l_ + 0.7827717662*m_ - 0.8086757660*s_\n" +
    "  return L, math.hypot(a, b2), math.atan2(b2, a)\n" +
    "def oklch_to_rgb(L, C, H):\n" +
    "  a, b2 = C*math.cos(H), C*math.sin(H)\n" +
    "  l_ = L + 0.3963377774*a + 0.2158037573*b2\n" +
    "  m_ = L - 0.1055613458*a - 0.0638541728*b2\n" +
    "  s_ = L - 0.0894841775*a - 1.2914855480*b2\n" +
    "  l, m, s = l_**3, m_**3, s_**3\n" +
    "  r = +4.0767416621*l - 3.3077115913*m + 0.2309699292*s\n" +
    "  g = -1.2684380046*l + 2.6097574011*m - 0.3413193965*s\n" +
    "  b = -0.0041960863*l - 0.7034186147*m + 1.7076147010*s\n" +
    "  return f\"#{int(round(lin_to_srgb(r)*255)):02x}{int(round(lin_to_srgb(g)*255)):02x}{int(round(lin_to_srgb(b)*255)):02x}\"\n" +
    "accents = {\"primary\", \"primaryContainer\", \"secondary\", \"secondaryContainer\", \"tertiary\", \"tertiaryContainer\"}\n" +
    "deep_bg = {\"background\", \"surface\", \"surfaceContainerLowest\", \"surfaceContainerLow\"}\n" +
    "elev_surf = {\"surfaceVariant\", \"surfaceContainer\", \"surfaceContainerHigh\", \"surfaceContainerHighest\"}\n" +
    "hex_map = {}\n" +
    "for k, v in data.items():\n" +
    "  if not (isinstance(v, str) and v.startswith(\"#\") and len(v) == 7): continue\n" +
    "  L, C, H = rgb_to_oklch(v)\n" +
    "  nv = v\n" +
    "  if k in accents and (a_cm != 1.0 or a_min > 0.0):\n" +
    "    nC = min(0.32, max(a_min, C * a_cm)) if C > 0.004 else C\n" +
    "    nv = oklch_to_rgb(L, nC, H)\n" +
    "  elif k in deep_bg and (s_cm != 1.0 or s_min > 0.0 or c_boost > 0.0):\n" +
    "    nL = max(0.08, L - c_boost * 0.6) if is_dark else min(0.99, L + c_boost * 0.4)\n" +
    "    nC = min(0.16, max(s_min * 0.85, C * s_cm)) if C > 0.002 else C\n" +
    "    nv = oklch_to_rgb(nL, nC, H)\n" +
    "  elif k in elev_surf and (s_cm != 1.0 or s_min > 0.0 or c_boost > 0.0):\n" +
    "    nL = min(0.42, L + c_boost) if is_dark else max(0.75, L - c_boost * 0.6)\n" +
    "    nC = min(0.18, max(s_min, C * s_cm)) if C > 0.002 else C\n" +
    "    nv = oklch_to_rgb(nL, nC, H)\n" +
    "  if nv.lower() != v.lower():\n" +
    "    hex_map[v.lstrip(\"#\").lower()] = nv.lstrip(\"#\").lower()\n" +
    "  data[k] = nv\n" +
    "json.dump(data, open(p, \"w\"), indent=2)\n" +
    "targets = [\n" +
    "  \"~/.steam/steam/millennium/themes/Material-Theme/css/main/colors/matugen.css\",\n" +
    "  \"~/.config/vesktop/themes/Material-Discord.theme.css\",\n" +
    "  \"~/.cache/matugen/vscode-colors\",\n" +
    "  \"~/.cache/matugen/vscode-colors.json\",\n" +
    "  \"~/.config/kitty/kitty-colors.conf\",\n" +
    "  \"~/.config/spicetify/Themes/Sleek/color.ini\",\n" +
    "  \"~/.local/share/PrismLauncher/themes/Matugen/theme.json\"\n" +
    "]\n" +
    "if hex_map:\n" +
    "  pat = re.compile(r\"(?<![0-9a-fA-F])(\" + \"|\".join(map(re.escape, hex_map.keys())) + r\")(?![0-9a-fA-F])\", re.I)\n" +
    "  for t in targets:\n" +
    "    fp = os.path.expanduser(t)\n" +
    "    if os.path.isfile(fp):\n" +
    "      txt = open(fp).read()\n" +
    "      new_txt = pat.sub(lambda m: hex_map[m.group(1).lower()], txt)\n" +
    "      if new_txt != txt: open(fp, \"w\").write(new_txt)\n" +
    "' \"$COLORS_JSON\" \"$A_CM\" \"$A_MIN\" \"$S_CM\" \"$S_MIN\" \"$C_BOOST\" \"$MODE\"; " +
    "fi"

    function regenerate(path) {
        const targetPath = (path && path.length > 0) ? path : lastSourcePath;
        if (targetPath && targetPath.length > 0) {
            lastSourcePath = targetPath;
        }

        const mode = DisplayService.darkTheme ? "dark" : "light";
        const scheme = DisplayService.darkTheme ? "prefer-dark" : "prefer-light";
        const contrastStr = String(resolvedContrast);
        const typeStr = resolvedSchemeType;

        const cfg = activeStyleConfig;
        const aCm = String(cfg.accentChroma ?? 1.0);
        const aMin = String(cfg.accentMinChroma ?? 0.0);
        const sCm = String(cfg.surfaceChroma ?? 1.0);
        const sMin = String(cfg.surfaceMinChroma ?? 0.0);
        const cBoost = String(cfg.contrastBoost ?? 0.0);

        matugenProc.running = false;

        if (colorSourceMode === "basic" && basicColorHex.length > 0) {
            matugenProc.command = [
                "sh", "-c",
                "COLORS_JSON=\"$5\" A_CM=\"$6\" A_MIN=\"$7\" S_CM=\"$8\" S_MIN=\"$9\" C_BOOST=\"${10}\" MODE=\"$2\"; " + "matugen color hex \"$1\" -m \"$2\" -t scheme-tonal-spot --contrast \"$3\" && " +
                postProcessCmd + " && " +
                "(gsettings set org.gnome.desktop.interface color-scheme \"$4\" >/dev/null 2>&1 || true)",
                "sh", basicColorHex, mode, contrastStr, scheme, root.colorsJsonPath, aCm, aMin, sCm, sMin, cBoost
            ];
            matugenProc.running = true;
            return;
        }
        if (!lastSourcePath || lastSourcePath.length === 0) return;
        if (isVideo(lastSourcePath)) {
            matugenProc.command = [
                "sh", "-c",
                "COLORS_JSON=\"$7\" A_CM=\"$8\" A_MIN=\"$9\" S_CM=\"${10}\" S_MIN=\"${11}\" C_BOOST=\"${12}\" MODE=\"$3\"; " +
                "ffmpeg -y -i \"$1\" -vframes 1 -q:v 2 \"$2\" >/dev/null 2>&1 && " +
                "matugen image \"$2\" -m \"$3\" -t \"$4\" --source-color-index 0 --contrast \"$5\" && " +
                postProcessCmd + " && " +
                "(gsettings set org.gnome.desktop.interface color-scheme \"$6\" >/dev/null 2>&1 || true)",
                "sh", lastSourcePath, root.thumbPath, mode, typeStr, contrastStr, scheme, root.colorsJsonPath, aCm, aMin, sCm, sMin, cBoost
            ];
        } else {
            matugenProc.command = [
                "sh", "-c",
                "COLORS_JSON=\"$6\" A_CM=\"$7\" A_MIN=\"$8\" S_CM=\"$9\" S_MIN=\"${10}\" C_BOOST=\"${11}\" MODE=\"$2\"; " +
                "matugen image \"$1\" -m \"$2\" -t \"$3\" --source-color-index 0 --contrast \"$4\" && " +
                postProcessCmd + " && " +
                "(gsettings set org.gnome.desktop.interface color-scheme \"$5\" >/dev/null 2>&1 || true)",
                "sh", lastSourcePath, mode, typeStr, contrastStr, scheme, root.colorsJsonPath, aCm, aMin, sCm, sMin, cBoost
            ];
        }
        matugenProc.running = true;
    }
}
