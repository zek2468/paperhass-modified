import QtQuick
import "../app/ui/cards" as Cards

Window {
    width: 760; height: 500; visible: true
    Item {
        id: app
        anchors.fill: parent
        readonly property color ink: "black"
        readonly property color grey: "#5a5a5a"
        readonly property int pad: 24
        readonly property int fontXS: 26
        readonly property int fontM: 38
        readonly property int fontXL: 64
        readonly property string iconFont: mdi.name
        property var states: ({ "weather.home": { s: "sunny", n: "Newark",
            a: { temperature: 55, temperature_unit: "°F" } } })
        property var weatherForecasts: ({ "weather.home": { unit: "°F", high: 56, low: 45, error: "",
            hourly: [
                { time: "5:00 PM", condition: "sunny", temperature: 56 },
                { time: "6:00 PM", condition: "clear-night", temperature: 52 },
                { time: "7:00 PM", condition: "cloudy", temperature: 49 },
                { time: "8:00 PM", condition: "rainy", temperature: 46 },
                { time: "9:00 PM", condition: "sunny", temperature: 45 },
                { time: "10:00 PM", condition: "sunny", temperature: 45 },
                { time: "11:00 PM", condition: "cloudy", temperature: 46 }
            ] } })
        FontLoader { id: mdi; source: "../app/fonts/mdi.ttf" }
        Cards.WeatherCard {
            id: weather
            width: 750
            card: ({ type: "weather", entity: "weather.home" })
        }
    }
    function hasText(item, text) {
        if (item.visible && item.text === text) return true
        for (var i = 0; i < item.children.length; i++) {
            if (hasText(item.children[i], text)) return true
        }
        return false
    }
    function check(ok, message) {
        if (!ok) {
            console.error("FAIL: " + message)
            Qt.exit(1)
            return false
        }
        console.log("ok: " + message)
        return true
    }
    Timer {
        interval: 300; running: true
        onTriggered: {
            if (!check(weather.count === 6 && hasText(weather, "5:00 PM"), "hourly forecast fits card")) return
            if (!check(hasText(weather, "55 °F") && hasText(weather, "56° / 45°"), "current and daily temperatures")) return
            weather.width = 400
            if (!check(weather.count === 3, "forecast adapts to narrow cards")) return
            app.weatherForecasts = ({ "weather.home": { hourly: [], high: null, low: null,
                unit: "°F", error: "Hourly forecast unavailable" } })
            if (!check(hasText(weather, "Hourly forecast unavailable") && hasText(weather, "55 °F"),
                       "unavailable forecast preserves current conditions")) return
            Qt.quit()
        }
    }
}
