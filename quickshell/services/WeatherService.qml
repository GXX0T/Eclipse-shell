// services/WeatherService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    property bool loading: false
    property bool hasData: false
    property real _tempC: 0
    property int _wmoCode: 0
    readonly property bool hiddenByPrivacy: Boolean(Properties.privacyMode)
    readonly property bool useFahrenheit: Boolean(Config.adapter && Config.adapter.temperatureUnit === "fahrenheit")
    readonly property string unitSuffix: useFahrenheit ? "°F" : "°C"

    readonly property string conditionLabel: conditionTextForWmo(_wmoCode)
    readonly property string conditionEmoji: hiddenByPrivacy ? "" : conditionEmojiForWmo(_wmoCode)
    readonly property string displayCondition: hiddenByPrivacy ? "" : conditionLabel
    readonly property string displayTemp: {
        if (hiddenByPrivacy || !hasData) return "";
        const val = useFahrenheit ? Math.round((_tempC * 9) / 5 + 32) : Math.round(_tempC);
        return val + unitSuffix;
    }

    readonly property string displayCity: ""

    function conditionTextForWmo(code) {
        const c = Number(code);
        if (c === 0) return "Clear";
        if (c === 1 || c === 2) return "Partly cloudy";
        if (c === 3) return "Cloudy";
        if (c === 45 || c === 48) return "Fog";
        if (c >= 51 && c <= 57) return "Drizzle";
        if (c >= 61 && c <= 67) return "Rain";
        if (c >= 71 && c <= 77) return "Snow";
        if (c >= 80 && c <= 82) return "Showers";
        if (c === 85 || c === 86) return "Snow showers";
        if (c >= 95) return "Thunderstorm";
        return "Cloudy";
    }

    function conditionEmojiForWmo(code) {
        const c = Number(code);
        if (c === 0) return "☀️";
        if (c === 1 || c === 2) return "⛅";
        if (c === 3 || c === 45 || c === 48) return "☁️";
        if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82)) return "🌧️";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "❄️";
        if (c >= 95) return "⛈️";
        return "☁️";
    }

    function formatTemp(tempC) {
        const n = Number(tempC);
        const val = useFahrenheit ? Math.round((n * 9) / 5 + 32) : Math.round(n);
        return val + unitSuffix;
    }

    function refresh() {
        if (hiddenByPrivacy || loading || GameService.active) return;
    }

    function parseWeather(rawText) {
        try {
            const obj = JSON.parse(rawText || "{}");
            if (!obj || !obj.current) return false;

            _tempC = Number(obj.current.temperature_2m);
            _wmoCode = Number(obj.current.weather_code);
            hasData = !isNaN(_tempC);

            return hasData;
        } catch (e) {
            return false;
        }
    }

    Process {
        id: fetchProc
        command: ["sh", "-c", ""]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                if (this.text && this.text.trim().length > 0) {
                    root.parseWeather(this.text);
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.loading = false;
            }
        }
    }

    Timer {
        interval: 20 * 60 * 1000
        running: !root.hiddenByPrivacy && !GameService.active
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: {
        refresh();
    }
}
