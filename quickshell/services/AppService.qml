// services/AppService.qml

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
Singleton {
    id: root

    readonly property string recentFilePath: Quickshell.shellDir + "/recent_apps.json"

    // Package sizes map: { [normalizedNameOrDesktopStem]: "302 MB" }
    property var _appSizes: ({})

    // Verified existing absolute icon paths
    property var _existingFiles: ({})

    // Indexed theme/pixmap icon files: { [lowercaseStem]: "/usr/share/icons/..." }
    property var _themeIconMap: ({})

    // Fallback SVG from your icons/ folder when an app has no icon
    readonly property string fallbackAppIconUrl: Qt.resolvedUrl(Quickshell.shellDir + "/icons/" + ("description_24dp.svg"))

    // Live state for the currently opened App info sub-page
    property string inspectedAppId: ""
    property bool inspectedRunning: false
    property string inspectedPackageName: ""
    property string inspectedVersion: ""
    property string inspectedSizeLabel: ""
    property string inspectedSourceLabel: "Installed locally"
    property string inspectedNetworkLabel: "No internet usage recorded"
    property string inspectedStorageAppId: ""
    property real inspectedAppBytes: 0
    property real inspectedUserDataBytes: 0
    property real inspectedCacheBytes: 0
    property var _inspectedDataDirs: []
    property var _inspectedCacheDirs: []
    readonly property string permissionsFilePath: Quickshell.shellDir + "/app_permissions.json"
    property var appPermissions: ({})
    property bool _permissionsLoaded: false
    readonly property var supportedPermissions: [
        { key: "camera", label: "Camera", icon: "videocam_24dp.svg", fallback: "\u{1F4F7}" },
        { key: "microphone", label: "Microphone", icon: "mic_24dp.svg", fallback: "\u{1F3A4}" },
        { key: "notifications", label: "Notifications", icon: "notifications_24dp.svg", fallback: "\u{1F514}" },
        { key: "files", label: "Files & folders", icon: "folder_24dp.svg", fallback: "\u{1F4C1}" },
        { key: "network", label: "Network", icon: "wifi_24dp.svg", fallback: "\u{1F310}" }
    ]
    readonly property var specialAccessCategories: [
        { key: "files", title: "All files access" },
        { key: "overlay", title: "Display over other apps" },
        { key: "pip", title: "Picture-in-picture" },
        { key: "notifications", title: "Notifications" },
        { key: "network", title: "Network access" }
    ]
    readonly property string networkFilePath: Quickshell.shellDir + "/app_network_usage.json"
    // Cumulative bytes per lowercase process key.
    property var _networkTotals: ({})
    // Last seen socket counters, keyed by process and file descriptor.
    property var _lastSocketBytes: ({})

    function classifyIsUserApp(entry, id, name, categories) {
        const path = (entry && (entry.filePath || entry.path)) ? String(entry.filePath || entry.path) : "";
        // Anything in ~/.local/share/applications (Steam, Wine, AppImage, custom) or Flatpak is a User app
        if (path.indexOf("/.local/") !== -1 || path.indexOf("/home/") !== -1 || path.indexOf("flatpak") !== -1) {
            return true;
        }

        const lowId = id.toLowerCase();
        const lowName = name.toLowerCase();
        const cats = (categories || []).map(c => String(c).toLowerCase());

        // KDE / XDG / Desktop environment control modules & system utilities
        const systemPrefixes = [
            "kcm_", "org.kde.k", "org.kde.plasma", "org.kde.system", "org.kde.kinfocenter",
            "org.kde.discover", "org.kde.partitionmanager", "org.kde.filelight",
            "org.gnome.settings", "xfce4-", "nm-connection", "blueman-", "pavucontrol",
            "qt5ct", "qt6ct", "kvantummanager", "nwg-", "fcitx5-", "ibus-",
            "btop", "htop", "nvtop", "hwinfo", "lstopo", "gparted", "timeshift",
            "cachyos-", "octopi", "bauh", "reflector", "avahi-", "bssh", "bvnc", "qv4l2", "qvidcap"
        ];
        for (let i = 0; i < systemPrefixes.length; ++i) {
            if (lowId.startsWith(systemPrefixes[i]) || lowName.startsWith(systemPrefixes[i])) {
                return false;
            }
        }

        // Check XDG categories: if it's purely Settings / System / HardwareSettings without user app categories
        const userCats = ["audiovideo", "audio", "video", "development", "education", "game", "graphics", "network", "office", "science"];
        const hasUserCat = cats.some(c => userCats.indexOf(c) !== -1);
        if (hasUserCat) return true;

        const sysCats = ["settings", "system", "hardwaresettings", "desktopsettings", "packagemanager", "terminalemulator", "monitor"];
        const hasSysCat = cats.some(c => sysCats.indexOf(c) !== -1);
        if (hasSysCat) return false;

        return true;
    }

    // Sorting priority:
    // 1. Has size -> A-Z
    // 2. No size, has icon -> A-Z
    // 3. No size AND no icon -> Most bottom, A-Z
    readonly property var allApps: {
        const sizes = root._appSizes;
        const _files = root._existingFiles;
        const _theme = root._themeIconMap;
        const raw = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        const list = [];

        for (let i = 0; i < raw.length; ++i) {
            const entry = raw[i];
            if (!entry || entry.noDisplay) continue;
            const id = entry.id || entry.name || "";
            const name = entry.name || id || "Unknown";
            const cleanSortName = name.replace(/^[^a-zA-Z0-9\u0400-\u04FF]+/, "") || name;
            const sizeStr = lookupAppSize(id, name, sizes);
            const hasSize = sizeStr.length > 0;
            const iconName = entry.icon || "";
            const resolvedIcon = resolveIconUrl(iconName);
            const hasIcon = resolvedIcon.length > 0;
            const cats = entry.categories || [];
            const isUser = classifyIsUserApp(entry, id, name, cats);

            // Priority bucket: 0 = sized apps, 1 = unsized with icon, 2 = unsized + iconless (most bottom)
            const sortBucket = hasSize ? 0 : (hasIcon ? 1 : 2);

            list.push({
                id: id,
                name: name,
                sortKey: cleanSortName,
                initial: cleanSortName.charAt(0).toUpperCase(),
                searchBlob: (name + "\n" + id).toLowerCase(),
                sizeLabel: sizeStr,
                subtitle: hasSize ? sizeStr : "",
                icon: iconName,
                iconUrl: hasIcon ? resolvedIcon : root.fallbackAppIconUrl,
                hasIcon: hasIcon,
                hasSize: hasSize,
                isUserApp: isUser,
                sortBucket: sortBucket,
                categories: cats,
                entry: entry
            });
        }

        list.sort((a, b) => {
            if (a.sortBucket !== b.sortBucket) {
                return a.sortBucket - b.sortBucket;
            }
            return a.sortKey.localeCompare(b.sortKey);
        });
        return list;
    }

    readonly property int totalAppsCount: allApps.length

    // Persisted recent launch history: [{ id, name, icon, timestamp }]
    property var recentHistory: []
    property int unusedAppsCount: 0
    property string defaultBrowserName: "Browser"
    property string defaultFilesName: "Files"
    property string defaultMediaName: "Media"
    property string defaultBrowserId: ""
    property string defaultMusicId: ""
    property string defaultVideoId: ""
    property string defaultFilesId: ""
    property string defaultEditorId: ""
    property string defaultEmailId: ""
    readonly property var defaultAppCategories: [
        {
            key: "browser",
            title: "Browser app",
            pickerTitle: "Default browser app",
            description: "Apps that give you access to the internet and display links that you tap",
            mimeTypes: ["x-scheme-handler/http", "x-scheme-handler/https"],
            categories: ["webbrowser"],
            fallbackIcon: "language_24dp.svg"
        },
        {
            key: "music",
            title: "Music app",
            pickerTitle: "Default music app",
            description: "Apps used to open local audio tracks and playlists",
            mimeTypes: ["audio/mpeg", "audio/flac", "audio/ogg", "audio/mp4"],
            categories: ["music", "audio"],
            fallbackIcon: "music_note_24dp.svg"
        },
        {
            key: "video",
            title: "Video app",
            pickerTitle: "Default video app",
            description: "Apps used to play local video files and streams",
            mimeTypes: ["video/mp4", "video/x-matroska", "video/webm"],
            categories: ["video"],
            fallbackIcon: "movie_24dp.svg"
        },
        {
            key: "files",
            title: "Files app",
            pickerTitle: "Default files app",
            description: "Apps used to browse folders and manage local files",
            mimeTypes: ["inode/directory"],
            categories: ["filemanager"],
            fallbackIcon: "folder_24dp.svg"
        },
        {
            key: "editor",
            title: "Text editor",
            pickerTitle: "Default text editor",
            description: "Apps used to open plain text files and scripts",
            mimeTypes: ["text/plain"],
            categories: ["texteditor", "ide"],
            fallbackIcon: "description_24dp.svg"
        },
        {
            key: "email",
            title: "Email app",
            pickerTitle: "Default email app",
            description: "Apps used when opening mailto links and composing messages",
            mimeTypes: ["x-scheme-handler/mailto"],
            categories: ["email"],
            fallbackIcon: "mail_24dp.svg"
        }
    ]
    property var nowMs: Date.now()
    readonly property var reverseAliasHints: ({
        "Zen Browser": "zen",
        "Firefox": "firefox",
        "Discord": "vesktop",
        "Telegram": "org.telegram.desktop",
        "Spotify": "spotify",
        "Terminal": "kitty",
        "VS Code": "visual-studio-code",
        "Steam": "steam",
        "Minecraft": "prismlauncher",
        "Files": "dolphin",
        "Media Player": "mpv",
        "OBS Studio": "com.obsproject.Studio"
    })

    // Top 4 recently opened apps for the Apps main page
    readonly property var recentlyOpenedApps: {
        const tick = root.nowMs;
        const _files = root._existingFiles;
        const _theme = root._themeIconMap;
        const out = [];
        const source = root.recentHistory.length > 0 ? root.recentHistory : seedFromWellbeing();

        for (let i = 0; i < Math.min(4, source.length); ++i) {
            const item = source[i];
            const entry = resolveDesktopEntry(item.id || item.name);
            const iconName = (entry && entry.icon) ? entry.icon : (item.icon || "");
            const resolvedIcon = resolveIconUrl(iconName);
            const resolvedId = entry ? entry.id : (item.id || "");
            const resolvedName = (entry && entry.name) ? entry.name : (item.name || "App");
            out.push({
                id: resolvedId,
                name: resolvedName,
                sizeLabel: lookupAppSize(resolvedId, resolvedName, root._appSizes),
                iconUrl: resolvedIcon.length > 0 ? resolvedIcon : root.fallbackAppIconUrl,
                hasIcon: resolvedIcon.length > 0,
                subtitle: formatRelativeMinutes(item.timestamp, tick),
                entry: entry
            });
        }
        return out;
    }

    readonly property string defaultAppsSummary: {
        const parts = [];
        if (defaultBrowserName) parts.push(defaultBrowserName);
        if (defaultFilesName) parts.push(defaultFilesName);
        if (defaultMediaName) parts.push(defaultMediaName);
        return parts.length > 0 ? parts.join(", ") : "Browser, Files, and Media";
    }

    function desktopFileForApp(appItem) {
        if (!appItem) return "";
        const raw = String(appItem.id || "").trim();
        if (!raw) return "";
        return raw.endsWith(".desktop") ? raw : (raw + ".desktop");
    }

    function currentDefaultIdForRole(roleKey) {
        if (roleKey === "browser") return root.defaultBrowserId;
        if (roleKey === "music") return root.defaultMusicId;
        if (roleKey === "video") return root.defaultVideoId;
        if (roleKey === "files") return root.defaultFilesId;
        if (roleKey === "editor") return root.defaultEditorId;
        if (roleKey === "email") return root.defaultEmailId;
        return "";
    }

    function currentDefaultAppForRole(roleKey) {
        const curId = currentDefaultIdForRole(roleKey);
        if (!curId) return null;
        const clean = curId.replace(/\.desktop$/i, "").toLowerCase();
        const list = root.allApps || [];
        for (let i = 0; i < list.length; ++i) {
            const itemId = String(list[i].id || "").replace(/\.desktop$/i, "").toLowerCase();
            if (itemId === clean) return list[i];
        }
        const entry = resolveDesktopEntry(curId);
        if (!entry) return null;
        const iconUrl = resolveIconUrl(entry.icon || "");
        return {
            id: entry.id || curId,
            name: entry.name || curId,
            iconUrl: iconUrl.length > 0 ? iconUrl : root.fallbackAppIconUrl,
            entry: entry
        };
    }

    function candidateAppsForDefaultRole(roleMeta, includeAll) {
        const list = root.allApps || [];
        if (includeAll) return list;

        const wantedCats = (roleMeta && roleMeta.categories) ? roleMeta.categories : [];
        const wantedMimes = (roleMeta && roleMeta.mimeTypes) ? roleMeta.mimeTypes : [];
        const curClean = currentDefaultIdForRole(roleMeta ? roleMeta.key : "")
            .replace(/\.desktop$/i, "")
            .toLowerCase();
        const out = [];

        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            const itemClean = String(item.id || "").replace(/\.desktop$/i, "").toLowerCase();
            const cats = (item.categories || []).map(c => String(c).toLowerCase());
            const entry = item.entry || null;
            const entryMimes = (entry && entry.mimeTypes)
                ? Array.from(entry.mimeTypes).map(m => String(m).toLowerCase())
                : [];

            const isCurrent = curClean.length > 0 && itemClean === curClean;
            const catHit = wantedCats.some(c => cats.indexOf(c) !== -1);
            const mimeHit = wantedMimes.some(m => entryMimes.indexOf(m) !== -1);

            if (isCurrent || catHit || mimeHit) out.push(item);
        }
        return out;
    }

    function setDefaultAppForRole(roleMeta, appItem) {
        if (!roleMeta || !appItem) return;
        const desk = desktopFileForApp(appItem);
        if (!desk) return;
        const stem = desk.replace(/\.desktop$/i, "");
        const key = roleMeta.key;

        if (key === "browser") {
            root.defaultBrowserId = stem;
            root.defaultBrowserName = appItem.name || stem;
        } else if (key === "music") {
            root.defaultMusicId = stem;
        } else if (key === "video") {
            root.defaultVideoId = stem;
            root.defaultMediaName = appItem.name || stem;
        } else if (key === "files") {
            root.defaultFilesId = stem;
            root.defaultFilesName = appItem.name || stem;
        } else if (key === "editor") {
            root.defaultEditorId = stem;
        } else if (key === "email") {
            root.defaultEmailId = stem;
        } else return;

        const mimes = roleMeta.mimeTypes || [];
        Quickshell.execDetached([
            "sh", "-c",
            "key=\"$1\"; desk=\"$2\"; shift 2; " +
            "if [ \"$key\" = \"browser\" ] && command -v xdg-settings >/dev/null 2>&1; then " +
            "  xdg-settings set default-web-browser \"$desk\" >/dev/null 2>&1 || true; " +
            "fi; " +
            "if command -v xdg-mime >/dev/null 2>&1; then " +
            "  for m in \"$@\"; do xdg-mime default \"$desk\" \"$m\" >/dev/null 2>&1 || true; done; " +
            "fi",
            "sh", key, desk
        ].concat(mimes));
    }

    function resolveDesktopEntry(identifier) {
        if (!identifier || identifier === "Desktop") return null;
        const hint = reverseAliasHints[identifier] || identifier;
        return DesktopEntries.byId(hint)
            || DesktopEntries.byId(hint.toLowerCase())
            || DesktopEntries.heuristicLookup(hint)
            || DesktopEntries.heuristicLookup(identifier);
    }

    function resolveIconUrl(iconName) {
        if (!iconName || iconName.length === 0) return "";
        if (iconName.startsWith("/") || iconName.startsWith("file://")) {
            const cleanPath = iconName.startsWith("file://") ? iconName.slice(7) : iconName;
            return root._existingFiles[cleanPath] ? ("file://" + cleanPath) : "";
        }
        const key = iconName.replace(/\.(png|svg|xpm|ico)$/i, "").toLowerCase();
        const found = root._themeIconMap[key];
        return found ? ("file://" + found) : "";
    }

    function lookupAppSize(id, name, sizeMap) {
        if (!sizeMap) return "";
        const cleanId = id.replace(/\.desktop$/i, "").replace(/^[^a-z0-9]+/i, "").toLowerCase();
        const cleanName = name.replace(/^[^a-z0-9]+/i, "").toLowerCase();
        const slugName = cleanName.replace(/\s+/g, "-");
        if (sizeMap[cleanId]) return sizeMap[cleanId];
        if (sizeMap[cleanName]) return sizeMap[cleanName];
        if (sizeMap[slugName]) return sizeMap[slugName];
        const parts = cleanId.split(".");
        const lastPart = parts[parts.length - 1];
        if (lastPart && sizeMap[lastPart]) return sizeMap[lastPart];
        return "";
    }

    function formatRelativeMinutes(ts, currentMs) {
        if (!ts || ts <= 0) return "Recently";
        const diffMin = Math.max(0, Math.floor((currentMs - ts) / 60000));
        if (diffMin < 5) return "Recently";
        if (diffMin < 60) return diffMin + " minutes ago";
        const diffHr = Math.floor(diffMin / 60);
        if (diffHr === 1) return "1 hour ago";
        if (diffHr < 24) return diffHr + " hours ago";
        const diffDays = Math.floor(diffHr / 24);
        return diffDays === 1 ? "1 day ago" : (diffDays + " days ago");
    }

    function seedFromWellbeing() {
        const map = WellbeingService.appSecondsMap || {};
        const keys = Object.keys(map).filter(k => k !== "Desktop" && (map[k] || 0) > 0);
        keys.sort((a, b) => (map[b] || 0) - (map[a] || 0));

        const now = Date.now();
        const seeded = [];
        for (let i = 0; i < Math.min(4, keys.length); ++i) {
            const entry = resolveDesktopEntry(keys[i]);
            seeded.push({
                id: entry ? entry.id : keys[i],
                name: entry ? entry.name : keys[i],
                icon: entry ? entry.icon : "",
                timestamp: now - (i * 5 * 60000)
            });
        }
        return seeded;
    }

    function recordAppUsage(rawClass, friendlyName) {
        const key = (rawClass && rawClass.length > 0) ? rawClass : friendlyName;
        if (!key || key === "Desktop" || key === "YouTube") return;

        const entry = resolveDesktopEntry(rawClass) || resolveDesktopEntry(friendlyName);
        if (entry && (entry.id === "quickshell" || entry.noDisplay)) return;

        const id = entry ? entry.id : key;
        const name = entry ? entry.name : (friendlyName || key);
        const icon = entry ? entry.icon : "";
        const now = Date.now();

        if (recentHistory.length > 0 && (recentHistory[0].id === id || recentHistory[0].name === name)) {
            if (now - recentHistory[0].timestamp < 15000) return;
        }

        const next = [{ id: id, name: name, icon: icon, timestamp: now }];
        for (let i = 0; i < recentHistory.length; ++i) {
            if (recentHistory[i].id !== id && recentHistory[i].name !== name) {
                next.push(recentHistory[i]);
            }
            if (next.length >= 25) break;
        }

        recentHistory = next;
        nowMs = now;
        if (!saveTimer.running) saveTimer.start();
    }

    function extractExecBinary(appItem) {
        const entry = (appItem && appItem.entry) ? appItem.entry : appItem;
        if (entry && entry.command) {
            const rawCmd = Array.isArray(entry.command)
                ? String(entry.command[0] || "")
                : String(entry.command);
            const firstCmd = rawCmd.trim().split(/\s+/)[0].replace(/^["']|["']$/g, "");
            if (firstCmd.length > 0) {
                const parts = firstCmd.split("/");
                return parts[parts.length - 1];
            }
        }
        const rawExec = (entry && entry.execString) ? String(entry.execString).trim() : "";
        if (rawExec.length > 0) {
            const firstToken = rawExec.split(/\s+/)[0].replace(/^["']|["']$/g, "");
            const parts = firstToken.split("/");
            return parts[parts.length - 1];
        }
        const rawId = (appItem && appItem.id) ? String(appItem.id) : "";
        const stem = rawId.replace(/\.desktop$/i, "");
        const dotParts = stem.split(".");
        return dotParts[dotParts.length - 1] || "";
    }

    function formatBytes(bytes) {
        const b = Math.max(0, Number(bytes) || 0);
        if (b < 1024) return "No internet usage recorded";
        const kb = b / 1024;
        if (kb < 1024) return kb.toFixed(0) + " KB used";
        const mb = kb / 1024;
        if (mb < 1024) return mb.toFixed(2) + " MB used";
        return (mb / 1024).toFixed(2) + " GB used";
    }

    function lookupAppNetworkLabel(appItem) {
        if (!appItem) return "No internet usage recorded";
        const totals = root._networkTotals || {};
        const binKey = extractExecBinary(appItem).toLowerCase();
        const rawId = String(appItem.id || "").replace(/\.desktop$/i, "").toLowerCase();
        const dotParts = rawId.split(".");
        const stemKey = dotParts[dotParts.length - 1] || rawId;
        const nameKey = String(appItem.name || "").toLowerCase().replace(/\s+/g, "-");
        let bytes = totals[binKey] || totals[rawId] || totals[stemKey] || totals[nameKey] || 0;
        if (bytes === 0 && binKey.length >= 4) {
            const keys = Object.keys(totals);
            for (let i = 0; i < keys.length; ++i) {
                if (keys[i].indexOf(binKey) === 0 || binKey.indexOf(keys[i]) === 0) {
                    bytes += totals[keys[i]] || 0;
                }
            }
        }
        return formatBytes(bytes);
    }

    function formatStorageBytes(bytes) {
        const b = Math.max(0, Number(bytes) || 0);
        if (b === 0) return "0 B";
        if (b < 1024) return Math.round(b) + " B";
        const kb = b / 1024;
        if (kb < 1024) return kb.toFixed(0) + " KB";
        const mb = kb / 1024;
        if (mb < 1024) return (mb >= 100 ? mb.toFixed(0) : mb.toFixed(2)) + " MB";
        return (mb / 1024).toFixed(2) + " GB";
    }

    function inspectAppStorage(appItem) {
        if (!appItem) {
            inspectedStorageAppId = "";
            inspectedAppBytes = inspectedUserDataBytes = inspectedCacheBytes = 0;
            _inspectedDataDirs = [];
            _inspectedCacheDirs = [];
            return;
        }
        const rawId = String(appItem.id || "");
        const stem = rawId.replace(/\.desktop$/i, "");
        const binName = extractExecBinary(appItem);
        const appName = String(appItem.name || "");
        const entry = appItem.entry || resolveDesktopEntry(rawId || appName);
        const filePath = (entry && (entry.filePath || entry.path)) ? String(entry.filePath || entry.path) : "";
        if (inspectedStorageAppId !== rawId) {
            inspectedStorageAppId = rawId;
            inspectedAppBytes = inspectedUserDataBytes = inspectedCacheBytes = 0;
            _inspectedDataDirs = [];
            _inspectedCacheDirs = [];
        }
        inspectStorageProc.running = false;
        inspectStorageProc.command = [
            "python3", "-c",
            "import os, subprocess, sys\n" +
            "stem, bin_name, app_name, fp = sys.argv[1:5]\n" +
            "home = os.path.expanduser('~')\n" +
            "def dir_bytes(path):\n" +
            "    if not os.path.exists(path): return 0\n" +
            "    try:\n" +
            "        out = subprocess.check_output(['du', '-sb', path], text=True, stderr=subprocess.DEVNULL)\n" +
            "        return int(out.split()[0])\n" +
            "    except Exception:\n" +
            "        return 0\n" +
            "app_bytes = 0\n" +
            "desk = fp\n" +
            "for cand in (fp, f'/usr/share/applications/{stem}.desktop', f'{home}/.local/share/applications/{stem}.desktop'):\n" +
            "    if cand and os.path.isfile(cand): desk = cand; break\n" +
            "if desk and os.path.isfile(desk):\n" +
            "    try:\n" +
            "        pkg = subprocess.check_output(['pacman', '-Qqo', desk], env={**os.environ, 'LC_ALL': 'C'}, text=True, stderr=subprocess.DEVNULL).splitlines()[0].strip()\n" +
            "        qi = subprocess.check_output(['pacman', '-Qi', pkg], env={**os.environ, 'LC_ALL': 'C'}, text=True, stderr=subprocess.DEVNULL)\n" +
            "        for line in qi.splitlines():\n" +
            "            if line.startswith('Installed Size'):\n" +
            "                parts = line.split(':', 1)[1].strip().split(); val = float(parts[0]); unit = parts[1] if len(parts) > 1 else 'B'\n" +
            "                app_bytes = int(val * {'B': 1, 'KiB': 1024, 'MiB': 1024**2, 'GiB': 1024**3}.get(unit, 1)); break\n" +
            "    except Exception: pass\n" +
            "keys = set()\n" +
            "for raw in (stem, bin_name, app_name, stem.split('.')[-1]):\n" +
            "    k = raw.strip().lower()\n" +
            "    if len(k) >= 2: keys.update((k, k.replace(' ', '-'), k.replace(' ', '')))\n" +
            "def match_dirs(base_dirs):\n" +
            "    found = []\n" +
            "    for base in base_dirs:\n" +
            "        if not os.path.isdir(base): continue\n" +
            "        try:\n" +
            "            for name in os.listdir(base):\n" +
            "                low = name.lower()\n" +
            "                if low in keys or any(len(k) >= 4 and low.startswith(k) for k in keys):\n" +
            "                    p = os.path.join(base, name)\n" +
            "                    if os.path.isdir(p) and p not in found: found.append(p)\n" +
            "        except Exception: pass\n" +
            "    return found\n" +
            "data_dirs = match_dirs([os.path.join(home, '.config'), os.path.join(home, '.local', 'share'), os.path.join(home, '.local', 'state')])\n" +
            "cache_dirs = match_dirs([os.path.join(home, '.cache')])\n" +
            "fp_dir = os.path.join(home, '.var', 'app', stem)\n" +
            "if stem and os.path.isdir(fp_dir):\n" +
            "    for sub in ('config', 'data'):\n" +
            "        p = os.path.join(fp_dir, sub)\n" +
            "        if os.path.isdir(p) and p not in data_dirs: data_dirs.append(p)\n" +
            "    cp = os.path.join(fp_dir, 'cache')\n" +
            "    if os.path.isdir(cp) and cp not in cache_dirs: cache_dirs.append(cp)\n" +
            "print(f'APP={app_bytes}')\n" +
            "print(f'DATA={sum(dir_bytes(d) for d in data_dirs)}')\n" +
            "print(f'CACHE={sum(dir_bytes(c) for c in cache_dirs)}')\n" +
            "for d in data_dirs: print(f'DDIR={d}')\n" +
            "for c in cache_dirs: print(f'CDIR={c}')\n",
            stem, binName, appName, filePath
        ];
        inspectStorageProc.running = true;
    }

    function clearAppCache(appItem) {
        if (!appItem) return;
        const dirs = (root._inspectedCacheDirs || []).slice();
        if (dirs.length === 0) return;
        clearStorageProc.targetItem = appItem;
        clearStorageProc.command = ["sh", "-c", "for d in \"$@\"; do [ -d \"$d\" ] && rm -rf -- \"$d\"/* \"$d\"/.[!.]* \"$d\"/..?* 2>/dev/null || true; done", "sh"].concat(dirs);
        clearStorageProc.running = false;
        clearStorageProc.running = true;
    }

    function clearAppStorage(appItem) {
        if (!appItem) return;
        const dirs = (root._inspectedDataDirs || []).concat(root._inspectedCacheDirs || []);
        if (dirs.length === 0) return;
        clearStorageProc.targetItem = appItem;
        clearStorageProc.command = ["sh", "-c", "for d in \"$@\"; do [ -d \"$d\" ] && rm -rf -- \"$d\" 2>/dev/null || true; done", "sh"].concat(dirs);
        clearStorageProc.running = false;
        clearStorageProc.running = true;
    }

    function requiredPermissionsForApp(appItem) {
        if (!appItem) return [];
        const entry = appItem.entry || resolveDesktopEntry(appItem.id || appItem.name);
        const cats = ((appItem.categories && appItem.categories.length > 0)
            ? appItem.categories : (entry && entry.categories ? entry.categories : [])
        ).map(c => String(c).toLowerCase());
        const appBlob = String(appItem.id || "").toLowerCase() + " " + String(appItem.name || "").toLowerCase();
        const hasCat = (c) => cats.indexOf(c) !== -1;
        const isBrowser = hasCat("webbrowser") || /\b(firefox|zen|chromium|chrome|brave|vivaldi|opera|librewolf|floorp)\b/.test(appBlob);
        const isChatOrCall = hasCat("instantmessaging") || hasCat("chat") || hasCat("telephony") || hasCat("videoconference")
            || /\b(discord|vesktop|telegram|signal|element|slack|zoom|teams|mumble|skype)\b/.test(appBlob);
        const isCaptureOrStream = /\b(obs|cheese|snapshot|guvcview|kamoso|audacity|tenacity|ardour)\b/.test(appBlob);
        const isFileManager = hasCat("filemanager") || /\b(dolphin|nautilus|thunar|nemo|pcmanfm)\b/.test(appBlob);
        const needed = {};
        if (isBrowser || isChatOrCall || isCaptureOrStream) needed.camera = true;
        if (isBrowser || isChatOrCall || isCaptureOrStream || /\bsteam\b/.test(appBlob)) needed.microphone = true;
        if (isBrowser || isChatOrCall || hasCat("email") || hasCat("feed")
            || /\b(thunderbird|spotify|qbittorrent|transmission|steam)\b/.test(appBlob)
            || NotificationService.countRecentNotificationsForApp(appItem) > 0
            || (NotificationService.appNotificationRules && NotificationService.appNotificationRules[permissionAppKey(appItem)] !== undefined)) needed.notifications = true;
        if (isFileManager || isBrowser || hasCat("office") || hasCat("graphics") || hasCat("photography")
            || hasCat("development") || hasCat("ide") || hasCat("texteditor") || hasCat("archiving")
            || /\b(ark|gimp|inkscape|blender|krita|code|codium|nvim|libreoffice|okular|evince|qbittorrent)\b/.test(appBlob)) needed.files = true;
        if (isBrowser || isChatOrCall || hasCat("email") || hasCat("p2p") || hasCat("game")
            || /\b(spotify|steam|prismlauncher|heroic|lutris|qbittorrent|transmission|obs)\b/.test(appBlob)
            || lookupAppNetworkLabel(appItem) !== "No internet usage recorded") needed.network = true;
        const saved = root.appPermissions[permissionAppKey(appItem)];
        if (saved && typeof saved === "object") {
            const savedKeys = Object.keys(saved);
            for (let i = 0; i < savedKeys.length; ++i) needed[savedKeys[i]] = true;
        }
        const out = [];
        for (let i = 0; i < root.supportedPermissions.length; ++i) {
            const p = root.supportedPermissions[i];
            if (needed[p.key]) out.push(p);
        }
        return out;
    }

    function permissionAppKey(appItem) {
        if (!appItem) return "";
        const entry = appItem.entry || resolveDesktopEntry(appItem.id || appItem.name);
        const raw = (entry && entry.id) ? entry.id : (appItem.id || appItem.name || "");
        return String(raw).replace(/\.desktop$/i, "").trim().toLowerCase();
    }

    function permissionCandidateKeys(appItem) {
        const out = [];
        const add = (val) => {
            const k = String(val || "").replace(/\.desktop$/i, "").trim().toLowerCase();
            if (k && out.indexOf(k) === -1) out.push(k);
        };
        if (!appItem) return out;
        add(permissionAppKey(appItem));
        add(appItem.id);
        add(appItem.name);
        const entry = appItem.entry || resolveDesktopEntry(appItem.id || appItem.name);
        if (entry) {
            add(entry.id);
            add(entry.name);
            const parts = String(entry.id || "").replace(/\.desktop$/i, "").split(".");
            add(parts[parts.length - 1]);
        }
        add(extractExecBinary(appItem));
        return out;
    }

    function isFlatpakApp(appItem) {
        if (!appItem) return false;
        const entry = appItem.entry || resolveDesktopEntry(appItem.id || appItem.name);
        const fp = (entry && (entry.filePath || entry.path)) ? String(entry.filePath || entry.path) : "";
        return fp.indexOf("flatpak") !== -1;
    }

    function appsForSpecialAccess(accessKey) {
        const list = root.allApps || [];
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (!item || !item.isUserApp) continue;
            if (accessKey === "overlay" || accessKey === "pip") out.push(item);
            else if (requiredPermissionsForApp(item).some(p => p.key === accessKey)) out.push(item);
        }
        return out;
    }

    function specialAccessSummary(accessKey) {
        const apps = appsForSpecialAccess(accessKey);
        let allowedCount = 0;
        for (let i = 0; i < apps.length; ++i) {
            if (isAppPermissionAllowed(apps[i], accessKey)) allowedCount++;
        }
        if (allowedCount === 0) return "No apps allowed";
        return allowedCount === 1 ? "1 app allowed" : (allowedCount + " apps allowed");
    }

    function isAppPermissionAllowed(appItem, permKey) {
        if (!appItem || !permKey) return true;
        if (permKey === "notifications") {
            const _rules = NotificationService.appNotificationRules;
            return NotificationService.getAppNotificationRule(appItem, "").enabled;
        }
        const _perms = root.appPermissions;
        const keys = permissionCandidateKeys(appItem);
        for (let i = 0; i < keys.length; ++i) {
            const record = _perms[keys[i]];
            if (record && record[permKey] !== undefined) return Boolean(record[permKey]);
        }
        return true;
    }

    function setAppPermissionAllowed(appItem, permKey, allowed) {
        if (!appItem || !permKey) return;
        const allowBool = Boolean(allowed);
        if (permKey === "notifications") {
            NotificationService.setAppNotificationRule(appItem, { enabled: allowBool });
            return;
        }
        const key = permissionAppKey(appItem);
        if (!key) return;
        const nextAll = Object.assign({}, root.appPermissions);
        const nextApp = Object.assign({}, nextAll[key] || {});
        nextApp[permKey] = allowBool;
        nextAll[key] = nextApp;
        root.appPermissions = nextAll;
        savePermissionsTimer.restart();

        const stem = String(appItem.id || "").replace(/\.desktop$/i, "");
        if (isFlatpakApp(appItem) && stem.length > 0) {
            if (permKey === "camera") {
                Quickshell.execDetached(["flatpak", "override", "--user", allowBool ? "--device=all" : "--nodevice=all", stem]);
            } else if (permKey === "microphone") {
                Quickshell.execDetached(["flatpak", "override", "--user", allowBool ? "--socket=pulseaudio" : "--nosocket=pulseaudio", stem]);
            } else if (permKey === "files") {
                Quickshell.execDetached(["flatpak", "override", "--user", allowBool ? "--filesystem=home" : "--nofilesystem=home", stem]);
            } else if (permKey === "network") {
                Quickshell.execDetached(["flatpak", "override", "--user", allowBool ? "--share=network" : "--unshare=network", stem]);
            }
        }
        if (permKey === "microphone") {
            const bin = extractExecBinary(appItem);
            const appName = String(appItem.name || "");
            const muteVal = allowBool ? "0" : "1";
            Quickshell.execDetached([
                "python3", "-c",
                "import subprocess, sys\n" +
                "keys = {k.strip().lower() for k in sys.argv[1:3] if k.strip()}\n" +
                "mute = sys.argv[3]\n" +
                "out = subprocess.check_output(['pactl', 'list', 'source-outputs'], text=True, stderr=subprocess.DEVNULL)\n" +
                "cur = None\n" +
                "for line in out.splitlines():\n" +
                "    s = line.strip()\n" +
                "    if s.startswith('Source Output #'):\n" +
                "        cur = s.split('#', 1)[1].strip()\n" +
                "    elif cur and '=' in s:\n" +
                "        k, v = s.split('=', 1)\n" +
                "        if k.strip() in ('application.name', 'node.name', 'application.process.binary'):\n" +
                "            if v.strip().strip('\"').lower() in keys:\n" +
                "                subprocess.run(['pactl', 'set-source-output-mute', cur, mute])\n" +
                "                cur = None\n",
                bin, appName, muteVal
            ]);
        }
        if (permKey === "overlay" || permKey === "pip") {
            const bin = extractExecBinary(appItem);
            if (bin.length > 0) {
                const stateWord = allowBool ? "on" : "off";
                const ruleName = "qs-" + permKey + "-" + bin.toLowerCase().replace(/[^a-z0-9_-]/g, "");
                const matcher = permKey === "pip"
                    ? "match:class ^(" + bin + ")$, match:title ^(Picture-in-Picture)$"
                    : "match:class ^(" + bin + ")$";
                Quickshell.execDetached([
                    "sh", "-c",
                    "command -v hyprctl >/dev/null 2>&1 || exit 0; " +
                    "hyprctl keyword windowrule \"name $1, $2, float $3, pin $3\" >/dev/null 2>&1 || true",
                    "sh", ruleName, matcher, stateWord
                ]);
            }
        }
    }

    function launchApp(entryOrId) {
        let entry = null;
        if (typeof entryOrId === "string") {
            entry = resolveDesktopEntry(entryOrId);
        } else if (entryOrId && entryOrId.entry) {
            entry = entryOrId.entry;
        } else if (entryOrId && entryOrId.execute) {
            entry = entryOrId;
        } else if (entryOrId && (entryOrId.id || entryOrId.name)) {
            entry = resolveDesktopEntry(entryOrId.id || entryOrId.name);
        }
        const fallbackExec = (entryOrId && entryOrId.execString) ? String(entryOrId.execString) : "";
        if (!entry && fallbackExec === "") return;
        const targetId = entry ? entry.id : String(entryOrId.id || entryOrId.name || "");
        const targetName = entry ? entry.name : String(entryOrId.name || targetId);
        recordAppUsage(targetId, targetName);
        const appItem = { id: targetId, name: targetName, entry: entry };
        const netAllowed = isAppPermissionAllowed(appItem, "network");
        const camAllowed = isAppPermissionAllowed(appItem, "camera");
        const filesAllowed = isAppPermissionAllowed(appItem, "files");
        if (!isFlatpakApp(appItem) && (!netAllowed || !camAllowed || !filesAllowed)) {
            const rawExec = String((entry && entry.execString) ? entry.execString : fallbackExec)
                .replace(/%[fFuUdDnNickvm]/g, "").trim();
            if (rawExec.length > 0) {
                const low = (targetId + " " + rawExec).toLowerCase();
                const isChromium = /(brave|chrom|vivaldi|opera)/.test(low);
                if (isChromium) {
                    const flags = [];
                    if (!netAllowed) flags.push("--host-resolver-rules='MAP * ~NOTFOUND , EXCLUDE localhost'");
                    if (!camAllowed) flags.push("--use-fake-device-for-media-stream");
                    Quickshell.execDetached(["sh", "-c", "exec " + rawExec + (flags.length ? " " + flags.join(" ") : "")]);
                    return;
                }
                const prefix = [];
                if (!netAllowed) prefix.push("unshare", "-rn");
                if (!filesAllowed) {
                    Quickshell.execDetached([
                        "sh", "-c",
                        "if command -v bwrap >/dev/null 2>&1; then " +
                        "  exec \"$@\" bwrap --dev-bind / / --tmpfs \"$HOME\" sh -c " + JSON.stringify("exec " + rawExec) + "; " +
                        "else exec \"$@\" sh -c " + JSON.stringify("exec " + rawExec) + "; fi",
                        "sh"
                    ].concat(prefix));
                    return;
                }
                if (prefix.length > 0) {
                    Quickshell.execDetached(prefix.concat(["sh", "-c", "exec " + rawExec]));
                    return;
                }
            }
        }

        if (entry && entry.execute) {
            entry.execute();
        } else if (fallbackExec !== "") {
            const cleaned = fallbackExec.replace(/%[fFuUdDnNickvm]/g, "").trim();
            Quickshell.execDetached(["bash", "-c", cleaned]);
        }
    }

    function inspectApp(appItem) {
        if (!appItem) {
            inspectedAppId = "";
            inspectedRunning = false;
            inspectedPackageName = "";
            inspectedVersion = "";
            inspectedSizeLabel = "";
            inspectedSourceLabel = "Installed locally";
            inspectedNetworkLabel = "No internet usage recorded";
            return;
        }
        const rawId = String(appItem.id || "");
        const stem = rawId.replace(/\.desktop$/i, "");
        const binName = extractExecBinary(appItem);
        const entry = appItem.entry || resolveDesktopEntry(rawId || appItem.name);
        const filePath = (entry && (entry.filePath || entry.path)) ? String(entry.filePath || entry.path) : "";
        const isSameApp = (inspectedAppId === rawId);

        inspectedAppId = rawId;
        inspectedNetworkLabel = lookupAppNetworkLabel(appItem);
        if (!isSameApp) {
            inspectedRunning = false;
            inspectedPackageName = "";
            inspectedVersion = "";
            inspectedSizeLabel = appItem.sizeLabel || lookupAppSize(rawId, appItem.name || "", root._appSizes);
            inspectedSourceLabel = filePath.indexOf("flatpak") !== -1 ? "Installed via Flatpak" : "Installed locally";
        }

        inspectAppProc.running = false;
        inspectAppProc.command = [
            "sh", "-c",
            "id=\"$1\"; bin=\"$2\"; fp=\"$3\"; " +
            "run=0; " +
            "if [ -n \"$bin\" ] && pgrep -ix \"$bin\" >/dev/null 2>&1; then " +
            "  run=1; " +
            "elif [ -n \"$id\" ] && pgrep -ix \"$id\" >/dev/null 2>&1; then " +
            "  run=1; " +
            "elif [ -n \"$id$bin\" ] && command -v hyprctl >/dev/null 2>&1 && hyprctl clients -j 2>/dev/null | " +
            "  grep -iE '\"(class|initialClass)\":[[:space:]]*\"('\"$id\"'|'\"$bin\"')\"' >/dev/null 2>&1; then " +
            "  run=1; " +
            "fi; " +
            "printf 'RUN=%s\\n' \"$run\"; " +
            "desk=\"$fp\"; " +
            "[ -f \"$desk\" ] || desk=\"/usr/share/applications/${id}.desktop\"; " +
            "[ -f \"$desk\" ] || desk=\"$HOME/.local/share/applications/${id}.desktop\"; " +
            "if [ -f \"$desk\" ]; then " +
            "  pkg=$(LC_ALL=C pacman -Qqo \"$desk\" 2>/dev/null | head -n1); " +
            "  if [ -n \"$pkg\" ]; then " +
            "    printf 'PKG=%s\\n' \"$pkg\"; " +
            "    printf 'SRC=Installed via pacman\\n'; " +
            "    LC_ALL=C pacman -Qi \"$pkg\" 2>/dev/null | awk '" +
            "      /^Version[ ]*:/ { printf \"VER=%s\\n\", $3 } " +
            "      /^Installed Size[ ]*:/ { " +
            "        val = $4; unit = $5; " +
            "        if (unit == \"KiB\") sz = sprintf(\"%.0f KB\", val * 1.024); " +
            "        else if (unit == \"MiB\") sz = sprintf(\"%.2f MB\", val * 1.048576); " +
            "        else if (unit == \"GiB\") sz = sprintf(\"%.2f GB\", val * 1.07374); " +
            "        else sz = val \" \" unit; " +
            "        printf \"SZ=%s\\n\", sz " +
            "      }'; " +
            "  fi; " +
            "fi",
            "sh", stem, binName, filePath
        ];
        inspectAppProc.running = true;
    }

    function refreshRunningState(appItem) {
        if (!appItem) return;
        const rawId = String(appItem.id || "");
        if (rawId !== inspectedAppId) return;
        const stem = rawId.replace(/\.desktop$/i, "");
        const binName = extractExecBinary(appItem);

        runningCheckProc.running = false;
        runningCheckProc.command = [
            "sh", "-c",
            "id=\"$1\"; bin=\"$2\"; " +
            "if [ -n \"$bin\" ] && pgrep -ix \"$bin\" >/dev/null 2>&1; then " +
            "  echo 1; " +
            "elif [ -n \"$id\" ] && pgrep -ix \"$id\" >/dev/null 2>&1; then " +
            "  echo 1; " +
            "elif [ -n \"$id$bin\" ] && command -v hyprctl >/dev/null 2>&1 && hyprctl clients -j 2>/dev/null | " +
            "  grep -iE '\"(class|initialClass)\":[[:space:]]*\"('\"$id\"'|'\"$bin\"')\"' >/dev/null 2>&1; then " +
            "  echo 1; " +
            "else echo 0; fi",
            "sh", stem, binName
        ];
        runningCheckProc.running = true;
    }

    function forceStopApp(appItem) {
        if (!appItem) return;
        const rawId = String(appItem.id || "");
        const stem = rawId.replace(/\.desktop$/i, "");
        const binName = extractExecBinary(appItem);

        forceStopProc.running = false;
        forceStopProc.targetItem = appItem;
        forceStopProc.command = [
            "sh", "-c",
            "id=\"$1\"; bin=\"$2\"; " +
            "if [ -n \"$bin\" ]; then pkill -TERM -ix \"$bin\" 2>/dev/null || true; fi; " +
            "if [ -n \"$id\" ] && [ \"$id\" != \"$bin\" ]; then pkill -TERM -ix \"$id\" 2>/dev/null || true; fi",
            "sh", stem, binName
        ];
        forceStopProc.running = true;
    }

    function uninstallApp(appItem) {
        if (!appItem) return;
        const pkg = root.inspectedPackageName;
        const rawId = String(appItem.id || "");
        const stem = rawId.replace(/\.desktop$/i, "");
        const entry = appItem.entry || resolveDesktopEntry(rawId || appItem.name);
        const filePath = (entry && (entry.filePath || entry.path)) ? String(entry.filePath || entry.path) : "";

        if (pkg && pkg.length > 0) {
            Quickshell.execDetached(["kitty", "-e", "sh", "-c", "sudo pacman -Rns \"$1\"; echo; read -r -p 'Press Enter to close...' _", "sh", pkg]);
        } else if (filePath.indexOf("flatpak") !== -1 && stem.length > 0) {
            Quickshell.execDetached(["kitty", "-e", "sh", "-c", "flatpak uninstall \"$1\"; echo; read -r -p 'Press Enter to close...' _", "sh", stem]);
        } else if (filePath.indexOf("/.local/share/applications/") !== -1) {
            Quickshell.execDetached(["rm", "-f", filePath]);
        }
    }

    function refreshDefaults() {
        defaultsProc.running = false;
        defaultsProc.running = true;
    }

    function refreshPackageSizes() {
        pkgSizesProc.running = false;
        pkgSizesProc.running = true;
    }

    function refreshIconIndex() {
        checkAbsoluteIcons();
        indexThemeIconsProc.running = false;
        indexThemeIconsProc.running = true;
    }

    function checkAbsoluteIcons() {
        const raw = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        const paths = [];
        for (let i = 0; i < raw.length; ++i) {
            const ic = raw[i] ? raw[i].icon : "";
            if (ic && ic.startsWith("/")) paths.push(ic);
        }
        if (paths.length === 0) return;
        verifyAbsoluteIconsProc.running = false;
        verifyAbsoluteIconsProc.command = [
            "sh", "-c",
            "for f in \"$@\"; do [ -f \"$f\" ] && printf '%s\\n' \"$f\"; done",
            "sh"
        ].concat(paths);
        verifyAbsoluteIconsProc.running = true;
    }
    // Coalesce rapid currentApp + currentAppClass property changes into a single call
    Timer {
        id: usageCoalesceTimer
        interval: 50
        repeat: false
        onTriggered: root.recordAppUsage(WellbeingService.currentAppClass, WellbeingService.currentApp)
    }

    Connections {
        target: WellbeingService
        function onCurrentAppChanged() { usageCoalesceTimer.restart(); }
        function onCurrentAppClassChanged() { usageCoalesceTimer.restart(); }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() {
            root.checkAbsoluteIcons();
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: root.nowMs = Date.now()
    }

    Timer {
        id: saveTimer
        interval: 2000
        repeat: false
        onTriggered: {
            recentAdapter.historyJson = JSON.stringify(root.recentHistory || []);
            recentFileView.writeAdapter();
        }
    }

    FileView {
        id: recentFileView
        path: ""

        onLoaded: {
            try {
                const parsed = JSON.parse(recentAdapter.historyJson || "[]");
                if (Array.isArray(parsed) && parsed.length > 0) {
                    root.recentHistory = parsed;
                } else {
                    root.recentHistory = root.seedFromWellbeing();
                    if (root.recentHistory.length > 0) saveTimer.start();
                }
            } catch (e) {
                root.recentHistory = [];
            }
        }

        adapter: JsonAdapter {
            id: recentAdapter
            property string historyJson: "[]"
        }
    }

    Process {
        id: inspectAppProc
        command: ["sh", "-c", ""]
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx).trim();
                const v = line.slice(idx + 1).trim();
                if (k === "RUN") root.inspectedRunning = (v === "1");
                else if (k === "PKG") root.inspectedPackageName = v;
                else if (k === "VER") root.inspectedVersion = v;
                else if (k === "SZ" && v.length > 0) root.inspectedSizeLabel = v;
                else if (k === "SRC" && v.length > 0) root.inspectedSourceLabel = v;
            }
        }
    }

    Process {
        id: runningCheckProc
        command: ["sh", "-c", ""]
        stdout: SplitParser {
            onRead: (line) => {
                const v = line.trim();
                if (v === "1" || v === "0") {
                    root.inspectedRunning = (v === "1");
                }
            }
        }
    }

    Process {
        id: forceStopProc
        property var targetItem: null
        command: ["sh", "-c", ""]
        onExited: recheckTimer.restart()
    }

    Timer {
        id: recheckTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (forceStopProc.targetItem) {
                root.refreshRunningState(forceStopProc.targetItem);
            }
        }
    }

    Process {
        id: inspectStorageProc
        property var nextDataDirs: []
        property var nextCacheDirs: []
        command: ["sh", "-c", ""]
        onStarted: {
            nextDataDirs = [];
            nextCacheDirs = [];
        }
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx).trim();
                const v = line.slice(idx + 1).trim();
                if (k === "APP") root.inspectedAppBytes = Number(v) || 0;
                else if (k === "DATA") root.inspectedUserDataBytes = Number(v) || 0;
                else if (k === "CACHE") root.inspectedCacheBytes = Number(v) || 0;
                else if (k === "DDIR" && v) inspectStorageProc.nextDataDirs.push(v);
                else if (k === "CDIR" && v) inspectStorageProc.nextCacheDirs.push(v);
            }
        }
        onExited: {
            root._inspectedDataDirs = inspectStorageProc.nextDataDirs;
            root._inspectedCacheDirs = inspectStorageProc.nextCacheDirs;
        }
    }

    Process {
        id: clearStorageProc
        property var targetItem: null
        command: ["sh", "-c", ""]
        onExited: {
            if (clearStorageProc.targetItem) root.inspectAppStorage(clearStorageProc.targetItem);
            StorageService.refresh();
        }
    }

    FileView {
        id: permissionsFileView
        path: ""
        blockLoading: true
    }

    Process {
        id: initPermissionsFileProc
        command: ["sh", "-c", "[ -f \"$1\" ] || printf '{}\\n' > \"$1\"", "sh", root.permissionsFilePath]
        onExited: {
            permissionsFileView.path = root.permissionsFilePath;
            try {
                const raw = permissionsFileView.text().trim();
                if (raw.length > 0) {
                    const parsed = JSON.parse(raw);
                    if (parsed && typeof parsed === "object") root.appPermissions = parsed;
                }
            } catch (e) {}
            root._permissionsLoaded = true;
        }
    }

    Timer {
        id: savePermissionsTimer
        interval: 200
        repeat: false
        onTriggered: {
            if (!root._permissionsLoaded) return;
            permissionsFileView.setText(JSON.stringify(root.appPermissions || {}, null, 2));
        }
    }

    FileView {
        id: networkFileView
        path: ""
        property bool ready: false
        onLoaded: {
            try {
                const parsed = JSON.parse(networkAdapter.totalsJson || "{}");
                if (parsed && typeof parsed === "object") root._networkTotals = parsed;
            } catch (e) {
                root._networkTotals = ({});
            }
            ready = true;
        }
        adapter: JsonAdapter {
            id: networkAdapter
            property string totalsJson: "{}"
        }
    }

    Process {
        id: initNetworkFileProc
        command: [
            "sh", "-c",
            "[ -f \"$1\" ] || printf '{\"totalsJson\":\"{}\"}\\n' > \"$1\"",
            "sh", root.networkFilePath
        ]
        onExited: networkFileView.path = root.networkFilePath
    }

    Timer {
        id: saveNetworkTimer
        interval: 5000
        repeat: false
        onTriggered: {
            networkAdapter.totalsJson = JSON.stringify(root._networkTotals || {});
            networkFileView.writeAdapter();
        }
    }

    Process {
        id: netSampleProc
        command: ["ss", "-H", "-tunpi"]
        property var lines: []
        stdout: SplitParser {
            onRead: (line) => netSampleProc.lines.push(line)
        }
        onExited: {
            const buf = netSampleProc.lines;
            netSampleProc.lines = [];
            if (buf.length === 0) return;
            const nextTotals = Object.assign({}, root._networkTotals);
            const nextSockets = {};
            let changed = false;
            let curProc = "";
            let curSock = "";
            for (let i = 0; i < buf.length; ++i) {
                const line = buf[i];
                if (line.length > 0 && line.charAt(0) !== " " && line.charAt(0) !== "\t") {
                    const userMatch = line.match(/users:\(\("([^"]+)",pid=(\d+),fd=(\d+)/);
                    if (userMatch) {
                        curProc = userMatch[1].toLowerCase();
                        curSock = userMatch[2] + ":" + userMatch[3];
                    } else {
                        curProc = "";
                        curSock = "";
                    }
                } else if (curProc !== "" && curSock !== "") {
                    const rxMatch = line.match(/bytes_received:(\d+)/);
                    const txMatch = line.match(/bytes_sent:(\d+)/);
                    const total = (rxMatch ? Number(rxMatch[1]) : 0) + (txMatch ? Number(txMatch[1]) : 0);
                    if (total > 0) {
                        nextSockets[curSock] = total;
                        const prev = root._lastSocketBytes[curSock] || 0;
                        const delta = total >= prev ? (total - prev) : total;
                        if (delta > 0) {
                            nextTotals[curProc] = (nextTotals[curProc] || 0) + delta;
                            changed = true;
                        }
                    }
                }
            }
            root._lastSocketBytes = nextSockets;
            if (changed) {
                root._networkTotals = nextTotals;
                if (!saveNetworkTimer.running) saveNetworkTimer.start();
            }
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: networkFileView.ready
        triggeredOnStart: true
        onTriggered: {
            if (!netSampleProc.running) netSampleProc.running = true;
        }
    }

    Process {
        id: initRecentFileProc
        command: [
            "sh", "-c",
            "[ -f \"$1\" ] || printf '{\"historyJson\":\"[]\"}\\n' > \"$1\"",
            "sh", root.recentFilePath
        ]
        onExited: {
            recentFileView.path = root.recentFilePath;
        }
    }

    Process {
        id: verifyAbsoluteIconsProc
        command: ["sh", "-c", ""]
        property var verified: ({})
        stdout: SplitParser {
            onRead: (line) => {
                const p = line.trim();
                if (p) verifyAbsoluteIconsProc.verified[p] = true;
            }
        }
        onExited: {
            root._existingFiles = verifyAbsoluteIconsProc.verified;
            verifyAbsoluteIconsProc.verified = ({});
        }
    }

    Process {
        id: indexThemeIconsProc
        command: [
            "sh", "-c",
            "find /usr/share/icons /usr/share/pixmaps \"$HOME/.local/share/icons\" /var/lib/flatpak/exports/share/icons " +
            "-type f \\( -name '*.svg' -o -name '*.png' \\) 2>/dev/null | " +
            "awk -F/ '{ " +
            "  file = $NF; sub(/\\.(svg|png)$/, \"\", file); key = tolower(file); " +
            "  score = ($0 ~ /scalable|256|128|96|64|48|pixmaps/) ? 2 : 1; " +
            "  if (score > best[key]) { best[key] = score; path[key] = $0 } " +
            "} END { for (k in path) printf \"%s=%s\\n\", k, path[k] }'"
        ]
        property var map: ({})
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx).trim();
                const v = line.slice(idx + 1).trim();
                if (k && v) indexThemeIconsProc.map[k] = v;
            }
        }
        onExited: {
            root._themeIconMap = indexThemeIconsProc.map;
            indexThemeIconsProc.map = ({});
        }
    }

    Process {
        id: pkgSizesProc
        command: [
            "sh", "-c",
            "{ " +
            "  LC_ALL=C pacman -Qo /usr/share/applications/*.desktop 2>/dev/null | awk '{ " +
            "    n = split($1, a, \"/\"); d = a[n]; sub(/\\.desktop$/, \"\", d); " +
            "    printf \"OWN\\t%s\\t%s\\n\", tolower(d), tolower($(NF-1)) " +
            "  }'; " +
            "  LC_ALL=C pacman -Qi 2>/dev/null | awk '" +
            "  /^Name[ ]*:/ { pkg = tolower($3) } " +
            "  /^Installed Size[ ]*:/ { " +
            "    val = $4; unit = $5; " +
            "    if (unit == \"KiB\") sz = sprintf(\"%.0f KB\", val * 1.024); " +
            "    else if (unit == \"MiB\") sz = sprintf(\"%.2f MB\", val * 1.048576); " +
            "    else if (unit == \"GiB\") sz = sprintf(\"%.2f GB\", val * 1.07374); " +
            "    else sz = val \" \" unit; " +
            "    printf \"PKG\\t%s\\t%s\\n\", pkg, sz " +
            "  }'; " +
            "} | awk -F'\\t' '" +
            "$1 == \"OWN\" { owner[$2] = $3 } " +
            "$1 == \"PKG\" { " +
            "  sz[$2] = $3; " +
            "  base = $2; sub(/-(bin|git|appimage|nightly|desktop)$/, \"\", base); " +
            "  if (!(base in sz)) sz[base] = $3 " +
            "} " +
            "END { " +
            "  for (p in sz) printf \"%s=%s\\n\", p, sz[p]; " +
            "  for (d in owner) if (owner[d] in sz) printf \"%s=%s\\n\", d, sz[owner[d]] " +
            "}'"
        ]
        property var map: ({})
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx).trim();
                const v = line.slice(idx + 1).trim();
                if (k && v) pkgSizesProc.map[k] = v;
            }
        }
        onExited: {
            root._appSizes = pkgSizesProc.map;
            pkgSizesProc.map = ({});
        }
    }

    Process {
        id: defaultsProc
        command: [
            "sh", "-c",
            "b=$(xdg-settings get default-web-browser 2>/dev/null); " +
            "mu=$(xdg-mime query default audio/mpeg 2>/dev/null); " +
            "v=$(xdg-mime query default video/mp4 2>/dev/null); " +
            "f=$(xdg-mime query default inode/directory 2>/dev/null); " +
            "e=$(xdg-mime query default text/plain 2>/dev/null); " +
            "em=$(xdg-mime query default x-scheme-handler/mailto 2>/dev/null); " +
            "printf 'B=%s\\nMU=%s\\nV=%s\\nF=%s\\nE=%s\\nEM=%s\\n' " +
            "\"${b%.desktop}\" \"${mu%.desktop}\" \"${v%.desktop}\" \"${f%.desktop}\" \"${e%.desktop}\" \"${em%.desktop}\""
        ]
        stdout: SplitParser {
            onRead: (line) => {
                const idx = line.indexOf("=");
                if (idx === -1) return;
                const k = line.slice(0, idx);
                const rawId = line.slice(idx + 1).trim();
                if (!rawId) return;
                const entry = resolveDesktopEntry(rawId);
                const label = entry ? entry.name : rawId;
                if (k === "B") {
                    root.defaultBrowserId = rawId;
                    root.defaultBrowserName = label;
                } else if (k === "MU") root.defaultMusicId = rawId;
                else if (k === "V") {
                    root.defaultVideoId = rawId;
                    root.defaultMediaName = label;
                } else if (k === "F") {
                    root.defaultFilesId = rawId;
                    root.defaultFilesName = label;
                } else if (k === "E") root.defaultEditorId = rawId;
                else if (k === "EM") root.defaultEmailId = rawId;
            }
        }
    }

    Component.onCompleted: {
        initRecentFileProc.running = true;
        initNetworkFileProc.running = true;
        initPermissionsFileProc.running = true;
        refreshIconIndex();
        refreshPackageSizes();
        refreshDefaults();
    }
}
