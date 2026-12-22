import QtQuick
import "../Util.js" as U
import "../design"

Rectangle {
    id: c
    property var card
    readonly property string entity: card ? card.entity : ""
    readonly property var state: app.states[entity]
    readonly property var forecastData: app.weatherForecasts[entity]
    readonly property string unit: state && state.a && state.a.temperature_unit
                                   ? state.a.temperature_unit : (forecastData && forecastData.unit ? forecastData.unit : "")
    readonly property var hours: forecastData && forecastData.hourly ? forecastData.hourly : []
    readonly property int count: Math.min(hours.length, 7, Math.max(1, Math.floor(col.width / 105)))
    function temperature(value, withUnit) {
        return value === null || value === undefined ? "—"
             : U.roundNum(String(value)) + (withUnit && unit ? " " + unit : "°")
    }

    height: col.implicitHeight + 2 * app.pad
    radius: 12
    border.width: 2
    border.color: app.ink

    Column {
        id: col
        x: app.pad; y: app.pad; width: parent.width - 2 * app.pad
        spacing: 20
        Row {
            width: parent.width
            spacing: 14
            Icon {
                name: c.state && !U.unavailable(c.state) ? U.weatherIcon(c.state.s) : "mdi:help-circle-outline"
                size: app.fontXL
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                width: Math.max(0, parent.width - app.fontXL - temperatureColumn.width - 28)
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: c.state ? (c.state.s.charAt(0).toUpperCase() + c.state.s.slice(1).replace(/-/g, " ")) : "—"
                    font.pixelSize: app.fontM; font.bold: true
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: U.name(c.entity, c.card ? c.card.name : "", c.state)
                    font.pixelSize: app.fontXS; color: app.grey
                }
            }
            Column {
                id: temperatureColumn
                width: Math.min(210, col.width * 0.3)
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft
                    text: c.temperature(c.state && c.state.a ? c.state.a.temperature : null, true)
                    font.pixelSize: app.fontM; font.bold: true
                }
                Text {
                    width: parent.width; horizontalAlignment: Text.AlignRight
                    visible: !!c.forecastData && (c.forecastData.high !== null || c.forecastData.low !== null)
                    text: c.forecastData ? c.temperature(c.forecastData.high, false) + " / " + c.temperature(c.forecastData.low, false) : ""
                    font.pixelSize: app.fontXS; color: app.grey
                }
            }
        }
        Row {
            width: parent.width
            visible: c.count > 0
            Repeater {
                model: c.hours.slice(0, c.count)
                Column {
                    width: col.width / Math.max(1, c.count)
                    spacing: 8
                    Text {
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        text: modelData.time; font.pixelSize: 22; color: app.grey
                    }
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: U.weatherIcon(modelData.condition); size: 46
                    }
                    Text {
                        width: parent.width; horizontalAlignment: Text.AlignHCenter
                        text: c.temperature(modelData.temperature, false); font.pixelSize: app.fontXS; font.bold: true
                    }
                }
            }
        }
        Text {
            width: parent.width
            visible: !!c.forecastData && c.count === 0
            text: c.forecastData && c.forecastData.error ? c.forecastData.error : "No hourly forecast available"
            wrapMode: Text.Wrap
            font.pixelSize: app.fontXS; color: app.grey
        }
    }
}
