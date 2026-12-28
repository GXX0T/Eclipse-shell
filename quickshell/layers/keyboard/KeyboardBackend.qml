// layers/keyboard/KeyboardBackend.qml
import QtQuick
import Quickshell

QtObject {
    id: backend
    property bool _warnedMissing: false

    function send(mode, arg) {
        const shouldWarn = !_warnedMissing ? "1" : "0";
        _warnedMissing = true;
        Quickshell.execDetached([
            "sh", "-c",
            "if command -v wtype >/dev/null 2>&1; then " +
            "  if [ \"$1\" = 'text' ]; then wtype -- \"$2\"; " +
            "  elif [ \"$1\" = 'key' ]; then wtype -k \"$2\"; " +
            "  elif [ \"$1\" = 'combo' ]; then wtype $2; " +
            "  elif [ \"$1\" = 'bs' ]; then wtype -k BackSpace; " +
            "  elif [ \"$1\" = 'ret' ]; then wtype -k Return; " +
            "  elif [ \"$1\" = 'left' ]; then wtype -k Left; " +
            "  elif [ \"$1\" = 'right' ]; then wtype -k Right; fi; " +
            "elif command -v dotool >/dev/null 2>&1; then " +
            "  if [ \"$1\" = 'text' ]; then printf 'type %s\\n' \"$2\" | dotool; " +
            "  elif [ \"$1\" = 'key' ]; then printf 'key %s\\n' \"$2\" | dotool; " +
            "  elif [ \"$1\" = 'bs' ]; then printf 'key backspace\\n' | dotool; " +
            "  elif [ \"$1\" = 'ret' ]; then printf 'key enter\\n' | dotool; " +
            "  elif [ \"$1\" = 'left' ]; then printf 'key left\\n' | dotool; " +
            "  elif [ \"$1\" = 'right' ]; then printf 'key right\\n' | dotool; fi; " +
            "elif command -v ydotool >/dev/null 2>&1; then " +
            "  if [ \"$1\" = 'text' ]; then ydotool type -- \"$2\"; " +
            "  elif [ \"$1\" = 'bs' ]; then ydotool key 14:1 14:0; " +
            "  elif [ \"$1\" = 'ret' ]; then ydotool key 28:1 28:0; " +
            "  elif [ \"$1\" = 'left' ]; then ydotool key 105:1 105:0; " +
            "  elif [ \"$1\" = 'right' ]; then ydotool key 106:1 106:0; fi; " +
            "elif [ \"$3\" = '1' ]; then " +
            "  notify-send -a 'On-Screen Keyboard' 'Install wtype' 'Run: sudo pacman -S wtype to type into desktop apps' >/dev/null 2>&1 || true; " +
            "fi",
            "sh", mode, arg || "", shouldWarn
        ]);
    }

    function sendBackspaceBatch(count) {
        if (count <= 0) return;
        if (count === 1) { send("bs", ""); return; }
        const shouldWarn = !_warnedMissing ? "1" : "0";
        _warnedMissing = true;
        const cmd = count <= 5
            ? "wtype " + "BackSpace ".repeat(count).trim()
            : "for i in $(seq 1 " + count + "); do wtype -k BackSpace; done";
        Quickshell.execDetached([
            "sh", "-c",
            "if command -v wtype >/dev/null 2>&1; then " + cmd + "; " +
            "elif command -v dotool >/dev/null 2>&1; then " +
            "  for i in $(seq 1 " + count + "); do printf 'key backspace\\n' | dotool; done; " +
            "elif command -v ydotool >/dev/null 2>&1; then " +
            "  for i in $(seq 1 " + count + "); do ydotool key 14:1 14:0; done; " +
            "elif [ \"$1\" = '1' ]; then " +
            "  notify-send -a 'On-Screen Keyboard' 'Install wtype' 'Run: sudo pacman -S wtype to type into desktop apps' >/dev/null 2>&1 || true; " +
            "fi",
            "sh", shouldWarn
        ]);
    }

    function sendCombo(keyName, ctrl, alt, shift) {
        let args = "";
        if (ctrl) args += "-M ctrl ";
        if (alt) args += "-M alt ";
        if (shift) args += "-M shift ";
        args += "-k " + keyName + " ";
        if (shift) args += "-m shift ";
        if (alt) args += "-m alt ";
        if (ctrl) args += "-m ctrl ";
        send("combo", args.trim());
    }
}
