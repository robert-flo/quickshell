import QtQuick
import QtQuick.Effects
import qs.Services

// Reactive wallpaper FX stage: zoom, shake, blur, pulse, ripple, bloom, VHS, RGB split, hue, glitch.
Item {
    id: root

    default property alias content: transformScene.data
    property bool on: true

    readonly property real zoom: MusicVisualizerService.zoomAmount
    readonly property real shakeAmp: MusicVisualizerService.shakeAmp
    readonly property real shakeT: MusicVisualizerService.shakeTime

    Item {
        id: glitchHost
        anchors.fill: parent
        layer.enabled: root.on && MusicVisualizerService.glOn
        layer.effect: ShaderEffect {
            property real split: MusicVisualizerService.glSplit
            property real burst: MusicVisualizerService.glBurst
            property real seed: MusicVisualizerService.glSeed
            property real tear: 60
            property real styles: 2
            property real variant: Math.max(0, MusicVisualizerService.glitchStyles.indexOf(MusicVisualizerService.glitchStyle))
            property size px: Qt.size(1 / Math.max(1, width), 1 / Math.max(1, height))
            fragmentShader: Qt.resolvedUrl("../../assets/shaders/musicvisualizer/qsb/glitch.frag.qsb")
        }

        Item {
            id: fxHost
            anchors.fill: parent
            layer.enabled: root.on && MusicVisualizerService.anyWallShaderFx
            layer.effect: ShaderEffect {
                property real pulse: MusicVisualizerService.wfPulse
                property real bloom: MusicVisualizerService.wfBloom
                property real vhs: MusicVisualizerService.wfVhs
                property real rgb: MusicVisualizerService.wfRgb
                property real hue: MusicVisualizerService.wfHue
                property real hueMix: MusicVisualizerService.wfHueMix
                property real time: MusicVisualizerService.wfTime
                property size px: Qt.size(1 / Math.max(1, width), 1 / Math.max(1, height))
                property point center: Qt.point(MusicVisualizerService.posX, MusicVisualizerService.posY)
                property vector4d ages: MusicVisualizerService.wfAges
                property vector4d amps: MusicVisualizerService.wfAmps
                property var glow: bloomTex
                property real sat: MusicVisualizerService.wfSat
                property real contrast: MusicVisualizerService.wfContrast
                fragmentShader: Qt.resolvedUrl("../../assets/shaders/musicvisualizer/qsb/wallfx.frag.qsb")
            }

            Item {
                id: transformScene
                anchors.fill: parent
                scale: 1 + root.zoom + (root.shakeAmp > 0 ? root.shakeAmp * 2 / Math.max(1, Math.min(width, height)) : 0)
                transform: Translate {
                    x: root.shakeAmp > 0 ? root.shakeAmp * (Math.sin(root.shakeT * 47) * 0.6 + Math.sin(root.shakeT * 83 + 1.3) * 0.4) : 0
                    y: root.shakeAmp > 0 ? root.shakeAmp * (Math.sin(root.shakeT * 53 + 2.1) * 0.6 + Math.sin(root.shakeT * 71 + 0.4) * 0.4) : 0
                }
                layer.enabled: root.on && MusicVisualizerService.fxBlur && MusicVisualizerService.active
                layer.effect: MultiEffect {
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blurMax: 48
                    blur: MusicVisualizerService.blurAmount
                }
            }
        }
    }

    ShaderEffectSource {
        id: bloomSmall
        readonly property bool activeBloom: root.on && MusicVisualizerService.anyWallShaderFx && MusicVisualizerService.fxBloom
        width: Math.max(1, Math.round(root.width / 4))
        height: Math.max(1, Math.round(root.height / 4))
        sourceItem: transformScene
        textureSize: Qt.size(width, height)
        live: activeBloom
        visible: false
    }

    MultiEffect {
        id: bloomBlur
        width: bloomSmall.width
        height: bloomSmall.height
        source: bloomSmall
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 32
        visible: false
    }

    ShaderEffectSource {
        id: bloomTex
        width: bloomSmall.width
        height: bloomSmall.height
        sourceItem: bloomBlur
        hideSource: true
        live: bloomSmall.activeBloom
        visible: false
    }
}
