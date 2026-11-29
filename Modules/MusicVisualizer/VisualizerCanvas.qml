import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Clavis.Lyrics
import qs.Common
import qs.Services

// Port of quickshell-dots VisualizerWidget adapted natively for Clavis + Niri.
// Supports all 9 styles: bars, wave, mirror, ring, nation, particles, line, blob, dots.
Item {
    id: root

    property string style: "nation"
    property real sh: 1080
    property bool active: false
    property real gain: 1.0
    property string analyzer: MusicVisualizerService.analyzer
    property string centerMode: MusicVisualizerService.centerMode
    property bool allowGlow: MusicVisualizerService.glow

    readonly property color baseInk: MusicVisualizerService.baseAccent
    readonly property color ink: MusicVisualizerService.ink
    readonly property int n: MusicVisualizerService.bars
    readonly property int count: 48
    readonly property real gap: 6
    readonly property real w: width
    readonly property real h: height
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real k: Math.min(width, height) / Math.max(1, sh * 0.6)
    readonly property list<real> kernel: [0.05, 0.12, 0.2, 0.26, 0.2, 0.12, 0.05]

    readonly property string nationScript: Qt.resolvedUrl("scripts/nation-fft.py").toString().replace("file://", "")
    readonly property string spectrumScript: Qt.resolvedUrl("scripts/spectrum.py").toString().replace("file://", "")

    property var external: Array(n).fill(0)
    readonly property var values: (analyzer === "cava" ? MusicVisualizerService.values : external).map(v => Math.min(1, (v || 0) * gain))

    Process {
        running: root.active && root.analyzer !== "cava" && root.style !== "nation" && root.style !== "particles"
        command: ["python3", root.spectrumScript, root.analyzer]
        stdout: SplitParser {
            onRead: data => {
                const sp = data.split("|")[0].split(";").map(v => Number(v) / 1000);
                if (sp.length < 2)
                    return;
                const out = [];
                for (let i = 0; i < root.n; i++)
                    out.push(root.spline(sp, i / (root.n - 1) * (sp.length - 1), false));
                root.external = out;
            }
        }
    }

    readonly property var resampled: {
        if (style !== "bars" && style !== "mirror")
            return [];
        const v = values, out = [];
        for (let i = 0; i < count; i++) {
            const m = i / (count - 1) * (n - 1), j = Math.floor(m), f = m - j;
            out.push((v[j] ?? 0) * (1 - f) + (v[Math.min(j + 1, n - 1)] ?? 0) * f);
        }
        return out;
    }

    function smoothed(prev, ease, kern) {
        const vals = Array.from(values), ker = Array.from(kern ?? kernel);
        const half = (ker.length - 1) / 2;
        const out = [];
        for (let i = 0; i < n; i++) {
            let s = 0;
            for (let kIdx = 0; kIdx < ker.length; kIdx++) {
                let j = Math.abs(i + kIdx - half);
                if (j >= n)
                    j = 2 * n - 2 - j;
                s += (vals[j] ?? 0) * ker[kIdx];
            }
            out.push((prev[i] ?? 0) * ease + s * (1 - ease));
        }
        return out;
    }

    function spline(levels, m, raw) {
        const i = Math.floor(m), f = m - i;
        const last = levels.length - 1;
        if (last < 0)
            return 0;
        const p0 = levels[Math.abs(Math.min(i - 1, last))];
        const p1 = levels[Math.min(i, last)];
        const p2 = levels[Math.min(i + 1, last)];
        const p3 = levels[Math.min(i + 2, last)];
        const v = 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f * f * f);
        return raw ? v : Math.max(0, Math.min(1, v));
    }

    layer.enabled: active && allowGlow && style !== "particles"
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: root.ink
        shadowBlur: 1
        shadowOpacity: Math.min(1, 0.35 + MusicVisualizerService.bass * 0.65)
        shadowScale: 1.02
    }

    Loader {
        anchors.fill: parent
        active: root.active
        sourceComponent: ({
            bars: barsComp,
            wave: waveComp,
            mirror: mirrorComp,
            ring: ringComp,
            nation: nationComp,
            particles: particlesComp,
            line: lineComp,
            blob: blobComp,
            dots: dotsComp
        })[root.style] ?? null
    }

    // 1. BARS
    Component {
        id: barsComp
        Item {
            Row {
                id: strip
                readonly property real barW: Math.max(1, (root.w - spacing * (root.count - 1)) / root.count)
                height: root.h
                spacing: Math.min(root.gap, root.w / root.count * 0.8)

                Repeater {
                    model: root.count
                    Rectangle {
                        required property int index
                        readonly property real v: root.resampled[index] ?? 0
                        y: strip.height - height
                        width: strip.barW
                        height: Math.max(4, v * root.h)
                        radius: width / 2
                        color: Qt.alpha(root.ink, 0.35 + v * 0.55)
                        Behavior on height { NumberAnimation { duration: 50 } }
                    }
                }
            }
        }
    }

    // 2. WAVE
    Component {
        id: waveComp
        Shape {
            id: shape
            readonly property int res: Math.max(160, Math.round(root.w / 4))
            readonly property real peak: root.h - 4
            property var levels: []
            property var points: []

            function sample(t) {
                const v = Math.min(1, root.spline(levels, Math.abs(t * 2 - 1) * (levels.length - 1), true));
                return (v + Math.sqrt(v * v + 0.0004)) / 2;
            }
            function rebuild() {
                levels = root.smoothed(levels, 0.55);
                const base = root.h;
                const pts = [Qt.point(0, base)];
                for (let i = 0; i <= res; i++) {
                    const t = i / res;
                    pts.push(Qt.point(t * root.w, base - (4 + sample(t) * peak)));
                }
                pts.push(Qt.point(root.w, base));
                points = pts;
            }

            Connections {
                target: root
                function onValuesChanged() { shape.rebuild(); }
            }

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0; y1: root.h - shape.peak
                    x2: 0; y2: root.h
                    GradientStop { position: 0; color: Qt.alpha(root.ink, 0.45) }
                    GradientStop { position: 1; color: Qt.alpha(root.ink, 0.05) }
                }
                PathPolyline { path: shape.points }
            }

            ShapePath {
                strokeWidth: 2
                strokeColor: root.ink
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                PathPolyline { path: shape.points.slice(1, -1) }
            }
        }
    }

    // 3. MIRROR
    Component {
        id: mirrorComp
        Item {
            Row {
                id: pairs
                readonly property int totalBars: root.count * 2
                readonly property real barW: Math.max(1, (root.w - spacing * (totalBars - 1)) / totalBars)
                height: root.h
                spacing: Math.min(root.gap, root.w / totalBars * 0.8)

                Repeater {
                    model: pairs.totalBars
                    Rectangle {
                        required property int index
                        readonly property real v: root.resampled[Math.floor(Math.abs(index - (root.count - 0.5)))] ?? 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: pairs.barW
                        height: Math.max(width, v * root.h)
                        radius: width / 2
                        color: root.ink
                        opacity: 0.5 + v * 0.5
                        Behavior on height { NumberAnimation { duration: 50 } }
                    }
                }
            }
        }
    }

    // 4. RING
    Component {
        id: ringComp
        Item {
            id: ringItem
            readonly property int rCount: 96
            readonly property real spike: 4
            readonly property real radius: root.sh * (0.14 + MusicVisualizerService.bass * 0.015) * root.k

            Rectangle {
                x: root.cx - width / 2
                y: root.cy - height / 2
                width: ringItem.radius * 2 - 12
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: Qt.alpha(root.ink, 0.35 + MusicVisualizerService.bass * 0.5)
            }

            Center {
                mode: root.centerMode
                d: ringItem.radius * 2 - 24
                rest: root.sh * 0.14 * root.k * 2 - 24
            }

            Repeater {
                model: ringItem.rCount
                Rectangle {
                    required property int index
                    readonly property real v: root.values[Math.round(Math.abs(index / ringItem.rCount * 2 - 1) * (root.n - 1))] ?? 0
                    readonly property real len: Math.max(4, v * root.sh * 0.14 * root.k)
                    x: root.cx - width / 2
                    y: root.cy - ringItem.radius - len
                    width: ringItem.spike
                    height: len
                    radius: width / 2
                    color: root.ink
                    opacity: 0.5 + v * 0.5
                    transform: Rotation {
                        origin.x: ringItem.spike / 2
                        origin.y: ringItem.radius + len
                        angle: index / ringItem.rCount * 360 + 180
                    }
                }
            }
        }
    }

    // 5. NATION (Trap Nation 6-layer FFT + halo.frag.qsb)
    Component {
        id: nationComp
        Item {
            id: rings
            readonly property int layers: 6
            readonly property int res: 240
            readonly property real pulse: 1 + MusicVisualizerService.bass * 0.1 + MusicVisualizerService.kick * 0.08
            readonly property real radius: root.sh * 0.13 * pulse * root.k
            readonly property real lift: 1.45
            readonly property real ceiling: 0.9
            readonly property real spread: 0.03
            readonly property real gapPx: 0.5
            readonly property int stopCount: 12
            readonly property var stops: MusicVisualizerService.nationPaletteStops(stopCount)
            readonly property real reach: root.sh * 0.03 * root.k
            readonly property real box: (root.sh * 0.13 * root.k * 1.18 * (2 + lift * (1 + (layers - 1) * spread)) + layers * gapPx) * 2 + 8
            readonly property var table: {
                const rows = [];
                for (let i = 0; i < res; i++) {
                    const a = i / res * Math.PI * 2;
                    rows.push({ s: Math.sin(a), c: Math.cos(a), t: 1 - Math.abs(i / res * 2 - 1) });
                }
                return rows;
            }
            readonly property var blur: [1, 2, 3, 4, 5, 4, 3, 2, 1].map(w => w / 25)
            property var paths: []

            function ringPath(spec, depth) {
                const c = box / 2;
                const base = radius + depth * gapPx;
                const reachPx = radius * lift * (1 + depth * spread);
                const capPx = radius * ceiling * (1 + depth * spread);
                const last = spec.length - 1;
                const disp = [];
                for (let idx = 0; idx < table.length; idx++) {
                    const r = table[idx];
                    const m = r.t * last;
                    const kIdx = Math.min(last - 1, Math.floor(m));
                    const v = spec[kIdx] + (spec[kIdx + 1] - spec[kIdx]) * (m - kIdx);
                    disp.push(capPx * (1 - Math.exp(-v * reachPx / capPx)));
                }
                const pts = [];
                for (let i = 0; i <= res; i++) {
                    let d = 0;
                    for (let j = 0; j < blur.length; j++)
                        d += disp[(i + j - 4 + res) % res] * blur[j];
                    const rad = base + d;
                    const r = table[i % res];
                    pts.push(Qt.point(c + r.s * rad, c - r.c * rad));
                }
                return pts;
            }

            function feed(line) {
                const specs = line.split("|").map(l => l.split(";").map(v => Number(v) / 1000 * root.gain * MusicVisualizerService.intensity));
                if (specs.length !== layers || specs.some(sp => sp.length < 2))
                    return;
                paths = specs.map((sp, kIdx) => ringPath(sp, kIdx));
            }

            Process {
                id: fft
                readonly property string variant: MusicVisualizerService.nationStyle
                running: root.active
                command: ["python3", root.nationScript]
                stdinEnabled: true
                onStarted: write(variant + "\n")
                onVariantChanged: if (running) write(variant + "\n")
                stdout: SplitParser {
                    onRead: data => rings.feed(data)
                }
            }

            Item {
                x: root.cx - width / 2
                y: root.cy - height / 2
                width: rings.box
                height: rings.box
                layer.enabled: true
                layer.samples: 4
                layer.effect: ShaderEffect {
                    readonly property size size: Qt.size(width, height)
                    readonly property real reach: rings.reach
                    readonly property var palette: strip
                    fragmentShader: Qt.resolvedUrl("../../assets/shaders/musicvisualizer/qsb/halo.frag.qsb")
                }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    NationRing { depth: 5 }
                    NationRing { depth: 4 }
                    NationRing { depth: 3 }
                    NationRing { depth: 2 }
                    NationRing { depth: 1 }
                    NationRing { depth: 0 }
                }
            }

            component NationRing: ShapePath {
                required property int depth
                strokeWidth: -1
                fillColor: depth === 0 ? Qt.rgba(0, 1, 0, 1) : Qt.rgba(1, 0, 0, 1)
                PathPolyline { path: rings.paths[depth] ?? [] }
            }

            Rectangle {
                id: paletteStrip
                width: 64
                height: 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    NationStop { k: 0 }
                    NationStop { k: 1 }
                    NationStop { k: 2 }
                    NationStop { k: 3 }
                    NationStop { k: 4 }
                    NationStop { k: 5 }
                    NationStop { k: 6 }
                    NationStop { k: 7 }
                    NationStop { k: 8 }
                    NationStop { k: 9 }
                    NationStop { k: 10 }
                    NationStop { k: 11 }
                }
            }

            ShaderEffectSource {
                id: strip
                sourceItem: paletteStrip
                hideSource: true
                visible: false
                width: paletteStrip.width
                height: paletteStrip.height
            }

            component NationStop: GradientStop {
                required property int k
                position: k / (rings.stopCount - 1)
                color: MusicVisualizerService.hueShift(rings.stops[k] ?? root.baseInk)
            }

            Rectangle {
                x: root.cx - width / 2
                y: root.cy - height / 2
                width: rings.radius * 2 + 2
                height: width
                radius: width / 2
                color: MusicVisualizerService.surfaceColor
                border.width: 3
                border.color: "#ffffff"
            }

            Center {
                mode: root.centerMode
                d: rings.radius * 2 - 4
                rest: root.sh * 0.13 * root.k * 2 - 4
            }
        }
    }

    // 6. PARTICLES (particles.frag.qsb)
    Component {
        id: particlesComp
        ShaderEffect {
            id: field
            readonly property var sectors: [70, 110, 170]
            readonly property var rates: [1.4, 1, 0.7]
            property real speed: 0.12
            property vector4d offsets: Qt.vector4d(0, 0, 0, 0)
            readonly property real aspect: width / Math.max(1, height)
            readonly property real pixel: 1 / Math.max(1, height)
            readonly property real inner: 0.12
            readonly property real level: Math.min(1, MusicVisualizerService.level * root.gain)
            readonly property point origin: Qt.point((MusicVisualizerService.posX - 0.5) * 2 * aspect, (MusicVisualizerService.posY - 0.5) * 2)
            readonly property real zoom: root.sh / Math.max(1, height)
            readonly property real density: 1.0
            readonly property real dotScale: 1.0
            readonly property color accent: root.ink
            readonly property color highlight: MusicVisualizerService.textColor
            fragmentShader: Qt.resolvedUrl("../../assets/shaders/musicvisualizer/qsb/particles.frag.qsb")

            FrameAnimation {
                running: root.active && root.visible
                onTriggered: {
                    const dt = Math.min(frameTime, 0.05);
                    const target = 0.12 + (MusicVisualizerService.bass * 1.1 + MusicVisualizerService.kick * 2.2) * root.gain;
                    field.speed += (target - field.speed) * Math.min(1, dt * (target > field.speed ? 14 : 3));
                    const o = [field.offsets.x, field.offsets.y, field.offsets.z];
                    for (let i = 0; i < 3; i++)
                        o[i] = (o[i] + dt * field.speed * field.rates[i] * field.sectors[i] / (Math.PI * 2)) % 4096;
                    field.offsets = Qt.vector4d(o[0], o[1], o[2], 0);
                }
            }
        }
    }

    // 7. LINE (neon oscillating line with echoes + dual glow)
    Component {
        id: lineComp
        Item {
            id: lineItem
            readonly property int res: 260
            readonly property real amp: root.h / 2 - 6
            property var levels: []
            property real phase: 0
            property var history: []
            readonly property var flat: [Qt.point(0, root.cy), Qt.point(root.w, root.cy)]
            property var echoes: [flat, flat, flat]
            property real speed: 1.2

            function rebuild() {
                levels = root.smoothed(levels, 0.55);
                const pts = [];
                for (let i = 0; i <= res; i++) {
                    const t = i / res;
                    const e = Math.min(1, Math.sin(Math.PI * t) * 1.6);
                    const edge = e * e * (3 - 2 * e);
                    const v = root.spline(levels, Math.abs(t * 2 - 1) * (root.n - 1), false);
                    pts.push(Qt.point(t * root.w, root.cy + Math.sin(t * Math.PI * 22 + phase) * v * amp * edge));
                }
                history = [pts].concat(history.slice(0, 11));
                const out = [];
                for (let kIdx = 1; kIdx <= 3; kIdx++) {
                    const src = history[kIdx * 4 - 1] ?? history[history.length - 1];
                    const sc = 1 + 0.18 * kIdx;
                    out.push(src ? src.map(p => Qt.point(p.x, root.cy + (p.y - root.cy) * sc)) : flat);
                }
                echoes = out;
            }

            Connections {
                target: root
                function onValuesChanged() { lineItem.rebuild(); }
            }

            FrameAnimation {
                running: root.active && root.visible
                onTriggered: {
                    const dt = Math.min(frameTime, 0.05);
                    const target = 1.2 + (MusicVisualizerService.bass * 2.5 + MusicVisualizerService.kick * 4) * root.gain;
                    lineItem.speed += (target - lineItem.speed) * Math.min(1, dt * (target > lineItem.speed ? 12 : 2.5));
                    lineItem.phase = (lineItem.phase + dt * lineItem.speed) % (Math.PI * 2);
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: mainLine
                blurEnabled: true
                blurMax: 12
                blur: 1
                brightness: 0.35
                opacity: 0.9
            }
            MultiEffect {
                anchors.fill: parent
                source: mainLine
                blurEnabled: true
                blurMax: 48
                blur: 1
                brightness: 0.3
                opacity: 0.7 + MusicVisualizerService.bass * 0.3
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: 1.6; strokeColor: Qt.alpha(root.ink, 0.32); fillColor: "transparent"; PathPolyline { path: lineItem.echoes[0] } }
                ShapePath { strokeWidth: 1.3; strokeColor: Qt.alpha(root.ink, 0.18); fillColor: "transparent"; PathPolyline { path: lineItem.echoes[1] } }
                ShapePath { strokeWidth: 1.0; strokeColor: Qt.alpha(root.ink, 0.08); fillColor: "transparent"; PathPolyline { path: lineItem.echoes[2] } }
            }

            Shape {
                id: mainLine
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 2
                    strokeColor: root.ink
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline { path: lineItem.history[0] ?? lineItem.flat }
                }
            }
        }
    }

    // 8. BLOB (liquid harmonic organic sphere)
    Component {
        id: blobComp
        Item {
            id: blobItem
            readonly property int res: 160
            readonly property real reach: root.sh * 0.15 * root.k
            property real base: reach
            property real punch: 0
            property real clock: 0
            property var bands: [0, 0, 0, 0, 0, 0]
            property var skins: [[], [], []]
            Component.onCompleted: skins = [outline(2), outline(1), outline(0)]

            function outline(layerIdx) {
                const b = bands, pts = [];
                const lag = layerIdx * 0.18, grow = 1 + layerIdx * 0.04;
                const r0 = base * grow * (1 + punch * 0.1 * (1 - layerIdx * 0.4));
                const hit = 1 + punch * 0.3;
                const amps = [b[0] * 0.08 + 0.015, b[1] * 0.07 + 0.012, b[2] * 0.055 + 0.008, b[3] * 0.04, b[4] * 0.028, b[5] * 0.02].map(x => x * hit);
                const ks = [2, 3, 4, 5, 7, 9];
                const sp = [0.31, -0.23, 0.41, -0.37, 0.53, -0.61];
                for (let i = 0; i <= res; i++) {
                    const a = i / res * Math.PI * 2;
                    let d = 0;
                    for (let j = 0; j < 6; j++)
                        d += amps[j] * Math.sin(ks[j] * a + (clock - lag) * sp[j] * (j + 1) + j * 1.7 + layerIdx * 2.1);
                    const r = r0 * (1 + d * (1 - layerIdx * 0.25));
                    pts.push(Qt.point(root.cx + Math.cos(a) * r, root.cy + Math.sin(a) * r));
                }
                return pts;
            }

            FrameAnimation {
                running: root.active && root.visible
                onTriggered: {
                    const dt = Math.min(frameTime, 0.05);
                    const v = root.values, nLen = v.length || 1, out = [];
                    const fall = Math.min(1, dt * 8.5), rise = Math.min(1, dt * 30);
                    for (let j = 0; j < 6; j++) {
                        const lo = Math.floor(nLen * (Math.pow(2, j) - 1) / 63);
                        const hi = Math.max(lo + 1, Math.floor(nLen * (Math.pow(2, j + 1) - 1) / 63));
                        let s = 0;
                        for (let i = lo; i < hi; i++) s += v[i] ?? 0;
                        const t = Math.min(1, s / (hi - lo) * 1.4);
                        out.push(blobItem.bands[j] + (t - blobItem.bands[j]) * (t > blobItem.bands[j] ? rise : fall));
                    }
                    blobItem.bands = out;
                    blobItem.punch += (MusicVisualizerService.kick - blobItem.punch) * Math.min(1, dt * (MusicVisualizerService.kick > blobItem.punch ? 30 : 6));
                    const target = blobItem.reach + MusicVisualizerService.bass * 0.25 * blobItem.reach;
                    blobItem.base += (target - blobItem.base) * Math.min(1, dt * (target > blobItem.base ? 25 : 7));
                    blobItem.clock += dt * (1 + MusicVisualizerService.level * 3 + blobItem.punch * 4);
                    blobItem.skins = [blobItem.outline(2), blobItem.outline(1), blobItem.outline(0)];
                }
            }

            Repeater {
                model: 2
                Shape {
                    required property int index
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    opacity: index === 0 ? 0.25 : 0.5
                    ShapePath {
                        strokeWidth: 1
                        strokeColor: root.ink
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        PathPolyline { path: blobItem.skins[index].length ? blobItem.skins[index] : blobItem.skins[2] }
                    }
                }
            }

            Shape {
                id: frontBlob
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 2
                    strokeColor: root.ink
                    joinStyle: ShapePath.RoundJoin
                    fillGradient: RadialGradient {
                        centerX: root.cx; centerY: root.cy; centerRadius: blobItem.base * 1.3
                        focalX: root.cx; focalY: root.cy
                        GradientStop { position: 0; color: Qt.alpha(root.ink, 0.03) }
                        GradientStop { position: 1; color: Qt.alpha(root.ink, 0.28) }
                    }
                    PathPolyline { path: blobItem.skins[2] }
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: frontBlob
                blurEnabled: true
                blurMax: 32
                blur: 1
                brightness: 0.3
                opacity: 0.2 + blobItem.punch * 0.6
            }
        }
    }

    // 9. DOTS (LED matrix with falling peaks)
    Component {
        id: dotsComp
        Canvas {
            id: grid
            readonly property int cols: 48
            readonly property int rows: 14
            property var peaks: []
            renderStrategy: Canvas.Cooperative

            Connections {
                target: root
                function onValuesChanged() { grid.requestPaint(); }
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const cw = width / cols, rh = height / rows;
                const d = Math.max(1.5, Math.min(cw, rh) * 0.62);
                const v = root.values, nLen = root.n, pk = peaks;
                const on = root.ink.toString(), off = Qt.alpha(root.ink, 0.1).toString();
                for (let c = 0; c < cols; c++) {
                    const m = Math.abs(c / (cols - 1) * 2 - 1) * (nLen - 1), j = Math.floor(m), f = m - j;
                    const lv = (v[j] ?? 0) * (1 - f) + (v[Math.min(j + 1, nLen - 1)] ?? 0) * f;
                    const lit = Math.round(lv * rows);
                    pk[c] = Math.max(lit, (pk[c] ?? 0) - 0.25);
                    const x = (c + 0.5) * cw;
                    for (let r = 0; r < rows; r++) {
                        const y = height - (r + 0.5) * rh;
                        const peak = r === Math.ceil(pk[c]) - 1 && r >= lit;
                        ctx.globalAlpha = r < lit ? 0.45 + 0.55 * (r + 1) / rows : 1;
                        ctx.fillStyle = r < lit || peak ? on : off;
                        ctx.beginPath();
                        ctx.arc(x, y, d / 2, 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
                peaks = pk;
            }
        }
    }

    // Center disc content for ring & nation styles
    component Center: Item {
        id: center
        property string mode: "cover"
        property real d: 200
        property real rest: 200
        property date now: new Date()
        readonly property var player: MediaManager.active
        readonly property bool hasArt: ["cover", "cover+title", "vinyl"].includes(mode)
        readonly property bool hasText: ["title", "cover+title"].includes(mode)

        function wrap(str, px, maxW, maxLines, bold) {
            if (!str) return "";
            const fm = bold ? boldMetrics : metrics;
            const limit = maxW * 100 / Math.max(7, px);
            const lines = [];
            let cur = "";
            for (const wPart of String(str).split(/\s+/).filter(x => x)) {
                const next = cur ? cur + " " + wPart : wPart;
                if (!cur || fm.advanceWidth(next) <= limit)
                    cur = next;
                else {
                    lines.push(cur);
                    cur = wPart;
                }
            }
            if (cur) lines.push(cur);
            const out = lines.slice(0, maxLines);
            if (out.length)
                out[out.length - 1] = fm.elidedText(lines.slice(out.length - 1).join(" "), Qt.ElideRight, limit);
            return out.join("\n");
        }

        FontMetrics { id: metrics; font.family: Fonts.ui; font.pixelSize: 100 }
        FontMetrics { id: boldMetrics; font.family: Fonts.ui; font.pixelSize: 100; font.bold: true }

        visible: mode !== "none"
        x: root.cx - d / 2
        y: root.cy - d / 2
        width: d
        height: d

        ClippingRectangle {
            visible: center.hasArt
            anchors.fill: parent
            radius: width / 2
            color: Qt.alpha(root.ink, 0.16)

            Image {
                anchors.fill: parent
                source: center.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(512, 512)
                asynchronous: true
                smooth: true
                rotation: center.mode === "vinyl" ? spin.angle : 0
            }

            // Music note fallback when no cover art is available
            Text {
                visible: !(center.player?.trackArtUrl ?? "")
                anchors.centerIn: parent
                text: "music_note"
                font.family: Fonts.materialSymbolsRounded
                font.pixelSize: Math.max(24, center.rest * 0.35)
                color: Qt.alpha(root.ink, 0.65)
            }

            Rectangle {
                visible: center.mode === "cover+title"
                anchors.fill: parent
                color: Qt.alpha("#000000", 0.45)
            }
        }

        Repeater {
            model: center.mode === "vinyl" ? 3 : 0
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: center.d * (0.92 - index * 0.14)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha("#000000", 0.25)
            }
        }

        Rectangle {
            visible: center.mode === "vinyl"
            anchors.centerIn: parent
            width: center.d * 0.1
            height: width
            radius: width / 2
            color: MusicVisualizerService.surfaceColor
            border.width: 2
            border.color: Qt.alpha(root.ink, 0.6)
        }

        FrameAnimation {
            id: spin
            property real angle: 0
            running: center.mode === "vinyl" && root.active
            onTriggered: angle = (angle + frameTime * 180 * (1 + MusicVisualizerService.bass * 0.6)) % 360
        }

        Item {
            id: shaker
            readonly property real energy: Math.min(1, MusicVisualizerService.kick + MusicVisualizerService.bass * 0.35)
            property real jx: 0
            property real jy: 0
            property real jr: 0
            visible: center.hasText || ["lyrics", "clock", "progress"].includes(center.mode)
            width: center.d
            height: center.d
            transform: [
                Rotation { origin.x: shaker.width / 2; origin.y: shaker.height / 2; angle: shaker.jr },
                Translate { x: shaker.jx; y: shaker.jy }
            ]

            FrameAnimation {
                running: root.active && shaker.visible
                onTriggered: {
                    const amp = center.rest * 0.012 * shaker.energy;
                    const ease = Math.min(1, frameTime * 30);
                    shaker.jx += ((Math.random() * 2 - 1) * amp - shaker.jx) * ease;
                    shaker.jy += ((Math.random() * 2 - 1) * amp - shaker.jy) * ease;
                    shaker.jr += ((Math.random() * 2 - 1) * 1.5 * shaker.energy - shaker.jr) * ease;
                }
            }
        }

        Column {
            parent: shaker
            visible: center.hasText
            anchors.centerIn: parent
            spacing: center.rest * 0.02

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: center.wrap(center.player?.trackTitle || "Clavis Audio", center.rest * 0.1, center.rest * 0.78, 2, true)
                color: center.mode === "cover+title" ? "#ffffff" : root.ink
                font.family: Fonts.ui
                font.pixelSize: Math.max(8, center.rest * 0.1)
                font.weight: Font.Bold
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: center.wrap(center.player?.trackArtist || "", center.rest * 0.07, center.rest * 0.78, 1, false)
                color: center.mode === "cover+title" ? "#ffffff" : root.ink
                opacity: 0.75
                font.family: Fonts.ui
                font.pixelSize: Math.max(7, center.rest * 0.07)
            }
        }

        Shape {
            visible: center.mode === "progress"
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.alpha(root.ink, 0.2)
                strokeWidth: 3
                PathAngleArc { centerX: center.d / 2; centerY: center.d / 2; radiusX: center.d / 2 - 4; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: root.ink
                strokeWidth: 3
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: center.d / 2
                    centerY: center.d / 2
                    radiusX: center.d / 2 - 4
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360 * (center.player && center.player.length > 0 ? Math.min(1, MediaManager.currentPosition / center.player.length) : 0)
                }
            }
        }

        Text {
            parent: shaker
            visible: center.mode === "progress" || center.mode === "clock"
            anchors.centerIn: parent
            text: center.mode === "clock"
                ? Qt.formatTime(center.now, "hh:mm")
                : Math.floor(MediaManager.currentPosition / 60) + ":" + String(Math.floor(MediaManager.currentPosition % 60)).padStart(2, "0")
            color: root.ink
            font.family: Fonts.numeric
            font.pixelSize: Math.max(8, center.rest * (center.mode === "clock" ? 0.22 : 0.16))
            font.weight: Font.Light
        }

        Timer {
            running: center.mode === "clock" && root.active
            interval: 1000
            repeat: true
            triggeredOnStart: true
            onTriggered: center.now = new Date()
        }

        Text {
            parent: shaker
            visible: center.mode === "lyrics"
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            readonly property string currentLyric: {
                if (center.mode !== "lyrics") return "";
                const lines = Lyrics.lyrics;
                if (center.player && Lyrics.hasSynchronizedLyrics && lines && lines.length > 0) {
                    const idx = Lyrics.indexForTime(MediaManager.currentPosition);
                    if (idx >= 0 && idx < lines.length) {
                        const row = lines[idx];
                        return row.text ?? row.line ?? String(row);
                    }
                }
                return center.player?.trackTitle || "♪";
            }
            text: center.wrap(currentLyric, center.rest * 0.09, center.rest * 0.8, 4, false)
            color: root.ink
            font.family: Fonts.ui
            font.pixelSize: Math.max(8, center.rest * 0.09)
        }

        Rectangle {
            visible: center.mode === "pulse"
            anchors.centerIn: parent
            width: center.d * (0.55 + MusicVisualizerService.bass * 0.35)
            height: width
            radius: width / 2
            color: root.ink
            opacity: 0.25 + MusicVisualizerService.kick * 0.6
        }
    }
}
