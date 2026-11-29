import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Services

// Desktop-layer (WlrLayer.Bottom, click-through) music visualizer overlay across all monitors.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData
        screen: modelData
        visible: MusicVisualizerService.active || MusicVisualizerService.settling
        color: "transparent"

        WlrLayershell.namespace: "clavis-music-visualizer"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        mask: Region {
            item: Item {}
        }

        function isRound(s) {
            return s === "nation" || s === "ring" || s === "blob";
        }

        // Reactive bass glow over the wallpaper
        Item {
            id: glowLayer
            anchors.fill: parent
            visible: MusicVisualizerService.glow && MusicVisualizerService.glowType !== "halo" && opacity > 0
            opacity: Math.min(1, MusicVisualizerService.bass * 0.9)
            readonly property color tint: Qt.alpha(MusicVisualizerService.ink, 0.35)
            readonly property bool radial: MusicVisualizerService.glowType === "radial"
            readonly property var sides: MusicVisualizerService.glowType === "around"
                ? ["top", "bottom", "left", "right"]
                : [MusicVisualizerService.glowType]
            readonly property real depth: MusicVisualizerService.glowType === "around"
                ? Math.min(width, height) * MusicVisualizerService.glowSize / 2
                : -1

            Repeater {
                model: glowLayer.radial ? [] : glowLayer.sides
                Rectangle {
                    required property string modelData
                    readonly property bool horizontal: modelData === "left" || modelData === "right"
                    readonly property bool fromStart: modelData === "top" || modelData === "left"
                    x: modelData === "right" ? glowLayer.width - width : 0
                    y: modelData === "bottom" ? glowLayer.height - height : 0
                    width: !horizontal ? glowLayer.width : glowLayer.depth >= 0 ? glowLayer.depth : glowLayer.width * MusicVisualizerService.glowSize
                    height: horizontal ? glowLayer.height : glowLayer.depth >= 0 ? glowLayer.depth : glowLayer.height * MusicVisualizerService.glowSize
                    gradient: Gradient {
                        orientation: horizontal ? Gradient.Horizontal : Gradient.Vertical
                        GradientStop { position: 0; color: fromStart ? glowLayer.tint : "transparent" }
                        GradientStop { position: 1; color: fromStart ? "transparent" : glowLayer.tint }
                    }
                }
            }

            Shape {
                visible: glowLayer.radial
                anchors.fill: parent
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: MusicVisualizerService.posX * glowLayer.width
                        centerY: MusicVisualizerService.posY * glowLayer.height
                        centerRadius: glowLayer.height * MusicVisualizerService.glowSize
                        focalX: centerX
                        focalY: centerY
                        GradientStop { position: 0; color: glowLayer.tint }
                        GradientStop { position: 1; color: "transparent" }
                    }
                    PathPolyline {
                        path: [Qt.point(0, 0), Qt.point(glowLayer.width, 0), Qt.point(glowLayer.width, glowLayer.height), Qt.point(0, glowLayer.height), Qt.point(0, 0)]
                    }
                }
            }
        }

        // Extra layered visualizers (e.g., particles behind nation)
        Repeater {
            model: MusicVisualizerService.layers

            Item {
                id: layerHolder
                required property string modelData
                readonly property bool full: modelData === "particles"
                readonly property bool round: win.isRound(modelData)
                readonly property real sc: MusicVisualizerService.scale

                x: full ? 0 : round ? (win.width * MusicVisualizerService.posX - width / 2) : win.width * 0.08
                y: full ? 0 : round ? (win.height * MusicVisualizerService.posY - height / 2) : (win.height - height - 24)
                width: full ? win.width : round ? Math.min(win.width, win.height) * 0.72 * sc : win.width * 0.84
                height: full ? win.height : round ? Math.min(win.width, win.height) * 0.72 * sc : win.height * 0.24 * sc

                VisualizerCanvas {
                    anchors.fill: parent
                    style: layerHolder.modelData
                    sh: win.height
                    active: MusicVisualizerService.active || MusicVisualizerService.settling
                }
            }
        }

        // Main visualizer
        Item {
            id: mainHolder
            readonly property string st: MusicVisualizerService.style
            readonly property bool full: st === "particles"
            readonly property bool round: win.isRound(st)
            readonly property real sc: MusicVisualizerService.scale

            x: full ? 0 : round ? (win.width * MusicVisualizerService.posX - width / 2) : win.width * 0.08
            y: full ? 0 : round ? (win.height * MusicVisualizerService.posY - height / 2) : (win.height * Math.max(0.15, Math.min(0.95, MusicVisualizerService.posY + 0.28)) - height / 2)
            width: full ? win.width : round ? Math.min(win.width, win.height) * 0.72 * sc : win.width * 0.84
            height: full ? win.height : round ? Math.min(win.width, win.height) * 0.72 * sc : win.height * 0.24 * sc

            VisualizerCanvas {
                anchors.fill: parent
                style: mainHolder.st
                sh: win.height
                active: MusicVisualizerService.active || MusicVisualizerService.settling
            }
        }
    }
}
