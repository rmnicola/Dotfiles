import QtQuick
import Quickshell
import Quickshell.Wayland

// Rest mode surface: solid black on every screen with one small dot
// drifting back and forth, so it is obvious the machine is on and waiting.
// Input wake-up lives in rn-pad-rest (evdev), not here.
ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: Component {
            PanelWindow {
                required property var modelData
                screen: modelData
                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                color: "black"

                Rectangle {
                    id: dot
                    width: 10
                    height: 10
                    radius: 5
                    color: Qt.rgba(1, 1, 1, 0.55)
                    property real phase: 0

                    Timer {
                        interval: 16
                        running: true
                        repeat: true
                        onTriggered: dot.phase += 0.016
                    }

                    x: (dot.phase * 160) % Math.max(1, parent.width - dot.width)
                    y: parent.height / 2 + 80 * Math.sin(dot.phase * 0.9)
                }
            }
        }
    }
}
