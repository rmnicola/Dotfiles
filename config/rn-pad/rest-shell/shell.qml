import QtQuick
import Quickshell
import Quickshell.Wayland

// Rest mode surface: solid black on every screen with a slowly rotating
// dotted spiral (inspired by the current wallpaper, kept near-black for
// OLEDs) plus one small dot drifting back and forth, so it is obvious the
// machine is on and waiting. The cursor is blanked over the surface.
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

                // Dark dotted spiral, rotating slowly (full turn ~2 min).
                Canvas {
                    id: spiral
                    anchors.fill: parent
                    property real phase: 0

                    Timer {
                        interval: 33
                        running: true
                        repeat: true
                        onTriggered: {
                            spiral.phase += 0.0016
                            spiral.requestPaint()
                        }
                    }
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        ctx.fillStyle = "black"
                        ctx.fillRect(0, 0, width, height)
                        var cx = width / 2
                        var cy = height / 2
                        var maxR = Math.min(width, height) * 0.72
                        for (var arm = 0; arm < 2; arm++) {
                            var base = phase + arm * Math.PI
                            for (var i = 0; i <= 140; i++) {
                                var t = i / 140
                                var ang = base + t * Math.PI * 5
                                var r = 12 + t * maxR
                                var shade = 18 + Math.round(34 * (1 - t))
                                ctx.fillStyle = "rgb(" + shade + "," + shade + "," + (shade + 4) + ")"
                                ctx.beginPath()
                                ctx.arc(cx + r * Math.cos(ang),
                                        cy + r * Math.sin(ang),
                                        1 + 5 * t, 0, Math.PI * 2)
                                ctx.fill()
                            }
                        }
                    }
                }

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
