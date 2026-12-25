import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One air conditioner: room temperature and power always, target temperature
// and louver only while it is on. Emits what the user asked for; the widget
// owns the state.
Rectangle {
  id: card

  required property var device
  required property var strings

  signal powerRequested(bool on)
  signal temperatureRequested(real value)
  signal swingRequested(bool on)

  readonly property bool online: !device.error
  readonly property bool on: online && device.on === true
  readonly property bool swinging: device.swingUpDown === true
  readonly property bool hasTarget: typeof device.targetTemp === "number"
  readonly property color foreground: Commons.Color.popups.text
  readonly property color dimmed: Util.alpha(foreground, 0.6)

  function degrees(value) {
    if (typeof value !== "number") return "–"
    return Commons.I18n.formatNumber(value, value % 1 === 0 ? 0 : 1) + "°"
  }

  function step(delta) {
    var low = typeof device.tempMin === "number" ? device.tempMin : 16
    var high = typeof device.tempMax === "number" ? device.tempMax : 30
    var next = Math.max(low, Math.min(high, device.targetTemp + delta))
    if (next !== device.targetTemp) card.temperatureRequested(next)
  }

  implicitHeight: content.implicitHeight + Style.space(12) * 2
  radius: Style.cornerRadius
  color: Util.alpha(on ? Commons.Color.accent : foreground, on ? 0.12 : 0.04)
  Behavior on color { ColorAnimation { duration: Style.duration(160) } }

  Column {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.space(12)
    spacing: Style.space(12)

    Item {
      width: parent.width
      height: Math.max(names.implicitHeight, room.implicitHeight)

      Column {
        id: names
        anchors.left: parent.left
        anchors.right: room.left
        anchors.rightMargin: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(2)

        Text {
          textFormat: Text.PlainText
          width: parent.width
          text: String(card.device.name || "")
          color: card.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.title
          font.bold: true
          elide: Text.ElideRight
        }

        Text {
          textFormat: Text.PlainText
          width: parent.width
          text: !card.online ? card.strings.t("aircon.offline")
            : card.on ? card.strings.t("aircon.on") : card.strings.t("aircon.off")
          color: card.on ? Commons.Color.accent : card.dimmed
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
        }
      }

      Text {
        id: room
        textFormat: Text.PlainText
        anchors.right: power.left
        anchors.rightMargin: Style.space(14)
        anchors.verticalCenter: parent.verticalCenter
        text: card.degrees(card.device.currentTemp)
        color: card.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.displayLarge
      }

      ToggleSwitch {
        id: power
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        cursorRing: false
        enabled: card.online
        opacity: card.online ? 1 : 0.4
        checked: card.on
        foreground: card.foreground
        accent: Commons.Color.accent
        onToggled: card.powerRequested(!card.on)
      }
    }

    Item {
      visible: card.on
      width: parent.width
      height: Style.space(30)

      Row {
        anchors.left: parent.left
        height: parent.height
        spacing: Style.space(4)

        Button {
          width: Style.space(30)
          height: parent.height
          bordered: true
          horizontalPadding: 0
          text: "−"
          fontSize: Style.font.heading
          foreground: card.foreground
          enabled: card.hasTarget
          tooltipText: card.strings.t("aircon.cooler")
          onClicked: card.step(-1)
        }

        Text {
          textFormat: Text.PlainText
          width: Style.space(52)
          height: parent.height
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          text: card.degrees(card.device.targetTemp)
          color: card.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.heading
          font.bold: true
        }

        Button {
          width: Style.space(30)
          height: parent.height
          bordered: true
          horizontalPadding: 0
          text: "+"
          fontSize: Style.font.heading
          foreground: card.foreground
          enabled: card.hasTarget
          tooltipText: card.strings.t("aircon.warmer")
          onClicked: card.step(1)
        }
      }

      // These units expose the louver only as moving or still, so stopping it
      // is how it gets a position.
      Button {
        anchors.right: parent.right
        width: Style.space(120)
        height: parent.height
        bordered: true
        selected: card.swinging
        iconText: card.swinging ? "󰏤" : "󰹹"
        text: card.swinging ? card.strings.t("aircon.louverStop") : card.strings.t("aircon.louverMove")
        foreground: card.foreground
        tooltipText: card.strings.t("aircon.louverHint")
        onClicked: card.swingRequested(!card.swinging)
      }
    }
  }
}
