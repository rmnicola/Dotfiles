import QtQuick
import Quickshell
import Quickshell.Wayland

// Rest mode surface: the current wallpaper itself (passed in as
// REST_WALLPAPER by rn-pad-rest) at ghost opacity over black — almost
// nothing on screen, but just perceptible as "still on" — oversized and
// drifting in a slow pan + breathing zoom so no pixel ever sits still
// (OLED burn-in safe), cursor blanked over the surface. Input wake-up
// lives in rn-pad-rest (evdev), not here. Missing image = plain black.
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

                Image {
                    id: bg
                    property real t: 0
                    readonly property string wallpaper: Quickshell.env("REST_WALLPAPER") || ""

                    Timer {
                        interval: 50
                        running: true
                        repeat: true
                        onTriggered: bg.t += 0.05
                    }

                    source: wallpaper
                    opacity: 0.35
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    cache: true
                    // 18% oversize: pan (+-4.5%) and zoom (+-3%) never
                    // reveal an edge. Periods differ per axis so the
                    // combined motion does not loop quickly.
                    width: parent.width * 1.18
                    height: parent.height * 1.18
                    x: (parent.width - width) / 2
                        + 0.045 * parent.width * Math.sin(bg.t * 0.11)
                    y: (parent.height - height) / 2
                        + 0.045 * parent.height * Math.sin(bg.t * 0.083 + 1.7)
                    scale: 1 + 0.03 * Math.sin(bg.t * 0.061 + 0.6)
                }

                // Blank cursor over the whole surface while resting.
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.BlankCursor
                }
            }
        }
    }
}
