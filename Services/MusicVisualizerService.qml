pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Services

Singleton {
    id: root

    // Available options
    readonly property var styles: ["nation", "ring", "bars", "wave", "mirror", "particles", "line", "blob", "dots"]
    readonly property var centerModes: ["cover", "vinyl", "cover+title", "title", "lyrics", "clock", "progress", "pulse", "none"]
    readonly property var analyzers: ["cava", "pro", "vocal", "punch", "fluid", "sub"]
    readonly property var nationStyles: ["classic", "lead", "duet", "wide", "calm", "drift", "kick"]
    readonly property var glowTypes: ["radial", "bottom", "around", "halo"]
    readonly property var glitchStyles: ["wide", "soft", "sparse", "thin", "clean", "gentle", "edges"]

    // Persisted settings via JsonAdapter
    property alias enabled: adapter.enabled
    property alias triggerMode: adapter.triggerMode // "always" | "mpris"
    property alias style: adapter.style
    property alias layers: adapter.layers
    property alias centerMode: adapter.centerMode
    property alias analyzer: adapter.analyzer
    property alias nationStyle: adapter.nationStyle
    property alias intensity: adapter.intensity
    property alias scale: adapter.scale
    property alias posX: adapter.posX
    property alias posY: adapter.posY
    property alias glow: adapter.glow
    property alias glowType: adapter.glowType
    property alias glowSize: adapter.glowSize
    property alias fxZoom: adapter.fxZoom
    property alias fxShake: adapter.fxShake
    property alias fxBlur: adapter.fxBlur
    property alias fxPulse: adapter.fxPulse
    property alias fxRipple: adapter.fxRipple
    property alias fxBloom: adapter.fxBloom
    property alias fxVhs: adapter.fxVhs
    property alias fxRgb: adapter.fxRgb
    property alias fxHue: adapter.fxHue
    property alias fxGlitch: adapter.fxGlitch
    property alias glitchStyle: adapter.glitchStyle

    // UI state (not persisted)
    property bool panelOpen: false

    // Audio / Cava spectrum state
    readonly property int bars: 48
    readonly property bool mprisPlaying: MediaManager.active !== null && MediaManager.active.isPlaying
    readonly property bool active: enabled && (triggerMode === "always" || mprisPlaying)
    property var values: Array(bars).fill(0)
    property real level: 0
    property real bass: 0
    property real kick: 0
    property real bassAvg: 0
    property bool settling: false

    readonly property bool anyWallShaderFx: active && (fxPulse || fxRipple || fxBloom || fxVhs || fxHue || fxRgb)
    readonly property bool anyWallTransformFx: active && (fxZoom || fxShake || fxBlur || fxGlitch || anyWallShaderFx)

    // WallFx shader uniforms (matches wallfx.frag.qsb)
    property real wfHit: 0
    property real wfPeak: 0.05
    property real wfLastKick: 0
    property real wfSince: 1
    property real wfTime: 0
    property real wfBassPeak: 0.15
    readonly property real wfSwellBass: Math.pow(Math.min(1, bass / Math.max(0.05, wfBassPeak)), 2)
    readonly property real wfPulse: fxPulse && active ? Math.pow(Math.max(0, wfHit - 0.3) / 0.7, 2) : 0
    readonly property real wfBloom: fxBloom && active ? (0.15 + wfSwellBass * 1.6) : 0
    readonly property real wfSat: fxBloom && active ? (0.1 + wfSwellBass * 0.9) * 0.35 : 0
    readonly property real wfContrast: fxBloom && active ? (0.1 + wfSwellBass * 0.9) * 0.2 : 0
    readonly property real wfVhs: fxVhs && active ? (0.35 + Math.min(1, level * 2) * 0.65) : 0
    readonly property real wfRgb: fxRgb && active ? (0.6 + wfSwellBass * 2.4) : 0
    property real wfHueDrift: 0
    property real wfHueKick: 0
    property real wfHueTarget: 0
    readonly property real wfHue: wfHueDrift + wfHueKick
    readonly property real wfHueMix: fxHue && active ? 1 : 0
    property var wfWaveAges: [-1, -1, -1, -1]
    property var wfWaveAmps: [0, 0, 0, 0]
    property int wfSlot: 0
    readonly property vector4d wfAges: Qt.vector4d(wfWaveAges[0], wfWaveAges[1], wfWaveAges[2], wfWaveAges[3])
    readonly property vector4d wfAmps: fxRipple && active
        ? Qt.vector4d(wfWaveAmps[0], wfWaveAmps[1], wfWaveAmps[2], wfWaveAmps[3])
        : Qt.vector4d(0, 0, 0, 0)

    // Transform FX (zoom, shake, blur)
    readonly property real zoomAmount: fxZoom && active ? bass * 0.04 : 0
    readonly property real shakeAmp: fxShake && active ? kick * kick * 14 : 0
    readonly property real blurAmount: fxBlur && active ? Math.min(1, kick * 0.8) : 0
    property real shakeTime: 0

    // Glitch shader uniforms (matches glitch.frag.qsb)
    readonly property bool glOn: fxGlitch && active
    readonly property real glSplit: glOn ? Math.min(6, bass * 4) : 0
    property real glBurst: 0
    property real glSeed: 0
    property real glLastKick: 0
    property real glPeak: 0.05
    property real glSince: 1
    property real glReseed: 0
    property real glDuration: 0.2
    property int glBurstId: 0
    property real glLife: 0
    property real glLevel: 0
    property int glBeats: 0

    // Theme-derived colors from Clavis Appearance
    readonly property color baseAccent: Appearance.m3colors ? Appearance.m3colors.m3primary : "#88d0ec"
    readonly property color accentSecondary: Appearance.m3colors ? Appearance.m3colors.m3secondary : "#b3cad5"
    readonly property color accentTertiary: Appearance.m3colors ? Appearance.m3colors.m3tertiary : "#c3c3eb"
    readonly property color surfaceColor: Appearance.m3colors ? Appearance.m3colors.m3surface : "#0f1416"
    readonly property color textColor: Appearance.m3colors ? Appearance.m3colors.m3onSurface : "#dee3e6"
    readonly property color ink: hueShift(baseAccent)

    function hueShift(c) {
        if (!fxHue || !active)
            return c;
        const col = Qt.color(c);
        const shiftDeg = (wfHue * 180 / Math.PI) % 360;
        const h = ((col.hslHue * 360 + shiftDeg) % 360 + 360) % 360;
        return Qt.hsla(h / 360, Math.min(1, Math.max(0.45, col.hslSaturation)), Math.min(0.85, Math.max(0.45, col.hslLightness)), col.a);
    }

    function nationPaletteStops(stopCount) {
        const c1 = Qt.color(baseAccent);
        const c2 = Qt.color(accentTertiary);
        const c3 = Qt.color(accentSecondary);
        const baseH = c1.hslHue >= 0 ? c1.hslHue : 0.55;
        const h2 = c2.hslHue >= 0 ? c2.hslHue : (baseH + 0.14) % 1;
        const h3 = c3.hslHue >= 0 ? c3.hslHue : (baseH + 0.28) % 1;
        const anchors = [
            Qt.hsla(baseH, 0.35, 0.93, 1),
            Qt.hsla(baseH, 0.92, 0.64, 1),
            Qt.hsla(h2, 0.90, 0.62, 1),
            Qt.hsla((baseH + 0.18) % 1, 0.90, 0.60, 1),
            Qt.hsla(h3, 0.85, 0.58, 1),
            Qt.hsla((baseH + 0.34) % 1, 0.88, 0.56, 1)
        ];
        const out = [];
        for (let k = 0; k < stopCount; k++) {
            const t = k / Math.max(1, stopCount - 1) * (anchors.length - 1);
            const i = Math.min(anchors.length - 2, Math.floor(t));
            const f = t - i;
            const a = anchors[i], b = anchors[i + 1];
            out.push(Qt.rgba(
                a.r + (b.r - a.r) * f,
                a.g + (b.g - a.g) * f,
                a.b + (b.b - a.b) * f,
                1
            ));
        }
        return out;
    }

    function hasLayer(name) {
        return Array.from(layers).includes(name) && name !== style;
    }

    function toggleLayer(name) {
        if (!styles.includes(name) || name === style)
            return;
        const list = Array.from(layers);
        const idx = list.indexOf(name);
        if (idx >= 0)
            list.splice(idx, 1);
        else
            list.push(name);
        adapter.layers = list;
    }

    function setStyle(name) {
        if (!styles.includes(name))
            return;
        adapter.enabled = true;
        adapter.style = name;
        const list = Array.from(layers).filter(x => x !== name);
        adapter.layers = list;
    }

    function setIntensity(v) {
        adapter.intensity = Math.round(Math.max(0.25, Math.min(2.0, v)) * 20) / 20;
    }

    function setScale(v) {
        adapter.scale = Math.round(Math.max(0.5, Math.min(1.6, v)) * 20) / 20;
    }

    function setPos(nx, ny) {
        adapter.posX = Math.round(Math.max(0.1, Math.min(0.9, nx)) * 100) / 100;
        adapter.posY = Math.round(Math.max(0.1, Math.min(0.9, ny)) * 100) / 100;
    }

    function toggleFx(name) {
        switch (name) {
        case "glow": adapter.glow = !adapter.glow; return adapter.glow;
        case "zoom": adapter.fxZoom = !adapter.fxZoom; return adapter.fxZoom;
        case "shake": adapter.fxShake = !adapter.fxShake; return adapter.fxShake;
        case "blur": adapter.fxBlur = !adapter.fxBlur; return adapter.fxBlur;
        case "pulse": adapter.fxPulse = !adapter.fxPulse; return adapter.fxPulse;
        case "ripple": adapter.fxRipple = !adapter.fxRipple; return adapter.fxRipple;
        case "bloom": adapter.fxBloom = !adapter.fxBloom; return adapter.fxBloom;
        case "vhs": adapter.fxVhs = !adapter.fxVhs; return adapter.fxVhs;
        case "rgb": adapter.fxRgb = !adapter.fxRgb; return adapter.fxRgb;
        case "hue": adapter.fxHue = !adapter.fxHue; return adapter.fxHue;
        case "glitch": adapter.fxGlitch = !adapter.fxGlitch; return adapter.fxGlitch;
        }
        return false;
    }

    function resetAllFx() {
        adapter.fxZoom = false;
        adapter.fxShake = false;
        adapter.fxBlur = false;
        adapter.fxPulse = false;
        adapter.fxRipple = false;
        adapter.fxBloom = false;
        adapter.fxVhs = false;
        adapter.fxRgb = false;
        adapter.fxHue = false;
        adapter.fxGlitch = false;
    }

    function downsample(n) {
        const step = bars / n;
        const out = [];
        for (let i = 0; i < n; i++) {
            let s = 0;
            const lo = Math.floor(i * step);
            const hi = Math.floor((i + 1) * step);
            for (let j = lo; j < hi; j++)
                s += values[j] ?? 0;
            out.push(s / Math.max(1, hi - lo));
        }
        return out;
    }

    onActiveChanged: {
        settling = !active;
        if (!active) {
            wfHit = 0;
            wfWaveAges = [-1, -1, -1, -1];
            glBurst = 0;
        }
    }

    function feed(raw) {
        const gain = intensity;
        const prev = values;
        const v = new Array(bars);
        let sum = 0;
        let low = 0;
        const lowN = Math.round(bars / 8);
        for (let i = 0; i < bars; i++) {
            const x = Math.min(1, (raw[i] || 0) / 100 * gain);
            const p = prev[i] ?? 0;
            const val = x > p ? x : p * 0.8 + x * 0.2;
            v[i] = val;
            sum += val;
            if (i < lowN)
                low += val;
        }
        values = v;
        level = level * 0.7 + (sum / bars) * 0.3;
        low /= lowN;
        bass = low > bass ? bass + (low - bass) * 0.6 : bass * 0.9 + low * 0.1;

        const hit = Math.max(0, low - bassAvg - 0.12) * 2.5;
        bassAvg = bassAvg * 0.95 + low * 0.05;
        const nextKick = Math.min(1, Math.max(kick - 0.035, hit));
        kick = nextKick;

        // Drive WallFx onsets
        if (anyWallShaderFx) {
            wfPeak = Math.max(wfPeak * 0.995, nextKick, 0.05);
            wfHit = Math.min(1, nextKick / wfPeak);
            if (nextKick - wfLastKick > 0.03 && nextKick > wfPeak * 0.6 && wfSince > 0.25) {
                wfSince = 0;
                const str = nextKick / wfPeak;
                if (fxRipple) {
                    const a = wfWaveAges.slice();
                    const p = wfWaveAmps.slice();
                    a[wfSlot] = 0;
                    p[wfSlot] = 10 + str * 14;
                    wfWaveAges = a;
                    wfWaveAmps = p;
                    wfSlot = (wfSlot + 1) % 4;
                }
                if (fxHue)
                    wfHueTarget += 0.25 + str * 0.35;
            }
            wfLastKick = nextKick;
        }

        // Drive Glitch bursts
        if (glOn) {
            glPeak = Math.max(glPeak * 0.995, nextKick, 0.05);
            if (nextKick - glLastKick > 0.03 && nextKick > glPeak * 0.7 && glSince > 0.25) {
                glBeats++;
                if (nextKick > glPeak * 0.95 || glBeats >= 2) {
                    const str = nextKick / glPeak;
                    glBurstId = (glBurstId + 1) % 1000;
                    glSeed = glBurstId + Math.random();
                    glDuration = (0.15 + Math.random() * 0.15) * 1.3;
                    glLevel = 0.5 + str * 0.5;
                    glLife = 1;
                    glBurst = glLevel;
                    glBeats = 0;
                    glSince = 0;
                    glReseed = 0;
                }
            }
            glLastKick = nextKick;
        }
    }

    FrameAnimation {
        running: root.settling
        onTriggered: {
            const f = Math.pow(0.04, frameTime / 0.6);
            root.values = root.values.map(v => v * f);
            root.level *= f;
            root.bass *= f;
            root.kick *= f;
            root.bassAvg *= f;
            if (root.level < 0.002 && root.bass < 0.002) {
                root.values = Array(root.bars).fill(0);
                root.level = root.bass = root.kick = root.bassAvg = 0;
                root.settling = false;
            }
        }
    }

    FrameAnimation {
        running: root.active && (root.anyWallShaderFx || root.fxShake || root.glOn)
        onTriggered: {
            const dt = Math.min(frameTime, 0.05);
            if (root.fxShake)
                root.shakeTime += dt;
            if (root.anyWallShaderFx) {
                root.wfTime += dt;
                root.wfSince += dt;
                root.wfBassPeak = Math.max(root.wfBassPeak * Math.pow(0.5, dt / 6), root.bass, 0.15);
                if (root.wfWaveAges.some(a => a >= 0))
                    root.wfWaveAges = root.wfWaveAges.map(a => a < 0 || a + dt > 1.4 ? -1 : a + dt);
                if (root.fxHue) {
                    root.wfHueDrift = (root.wfHueDrift + dt * 0.12) % (Math.PI * 2);
                    root.wfHueKick += (root.wfHueTarget - root.wfHueKick) * Math.min(1, dt * 5);
                    if (root.wfHueKick > Math.PI * 2) {
                        root.wfHueKick -= Math.PI * 2;
                        root.wfHueTarget -= Math.PI * 2;
                    }
                }
            }
            if (root.glOn) {
                root.glSince += dt;
                if (root.glBurst > 0) {
                    root.glLife = Math.max(0, root.glLife - dt / root.glDuration);
                    root.glBurst = root.glLevel * Math.ceil(root.glLife * 3) / 3;
                    root.glReseed += dt;
                    if (root.glReseed > 0.03) {
                        root.glReseed = 0;
                        root.glSeed = root.glBurstId + Math.random();
                    }
                }
            }
        }
    }

    Process {
        id: cavaProc
        running: root.active
        command: ["sh", "-c", `exec cava -p /dev/stdin <<EOF
[general]
bars = ${root.bars}
framerate = 60
[input]
method = pipewire
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
frame_delimiter = 10
channels = mono
[smoothing]
noise_reduction = 0
EOF`]
        stdout: SplitParser {
            onRead: data => {
                const v = data.split(";", root.bars).map(Number);
                if (v.length === root.bars)
                    root.feed(v);
            }
        }
    }

    FileView {
        id: stateFile
        path: Quickshell.statePath("clavis-music-visualizer.json")
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter
            property bool enabled: true
            property string triggerMode: "always"
            property string style: "nation"
            property list<string> layers: ["particles"]
            property string centerMode: "cover"
            property string analyzer: "cava"
            property string nationStyle: "classic"
            property real intensity: 1.0
            property real scale: 1.0
            property real posX: 0.5
            property real posY: 0.5
            property bool glow: true
            property string glowType: "radial"
            property real glowSize: 0.45
            property bool fxZoom: true
            property bool fxShake: false
            property bool fxBlur: false
            property bool fxPulse: false
            property bool fxRipple: false
            property bool fxBloom: false
            property bool fxVhs: false
            property bool fxRgb: false
            property bool fxHue: false
            property bool fxGlitch: false
            property string glitchStyle: "wide"
        }
    }
}
