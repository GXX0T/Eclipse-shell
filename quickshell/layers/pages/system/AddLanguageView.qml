// layers/pages/system/AddLanguageView.qml

import QtQuick
import Quickshell
import Quickshell.Io
import "../../.."
import "../../../config"
import "../../../components"
import "../../../M3"

Column {
    id: addLangRoot
    width: parent ? parent.width : 540
    spacing: Properties.sys.grid.xl

    property var activeLanguages: []
    signal languageSelected(string code, string title)

    property var availableLanguages: [
        {
            code: "en_US.UTF-8", title: "English (United States)", subtitle: "English"
        },
        {
            code: "ru_RU.UTF-8", title: "Русский (Россия)", subtitle: "Russian"
        }
    ]

    function isAlreadyAdded(code) {
        if (!Array.isArray(activeLanguages)) return false;
        const base = String(code).split(".")[0];
        for (let i = 0; i < activeLanguages.length; ++i) {
            if (activeLanguages[i] && String(activeLanguages[i].code).split(".")[0] === base) return true;
        }
        return false;
    }

    Process {
        id: loadLocalesProc
        property string buffer: ""

        command: [
            "sh", "-c",
            "python3 -c '\n" +
            "import os, json, subprocess\n" +
            "LANG_NAMES = {\n" +
            "  \"aa\":(\"Afar\",\"Afar\"),\"ab\":(\"Аҧсуа\",\"Abkhazian\"),\"af\":(\"Afrikaans\",\"Afrikaans\"),\"am\":(\"አማርኛ\",\"Amharic\"),\n" +
            "  \"an\":(\"Aragonés\",\"Aragonese\"),\"ar\":(\"العربية\",\"Arabic\"),\"as\":(\"অসমীয়া\",\"Assamese\"),\"ast\":(\"Asturianu\",\"Asturian\"),\n" +
            "  \"az\":(\"Azərbaycan\",\"Azerbaijani\"),\"ba\":(\"Башҡорт\",\"Bashkir\"),\"be\":(\"Беларуская\",\"Belarusian\"),\"bg\":(\"Български\",\"Bulgarian\"),\n" +
            "  \"bn\":(\"বাংলা\",\"Bengali\"),\"bo\":(\"བོད་སྐད\",\"Tibetan\"),\"br\":(\"Brezhoneg\",\"Breton\"),\"bs\":(\"Bosanski\",\"Bosnian\"),\n" +
            "  \"ca\":(\"Català\",\"Catalan\"),\"ce\":(\"Нохчийн\",\"Chechen\"),\"cs\":(\"Čeština\",\"Czech\"),\"cv\":(\"Чӑвашла\",\"Chuvash\"),\n" +
            "  \"cy\":(\"Cymraeg\",\"Welsh\"),\"da\":(\"Dansk\",\"Danish\"),\"de\":(\"Deutsch\",\"German\"),\"dv\":(\"ދިވެހި\",\"Divehi\"),\n" +
            "  \"dz\":(\"རྫོང་ཁ\",\"Dzongkha\"),\"el\":(\"Ελληνικά\",\"Greek\"),\"en\":(\"English\",\"English\"),\"eo\":(\"Esperanto\",\"Esperanto\"),\n" +
            "  \"es\":(\"Español\",\"Spanish\"),\"et\":(\"Eesti\",\"Estonian\"),\"eu\":(\"Euskara\",\"Basque\"),\"fa\":(\"فارسی\",\"Persian\"),\n" +
            "  \"fi\":(\"Suomi\",\"Finnish\"),\"fo\":(\"Føroyskt\",\"Faroese\"),\"fr\":(\"Français\",\"French\"),\"fy\":(\"Frysk\",\"Western Frisian\"),\n" +
            "  \"ga\":(\"Gaeilge\",\"Irish\"),\"gd\":(\"Gàidhlig\",\"Scottish Gaelic\"),\"gl\":(\"Galego\",\"Galician\"),\"gu\":(\"ગુજરાતી\",\"Gujarati\"),\n" +
            "  \"gv\":(\"Gaelg\",\"Manx\"),\"ha\":(\"Hausa\",\"Hausa\"),\"he\":(\"עברית\",\"Hebrew\"),\"hi\":(\"हिन्दी\",\"Hindi\"),\n" +
            "  \"hr\":(\"Hrvatski\",\"Croatian\"),\"hsb\":(\"Hornjoserbšćina\",\"Upper Sorbian\"),\"ht\":(\"Kreyòl ayisyen\",\"Haitian Creole\"),\n" +
            "  \"hu\":(\"Magyar\",\"Hungarian\"),\"hy\":(\"Հայերեն\",\"Armenian\"),\"ia\":(\"Interlingua\",\"Interlingua\"),\"id\":(\"Indonesia\",\"Indonesian\"),\n" +
            "  \"ig\":(\"Igbo\",\"Igbo\"),\"is\":(\"Íslenska\",\"Icelandic\"),\"it\":(\"Italiano\",\"Italian\"),\"ja\":(\"日本語\",\"Japanese\"),\n" +
            "  \"ka\":(\"ქართული\",\"Georgian\"),\"kk\":(\"Қазақ тілі\",\"Kazakh\"),\"kl\":(\"Kalaallisut\",\"Kalaallisut\"),\"km\":(\"ខ្មែរ\",\"Khmer\"),\n" +
            "  \"kn\":(\"ಕನ್ನಡ\",\"Kannada\"),\"ko\":(\"한국어\",\"Korean\"),\"ku\":(\"Kurdî\",\"Kurdish\"),\"kw\":(\"Kernewek\",\"Cornish\"),\n" +
            "  \"ky\":(\"Кыргызча\",\"Kyrgyz\"),\"lb\":(\"Lëtzebuergesch\",\"Luxembourgish\"),\"lg\":(\"Luganda\",\"Ganda\"),\"lo\":(\"ລາວ\",\"Lao\"),\n" +
            "  \"lt\":(\"Lietuvių\",\"Lithuanian\"),\"lv\":(\"Latviešu\",\"Latvian\"),\"mg\":(\"Malagasy\",\"Malagasy\"),\"mi\":(\"Māori\",\"Māori\"),\n" +
            "  \"mk\":(\"Македонски\",\"Macedonian\"),\"ml\":(\"മലയാളം\",\"Malayalam\"),\"mn\":(\"Монгол\",\"Mongolian\"),\"mr\":(\"मराठी\",\"Marathi\"),\n" +
            "  \"ms\":(\"Melayu\",\"Malay\"),\"mt\":(\"Malti\",\"Maltese\"),\"my\":(\"မြန်မာ\",\"Burmese\"),\"nb\":(\"Norsk bokmål\",\"Norwegian Bokmål\"),\n" +
            "  \"ne\":(\"नेपाली\",\"Nepali\"),\"nl\":(\"Nederlands\",\"Dutch\"),\"nn\":(\"Norsk nynorsk\",\"Norwegian Nynorsk\"),\"oc\":(\"Occitan\",\"Occitan\"),\n" +
            "  \"om\":(\"Oromoo\",\"Oromo\"),\"or\":(\"ଓଡ଼ିଆ\",\"Odia\"),\"os\":(\"Ирон\",\"Ossetic\"),\"pa\":(\"ਪੰਜਾਬੀ\",\"Punjabi\"),\n" +
            "  \"pl\":(\"Polski\",\"Polish\"),\"ps\":(\"پښتو\",\"Pashto\"),\"pt\":(\"Português\",\"Portuguese\"),\"ro\":(\"Română\",\"Romanian\"),\n" +
            "  \"ru\":(\"Русский\",\"Russian\"),\"rw\":(\"Kinyarwanda\",\"Kinyarwanda\"),\"sa\":(\"संस्कृतम्\",\"Sanskrit\"),\"sc\":(\"Sardu\",\"Sardinian\"),\n" +
            "  \"sd\":(\"سنڌي\",\"Sindhi\"),\"se\":(\"Davvisámegiella\",\"Northern Sami\"),\"si\":(\"සිංහල\",\"Sinhala\"),\"sk\":(\"Slovenčina\",\"Slovak\"),\n" +
            "  \"sl\":(\"Slovenščina\",\"Slovenian\"),\"so\":(\"Soomaali\",\"Somali\"),\"sq\":(\"Shqip\",\"Albanian\"),\"sr\":(\"Српски\",\"Serbian\"),\n" +
            "  \"sv\":(\"Svenska\",\"Swedish\"),\"sw\":(\"Kiswahili\",\"Swahili\"),\"ta\":(\"தமிழ்\",\"Tamil\"),\"te\":(\"తెలుగు\",\"Telugu\"),\n" +
            "  \"tg\":(\"Тоҷикӣ\",\"Tajik\"),\"th\":(\"ไทย\",\"Thai\"),\"ti\":(\"ትግርኛ\",\"Tigrinya\"),\"tk\":(\"Türkmen\",\"Turkmen\"),\n" +
            "  \"tl\":(\"Tagalog\",\"Tagalog\"),\"tr\":(\"Türkçe\",\"Turkish\"),\"tt\":(\"Татар\",\"Tatar\"),\"ug\":(\"ئۇيغۇرچە\",\"Uyghur\"),\n" +
            "  \"uk\":(\"Українська\",\"Ukrainian\"),\"ur\":(\"اردو\",\"Urdu\"),\"uz\":(\"Oʻzbek\",\"Uzbek\"),\"vi\":(\"Tiếng Việt\",\"Vietnamese\"),\n" +
            "  \"wa\":(\"Walon\",\"Walloon\"),\"wo\":(\"Wolof\",\"Wolof\"),\"xh\":(\"isiXhosa\",\"Xhosa\"),\"yi\":(\"ייִדיש\",\"Yiddish\"),\n" +
            "  \"yo\":(\"Yorùbá\",\"Yoruba\"),\"zh\":(\"中文\",\"Chinese\"),\"zu\":(\"isiZulu\",\"Zulu\")\n" +
            "}\n" +
            "REGIONS = {\n" +
            "  \"AE\":\"United Arab Emirates\",\"AM\":\"Armenia\",\"AR\":\"Argentina\",\"AT\":\"Austria\",\"AU\":\"Australia\",\"AZ\":\"Azerbaijan\",\n" +
            "  \"BA\":\"Bosnia & Herzegovina\",\"BD\":\"Bangladesh\",\"BE\":\"Belgium\",\"BG\":\"Bulgaria\",\"BR\":\"Brazil\",\"BY\":\"Belarus\",\n" +
            "  \"CA\":\"Canada\",\"CH\":\"Switzerland\",\"CL\":\"Chile\",\"CN\":\"China\",\"CO\":\"Colombia\",\"CZ\":\"Czechia\",\"DE\":\"Germany\",\n" +
            "  \"DK\":\"Denmark\",\"DZ\":\"Algeria\",\"EE\":\"Estonia\",\"EG\":\"Egypt\",\"ES\":\"Spain\",\"FI\":\"Finland\",\"FR\":\"France\",\n" +
            "  \"GB\":\"United Kingdom\",\"GE\":\"Georgia\",\"GR\":\"Greece\",\"HK\":\"Hong Kong\",\"HR\":\"Croatia\",\"HU\":\"Hungary\",\"ID\":\"Indonesia\",\n" +
            "  \"IE\":\"Ireland\",\"IL\":\"Israel\",\"IN\":\"India\",\"IQ\":\"Iraq\",\"IR\":\"Iran\",\"IS\":\"Iceland\",\"IT\":\"Italy\",\"JP\":\"Japan\",\n" +
            "  \"KG\":\"Kyrgyzstan\",\"KH\":\"Cambodia\",\"KR\":\"South Korea\",\"KZ\":\"Kazakhstan\",\"LA\":\"Laos\",\"LK\":\"Sri Lanka\",\"LT\":\"Lithuania\",\n" +
            "  \"LU\":\"Luxembourg\",\"LV\":\"Latvia\",\"MA\":\"Morocco\",\"MD\":\"Moldova\",\"ME\":\"Montenegro\",\"MK\":\"North Macedonia\",\"MN\":\"Mongolia\",\n" +
            "  \"MX\":\"Mexico\",\"MY\":\"Malaysia\",\"NG\":\"Nigeria\",\"NL\":\"Netherlands\",\"NO\":\"Norway\",\"NP\":\"Nepal\",\"NZ\":\"New Zealand\",\n" +
            "  \"PE\":\"Peru\",\"PH\":\"Philippines\",\"PK\":\"Pakistan\",\"PL\":\"Poland\",\"PT\":\"Portugal\",\"RO\":\"Romania\",\"RS\":\"Serbia\",\n" +
            "  \"RU\":\"Russia\",\"SA\":\"Saudi Arabia\",\"SE\":\"Sweden\",\"SG\":\"Singapore\",\"SI\":\"Slovenia\",\"SK\":\"Slovakia\",\"TH\":\"Thailand\",\n" +
            "  \"TJ\":\"Tajikistan\",\"TM\":\"Turkmenistan\",\"TR\":\"Turkey\",\"TW\":\"Taiwan\",\"UA\":\"Ukraine\",\"US\":\"United States\",\"UZ\":\"Uzbekistan\",\n" +
            "  \"VE\":\"Venezuela\",\"VN\":\"Vietnam\",\"ZA\":\"South Africa\"\n" +
            "}\n" +
            "raw = []\n" +
            "if os.path.exists(\"/usr/share/i18n/SUPPORTED\"):\n" +
            "  for l in open(\"/usr/share/i18n/SUPPORTED\"):\n" +
            "    tok = l.strip().split()[0] if l.strip() else \"\"\n" +
            "    if \"UTF-8\" in tok: raw.append(tok)\n" +
            "else:\n" +
            "  out = subprocess.check_output([\"locale\", \"-a\"], stderr=subprocess.DEVNULL).decode()\n" +
            "  for l in out.splitlines():\n" +
            "    if \"utf8\" in l.lower() or \"utf-8\" in l.lower(): raw.append(l.strip())\n" +
            "seen = set()\n" +
            "items = []\n" +
            "for loc in raw:\n" +
            "  base = loc.split(\".\")[0].split(\"@\")[0]\n" +
            "  if \"_\" not in base or base in seen: continue\n" +
            "  seen.add(base)\n" +
            "  lang, reg = base.split(\"_\", 1)\n" +
            "  nat, eng = LANG_NAMES.get(lang, (lang.upper(), lang.upper()))\n" +
            "  rname = REGIONS.get(reg, reg)\n" +
            "  items.append({\"code\": base + \".UTF-8\", \"title\": f\"{nat} ({rname})\", \"subtitle\": f\"{eng} • {base}\"})\n" +
            "items.sort(key=lambda x: x[\"subtitle\"])\n" +
            "print(json.dumps(items, ensure_ascii=False))\n" +
            "'"
        ]

        stdout: SplitParser {
            splitMarker: ""
            onRead: (chunk) => loadLocalesProc.buffer += chunk
        }

        onExited: (code) => {
            if (code !== 0 || loadLocalesProc.buffer.trim() === "") return;
            try {
                const parsed = JSON.parse(loadLocalesProc.buffer);
                if (Array.isArray(parsed) && parsed.length > 0) {
                    addLangRoot.availableLanguages = parsed;
                }
            } catch (e) {}
        }
    }

    Component.onCompleted: loadLocalesProc.running = true

    FontLoader {
        id: googleSansFlex
        source: "../../../fonts/GoogleSansFlex.ttf"
    }

    Column {
        width: parent.width
        spacing: Properties.unionPadding

        Text {
            text: "All languages (" + addLangRoot.availableLanguages.length + ")"
            color: Colors.primary
            font.family: googleSansFlex.name
            font.pixelSize: Properties.fontLabelSmall
            font.weight: Font.DemiBold
            leftPadding: Properties.sys.grid.xs
        }

        Column {
            id: allLangList
            width: parent.width
            spacing: Properties.popupListSpacing

            Repeater {
                model: addLangRoot.availableLanguages

                M3SegmentedItem {
                    required property var modelData
                    required property int index
                    readonly property bool alreadyAdded: addLangRoot.isAlreadyAdded(modelData.code)
                    width: allLangList.width
                    rowIndex: index
                    count: addLangRoot.availableLanguages.length
                    title: modelData.title
                    subtitle: alreadyAdded ? (modelData.subtitle + " • Added") : modelData.subtitle
                    hideIcon: true
                    enabled: !alreadyAdded
                    opacity: alreadyAdded ? 0.45 : 1.0
                    onClicked: addLangRoot.languageSelected(modelData.code, modelData.title)
                }
            }
        }
    }
}
