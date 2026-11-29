import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services

Item {
    id: root

    MusicVisualizerLayer {}
    MusicVisualizerPanel {}

    IpcHandler {
        target: "visualizer"

        function toggle(): string {
            MusicVisualizerService.enabled = !MusicVisualizerService.enabled;
            return MusicVisualizerService.enabled ? "ON" : "OFF";
        }

        function panel(): string {
            MusicVisualizerService.panelOpen = !MusicVisualizerService.panelOpen;
            return MusicVisualizerService.panelOpen ? "OPEN" : "CLOSED";
        }

        function style(name: string): string {
            if (!MusicVisualizerService.styles.includes(name))
                return "INVALID (" + MusicVisualizerService.styles.join(",") + ")";
            MusicVisualizerService.setStyle(name);
            return "OK:" + name;
        }

        function layer(name: string): string {
            if (!MusicVisualizerService.styles.includes(name))
                return "INVALID";
            MusicVisualizerService.toggleLayer(name);
            return "LAYERS:" + Array.from(MusicVisualizerService.layers).join(",");
        }

        function center(mode: string): string {
            if (!MusicVisualizerService.centerModes.includes(mode))
                return "INVALID (" + MusicVisualizerService.centerModes.join(",") + ")";
            MusicVisualizerService.centerMode = mode;
            return "OK:" + mode;
        }

        function analyzer(name: string): string {
            if (!MusicVisualizerService.analyzers.includes(name))
                return "INVALID (" + MusicVisualizerService.analyzers.join(",") + ")";
            MusicVisualizerService.analyzer = name;
            return "OK:" + name;
        }

        function nationStyle(name: string): string {
            if (!MusicVisualizerService.nationStyles.includes(name))
                return "INVALID (" + MusicVisualizerService.nationStyles.join(",") + ")";
            MusicVisualizerService.nationStyle = name;
            return "OK:" + name;
        }

        function intensity(val: real): string {
            MusicVisualizerService.setIntensity(val);
            return "OK:" + MusicVisualizerService.intensity;
        }

        function scale(val: real): string {
            MusicVisualizerService.setScale(val);
            return "OK:" + MusicVisualizerService.scale;
        }

        function fx(name: string): string {
            if (name === "off") {
                MusicVisualizerService.resetAllFx();
                return "ALL_FX_OFF";
            }
            const on = MusicVisualizerService.toggleFx(name);
            return name + ":" + (on ? "ON" : "OFF");
        }

        function mode(m: string): string {
            if (m !== "always" && m !== "mpris")
                return "INVALID (always|mpris)";
            MusicVisualizerService.triggerMode = m;
            return "OK:" + m;
        }

        function status(): string {
            return JSON.stringify({
                enabled: MusicVisualizerService.enabled,
                active: MusicVisualizerService.active,
                triggerMode: MusicVisualizerService.triggerMode,
                style: MusicVisualizerService.style,
                layers: Array.from(MusicVisualizerService.layers),
                centerMode: MusicVisualizerService.centerMode,
                analyzer: MusicVisualizerService.analyzer,
                nationStyle: MusicVisualizerService.nationStyle,
                intensity: MusicVisualizerService.intensity,
                scale: MusicVisualizerService.scale,
                panelOpen: MusicVisualizerService.panelOpen
            });
        }
    }
}
