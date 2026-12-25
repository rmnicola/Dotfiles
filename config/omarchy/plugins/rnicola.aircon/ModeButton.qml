import QtQuick
import qs.Commons
import qs.Ui
import "Modes.js" as Modes

// The mode as an icon; each click moves on: cool, heat, fan only. The modes
// only the remote offers are shown as they are and lead back to cool. A mode
// another running unit rules out is skipped.
Button {
  id: root

  required property var strings
  property string mode: ""
  property var devices: []
  property string deviceId: ""

  signal modeRequested(string mode)

  readonly property var cycle: ["COOL", "HEAT", "FAN"]
  readonly property var icons: ({
    COOL: "\u{F0717}", HEAT: "\u{F0238}", FAN: "\u{F0210}", AIR_DRY: "\u{F058E}", AUTO: "\u{F006A}"
  })

  readonly property var skipped: {
    for (var i = 0; i < cycle.length; i++) {
      var other = Modes.blocker(devices, deviceId, cycle[i])
      if (other) return { mode: cycle[i], unit: other }
    }
    return null
  }

  function next() {
    for (var i = 1; i <= cycle.length; i++) {
      var candidate = cycle[(cycle.indexOf(mode) + i) % cycle.length]
      if (!Modes.blocker(devices, deviceId, candidate)) return candidate
    }
    return mode
  }

  width: Style.space(26)
  height: width
  bordered: true
  horizontalPadding: 0
  verticalPadding: 0
  iconText: icons[mode] || "\u{F02D6}"
  iconSize: Style.font.title
  // Tooltips guess their format, so a name from LG's app must not hold markup.
  tooltipText: !skipped ? strings.t("aircon.modeHint")
    : strings.t("aircon.modeSkipped").arg(strings.t(Modes.names[skipped.mode]))
        .arg(String(skipped.unit.name).replace(/[<>&]/g, "")).arg(strings.t(Modes.names[skipped.unit.mode]))
  onClicked: {
    var wanted = next()
    if (wanted !== mode) modeRequested(wanted)
  }
}
