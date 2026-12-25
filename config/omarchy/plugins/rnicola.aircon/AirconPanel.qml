import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Modes.js" as Modes

// The popup's content: one card per air conditioner.
Column {
  id: panel

  required property var strings
  property var devices: []
  property bool loaded: false
  property string errorText: ""

  signal powerRequested(string id, bool on)
  signal temperatureRequested(string id, real value)
  signal swingRequested(string id, bool on)
  signal fanRequested(string id, string speed)
  signal modeRequested(string id, string mode)

  readonly property var mixed: Modes.mixed(devices)

  spacing: Style.space(8)

  Text {
    textFormat: Text.PlainText
    width: parent.width
    visible: panel.mixed !== null && panel.errorText === ""
    text: !panel.mixed ? "" : panel.strings.t("aircon.mixed")
      .arg(panel.mixed[0].name).arg(panel.strings.t(Modes.names[panel.mixed[0].mode]))
      .arg(panel.mixed[1].name).arg(panel.strings.t(Modes.names[panel.mixed[1].mode]))
    color: Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.Wrap
  }

  Text {
    textFormat: Text.PlainText
    width: parent.width
    visible: text !== ""
    text: panel.errorText !== "" ? panel.errorText
      : !panel.loaded ? panel.strings.t("aircon.loading")
      : panel.devices.length === 0 ? panel.strings.t("aircon.noDevices") : ""
    color: panel.errorText !== "" ? Commons.Color.urgent : Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.Wrap
  }

  // By count, so an update changes the cards in place instead of rebuilding
  // them under the pointer.
  Repeater {
    model: panel.devices.length

    AirconCard {
      required property int index
      width: panel.width
      strings: panel.strings
      device: panel.devices[index] || ({})
      devices: panel.devices
      onPowerRequested: function(on) { panel.powerRequested(device.id, on) }
      onTemperatureRequested: function(value) { panel.temperatureRequested(device.id, value) }
      onSwingRequested: function(on) { panel.swingRequested(device.id, on) }
      onFanRequested: function(speed) { panel.fanRequested(device.id, speed) }
      onModeRequested: function(mode) { panel.modeRequested(device.id, mode) }
    }
  }
}
