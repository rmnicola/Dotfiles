import QtQuick
import qs.Commons
import qs.Ui

// Fan speed: one track, three named speeds. A speed outside the three
// (automatic, from the remote) leaves none of them picked.
Rectangle {
  id: root

  required property var strings
  required property color foreground
  property string speed: ""

  signal speedRequested(string speed)

  readonly property var options: [
    { value: "LOW", label: strings.t("aircon.fanLow") },
    { value: "MID", label: strings.t("aircon.fanMid") },
    { value: "HIGH", label: strings.t("aircon.fanHigh") }
  ]
  readonly property real inset: Style.space(3)

  implicitHeight: Style.space(30)
  radius: Style.cornerRadius
  color: Util.alpha(foreground, 0.06)

  // Says these are wind speeds, not louver positions.
  Text {
    id: wind
    textFormat: Text.PlainText
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(34)
    horizontalAlignment: Text.AlignHCenter
    text: "\u{F059D}"
    color: Util.alpha(root.foreground, 0.6)
    font.family: Style.font.family
    font.pixelSize: Style.font.title
  }

  Row {
    id: row
    anchors.left: wind.right
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.margins: root.inset
    anchors.leftMargin: 0

    Repeater {
      model: root.options

      Button {
        required property var modelData
        width: row.width / root.options.length
        height: row.height
        radius: Math.max(0, root.radius - root.inset)
        verticalPadding: 0
        text: modelData.label
        fontSize: Style.font.bodySmall
        // The label carries the choice too, for themes without a strong accent.
        foreground: selected ? root.foreground : Util.alpha(root.foreground, 0.6)
        accent: root.foreground
        selected: modelData.value === root.speed
        onClicked: if (!selected) root.speedRequested(modelData.value)
      }
    }
  }
}
