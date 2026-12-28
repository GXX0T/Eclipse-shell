// layers/keyboard/KeyboardLayouts.qml

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: layouts

    property var _loadedCache: ({})
    property var dynamicPcRows: ({})
    property var dynamicLetterRows: ({})
    property string _loadingCode: ""

    readonly property var supportedBuiltins: ({ "de": true, "en": true, "es": true, "fr": true, "it": true, "ja": true, "pl": true, "pt": true, "ru": true, "tr": true, "zh": true })

    function normalizeCode(rawCode) {
        return String(rawCode || "").split(/[_.-]/)[0].trim().toLowerCase();
    }

    function getLayout(rawCode) {
        const code = normalizeCode(rawCode) || "en";
        if (_loadedCache[code]) return _loadedCache[code];
        if (!supportedBuiltins[code]) return null;
        const comp = Qt.createComponent(Qt.resolvedUrl("layouts/" + code + ".qml"));
        if (comp.status !== Component.Ready) return null;
        const obj = comp.createObject(layouts);
        if (!obj) return null;
        const next = Object.assign({}, _loadedCache);
        next[code] = obj;
        _loadedCache = next;
        return obj;
    }

    function ensureLayoutLoaded(rawCode) {
        const code = normalizeCode(rawCode);
        if (!code) return;
        if (supportedBuiltins[code]) { getLayout(code); return; }
        if (dynamicPcRows[code] || _loadingCode === code) return;
        _loadingCode = code;
        xkbProbe.targetCode = code;
        xkbProbe.running = true;
    }

    property Process xkbProbe: Process {
        property string targetCode: ""
        command: [
            "python3", "-c",
            "import json, re, subprocess, sys\n" +
            "lay = sys.argv[1]\n" +
            "out = subprocess.check_output(['xkbcli', 'compile-keymap', '--layout', lay], text=True, stderr=subprocess.DEVNULL)\n" +
            "syms = {}\n" +
            "for m in re.finditer(r'key\\s+<([A-Z0-9]+)>\\s*\\{[^}]*symbols\\[Group1\\]\\s*=\\s*\\[([^\\]]+)\\]', out):\n" +
            "    parts = [p.strip() for p in m.group(2).split(',')]\n" +
            "    syms[m.group(1)] = (parts[0] if parts else '', parts[1] if len(parts) > 1 else '')\n" +
            "print(json.dumps(syms))\n",
            xkbProbe.targetCode
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const code = xkbProbe.targetCode;
                layouts._loadingCode = "";
                try {
                    const enLay = layouts.getLayout("en");
                    const map = JSON.parse(this.text);
                    const pick = (kc, fallback) => {
                        const pair = map[kc];
                        if (!pair || !pair[0] || pair[0].length > 2) return fallback;
                        return { k: pair[0], s: (pair[1] && pair[1].length <= 2) ? pair[1] : pair[0].toUpperCase(), w: 1.0 };
                    };
                    const r1Codes = ["TLDE","AE01","AE02","AE03","AE04","AE05","AE06","AE07","AE08","AE09","AE10","AE11","AE12"];
                    const r2Codes = ["AD01","AD02","AD03","AD04","AD05","AD06","AD07","AD08","AD09","AD10","AD11","AD12","BKSL"];
                    const r3Codes = ["AC01","AC02","AC03","AC04","AC05","AC06","AC07","AC08","AC09","AC10","AC11"];
                    const r4Codes = ["AB01","AB02","AB03","AB04","AB05","AB06","AB07","AB08","AB09","AB10"];
                    const pc1 = r1Codes.map((c, i) => pick(c, enLay.pcRows[0][i])).concat([{ k: "BS", code: "bs", w: 1.85 }]);
                    const pc2 = [{ k: "Tab", code: "tab", w: 1.45 }].concat(r2Codes.map((c, i) => pick(c, enLay.pcRows[1][i + 1])));
                    const pc3 = r3Codes.map((c, i) => pick(c, enLay.pcRows[2][i])).concat([{ k: "Enter", code: "ret", w: 2.15 }]);
                    const pc4 = [{ k: "Shift", code: "shift", w: 2.1 }].concat(r4Codes.map((c, i) => pick(c, enLay.pcRows[3][i + 1]))).concat([{ k: "Shift", code: "shift", w: 2.1 }]);
                    const nextPc = Object.assign({}, layouts.dynamicPcRows);
                    nextPc[code] = [pc1, pc2, pc3, pc4];
                    layouts.dynamicPcRows = nextPc;
                    const nextLt = Object.assign({}, layouts.dynamicLetterRows);
                    nextLt[code] = [
                        r2Codes.slice(0, 10).map((c, i) => ({ k: pick(c, enLay.letterRows[0][i]).k, h: "", v: [] })),
                        r3Codes.slice(0, 9).map((c, i) => ({ k: pick(c, enLay.letterRows[1][i]).k, h: "", v: [] })),
                        r4Codes.slice(0, 7).map((c, i) => ({ k: pick(c, enLay.letterRows[2][i]).k, h: "", v: [] }))
                    ];
                    layouts.dynamicLetterRows = nextLt;
                } catch (e) {}
            }
        }
    }

    readonly property var numberRow: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]

    readonly property var enRow0: [
        {
            k: "q", h: "%", v: ["%", "1"]
        },
        {
            k: "w", h: "\\", v: ["\\", "2"]
        },
        {
            k: "e", h: "|", v: ["è", "é", "ê", "ë", "ē", "ę", "€", "|"]
        },
        {
            k: "r", h: "=", v: ["=", "4"]
        },
        {
            k: "t", h: "[", v: ["þ", "[", "5"]
        },
        {
            k: "y", h: "]", v: ["ÿ", "]", "6"]
        },
        {
            k: "u", h: "<", v: ["ù", "ú", "û", "ü", "ū", "<"]
        },
        {
            k: "i", h: ">", v: ["ì", "ī", "ï", "í", "î", ">"]
        },
        {
            k: "o", h: "{", v: ["ò", "ó", "ô", "ö", "œ", "ø", "õ", "ō", "{"]
        },
        {
            k: "p", h: "}", v: ["}", "0"]
        }
    ]

    readonly property var enRow1: [
        {
            k: "a", h: "@", v: ["à", "á", "â", "ä", "æ", "ã", "å", "ā", "@"]
        },
        {
            k: "s", h: "#", v: ["ß", "ś", "š", "#"]
        },
        {
            k: "d", h: "$", v: ["ð", "$"]
        },
        {
            k: "f", h: "_", v: ["_"]
        },
        {
            k: "g", h: "&", v: ["&"]
        },
        {
            k: "h", h: "-", v: ["-"]
        },
        {
            k: "j", h: "+", v: ["+"]
        },
        {
            k: "k", h: "(", v: ["("]
        },
        {
            k: "l", h: ")", v: ["ł", ")"]
        }
    ]

    readonly property var enRow2: [
        {
            k: "z", h: "*", v: ["ž", "ź", "ż", "*"]
        },
        {
            k: "x", h: "\"", v: ["\""]
        },
        {
            k: "c", h: "'", v: ["ç", "ć", "č", "'"]
        },
        {
            k: "v", h: ":", v: [":"]
        },
        {
            k: "b", h: ";", v: [";"]
        },
        {
            k: "n", h: "!", v: ["ñ", "ń", "!"]
        },
        {
            k: "m", h: "?", v: ["?"]
        }
    ]

    readonly property var ruRow0: [
        {
            k: "й", h: "", v: []
        }, {
            k: "ц", h: "", v: []
        }, {
            k: "у", h: "", v: []
        },
        {
            k: "к", h: "", v: []
        }, {
            k: "е", h: "ё", v: ["ё"]
        }, {
            k: "н", h: "", v: []
        },
        {
            k: "г", h: "", v: []
        }, {
            k: "ш", h: "", v: []
        }, {
            k: "щ", h: "", v: []
        },
        {
            k: "з", h: "", v: []
        }, {
            k: "х", h: "", v: []
        }
    ]

    readonly property var ruRow1: [
        {
            k: "ф", h: "", v: []
        }, {
            k: "ы", h: "", v: []
        }, {
            k: "в", h: "", v: []
        },
        {
            k: "а", h: "", v: []
        }, {
            k: "п", h: "", v: []
        }, {
            k: "р", h: "", v: []
        },
        {
            k: "о", h: "", v: []
        }, {
            k: "л", h: "", v: []
        }, {
            k: "д", h: "", v: []
        },
        {
            k: "ж", h: "", v: []
        }, {
            k: "э", h: "", v: []
        }
    ]

    readonly property var ruRow2: [
        {
            k: "я", h: "", v: []
        }, {
            k: "ч", h: "", v: []
        }, {
            k: "с", h: "", v: []
        },
        {
            k: "м", h: "", v: []
        }, {
            k: "и", h: "", v: []
        }, {
            k: "т", h: "", v: []
        },
        {
            k: "ь", h: "ъ", v: ["ъ"]
        }, {
            k: "б", h: "", v: []
        }, {
            k: "ю", h: "", v: []
        }
    ]

    // Qboard Page 2 (?123) — 4 rows matching Android Qboard

    readonly property var symRow0: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]

    readonly property var symRow1: [
        {
            k: "@", h: "", v: []
        }, {
            k: "#", h: "", v: ["№"]
        }, {
            k: "$", h: "", v: ["€", "£", "¥", "₽", "¢"]
        },
        {
            k: "_", h: "", v: []
        }, {
            k: "&", h: "", v: []
        }, {
            k: "-", h: "", v: ["–", "—", "•"]
        },
        {
            k: "+", h: "", v: ["±"]
        }, {
            k: "(", h: "", v: ["["]
        }, {
            k: ")", h: "", v: ["]"]
        },
        {
            k: "/", h: "", v: ["\\"]
        }
    ]

    readonly property var symRow2: [
        {
            k: "*", h: "", v: ["★"]
        }, {
            k: "\"", h: "", v: ["«", "»", "“", "”"]
        }, {
            k: "'", h: "", v: ["‘", "’"]
        },
        {
            k: ":", h: "", v: []
        }, {
            k: ";", h: "", v: []
        }, {
            k: "!", h: "", v: ["¡"]
        },
        {
            k: "?", h: "", v: ["¿"]
        }
    ]

    // Qboard Page 3 (=\<) — 4 rows matching Android Qboard

    readonly property var sym2Row0: [
        {
            k: "~", h: "", v: []
        }, {
            k: "`", h: "", v: []
        }, {
            k: "|", h: "", v: []
        },
        {
            k: "•", h: "", v: []
        }, {
            k: "√", h: "", v: []
        }, {
            k: "π", h: "", v: []
        },
        {
            k: "÷", h: "", v: []
        }, {
            k: "×", h: "", v: []
        }, {
            k: "§", h: "", v: []
        },
        {
            k: "∆", h: "", v: []
        }
    ]

    readonly property var sym2Row1: [
        {
            k: "£", h: "", v: []
        }, {
            k: "¢", h: "", v: []
        }, {
            k: "€", h: "", v: []
        },
        {
            k: "¥", h: "", v: []
        }, {
            k: "^", h: "", v: []
        }, {
            k: "°", h: "", v: []
        },
        {
            k: "=", h: "", v: ["≠", "≈"]
        }, {
            k: "{", h: "", v: []
        }, {
            k: "}", h: "", v: []
        },
        {
            k: "\\", h: "", v: []
        }
    ]

    readonly property var sym2Row2: [
        {
            k: "%", h: "", v: ["‰"]
        }, {
            k: "©", h: "", v: []
        }, {
            k: "®", h: "", v: []
        },
        {
            k: "™", h: "", v: []
        }, {
            k: "✓", h: "", v: []
        }, {
            k: "[", h: "", v: []
        },
        {
            k: "]", h: "", v: []
        }
    ]

    // Full Desktop / PC Layout Rows (English US & Russian)

    readonly property var pcRow0: [
        {
            k: "Esc", code: "esc", w: 1.1
        },
        {
            k: "F1", code: "f1", w: 1.0
        }, {
            k: "F2", code: "f2", w: 1.0
        },
        {
            k: "F3", code: "f3", w: 1.0
        }, {
            k: "F4", code: "f4", w: 1.0
        },
        {
            k: "F5", code: "f5", w: 1.0
        }, {
            k: "F6", code: "f6", w: 1.0
        },
        {
            k: "F7", code: "f7", w: 1.0
        }, {
            k: "F8", code: "f8", w: 1.0
        },
        {
            k: "F9", code: "f9", w: 1.0
        }, {
            k: "F10", code: "f10", w: 1.0
        },
        {
            k: "F11", code: "f11", w: 1.0
        }, {
            k: "F12", code: "f12", w: 1.0
        },
        {
            k: "PrtSc", code: "prtsc", w: 1.15
        },
        {
            k: "Del", code: "del", w: 1.05
        }
    ]

    readonly property var pcEnRow1: [
        {
            k: "`", s: "~", w: 1.0
        }, {
            k: "1", s: "!", w: 1.0
        }, {
            k: "2", s: "@", w: 1.0
        },
        {
            k: "3", s: "#", w: 1.0
        }, {
            k: "4", s: "$", w: 1.0
        }, {
            k: "5", s: "%", w: 1.0
        },
        {
            k: "6", s: "^", w: 1.0
        }, {
            k: "7", s: "&", w: 1.0
        }, {
            k: "8", s: "*", w: 1.0
        },
        {
            k: "9", s: "(", w: 1.0
        }, {
            k: "0", s: ")", w: 1.0
        }, {
            k: "-", s: "_", w: 1.0
        },
        {
            k: "=", s: "+", w: 1.0
        },
        {
            k: "BS", code: "bs", w: 1.85
        }
    ]

    readonly property var pcEnRow2: [
        {
            k: "Tab", code: "tab", w: 1.45
        },
        {
            k: "q", w: 1.0
        }, {
            k: "w", w: 1.0
        }, {
            k: "e", w: 1.0
        }, {
            k: "r", w: 1.0
        },
        {
            k: "t", w: 1.0
        }, {
            k: "y", w: 1.0
        }, {
            k: "u", w: 1.0
        }, {
            k: "i", w: 1.0
        },
        {
            k: "o", w: 1.0
        }, {
            k: "p", w: 1.0
        },
        {
            k: "[", s: "{", w: 1.0
        }, {
            k: "]", s: "}", w: 1.0
        }, {
            k: "\\", s: "|", w: 1.4
        }
    ]

    readonly property var pcEnRow3: [
        {
            k: "a", w: 1.0
        }, {
            k: "s", w: 1.0
        }, {
            k: "d", w: 1.0
        }, {
            k: "f", w: 1.0
        },
        {
            k: "g", w: 1.0
        }, {
            k: "h", w: 1.0
        }, {
            k: "j", w: 1.0
        }, {
            k: "k", w: 1.0
        },
        {
            k: "l", w: 1.0
        }, {
            k: ";", s: ":", w: 1.0
        }, {
            k: "'", s: "\"", w: 1.0
        },
        {
            k: "Enter", code: "ret", w: 2.15
        }
    ]

    readonly property var pcEnRow4: [
        {
            k: "Shift", code: "shift", w: 2.1
        },
        {
            k: "z", w: 1.0
        }, {
            k: "x", w: 1.0
        }, {
            k: "c", w: 1.0
        }, {
            k: "v", w: 1.0
        },
        {
            k: "b", w: 1.0
        }, {
            k: "n", w: 1.0
        }, {
            k: "m", w: 1.0
        },
        {
            k: ",", s: "<", w: 1.0
        }, {
            k: ".", s: ">", w: 1.0
        }, {
            k: "/", s: "?", w: 1.0
        },
        {
            k: "Shift", code: "shift", w: 2.1
        }
    ]

    readonly property var pcRuRow1: [
        {
            k: "ё", s: "Ё", w: 1.0
        }, {
            k: "1", s: "!", w: 1.0
        }, {
            k: "2", s: "\"", w: 1.0
        },
        {
            k: "3", s: "№", w: 1.0
        }, {
            k: "4", s: ";", w: 1.0
        }, {
            k: "5", s: "%", w: 1.0
        },
        {
            k: "6", s: ":", w: 1.0
        }, {
            k: "7", s: "?", w: 1.0
        }, {
            k: "8", s: "*", w: 1.0
        },
        {
            k: "9", s: "(", w: 1.0
        }, {
            k: "0", s: ")", w: 1.0
        }, {
            k: "-", s: "_", w: 1.0
        },
        {
            k: "=", s: "+", w: 1.0
        },
        {
            k: "BS", code: "bs", w: 1.85
        }
    ]

    readonly property var pcRuRow2: [
        {
            k: "Tab", code: "tab", w: 1.45
        },
        {
            k: "й", w: 1.0
        }, {
            k: "ц", w: 1.0
        }, {
            k: "у", w: 1.0
        }, {
            k: "к", w: 1.0
        },
        {
            k: "е", w: 1.0
        }, {
            k: "н", w: 1.0
        }, {
            k: "г", w: 1.0
        }, {
            k: "ш", w: 1.0
        },
        {
            k: "щ", w: 1.0
        }, {
            k: "з", w: 1.0
        }, {
            k: "х", w: 1.0
        }, {
            k: "ъ", w: 1.0
        },
        {
            k: "\\", s: "/", w: 1.4
        }
    ]

    readonly property var pcRuRow3: [
        {
            k: "ф", w: 1.0
        }, {
            k: "ы", w: 1.0
        }, {
            k: "в", w: 1.0
        }, {
            k: "а", w: 1.0
        },
        {
            k: "п", w: 1.0
        }, {
            k: "р", w: 1.0
        }, {
            k: "о", w: 1.0
        }, {
            k: "л", w: 1.0
        },
        {
            k: "д", w: 1.0
        }, {
            k: "ж", w: 1.0
        }, {
            k: "э", w: 1.0
        },
        {
            k: "Enter", code: "ret", w: 2.15
        }
    ]

    readonly property var pcRuRow4: [
        {
            k: "Shift", code: "shift", w: 2.1
        },
        {
            k: "я", w: 1.0
        }, {
            k: "ч", w: 1.0
        }, {
            k: "с", w: 1.0
        }, {
            k: "м", w: 1.0
        },
        {
            k: "и", w: 1.0
        }, {
            k: "т", w: 1.0
        }, {
            k: "ь", w: 1.0
        }, {
            k: "б", w: 1.0
        },
        {
            k: "ю", w: 1.0
        }, {
            k: ".", s: ",", w: 1.0
        },
        {
            k: "Shift", code: "shift", w: 2.1
        }
    ]

    readonly property var letterRowsByLang: ({
        "en": [enRow0, enRow1, enRow2],
        "ru": [ruRow0, ruRow1, ruRow2]
    })

    readonly property var pcRowsByLang: ({
        "en": [pcEnRow1, pcEnRow2, pcEnRow3, pcEnRow4],
        "ru": [pcRuRow1, pcRuRow2, pcRuRow3, pcRuRow4]
    })

    function letterRow(code, rowIndex) {
        code = normalizeCode(code);
        const lay = getLayout(code);
        if (lay && lay.letterRows) return lay.letterRows[rowIndex] || [];
        if (dynamicLetterRows[code]) return dynamicLetterRows[code][rowIndex] || [];
        const fallback = getLayout("en");
        return fallback ? (fallback.letterRows[rowIndex] || []) : [];
    }

    function pcRow(code, rowIndex) {
        code = normalizeCode(code);
        const lay = getLayout(code);
        if (lay && lay.pcRows) return lay.pcRows[rowIndex] || [];
        if (dynamicPcRows[code]) return dynamicPcRows[code][rowIndex] || [];
        const fallback = getLayout("en");
        return fallback ? (fallback.pcRows[rowIndex] || []) : [];
    }

    function layoutMeta(rawCode) {
        const code = normalizeCode(rawCode);
        const lay = getLayout(code);
        return { code: code, shortLabel: lay ? lay.shortLabel : code.toUpperCase(), title: lay ? lay.title : code.toUpperCase() };
    }

    readonly property var baseEmojiSections: [
        {
            iconName: "mood_fill_24dp.svg",
            title: "SMILEYS & EMOTICONS",
            keywords: "smile smiley happy joy laugh lol lmao haha grin smirk wink blush love heart kiss hug cry sob tear sad frown angry mad rage furious shock surprise wow omg scary fear nervous sweat hot cold sick ill vomit dizzy sleep tired yawn nerd cool sunglasses party celebrate clown ghost skull poop alien robot cat face bubble speech",
            items: [
                "😀", "😃", "😄", "😁", "😆", "🥹", "😅", "😂", "🤣",
                "🥲", "☺️", "😊", "😇", "🙂", "🙃", "😉", "😌", "😍",
                "🥰", "😘", "😗", "😙", "😚", "😋", "😛", "😝", "😜",
                "🤪", "🤨", "🧐", "🤓", "😎", "🥸", "🤩", "🥳", "🙂‍↕️",
                "😏", "😒", "🙂‍↔️", "😞", "😔", "😟", "😕", "🙁", "☹️",
                "😣", "😖", "😫", "😩", "🥺", "😢", "😭", "😮‍💨", "😤",
                "😠", "😡", "🤬", "🤯", "😳", "🥵", "🥶", "😱", "😨",
                "😰", "😥", "😓", "🫣", "🤗", "🫡", "🤔", "🫢", "🤭",
                "🤫", "🤥", "😶", "😶‍🌫️", "😐", "😑", "😬", "🫨", "🫠",
                "🙄", "😯", "😦", "😧", "😮", "😲", "🥱", "😴", "🤤",
                "😪", "😵", "😵‍💫", "🫥", "🤐", "🥴", "🤢", "🤮", "🤧",
                "😷", "🤒", "🤕", "🤑", "🤠", "😈", "👿", "👹", "👺",
                "🤡", "💩", "👻", "💀", "☠️", "👽", "👾", "🤖", "🎃",
                "😺", "😸", "😹", "😻", "😼", "😽", "🙀", "😿", "😾",
                "🫶", "❤️", "🩷", "🧡", "💛", "💚", "💙", "🩵", "💜",
                "🤎", "🖤", "🩶", "🤍", "💔", "❤️‍🔥", "❤️‍🩹", "❣️", "💕",
                "💞", "💓", "💗", "💖", "💘", "💝", "💋", "💯", "💢",
                "💥", "💫", "💦", "💨", "🕳️", "💬", "👁️‍🗨️", "🗨️", "🗯️",
                "💭", "💤"
            ]
        },
        {
            iconName: "emoji_people_24dp.svg",
            title: "PEOPLE",
            keywords: "hand hands gesture wave hi hello bye palm stop high five ok pinch peace victory fingers crossed rock on call me point left right up down middle finger thumbs up down like dislike fist punch clap applause praise pray please handshake nails selfie muscle flex bicep strength ear nose brain heart eye eyes mouth lips baby child kid boy girl man woman person old elderly shrug facepalm police detective guard ninja worker king queen prince princess santa hero wizard vampire zombie walk run dance yoga family couple kiss",
            items: [
                "👋", "🤚", "🖐️", "✋", "🖖", "🫱", "🫲", "🫳", "🫴",
                "🫷", "🫸", "👌", "🤌", "🤏", "✌️", "🤞", "🫰", "🤟",
                "🤘", "🤙", "👈", "👉", "👆", "🖕", "👇", "☝️", "🫵",
                "👍", "👎", "✊", "👊", "🤛", "🤜", "👏", "🙌", "👐",
                "🤲", "🤝", "🙏", "✍️", "💅", "🤳", "💪", "🦾", "🦿",
                "🦵", "🦶", "👂", "🦻", "👃", "🧠", "🫀", "🫁", "🦷",
                "🦴", "👀", "👁️", "👅", "👄", "🫦", "👶", "🧒", "👦",
                "👧", "🧑", "👱", "👨", "🧔", "👩", "🧓", "👴", "👵",
                "🙍", "🙎", "🙅", "🙆", "💁", "🙋", "🧏", "🙇", "🤦",
                "🤷", "👮", "🕵️", "💂", "🥷", "👷", "🫅", "🤴", "👸",
                "👳", "👲", "🧕", "🤵", "👰", "🤰", "🫃", "🫄", "🤱",
                "👼", "🎅", "🤶", "🦸", "🦹", "🧙", "🧚", "🧛", "🧜",
                "🧝", "🧞", "🧟", "🧌", "💆", "💇", "🚶", "🧍", "🧎",
                "🏃", "💃", "🕺", "🕴️", "👯", "🧖", "🧗", "🤺", "🏇",
                "⛷️", "🏂", "🏌️", "🏄", "🚣", "🏊", "⛹️", "🏋️", "🚴",
                "🚵", "🤸", "🤼", "🤽", "🤾", "🤹", "🧘", "🛀", "🛌",
                "👭", "👫", "👬", "💏", "💑", "👨‍👩‍👦", "👨‍👩‍👧", "👪", "👣"
            ]
        },
        {
            iconName: "emoji_nature_fill_24dp.svg",
            title: "ANIMALS & NATURE",
            keywords: "animal animals pet pets dog puppy cat kitten mouse hamster rabbit bunny fox bear panda koala tiger lion cow pig frog monkey ape chicken penguin bird duck eagle owl bat wolf horse unicorn bee bug butterfly snail worm spider scorpion turtle snake dinosaur octopus squid shrimp lobster crab fish dolphin whale shark crocodile gorilla elephant hippo rhino camel giraffe deer paw dragon tree forest plant flower rose sunflower blossom leaf clover mushroom earth globe sun moon star comet fire flame tornado rainbow cloud rain snow winter water ocean wave",
            items: [
                "🐶", "🐱", "🐭", "🐹", "🐰", "🦊", "🐻", "🐼", "🐻‍❄️",
                "🐨", "🐯", "🦁", "🐮", "🐷", "🐽", "🐸", "🐵", "🙈",
                "🙉", "🙊", "🐒", "🐔", "🐧", "🐦", "🐤", "🐣", "🐥",
                "🦆", "🦅", "🦉", "🦇", "🐺", "🐗", "🐴", "🦄", "🐝",
                "🪱", "🐛", "🦋", "🐌", "🐞", "🐜", "🪰", "🪲", "🪳",
                "🦟", "🦗", "🕷️", "🕸️", "🦂", "🐢", "🐍", "🦎", "🦖",
                "🦕", "🐙", "🦑", "🦐", "🦞", "🦀", "🐡", "🐠", "🐟",
                "🐬", "🐳", "🐋", "🦈", "🦭", "🐊", "🐅", "🐆", "🦓",
                "🦍", "🦧", "🦣", "🐘", "🦛", "🦏", "🐪", "🐫", "🦒",
                "🦘", "🦬", "🐃", "🐂", "🐄", "🐎", "🐖", "🐏", "🐑",
                "🦙", "🐐", "🦌", "🐕", "🐩", "🦮", "🐕‍🦺", "🐈", "🐈‍⬛",
                "🪶", "🐓", "🦃", "🦤", "🦚", "🦜", "🦢", "🦩", "🕊️",
                "🐇", "🦝", "🦨", "🦡", "🦫", "🦦", "🦥", "🐁", "🐀",
                "🐿️", "🦔", "🐾", "🐉", "🐲", "🌵", "🎄", "🌲", "🌳",
                "🌴", "🪵", "🌱", "🌿", "☘️", "🍀", "🎍", "🪴", "🎋",
                "🍃", "🍂", "🍁", "🍄", "🐚", "🪨", "🌾", "💐", "🌷",
                "🌹", "🥀", "🪷", "🌺", "🌸", "🌼", "🌻", "🌞", "🌝",
                "🌛", "🌜", "🌚", "🌕", "🌖", "🌗", "🌘", "🌑", "🌒",
                "🌓", "🌔", "🌙", "🌎", "🌍", "🌏", "🪐", "💫", "⭐",
                "🌟", "✨", "⚡", "☄️", "💥", "🔥", "🌪️", "🌈", "☀️",
                "🌤️", "⛅", "🌥️", "☁️", "🌦️", "🌧️", "⛈️", "🌩️", "🌨️",
                "❄️", "☃️", "⛄", "🌬️", "💨", "💧", "💦", "🫧", "☔",
                "☂️", "🌊", "🌫️"
            ]
        },
        {
            iconName: "emoji_food_beverage_fill_24dp.svg",
            title: "FOOD & DRINK",
            keywords: "food drink eat meal snack breakfast lunch dinner dessert fruit grape melon watermelon orange lemon lime banana pineapple mango apple pear peach cherry strawberry blueberry kiwi tomato coconut avocado vegetable eggplant potato carrot corn pepper cucumber broccoli garlic onion peanut mushroom bread croissant baguette pretzel bagel pancake waffle cheese meat chicken steak bacon burger fries pizza hotdog sandwich taco burrito egg cooking soup salad popcorn salt rice curry ramen noodles spaghetti sushi shrimp ice cream donut cookie cake pie chocolate candy honey milk coffee tea wine cocktail beer cheers whiskey soda boba juice ice chopsticks plate fork spoon knife",
            items: [
                "🍇", "🍈", "🍉", "🍊", "🍋", "🍋‍🟩", "🍌", "🍍", "🥭",
                "🍎", "🍏", "🍐", "🍑", "🍒", "🍓", "🫐", "🥝", "🍅",
                "🫒", "🥥", "🥑", "🍆", "🥔", "🥕", "🌽", "🌶️", "🫑",
                "🥒", "🥬", "🥦", "🧄", "🧅", "🥜", "🫘", "🌰", "🫚",
                "🫛", "🍄‍🟫", "🍞", "🥐", "🥖", "🫓", "🥨", "🥯", "🥞",
                "🧇", "🧀", "🍖", "🍗", "🥩", "🥓", "🍔", "🍟", "🍕",
                "🌭", "🥪", "🌮", "🌯", "🫔", "🥙", "🧆", "🥚", "🍳",
                "🥘", "🍲", "🫕", "🥣", "🥗", "🍿", "🧈", "🧂", "🥫",
                "🍱", "🍘", "🍙", "🍚", "🍛", "🍜", "🍝", "🍠", "🍢",
                "🍣", "🍤", "🍥", "🥮", "🍡", "🥟", "🥠", "🥡", "🦀",
                "🦞", "🦐", "🦑", "🦪", "🍦", "🍧", "🍨", "🍩", "🍪",
                "🎂", "🍰", "🧁", "🥧", "🍫", "🍬", "🍭", "🍮", "🍯",
                "🍼", "🥛", "☕", "🫖", "🍵", "🍶", "🍾", "🍷", "🍸",
                "🍹", "🍺", "🍻", "🥂", "🥃", "🫗", "🥤", "🧋", "🧃",
                "🧉", "🧊", "🥢", "🍽️", "🍴", "🥄", "🔪", "🫙", "🏺"
            ]
        },
        {
            iconName: "emoji_transportation_fill_24dp.svg",
            title: "TRAVEL & PLACES",
            keywords: "travel place places trip vacation map compass mountain volcano camping beach desert island park stadium building house home office hospital bank hotel school store factory castle wedding tower statue church mosque temple fountain tent night city sunrise sunset bridge ferris wheel rollercoaster circus train subway metro bus ambulance firetruck police car taxi truck tractor motorcycle bike bicycle scooter skateboard road gas fuel traffic light stop anchor boat ship sailboat ferry airplane flight airport helicopter satellite rocket ufo luggage clock watch timer",
            items: [
                "🌍", "🌎", "🌏", "🌐", "🗺️", "🗾", "🧭", "🏔️", "⛰️",
                "🌋", "🗻", "🏕️", "🏖️", "🏜️", "🏝️", "🏞️", "🏟️", "🏛️",
                "🏗️", "🧱", "🪨", "🪵", "🛖", "🏘️", "🏚️", "🏠", "🏡",
                "🏢", "🏣", "🏤", "🏥", "🏦", "🏨", "🏩", "🏪", "🏫",
                "🏬", "🏭", "🏯", "🏰", "💒", "🗼", "🗽", "⛪", "🕌",
                "🛕", "🕍", "⛩️", "🕋", "⛲", "⛺", "🌁", "🌃", "🏙️",
                "🌄", "🌅", "🌆", "🌇", "🌉", "♨️", "🎠", "🛝", "🎡",
                "🎢", "💈", "🎪", "🚂", "🚃", "🚄", "🚅", "🚆", "🚇",
                "🚈", "🚉", "🚊", "🚝", "🚞", "🚋", "🚌", "🚍", "🚎",
                "🚐", "🚑", "🚒", "🚓", "🚔", "🚕", "🚖", "🚗", "🚘",
                "🚙", "🛻", "🚚", "🚛", "🚜", "🏎️", "🏍️", "🛵", "🦽",
                "🦼", "🛺", "🚲", "🛴", "🛹", "🛼", "🚏", "🛣️", "🛤️",
                "🛢️", "⛽", "🛞", "🚨", "🚥", "🚦", "🛑", "🚧", "⚓",
                "🛟", "⛵", "🛶", "🚤", "🛳️", "⛴️", "🛥️", "🚢", "✈️",
                "🛩️", "🛫", "🛬", "🪂", "💺", "🚁", "🚟", "🚠", "🚡",
                "🛰️", "🚀", "🛸", "🛎️", "🧳", "⌛", "⏳", "⌚", "⏰",
                "⏱️", "⏲️", "🕰️"
            ]
        },
        {
            iconName: "trophy_fill_24dp.svg",
            title: "ACTIVITIES & EVENTS",
            keywords: "activity activities event events holiday halloween christmas fireworks sparkle balloon party confetti celebration ribbon gift present ticket trophy award medal gold silver bronze sport ball soccer football baseball basketball volleyball rugby tennis bowling cricket hockey ping pong badminton boxing martial arts golf ice skate fishing ski sled target dart pool billiards magic game gaming controller joystick casino dice puzzle teddy bear chess cards theater mask art paint palette yarn music note microphone headphones radio saxophone guitar piano trumpet violin drum",
            items: [
                "🎃", "🎄", "🎆", "🎇", "🧨", "✨", "🎈", "🎉", "🎊",
                "🎋", "🎍", "🎎", "🎏", "🎐", "🎑", "🧧", "🎀", "🎁",
                "🎗️", "🎟️", "🎫", "🎖️", "🏆", "🏅", "🥇", "🥈", "🥉",
                "⚽", "⚾", "🥎", "🏀", "🏐", "🏈", "🏉", "🎾", "🥏",
                "🎳", "🏏", "🏑", "🏒", "🥍", "🏓", "🏸", "🥊", "🥋",
                "🥅", "⛳", "⛸️", "🎣", "🤿", "🎽", "🎿", "🛷", "🥌",
                "🎯", "🪀", "🪁", "🔫", "🎱", "🔮", "🪄", "🎮", "🕹️",
                "🎰", "🎲", "🧩", "🧸", "🪅", "🪩", "🪆", "♠️", "♥️",
                "♦️", "♣️", "♟️", "🃏", "🀄", "🎴", "🎭", "🖼️", "🎨",
                "🧵", "🪡", "🧶", "🪢", "🎼", "🎵", "🎶", "🎙️", "🎚️",
                "🎛️", "🎤", "🎧", "📻", "🎷", "🪗", "🎸", "🎹", "🎺",
                "🎻", "🪕", "🥁", "🪘", "🪇", "🪈"
            ]
        },
        {
            iconName: "emoji_objects_fill_24dp.svg",
            title: "OBJECTS",
            keywords: "object objects item thing tool clothes shirt pants dress shoe sneaker boot hat crown glasses ring diamond sound speaker volume bell notification phone mobile smartphone battery plug laptop computer desktop printer keyboard mouse disk movie camera video tv search magnifying glass candle bulb light flashlight book library notebook paper newspaper money cash coin dollar euro yen card credit email mail letter box package pencil pen write memo briefcase folder calendar chart graph pin paperclip scissors trash delete lock unlock key hammer axe tool sword shield wrench screwdriver gear link chain magnet lab science microscope telescope satellite syringe pill medicine door mirror window bed couch chair toilet shower bath soap sponge cart shopping",
            items: [
                "👓", "🕶️", "🥽", "🥼", "🦺", "👔", "👕", "👖", "🧣",
                "🧤", "🧥", "🧦", "👗", "👘", "🥻", "🩱", "🩲", "🩳",
                "👙", "👚", "🪭", "👛", "👜", "👝", "🛍️", "🎒", "🩴",
                "👞", "👟", "🥾", "🥿", "👠", "👡", "🩰", "👢", "🪮",
                "👑", "👒", "🎩", "🎓", "🧢", "🪖", "⛑️", "📿", "💄",
                "💍", "💎", "🔇", "🔈", "🔉", "🔊", "📢", "📣", "📯",
                "🔔", "🔕", "📱", "📲", "☎️", "📞", "📟", "📠", "🔋",
                "🪫", "🔌", "💻", "🖥️", "🖨️", "⌨️", "🖱️", "🖲️", "💽",
                "💾", "💿", "📀", "🧮", "🎥", "🎞️", "📽️", "🎬", "📺",
                "📷", "📸", "📹", "📼", "🔍", "🔎", "🕯️", "💡", "🔦",
                "🏮", "🪔", "📔", "📕", "📖", "📗", "📘", "📙", "📚",
                "📓", "📒", "📃", "📜", "📄", "📰", "🗞️", "📑", "🔖",
                "🏷️", "💰", "🪙", "💴", "💵", "💶", "💷", "💸", "💳",
                "🧾", "💹", "✉️", "📧", "📨", "📩", "📤", "📥", "📦",
                "📫", "📪", "📬", "📭", "📮", "🗳️", "✏️", "✒️", "🖋️",
                "🖊️", "🖌️", "🖍️", "📝", "💼", "📁", "📂", "🗂️", "📅",
                "📆", "🗒️", "🗓️", "📇", "📈", "📉", "📊", "📋", "📌",
                "📍", "📎", "🖇️", "📏", "📐", "✂️", "🗃️", "🗄️", "🗑️",
                "🔒", "🔓", "🔏", "🔐", "🔑", "🗝️", "🔨", "🪓", "⛏️",
                "⚒️", "🛠️", "🗡️", "⚔️", "💣", "🪃", "🏹", "🛡️", "🪚",
                "🔧", "🪛", "🔩", "⚙️", "🗜️", "⚖️", "🦯", "🔗", "⛓️‍💥",
                "⛓️", "🪝", "🧰", "🧲", "🪜", "⚗️", "🧪", "🧫", "🧬",
                "🔬", "🔭", "📡", "💉", "🩸", "💊", "🩹", "🩼", "🩺",
                "🩻", "🚪", "🛗", "🪞", "🪟", "🛏️", "🛋️", "🪑", "🚽",
                "🪠", "🚿", "🛁", "🪤", "🪒", "🧴", "🧷", "🧹", "🧺",
                "🧻", "🪣", "🧼", "🫧", "🪥", "🧽", "🧯", "🛒", "🚬",
                "⚰️", "🪦", "⚱️", "🗿", "🪧", "🪪"
            ]
        },
        {
            iconName: "emoji_symbols_24dp.svg",
            title: "SYMBOLS",
            keywords: "symbol symbols sign icon atm wheelchair restroom warning alert danger stop prohibited no radioactive biohazard arrow up down left right back refresh religion cross star crescent peace zodiac aries taurus gemini cancer leo virgo libra scorpio sagittarius capricorn aquarius pisces play pause stop record wifi signal vibration mute female male transgender math plus minus multiply divide equals infinity question exclamation currency dollar recycle check checkmark ok yes cross cancel no copyright trademark number digit zero one two three four five six seven eight nine ten alphabet letter button circle dot square diamond triangle",
            items: [
                "🏧", "🚮", "🚰", "♿", "🚹", "🚺", "🚻", "🚼", "🚾",
                "🛂", "🛃", "🛄", "🛅", "⚠️", "🚸", "⛔", "🚫", "🚳",
                "🚭", "🚯", "🚱", "🚷", "📵", "🔞", "☢️", "☣️", "⬆️",
                "↗️", "➡️", "↘️", "⬇️", "↙️", "⬅️", "↖️", "↕️", "↔️",
                "↩️", "↪️", "⤴️", "⤵️", "🔃", "🔄", "🔙", "🔚", "🔛",
                "🔜", "🔝", "🛐", "⚛️", "🕉️", "✡️", "☸️", "☯️", "✝️",
                "☦️", "☪️", "☮️", "🕎", "🔯", "🪯", "♈", "♉", "♊",
                "♋", "♌", "♍", "♎", "♏", "♐", "♑", "♒", "♓",
                "⛎", "🔀", "🔁", "🔂", "▶️", "⏩", "⏭️", "⏯️", "◀️",
                "⏪", "⏮️", "🔼", "⏫", "🔽", "⏬", "⏸️", "⏹️", "⏺️",
                "⏏️", "🎦", "🔅", "🔆", "📶", "🛜", "📳", "📴", "♀️",
                "♂️", "⚧️", "✖️", "➕", "➖", "➗", "🟰", "♾️", "‼️",
                "⁉️", "❓", "❔", "❕", "❗", "〰️", "💱", "💲", "⚕️",
                "♻️", "⚜️", "🔱", "📛", "🔰", "⭕", "✅", "☑️", "✔️",
                "❌", "❎", "➰", "➿", "〽️", "✳️", "✴️", "❇️", "©️",
                "®️", "™️", "#️⃣", "*️⃣", "0️⃣", "1️⃣", "2️⃣", "3️⃣", "4️⃣",
                "5️⃣", "6️⃣", "7️⃣", "8️⃣", "9️⃣", "🔟", "🔠", "🔡", "🔢",
                "🔣", "🔤", "🅰️", "🆎", "🅱️", "🆑", "🆒", "🆓", "ℹ️",
                "🆔", "Ⓜ️", "🆕", "🆖", "🅾️", "🆗", "🅿️", "🆘", "🆙",
                "🆚", "🈁", "🈂️", "🈷️", "🈶", "🈯", "🉐", "🈹", "🈚",
                "🈲", "🉑", "🈸", "🈴", "🈳", "㊗️", "㊙️", "🈺", "🈵",
                "🔴", "🟠", "🟡", "🟢", "🔵", "🟣", "🟤", "⚫", "⚪",
                "🟥", "🟧", "🟨", "🟩", "🟦", "🟪", "🟫", "⬛", "⬜",
                "◼️", "◻️", "◾", "◽", "▪️", "▫️", "🔶", "🔷", "🔸",
                "🔹", "🔺", "🔻", "💠", "🔘", "🔳", "🔲"
            ]
        },
        {
            iconName: "flag_fill_24dp.svg",
            title: "FLAGS",
            keywords: "flag flags country countries nation nations banner pride rainbow trans pirate checkered finish world international usa america uk britain england scotland wales canada australia france germany italy spain russia ukraine japan china korea india brazil mexico",
            items: [
                "🏁", "🚩", "🎌", "🏴", "🏳️", "🏳️‍🌈", "🏳️‍⚧️", "🏴‍☠️", "🇦🇨",
                "🇦🇩", "🇦🇪", "🇦🇫", "🇦🇬", "🇦🇮", "🇦🇱", "🇦🇲", "🇦🇴", "🇦🇶",
                "🇦🇷", "🇦🇸", "🇦🇹", "🇦🇺", "🇦🇼", "🇦🇽", "🇦🇿", "🇧🇦", "🇧🇧",
                "🇧🇩", "🇧🇪", "🇧🇫", "🇧🇬", "🇧🇭", "🇧🇮", "🇧🇯", "🇧🇱", "🇧🇲",
                "🇧🇳", "🇧🇴", "🇧🇶", "🇧🇷", "🇧🇸", "🇧🇹", "🇧🇻", "🇧🇼", "🇧🇾",
                "🇧🇿", "🇨🇦", "🇨🇨", "🇨🇩", "🇨🇫", "🇨🇬", "🇨🇭", "🇨🇮", "🇨🇰",
                "🇨🇱", "🇨🇲", "🇨🇳", "🇨🇴", "🇨🇵", "🇨🇷", "🇨🇺", "🇨🇻", "🇨🇼",
                "🇨🇽", "🇨🇾", "🇨🇿", "🇩🇪", "🇩🇬", "🇩🇯", "🇩🇰", "🇩🇲", "🇩🇴",
                "🇩🇿", "🇪🇦", "🇪🇨", "🇪🇪", "🇪🇬", "🇪🇭", "🇪🇷", "🇪🇸", "🇪🇹",
                "🇪🇺", "🇫🇮", "🇫🇯", "🇫🇰", "🇫🇲", "🇫🇴", "🇫🇷", "🇬🇦", "🇬🇧",
                "🇬🇩", "🇬🇪", "🇬🇫", "🇬🇬", "🇬🇭", "🇬🇮", "🇬🇱", "🇬🇲", "🇬🇳",
                "🇬🇵", "🇬🇶", "🇬🇷", "🇬🇸", "🇬🇹", "🇬🇺", "🇬🇼", "🇬🇾", "🇭🇰",
                "🇭🇲", "🇭🇳", "🇭🇷", "🇭🇹", "🇭🇺", "🇮🇨", "🇮🇩", "🇮🇪", "🇮🇱",
                "🇮🇲", "🇮🇳", "🇮🇴", "🇮🇶", "🇮🇷", "🇮🇸", "🇮🇹", "🇯🇪", "🇯🇲",
                "🇯🇴", "🇯🇵", "🇰🇪", "🇰🇬", "🇰🇭", "🇰🇮", "🇰🇲", "🇰🇳", "🇰🇵",
                "🇰🇷", "🇰🇼", "🇰🇾", "🇰🇿", "🇱🇦", "🇱🇧", "🇱🇨", "🇱🇮", "🇱🇰",
                "🇱🇷", "🇱🇸", "🇱🇹", "🇱🇺", "🇱🇻", "🇱🇾", "🇲🇦", "🇲🇨", "🇲🇩",
                "🇲🇪", "🇲🇫", "🇲🇬", "🇲🇭", "🇲🇰", "🇲🇱", "🇲🇲", "🇲🇳", "🇲🇴",
                "🇲🇵", "🇲🇶", "🇲🇷", "🇲🇸", "🇲🇹", "🇲🇺", "🇲🇻", "🇲🇼", "🇲🇽",
                "🇲🇾", "🇲🇿", "🇳🇦", "🇳🇨", "🇳🇪", "🇳🇫", "🇳🇬", "🇳🇮", "🇳🇱",
                "🇳🇴", "🇳🇵", "🇳🇷", "🇳🇺", "🇳🇿", "🇴🇲", "🇵🇦", "🇵🇪", "🇵🇫",
                "🇵🇬", "🇵🇭", "🇵🇰", "🇵🇱", "🇵🇲", "🇵🇳", "🇵🇷", "🇵🇸", "🇵🇹",
                "🇵🇼", "🇵🇾", "🇶🇦", "🇷🇪", "🇷🇴", "🇷🇸", "🇷🇺", "🇷🇼", "🇸🇦",
                "🇸🇧", "🇸🇨", "🇸🇩", "🇸🇪", "🇸🇬", "🇸🇭", "🇸🇮", "🇸🇯", "🇸🇰",
                "🇸🇱", "🇸🇲", "🇸🇳", "🇸🇴", "🇸🇷", "🇸🇸", "🇸🇹", "🇸🇻", "🇸🇽",
                "🇸🇾", "🇸🇿", "🇹🇦", "🇹🇨", "🇹🇩", "🇹🇫", "🇹🇬", "🇹🇭", "🇹🇯",
                "🇹🇰", "🇹🇱", "🇹🇲", "🇹🇳", "🇹🇴", "🇹🇷", "🇹🇹", "🇹🇻", "🇹🇼",
                "🇹🇿", "🇺🇦", "🇺🇬", "🇺🇲", "🇺🇳", "🇺🇸", "🇺🇾", "🇺🇿", "🇻🇦",
                "🇻🇨", "🇻🇪", "🇻🇬", "🇻🇮", "🇻🇳", "🇻🇺", "🇼🇫", "🇼🇸", "🇽🇰",
                "🇾🇪", "🇾🇹", "🇿🇦", "🇿🇲", "🇿🇼", "🏴󠁧󠁢󠁥󠁮󠁧󠁿", "🏴󠁧󠁢󠁳󠁣󠁴󠁿", "🏴󠁧󠁢󠁷󠁬󠁳󠁿"
            ]
        }
    ]
}
