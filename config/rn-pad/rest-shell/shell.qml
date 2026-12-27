import QtQuick
import Quickshell
import Quickshell.Wayland

// Rest mode surface: the current theme's wallpapers (REST_SLIDES, a JSON list
// of {image, opacity} from rn-pad-rest) at ghost opacity over black — almost
// nothing on screen, but just perceptible as "still on" — oversized and
// drifting in a slow pan + breathing zoom so no pixel ever sits still
// (OLED burn-in safe), crossfading to the next one every REST_INTERVAL
// seconds. Cursor blanked over the surface. Input wake-up lives in
// rn-pad-rest (evdev), not here. No slides = plain black.
ShellRoot {
    id: root
    readonly property var slides: JSON.parse(Quickshell.env("REST_SLIDES") || "[]")
    readonly property int interval: parseInt(Quickshell.env("REST_INTERVAL")) || 120

    Variants {
        model: Quickshell.screens

        delegate: Component {
            PanelWindow {
                id: win
                required property var modelData
                property real t: 0
                property int index: 0
                property bool firstInFront: true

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

                // Loads the next slide in the hidden layer; it comes to the
                // front once decoded. A broken image is skipped.
                function advance() {
                    index = (index + 1) % root.slides.length
                    var back = firstInFront ? second : first
                    back.slide = root.slides[index]
                    // Same file as before (two-wallpaper themes): already decoded.
                    if (back.status === Image.Ready) loaded(back)
                }
                function loaded(layer) {
                    if (layer !== (firstInFront ? first : second)) firstInFront = !firstInFront
                }

                Timer {
                    interval: 50
                    running: true
                    repeat: true
                    onTriggered: win.t += 0.05
                }
                Timer {
                    interval: root.interval * 1000
                    running: root.slides.length > 1
                    repeat: true
                    onTriggered: win.advance()
                }

                component Slide: Image {
                    property var slide: null
                    property bool front: false

                    // Encoded so names with spaces, # or % load too.
                    source: slide ? "file://" + slide.image.split("/").map(encodeURIComponent).join("/") : ""
                    asynchronous: true
                    opacity: front && status === Image.Ready ? slide.opacity : 0
                    Behavior on opacity { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
                    onStatusChanged: if (status === Image.Ready) win.loaded(this)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    cache: false
                    // 18% oversize: pan (+-4.5%) and zoom (+-3%) never
                    // reveal an edge. Periods differ per axis so the
                    // combined motion does not loop quickly.
                    width: win.width * 1.18
                    height: win.height * 1.18
                    x: (win.width - width) / 2
                        + 0.045 * win.width * Math.sin(win.t * 0.11)
                    y: (win.height - height) / 2
                        + 0.045 * win.height * Math.sin(win.t * 0.083 + 1.7)
                    scale: 1 + 0.03 * Math.sin(win.t * 0.061 + 0.6)
                }

                Slide {
                    id: first
                    front: win.firstInFront
                    slide: root.slides.length ? root.slides[0] : null
                }
                Slide {
                    id: second
                    front: !win.firstInFront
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
