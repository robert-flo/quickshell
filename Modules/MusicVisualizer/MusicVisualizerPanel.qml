import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Services

// Interactive floating control panel for testing every visualizer style, layer, center mode & wallpaper FX live.
PanelWindow {
    id: panelWin

    visible: MusicVisualizerService.panelOpen
    color: "transparent"

    WlrLayershell.namespace: "clavis-music-visualizer-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        right: true
        bottom: true
    }

    implicitWidth: 400
    margins {
        top: 52
        right: 16
        bottom: 16
    }

    readonly property color bg: Appearance.m3colors ? Qt.alpha(Appearance.m3colors.m3surfaceContainer, 0.94) : Qt.rgba(0.08, 0.1, 0.12, 0.94)
    readonly property color cardBg: Appearance.m3colors ? Appearance.m3colors.m3surfaceContainerHigh : "#252b2d"
    readonly property color accent: Appearance.m3colors ? Appearance.m3colors.m3primary : "#88d0ec"
    readonly property color onAccent: Appearance.m3colors ? Appearance.m3colors.m3onPrimary : "#003544"
    readonly property color fg: Appearance.m3colors ? Appearance.m3colors.m3onSurface : "#dee3e6"
    readonly property color sub: Appearance.m3colors ? Appearance.m3colors.m3onSurfaceVariant : "#9aa4a9"
    readonly property color borderCol: Appearance.m3colors ? Appearance.m3colors.m3outlineVariant : "#40484c"

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: 18
        color: panelWin.bg
        border.width: 1
        border.color: panelWin.borderCol
        focus: true
        Keys.onEscapePressed: MusicVisualizerService.panelOpen = false

        Flickable {
            anchors.fill: parent
            anchors.margins: 16
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: contentCol
                width: parent.width
                spacing: 14

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "graphic_eq"
                        font.family: Fonts.materialSymbolsRounded
                        font.pixelSize: 22
                        color: panelWin.accent
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: "Music Visualizer Studio"
                            color: panelWin.fg
                            font.family: Fonts.ui
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Text {
                            text: "Click = principal · Click der. = superponer capa"
                            color: panelWin.sub
                            font.family: Fonts.ui
                            font.pixelSize: 11
                        }
                    }

                    // Master On/Off pill
                    Rectangle {
                        implicitWidth: 56
                        implicitHeight: 28
                        radius: 14
                        color: MusicVisualizerService.enabled ? panelWin.accent : panelWin.cardBg
                        border.width: 1
                        border.color: panelWin.borderCol
                        Text {
                            anchors.centerIn: parent
                            text: MusicVisualizerService.enabled ? "ON" : "OFF"
                            color: MusicVisualizerService.enabled ? panelWin.onAccent : panelWin.sub
                            font.family: Fonts.ui
                            font.pixelSize: 11
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MusicVisualizerService.enabled = !MusicVisualizerService.enabled
                        }
                    }

                    // Close button
                    Rectangle {
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: 14
                        color: panelWin.cardBg
                        Text {
                            anchors.centerIn: parent
                            text: "close"
                            font.family: Fonts.materialSymbolsRounded
                            font.pixelSize: 16
                            color: panelWin.fg
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MusicVisualizerService.panelOpen = false
                        }
                    }
                }

                // Live audio meter + trigger mode
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: 12
                    color: panelWin.cardBg
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10
                        Rectangle {
                            width: 8; height: 8; radius: 4
                            color: MusicVisualizerService.level > 0.01 ? "#4ade80" : panelWin.sub
                        }
                        Text {
                            text: "Bass " + Math.round(MusicVisualizerService.bass * 100) + "% · Kick " + Math.round(MusicVisualizerService.kick * 100) + "%"
                            color: panelWin.fg
                            font.family: Fonts.mono
                            font.pixelSize: 11
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            implicitWidth: modeLbl.implicitWidth + 16
                            implicitHeight: 24
                            radius: 10
                            color: Qt.alpha(panelWin.accent, 0.2)
                            Text {
                                id: modeLbl
                                anchors.centerIn: parent
                                text: MusicVisualizerService.triggerMode === "always" ? "Audio: Siempre" : "Audio: MPRIS"
                                color: panelWin.accent
                                font.family: Fonts.ui
                                font.pixelSize: 11
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: MusicVisualizerService.triggerMode = (MusicVisualizerService.triggerMode === "always" ? "mpris" : "always")
                            }
                        }
                    }
                }

                // Styles (9)
                SectionLabel { text: "ESTILO VISUALIZADOR (Click der. = capa extra)" }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 6
                    rowSpacing: 6
                    Repeater {
                        model: MusicVisualizerService.styles
                        Rectangle {
                            required property string modelData
                            readonly property bool isMain: MusicVisualizerService.style === modelData
                            readonly property bool isLayer: MusicVisualizerService.hasLayer(modelData)
                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: 10
                            color: isMain ? panelWin.accent : isLayer ? Qt.alpha(panelWin.accent, 0.22) : panelWin.cardBg
                            border.width: isLayer ? 1.5 : 1
                            border.color: isLayer ? panelWin.accent : panelWin.borderCol
                            Text {
                                anchors.centerIn: parent
                                text: modelData + (isLayer ? " +" : "")
                                color: isMain ? panelWin.onAccent : panelWin.fg
                                font.family: Fonts.ui
                                font.pixelSize: 12
                                font.bold: isMain || isLayer
                            }
                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton)
                                        MusicVisualizerService.toggleLayer(modelData);
                                    else
                                        MusicVisualizerService.setStyle(modelData);
                                }
                            }
                        }
                    }
                }

                // Center modes (for nation & ring)
                SectionLabel { text: "CENTRO (Nation / Ring)" }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 6
                    rowSpacing: 6
                    Repeater {
                        model: MusicVisualizerService.centerModes
                        ChipBtn {
                            label: modelData
                            selected: MusicVisualizerService.centerMode === modelData
                            onClicked: MusicVisualizerService.centerMode = modelData
                        }
                    }
                }

                // Nation FFT variant
                SectionLabel { text: "VARIANTE NATION FFT" }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: MusicVisualizerService.nationStyles
                        SmallPill {
                            label: modelData
                            selected: MusicVisualizerService.nationStyle === modelData
                            onClicked: MusicVisualizerService.nationStyle = modelData
                        }
                    }
                }

                // Spectrum analyzer
                SectionLabel { text: "ANALIZADOR (Bars / Wave / Ring / Blob / Line / Dots)" }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: MusicVisualizerService.analyzers
                        SmallPill {
                            label: modelData
                            selected: MusicVisualizerService.analyzer === modelData
                            onClicked: MusicVisualizerService.analyzer = modelData
                        }
                    }
                }

                // Sliders (Intensity, Scale, Pos Y)
                SectionLabel { text: "AJUSTES" }
                SliderRow {
                    label: "Intensidad"
                    valueText: Math.round(MusicVisualizerService.intensity * 100) + "%"
                    value: (MusicVisualizerService.intensity - 0.25) / 1.75
                    onSeek: frac => MusicVisualizerService.setIntensity(0.25 + frac * 1.75)
                }
                SliderRow {
                    label: "Tamaño"
                    valueText: Math.round(MusicVisualizerService.scale * 100) + "%"
                    value: (MusicVisualizerService.scale - 0.5) / 1.1
                    onSeek: frac => MusicVisualizerService.setScale(0.5 + frac * 1.1)
                }
                SliderRow {
                    label: "Posición Y"
                    valueText: Math.round(MusicVisualizerService.posY * 100) + "%"
                    value: (MusicVisualizerService.posY - 0.1) / 0.8
                    onSeek: frac => MusicVisualizerService.setPos(MusicVisualizerService.posX, 0.1 + frac * 0.8)
                }

                // Glow type
                SectionLabel { text: "GLOW REACTIVO" }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    SmallPill {
                        label: MusicVisualizerService.glow ? "Glow: ON" : "Glow: OFF"
                        selected: MusicVisualizerService.glow
                        onClicked: MusicVisualizerService.glow = !MusicVisualizerService.glow
                    }
                    Repeater {
                        model: MusicVisualizerService.glowTypes
                        SmallPill {
                            label: modelData
                            selected: MusicVisualizerService.glow && MusicVisualizerService.glowType === modelData
                            onClicked: {
                                MusicVisualizerService.glow = true;
                                MusicVisualizerService.glowType = modelData;
                            }
                        }
                    }
                }

                // Wallpaper FX
                RowLayout {
                    Layout.fillWidth: true
                    SectionLabel { text: "EFECTOS SOBRE EL WALLPAPER"; Layout.fillWidth: true }
                    Text {
                        text: "Apagar todos"
                        color: panelWin.accent
                        font.family: Fonts.ui
                        font.pixelSize: 11
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MusicVisualizerService.resetAllFx()
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 3
                    columnSpacing: 6
                    rowSpacing: 6
                    ChipBtn { label: "Zoom"; selected: MusicVisualizerService.fxZoom; onClicked: MusicVisualizerService.toggleFx("zoom") }
                    ChipBtn { label: "Shake"; selected: MusicVisualizerService.fxShake; onClicked: MusicVisualizerService.toggleFx("shake") }
                    ChipBtn { label: "Blur"; selected: MusicVisualizerService.fxBlur; onClicked: MusicVisualizerService.toggleFx("blur") }
                    ChipBtn { label: "Pulse"; selected: MusicVisualizerService.fxPulse; onClicked: MusicVisualizerService.toggleFx("pulse") }
                    ChipBtn { label: "Ripple"; selected: MusicVisualizerService.fxRipple; onClicked: MusicVisualizerService.toggleFx("ripple") }
                    ChipBtn { label: "Bloom"; selected: MusicVisualizerService.fxBloom; onClicked: MusicVisualizerService.toggleFx("bloom") }
                    ChipBtn { label: "VHS"; selected: MusicVisualizerService.fxVhs; onClicked: MusicVisualizerService.toggleFx("vhs") }
                    ChipBtn { label: "RGB Split"; selected: MusicVisualizerService.fxRgb; onClicked: MusicVisualizerService.toggleFx("rgb") }
                    ChipBtn { label: "Hue"; selected: MusicVisualizerService.fxHue; onClicked: MusicVisualizerService.toggleFx("hue") }
                    ChipBtn { label: "Glitch"; selected: MusicVisualizerService.fxGlitch; onClicked: MusicVisualizerService.toggleFx("glitch") }
                }
            }
        }
    }

    component SectionLabel: Text {
        color: panelWin.sub
        font.family: Fonts.ui
        font.pixelSize: 10
        font.bold: true
        font.letterSpacing: 0.8
    }

    component ChipBtn: Rectangle {
        property string label: ""
        property bool selected: false
        signal clicked
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 9
        color: selected ? panelWin.accent : panelWin.cardBg
        border.width: 1
        border.color: selected ? panelWin.accent : panelWin.borderCol
        Text {
            anchors.centerIn: parent
            text: label
            color: selected ? panelWin.onAccent : panelWin.fg
            font.family: Fonts.ui
            font.pixelSize: 11
            font.bold: selected
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component SmallPill: Rectangle {
        property string label: ""
        property bool selected: false
        signal clicked
        implicitWidth: pillText.implicitWidth + 18
        implicitHeight: 28
        radius: 14
        color: selected ? panelWin.accent : panelWin.cardBg
        border.width: 1
        border.color: selected ? panelWin.accent : panelWin.borderCol
        Text {
            id: pillText
            anchors.centerIn: parent
            text: label
            color: selected ? panelWin.onAccent : panelWin.fg
            font.family: Fonts.ui
            font.pixelSize: 11
            font.bold: selected
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component SliderRow: ColumnLayout {
        property string label: ""
        property string valueText: ""
        property real value: 0.5
        signal seek(real frac)
        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Text { text: label; color: panelWin.fg; font.family: Fonts.ui; font.pixelSize: 12; Layout.fillWidth: true }
            Text { text: valueText; color: panelWin.sub; font.family: Fonts.mono; font.pixelSize: 11 }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 20
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                radius: 3
                color: panelWin.cardBg
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, value))
                    height: parent.height
                    radius: 3
                    color: panelWin.accent
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, parent.width * value - width / 2))
                width: 14; height: 14; radius: 7
                color: panelWin.accent
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                function updateFromX(mx) {
                    seek(Math.max(0, Math.min(1, mx / Math.max(1, width))));
                }
                onPressed: mouse => updateFromX(mouse.x)
                onPositionChanged: mouse => { if (pressed) updateFromX(mouse.x); }
            }
        }
    }
}
