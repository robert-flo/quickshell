# Music Visualizer & Reactive Wallpaper FX — Agent Integration Specification (`Clavis`)

> **Audience:** AI coding agents continuing this work after a clean OS reinstall.
> **Repository:** `robert-flo/quickshell` (Clavis Shell fork; base branch: `personal`, feature branch: `feat/music-visualizer`).
> **Status:** Working end-to-end prototype verified live on **Niri + Quickshell 0.3.2 + Qt 6.12.0 + PipeWire** (zero QML/shader runtime errors). Ready to be hardened into a production-grade Clavis feature.
> **Reference Upstream Inspiration:** `https://github.com/alexsh-coder/quickshell-dots` at commit `8c5ac5c88f210677825784869ad3a8a7433c2b35` (Hyprland + `awww` + Quickshell). All Hyprland / `awww` dependencies have already been stripped and replaced with native **Niri + Clavis** equivalents.

---

## 1. Mission & Product Goal

Integrate a first-class, Niri-native **Desktop Music Visualizer + Reactive Wallpaper FX** subsystem into **Clavis Shell**, exposing:

1. **9 real-time audio visualizer styles** rendered on `WlrLayer.Bottom` (under windows, above wallpaper, click-through via `mask: Region { item: Item {} }`):
   - `nation` — Trap Nation 6-layer FFT ring with `halo.frag.qsb` shader + dynamic neon palette derived from Clavis Material 3 tokens (`Appearance.m3colors`)
   - `ring` — Radial symmetric spectrum with bass-pulsing inner ring
   - `bars` — Classic bottom spectrum bars
   - `wave` — Smooth Catmull-Rom mirrored curve with vertical gradient fill
   - `mirror` — Center-mirrored symmetric bars (bass in the middle)
   - `particles` — Warp-speed starfield particles driven by bass/kick (`particles.frag.qsb`)
   - `line` — Neon oscillating waveform with 3 trailing echoes and dual-radius glow
   - `blob` — Liquid multi-harmonic organic sphere driven by 6 log-spaced bands
   - `dots` — LED dot matrix with falling peak hold (`Canvas`)
2. **Simultaneous multi-layer stacking:** Any secondary visualizer style(s) can be layered simultaneously behind/over the primary style (e.g., `nation` + `particles`, which is the default showcase preset).
3. **9 interactive center modes** for round styles (`nation`, `ring`):
   - `cover`, `vinyl` (33 RPM spinning art nudged by bass + grooves + spindle), `cover+title`, `title`, `lyrics` (bound to `Clavis.Lyrics`), `clock`, `progress` (circular track progress arc), `pulse`, `none`.
4. **Multiple audio analysis backends:**
   - Default 48-bar 60 FPS `cava` PipeWire stream (`level`, `bass`, `kick`, exponential settling on pause).
   - `nation-fft.py` (6 sliding FFT windows: 170..120 ms, 15–250 Hz adaptive bass tracking, 7 variants: `classic`, `lead`, `duet`, `wide`, `calm`, `drift`, `kick`).
   - `spectrum.py` (5 studio/creative FFT modes: `pro`, `vocal`, `punch`, `fluid`, `sub`).
5. **Reactive ambient glow + 10 reactive wallpaper effects** applied directly to Clavis's `DesktopWallpaper.qml` (`WallpaperTransitionSurface`):
   - Transform/effect FX: `zoom`, `shake`, `blur`, `glow` (`radial`, `bottom`, `around`, `halo`).
   - Shader FX via `wallfx.frag.qsb`: `pulse`, `ripple` (up to 4 simultaneous shockwave rings), `bloom` (quarter-res blurred screen blend + saturation/contrast swell), `vhs`, `rgb` (corner chromatic split), `hue` (continuous drift + kick jump).
   - Glitch shader FX via `glitch.frag.qsb`: `glitch` (7 tearing/compression variants: `wide`, `soft`, `sparse`, `thin`, `clean`, `gentle`, `edges`).
6. **Live Clavis IPC (`visualizer`) + interactive control UI.**

---

## 2. Repository Placement & Branching Strategy

- **Primary repository:** `robert-flo/quickshell` (Clavis Shell)
  - Base branch: `personal` (`origin = https://github.com/robert-flo/quickshell.git`, `upstream = StatIndet/quickshell.git` push-disabled).
  - Feature branch: `feat/music-visualizer`.
- **Do NOT put Clavis QML/C++/shader code in `rf-dotfiles`.**
  - `rf-dotfiles` (Chezmoi) should only receive thin user-level glue later (Phase 5):
    - Niri keybinds calling `qs -c clavis ipc call visualizer panel` / `toggle` (never hardcode repo or build paths in Niri config, per `AGENTS.md`).
    - Optional runtime package `python-numpy` in bootstrap only if Python FFT scripts are kept before Phase 2 C++ migration.

---

## 3. Mandatory Clavis Conventions (Read `AGENTS.md` First!)

Before modifying code in `robert-flo/quickshell`, obey all project constraints in `AGENTS.md`:

1. **QML module rules:**
   - `import qs.Common`, `import qs.Services`, `import qs.Modules.MusicVisualizer` are Quickshell root-relative shell modules. **Never add hand-written `qmldir` files** in pure QML directories.
   - Native C++ modules (`Clavis.Cava`, `Clavis.Lyrics`, `Clavis.Media`, etc.) are managed by `qt_add_qml_module()` in `core/CMakeLists.txt`.
   - **Critical Phase 2 rule:** *"展示组件不得创建 `Process` 或执行系统命令"* (Presentation components must not spawn `Process`). In the current prototype, `MusicVisualizerService.qml` spawns `cava` and `VisualizerCanvas.qml` spawns `nation-fft.py` / `spectrum.py` so everything works immediately without rebuilding C++. Moving audio capture into `Clavis.Cava` C++ (`core/src/audio_collector.h`) is the key architectural upgrade in Phase 2.
2. **Internationalization (`i18n/`):**
   - Production user-facing strings must be English `qsTr()` sources, synced into `i18n/clavis_en_US.ts`, `clavis_zh_CN.ts`, and `clavis_zh_TW.ts`. (The prototype panel currently uses quick Spanish testing labels and must be migrated to `qsTr()` English strings in Phase 1/3.)
3. **Shaders:**
   - Canonical path: `assets/shaders/musicvisualizer/frag/*.frag` (GLSL `#version 440` source) and `assets/shaders/musicvisualizer/qsb/*.frag.qsb` (compiled via `qsb --qt6`, using `scripts/build/compile-musicvisualizer-shaders.sh`, matching `scripts/build/compile-launcher-shaders.sh`).
   - `core/CMakeLists.txt` already installs `${CLAVIS_SOURCE_ROOT}/assets/`, `Modules/`, `Services/`, `AppShell.qml`, etc. into `etc/xdg/quickshell/clavis` automatically.
4. **Formatting & Quality Checks:**
   - Run `scripts/dev/format-qml.sh` on modified QML files, then `scripts/dev/check.sh` (use `--native` when touching `core/` or `CMakeLists.txt`).
   - Do **not** create source-text/grep assertion tests (`test_*_architecture.sh`, etc.). Only add deterministic C++ unit tests (e.g., FFT/beat-envelope math) or pure JS/QML state tests when justified.
5. **Development Live-Test Entry Point:**
   - Symlink or copy the repo to `~/.config/quickshell/clavis` (Quickshell prioritizes `$XDG_CONFIG_HOME/quickshell/clavis` over `/etc/xdg/quickshell/clavis`).
   - Restart via `systemctl --user restart clavis-shell.service` and inspect logs with `journalctl --user -u clavis-shell.service -n 50 --no-pager`.

---

## 4. Current Prototype Inventory (Already Committed on `feat/music-visualizer`)

| Path in `robert-flo/quickshell` | Role | Notes |
| :--- | :--- | :--- |
| `Services/MusicVisualizerService.qml` | Singleton audio + state + FX math engine | Runs 48-bar 60 FPS PipeWire `cava`, computes `values`/`level`/`bass`/`kick`, drives `WallFx` & `Glitch` uniforms, builds Clavis Material 3 neon palette, persists state to `Quickshell.statePath("clavis-music-visualizer.json")`. |
| `Modules/MusicVisualizer/VisualizerCanvas.qml` | Renderer for all 9 styles + `Center` component | Ports `VisualizerWidget.qml` to Clavis (`MusicVisualizerService`, `MediaManager`, `Clavis.Lyrics`, `Fonts`, `Appearance`). Uses `../../assets/shaders/musicvisualizer/qsb/{halo,particles}.frag.qsb` and `scripts/{nation-fft,spectrum}.py`. |
| `Modules/MusicVisualizer/MusicVisualizerLayer.qml` | Multi-screen `WlrLayer.Bottom` click-through overlay | Renders reactive `glowLayer` (`radial`/`bottom`/`around`), stacked extra `layers`, and main visualizer across `Quickshell.screens`. |
| `Modules/MusicVisualizer/WallpaperFxStage.qml` | Shader/transform wrapper for wallpapers | Applies `zoom`, `shake`, `blur`, `wallfx.frag.qsb` (+ quarter-res `bloomBlur`), and `glitch.frag.qsb`. Zero GPU overhead (`layer.enabled: false`) when FX are toggled off. |
| `Modules/MusicVisualizer/MusicVisualizerPanel.qml` | Floating interactive testing studio (`WlrLayer.Overlay`) | Right-edge Clavis-themed panel to live-toggle all 9 styles (left-click main, right-click layer), 9 center modes, 7 nation styles, 6 analyzers, sliders (intensity, scale, posY), glow modes, and 10 wallpaper FX. Dismiss with `Esc`. |
| `Modules/MusicVisualizer/MusicVisualizerHost.qml` | Top-level module assembly + `IpcHandler` (`target: "visualizer"`) | Instantiates `MusicVisualizerLayer`, `MusicVisualizerPanel`, and registers full IPC surface. |
| `Modules/MusicVisualizer/scripts/nation-fft.py` | 6-window adaptive bass FFT (`pw-record` + `numpy`) | Streams 60 FPS `layer0\|...\|layer5` (values `0..1000`) to stdout; accepts variant name (`classic`, `lead`, `duet`, `wide`, `calm`, `drift`, `kick`) on stdin. |
| `Modules/MusicVisualizer/scripts/spectrum.py` | 5-mode studio FFT (`pw-record` + `numpy`) | Modes: `pro`, `vocal`, `punch`, `fluid`, `sub`; streams 48 bands (`0..1000`) at 60 FPS. |
| `assets/shaders/musicvisualizer/frag/{halo,particles,wallfx,glitch}.frag` | GLSL `#version 440` shader sources | Exact uniform contracts documented in Section 5. |
| `assets/shaders/musicvisualizer/qsb/{halo,particles,wallfx,glitch}.frag.qsb` | Compiled Qt 6 RHI shaders (`qsb --qt6`) | Built and verified against Qt 6.12.0. |
| `scripts/build/compile-musicvisualizer-shaders.sh` | Rebuilds all `.frag` → `.frag.qsb` | Follows `scripts/build/compile-launcher-shaders.sh` convention. |
| `AppShell.qml` | Top-level hook (+2 lines) | `import qs.Modules.MusicVisualizer` + `MusicVisualizerHost {}` adjacent to `DesktopCardHost {}`. |
| `Modules/Wallpaper/DesktopWallpaper.qml` | Wallpaper FX hook | Wraps `WallpaperTransitionSurface` inside `WallpaperFxStage { anchors.fill: parent; on: root.visible; ... }`. |
| `docs/integracion.md` | This specification | Agent handoff & roadmap (placed in `docs/` per `.gitignore`). |

---

## 5. Technical Specifications & Contracts

### 5.1 Shader Uniform Contracts (`std140` / Qt 6 `ShaderEffect`)

All shaders are compiled via `qsb --qt6`. Property names in QML `ShaderEffect` MUST match uniform names in `layout(std140, binding = 0) uniform buf`:

1. **`halo.frag` (`assets/shaders/musicvisualizer/frag/halo.frag`)**
   - Uniforms: `size` (`vec2` / `size`), `reach` (`float` / `real`).
   - Samplers: `source` (binding 1, implicit from `layer.effect`), `palette` (binding 2, `ShaderEffectSource` of 64×2 horizontal gradient strip — **must remain sized when `visible: false`**, Qt 6.12 skips zero-sized textures).
   - Mask convention: green channel (`g > 0.5`) marks the front white ring (`depth === 0`); red channel marks the 5 colored outer FFT layers (`depth 1..5`).
2. **`particles.frag` (`assets/shaders/musicvisualizer/frag/particles.frag`)**
   - Uniforms: `aspect`, `pixel`, `inner`, `speed`, `level` (`float`), `offsets` (`vec4` / `vector4d`, wrapped mod `4096`), `accent` (`vec4` / `color`), `highlight` (`vec4` / `color`), `origin` (`vec2` / `point`), `zoom`, `density`, `dotScale` (`float`).
   - Sectors `[70, 110, 170]`, parallax rates `[1.4, 1.0, 0.7]`.
3. **`wallfx.frag` (`assets/shaders/musicvisualizer/frag/wallfx.frag`)**
   - Uniforms: `pulse`, `bloom`, `vhs`, `hue`, `hueMix`, `time` (`float`), `px` (`vec2` / `size`), `center` (`vec2` / `point` normalized 0..1), `ages` (`vec4` / `vector4d`, `-1` = inactive, lifetime `1.4s`), `amps` (`vec4` / `vector4d`), `sat`, `contrast`, `rgb` (`float`).
   - Samplers: `source` (binding 1), `glow` (binding 2, quarter-resolution `MultiEffect` blurred copy of `transformScene`).
4. **`glitch.frag` (`assets/shaders/musicvisualizer/frag/glitch.frag`)**
   - Uniforms: `split`, `burst`, `seed`, `tear` (`float`), `px` (`vec2` / `size`), `styles` (`float`: `0` strips only, `1` mix, `2` select by `variant`), `variant` (`float`: index `0..6` into `["wide","soft","sparse","thin","clean","gentle","edges"]`).
   - Sampler: `source` (binding 1).

### 5.2 Clavis Native Service Bindings (Replacing `quickshell-dots`)

| `quickshell-dots` dependency | Clavis native replacement | Notes |
| :--- | :--- | :--- |
| `Theme.qml` / `Accent.qml` (`Hyprland` + `matugen`) | `Appearance.m3colors` (`m3primary`, `m3secondary`, `m3tertiary`, `m3surface`, `m3onSurface`, `m3surfaceContainer`, `m3surfaceContainerHigh`, `m3outlineVariant`) + `Fonts.ui` / `Fonts.numeric` / `Fonts.materialSymbolsRounded` | Live-updates on every Clavis wallpaper or dark/light change. |
| `Players.qml` | `MediaManager.active` + `MediaManager.currentPosition` | Works with Spotify, browsers, MPV, etc. Note: `triggerMode: "always"` also lets raw PipeWire audio drive visualizers without MPRIS. |
| `Lyrics.qml` (`scripts/lyrics.py`) | `import Clavis.Lyrics` (`Lyrics.lyrics`, `Lyrics.hasSynchronizedLyrics`, `Lyrics.indexForTime(pos)`) | Already initialized by `LyricsTrackService` in `AppShell.qml`. |
| `Wallpaper.qml` (`awww`) + `WallpaperFx.qml` | `Modules/Wallpaper/DesktopWallpaper.qml` wrapped by `WallpaperFxStage` | Direct wrap on `WallpaperTransitionSurface`, zero duplicate image loading. |
| `Cava.qml` (`Process` `cava`) | Prototype uses `Process` `cava`; **Phase 2 target:** `Clavis.Cava` (`CavaProvider` + `AudioCollector`) | See Phase 2 below. |

### 5.3 IPC Surface (`qs -c clavis ipc call visualizer <method> [args]`)

| Method | Signature | Behavior |
| :--- | :--- | :--- |
| `toggle` | `toggle() -> string` | Master enable/disable (`"ON"` / `"OFF"`). |
| `panel` | `panel() -> string` | Toggle floating control panel (`"OPEN"` / `"CLOSED"`). |
| `style` | `style(name: string) -> string` | Set primary style (`nation`, `ring`, `bars`, `wave`, `mirror`, `particles`, `line`, `blob`, `dots`). |
| `layer` | `layer(name: string) -> string` | Toggle extra overlay layer on top of primary style. |
| `center` | `center(mode: string) -> string` | Set `nation`/`ring` center (`cover`, `vinyl`, `cover+title`, `title`, `lyrics`, `clock`, `progress`, `pulse`, `none`). |
| `analyzer` | `analyzer(name: string) -> string` | Set spectrum backend (`cava`, `pro`, `vocal`, `punch`, `fluid`, `sub`). |
| `nationStyle` | `nationStyle(name: string) -> string` | Set `nation-fft.py` variant (`classic`, `lead`, `duet`, `wide`, `calm`, `drift`, `kick`). |
| `intensity` | `intensity(val: real) -> string` | Global spectrum gain (`0.25 .. 2.0`). |
| `scale` | `scale(val: real) -> string` | Visualizer scale multiplier (`0.5 .. 1.6`). |
| `fx` | `fx(name: string) -> string` | Toggle one FX (`glow`, `zoom`, `shake`, `blur`, `pulse`, `ripple`, `bloom`, `vhs`, `rgb`, `hue`, `glitch`) or `"off"` to disable all wallpaper FX. |
| `mode` | `mode(m: string) -> string` | Set audio trigger mode (`"always"` \| `"mpris"`). |
| `status` | `status() -> string` | Returns JSON snapshot of active state. |

### 5.4 Runtime Dependencies (Arch Linux)

- Already required by Clavis: `quickshell`, `qt6-base`, `qt6-declarative`, `qt6-shadertools`, `pipewire`, `cava` / `libcava`, `playerctl`.
- Temporary prototype dependency (until Phase 2 C++ FFT port): `python-numpy` (`sudo pacman -S --needed python-numpy`) + `pw-record` (from `pipewire-audio`).

---

## 5.5 Pre-Merge Gate to `personal` (Why Not Merged Yet & Mandatory Checks)

Do **not** merge `feat/music-visualizer` into `personal` as-is. Resolve these 3 blockers first (important because `personal` propagates to `niri-test` and fresh workstation deployments):

1. **Idle CPU / PipeWire Capture (`triggerMode` default):**
   - The prototype defaults to `enabled: true` + `triggerMode: "always"`, keeping `cava`, `nation-fft.py`, and `pw-record` running continuously even with no audio playing.
   - **Requirement before merge:** Switch the default `triggerMode` to `"mpris"` (0% CPU when idle; only spawns/captures during playback) — or complete Phase 2 C++ `AudioCollector` ref-counting so capture stops completely when idle.
2. **Temporary `python-numpy` Dependency:**
   - `nation-fft.py` and `spectrum.py` currently require `python-numpy` (not yet listed in `rf-dotfiles/.chezmoidata/packages.json`).
   - **Requirement before merge:** Either eliminate Python/`numpy` via the Phase 2 native C++ port in `core/`, or explicitly declare `python-numpy` in `rf-dotfiles` `packages.json` if shipping the Python analyzer temporarily.
3. **`AGENTS.md` & CI Compliance:**
   - Prototype QML files have not yet run through `scripts/dev/format-qml.sh`, `scripts/dev/check.sh` (`qmllint`), English `qsTr()` + `i18n/*.ts` migration (Phase 1), or removal of `Process {}` from presentation QML components (Phase 2).
   - **Requirement before merge:** Pass `scripts/dev/check.sh` cleanly (`--native` if `core/` was touched).

> **Minimal Fast-Track Merge Alternative (only if user explicitly requests merging before Phase 2):**
> Change default `triggerMode` to `"mpris"`, run `scripts/dev/format-qml.sh` + `scripts/dev/check.sh`, migrate UI strings to `qsTr()`, and add `python-numpy` to `rf-dotfiles` `packages.json`.

---

## 6. Production Hardening Roadmap (Execute by Phase)

Each phase is self-contained and should leave `feat/music-visualizer` clean, formatted, and passing `scripts/dev/check.sh`.

### Phase 1 — Clavis Code Quality, Formatting & i18n Compliance
1. Run `scripts/dev/format-qml.sh` on all added/edited QML files and fix any `qmllint` warnings reported by `scripts/dev/check.sh`.
2. Verify `scripts/build/compile-musicvisualizer-shaders.sh` rebuilds all 4 `.qsb` files cleanly.
3. Convert all user-facing strings in `MusicVisualizerPanel.qml` (and future ControlCenter page) to English `qsTr()` and update `i18n/clavis_{en_US,zh_CN,zh_TW}.ts` per `docs/internationalization.md`.
4. Add unit-safe guard against `FileView` first-run missing state file warning if desired (or migrate state persistence into `PersonalizationConfig.qml` in Phase 3).
5. Document IPC commands in `docs/ipc.md`.

### Phase 2 — Native C++ Audio Backend in `core/` (Remove `Process` & `python-numpy`)
Currently:
- `core/src/audio_collector.h` (`AudioCollector`) already captures raw PipeWire audio in C++.
- `core/plugin/cava/src/cava_provider.h` (`CavaProvider`) already wraps `libcava` (`cava_plan`, `bars`, `values`, `active`, `available`).
- `AGENTS.md` forbids UI presentation components from spawning `Process`.

**Concrete tasks:**
1. Extend `CavaProvider` (or add a sibling `QML_ELEMENT` inside `Clavis.Cava`, e.g., `VisualizerAudioProvider`):
   - Expose `bars` (default 48), `values` (`QVector<double>`), `level`, `bass`, `kick`, `onset` computed in C++ with fast-attack / smooth-release envelopes (moving `feed()` math out of QML JS).
   - Expose a `triggerMode` / `active` lifecycle managed via `AudioSpectrum`-style ref-counting so PipeWire capture stops completely when idle.
2. Port `nation-fft.py` (6 sliding Hann-windowed real FFTs over 15–250 Hz adaptive bass span) and `spectrum.py` (`pro`, `vocal`, `punch`, `fluid`, `sub`) into C++ under `core/src/` (using `AudioCollector` + a lightweight FFT such as `fftw3`—already pulled in by `libcava`—or PocketFFT header-only):
   - Add deterministic C++ unit tests in `core/tests/` for envelope math, adaptive bass span bounds, and band resampling (explicitly aligned with `AGENTS.md` Test Policy).
3. Remove `Modules/MusicVisualizer/scripts/{nation-fft.py,spectrum.py}` and all `Process {}` blocks from `MusicVisualizerService.qml` and `VisualizerCanvas.qml`. Zero Python/`numpy`/`pw-record` runtime dependency.

### Phase 3 — Native Clavis UI, Presets & Bar/QuickSettings Integration
1. **Persistence & Per-Wallpaper Presets:**
   - Move global settings into `Services/PersonalizationConfig.qml` (or a dedicated `Services/MusicVisualizerConfig.qml` matching Clavis config conventions).
   - Optional: add per-wallpaper presets keyed by `WallpaperService` path (inspired by `quickshell-dots` `Desk.qml`), so each wallpaper can automatically switch style, position, and FX on wallpaper transitions.
2. **Control Center & Quick Settings UI (follow `docs/ui-guidelines.md`):**
   - Add a dedicated **Music Visualizer** section/page inside `Modules/ControlCenter/` (registering routes in `Common/settings-routes.json` so `Spotlight` search indexes it via `generate-search-catalog.py`).
   - Add a Quick Toggle tile in `Modules/QuickSettings/` / `Services/QuickToggleConfig.qml` for one-click visualizer On/Off.
   - Optionally keep `MusicVisualizerPanel.qml` as a lightweight quick-tweak popover (or trigger it from a new optional `visualizer` bar component in `Modules/Bar/`, inspired by `quickshell-dots/.config/quickshell/modules/bar/Visualizer.qml`).
3. **Interactive Positioning / Sizing (Optional):**
   - Port drag-to-move / resize handles (inspired by `quickshell-dots/.config/quickshell/modules/desk/DeskEditor.qml`) or integrate into Clavis's existing `Modules/DesktopCards/` edit mode!
4. **Refinements to `VisualizerCanvas.qml`:**
   - Expose per-style fine-tuning parameters already supported in `quickshell-dots` (`count`, `gap`, `round`, `fill: solid|fade`, `align: top|bottom`, `thickness`, `smooth`, `ringCount`, `ringWidth`, `ringSize`, `ringLine`, `pDensity`, `pSize`, `pSpeed`, `lineEcho`, `lineGlow`, `blobFill`, `blobSpin`, `dotRows`, per-FX gain sliders, and `Art.local` album art caching/crossfade).
   - Extract rich multi-hue OKLCH palette from Clavis's `MediaPalette` / `WallpaperPaletteSession` (or C++ `media_palette_backend.cpp`) so `nation`'s 12-stop gradient matches all dominant wallpaper hues, not only M3 primary/secondary/tertiary.

### Phase 4 — Multi-Backend Wallpaper FX Compatibility
Right now `WallpaperFxStage.qml` wraps `DesktopWallpaper.qml`'s `WallpaperTransitionSurface`, which is active when Clavis renders static wallpapers natively (`AwwwWallpaperService.quickshellContentVisible && !MpvpaperWallpaperService.active`).
- **When `MpvpaperWallpaperService.active` (live MP4 wallpapers):**
  - Port `quickshell-dots/.config/quickshell/shaders/mpv-fx.glsl` + `modules/musicfx/VideoFx.qml` (drives `mpvpaper` via mpv IPC socket) and `VideoGlow.qml` (transparent `WlrLayer.Bottom` glow layer over `mpvpaper`).
- **When `AwwwWallpaperService` renders wallpapers externally:**
  - Either keep `MusicVisualizerLayer.qml` (which already works over `awww` on `WlrLayer.Bottom`, including `glowLayer`!) and optionally render a reactive wallpaper copy only while `anyWallTransformFx && active` (just like `quickshell-dots`'s `WallpaperFx.qml`).

### Phase 5 — `rf-dotfiles` Integration (Post-Merge)
Once merged into `robert-flo/quickshell@personal`:
1. In `rf-dotfiles`, add Niri keybinds in `binds.kdl`:
   ```kdl
   Super+F1 repeat=false {
       spawn "qs" "-c" "clavis" "ipc" "call" "visualizer" "panel";
   };
   ```
   *(Already registered in `scripts/system/niri_config.py` `DEFAULT_BINDINGS` on this branch.)*
2. Update Clavis installation package / build so `/etc/xdg/quickshell/clavis` includes the new module and compiled `.qsb` shaders.

---

## 7. Extra Cherry-Pick Catalog from `alexsh-coder/quickshell-dots` (Commit `8c5ac5c88f210677825784869ad3a8a7433c2b35`)

Beyond the core Music Visualizer + Wallpaper FX already ported on this branch, the same upstream reference repo (`https://github.com/alexsh-coder/quickshell-dots`) contains additional standalone features worth cherry-picking into Clavis + Niri or `rf-dotfiles`:

### 7.1 Fully Portable to Clavis + Niri (No Hyprland Dependency)

1. **28 GLSL Wallpaper Transitions** — `.config/quickshell/shaders/wallswap.frag` (869 lines) + `.config/quickshell/modules/wallpaper/TransitionEffect.qml`
   - Clavis currently ships ~7 wallpaper transitions; this single shader provides **28** (`black hole`, `kaleidoscope`, `page curl`, `watercolor`, `honeycomb`, `tear`, `burn`, `sakura petals`, `speed lines`, `flip tiles`, `RGB split`, `swirl`, `ripple`, `datamosh`, `pixel sort`, `CRT`, `glitch`, `blinds`, etc.) with directional origin from any screen edge or from cursor coordinates.
   - Integration target in Clavis: `Modules/Wallpaper/WallpaperTransitionSurface.qml` + `assets/shaders/wallpaper/`.
2. **Beat-Reactive Effects on `mpvpaper` Video Wallpapers** — `.config/quickshell/modules/musicfx/VideoFx.qml` + `.config/quickshell/shaders/mpv-fx.glsl` + `.config/quickshell/modules/musicfx/VideoGlow.qml`
   - Sends `video-zoom`, `video-pan`, and `glsl-shader-opts` over `mpv`'s IPC socket so live MP4 wallpapers also zoom, shake, glitch, and RGB-split on the beat.
   - Integration target in Clavis: `Services/MpvpaperWallpaperService.qml` (Phase 4).
3. **Hidden Gem: 3D Ray-Marched Spectrogram Terrain** — `.config/quickshell/shaders/terrain.frag`
   - Already written and compiled (not even wired into upstream's UI yet): treats a ring-buffer spectrogram history texture as a height map and ray-marches a perspective 3D synthwave mountain terrain per pixel. Ideal candidate for **visualizer style #10** (`terrain`).
4. **Desktop Karaoke Lyrics + Tap-to-Sync Editor** — `.config/quickshell/modules/desk/LyricsWidget.qml` (1,095 lines) + `.config/quickshell/modules/bar/popouts/LyricsEditor.qml` + `.config/quickshell/scripts/lyrics-edit.py`
   - Word-by-word synced karaoke glow sweep on the desktop, plus a tap-along editor (`Space` timestamps each word/line into local `.lrc` files).
5. **Zero-Latency UI Sound Effects (SFX) with 6 CC0 Packs** — `.config/quickshell/services/Sfx.qml` + `.config/quickshell/sounds/library/`
   - 6 preloaded Kenney CC0 sound packs (`Glass`, `Clicky`, `Digital`, `Sci-fi`, `Casino`, `Paper`) via `QtMultimedia` for hover/click/toggle/notification feedback, with automatic mute when music is playing (`sfxMuteMusic`).
6. **Shader-Based Dynamic App Icon Recoloring** — `.config/quickshell/components/AppIcon.qml` + `.config/quickshell/shaders/appicon-stats.frag` + `.config/quickshell/shaders/appicon.frag`
   - Two-pass shader that detects each app icon's dominant hue and harmonizes it toward the current wallpaper accent so Dock/Launcher icons look unified without changing icon packs.
7. **Lockscreen Shaders** — `.config/quickshell/shaders/petals.frag` + `.config/quickshell/shaders/wave.frag`
   - Parallax falling sakura petals with pseudo-3D tumble (`petals.frag`) and an animated wave password line (`wave.frag`). Directly portable into Clavis `Modules/Lock/` (also used by `extras/sddm/rice`).
8. **Automatic XCursor Accent Recoloring + Instant Refresh Trick** — `.config/quickshell/scripts/cursor-recolor.py` + `.config/quickshell/modules/cursorfx/CursorKick.qml`
   - Generates tinted XCursor themes matching the wallpaper accent and flashes an invisible 1-frame `WlrLayer.Overlay` (`CursorKick.qml`) so the window underneath reloads the cursor shape immediately without moving the mouse.
9. **Top-Bar Mini Waveform Visualizer** — `.config/quickshell/modules/bar/Visualizer.qml` (80 lines)
   - Compact 12-bar symmetric spectrum that folds away when idle; left-click play/pause, right-click open FX controls, wheel adjusts intensity. Ideal optional component for Clavis `Modules/Bar/`.
10. **Standalone CLI Utilities (For `rf-dotfiles`)**
    - `.local/bin/pixfetch`: `fastfetch` with random crisp pixel-art logo via Kitty graphics protocol (and truecolor half-block fallback in other terminals).
    - `.local/bin/reddit-prep`: 19-line `ffmpeg` script to re-encode desktop recordings to crisp 1080p 60fps CFR H.264.

### 7.2 Visually Notable References (Coupled to Hyprland APIs)

- `.config/quickshell/modules/cursorfx/CursorFx.qml` (469 lines) — Particle trail + radial audio visualizer ring following the pointer globally (requires compositor global cursor coordinates; Hyprland-coupled).
- `.config/quickshell/modules/overview/Overview.qml` (613 lines) — `Super+Tab` 3D spinning window ring overview (tightly coupled to Hyprland window/layout IPC; Niri already has native overview).
- `.config/quickshell/modules/desk/DeskEditor.qml` (490 lines) — Visual drag/resize desktop widget editor with magnetic snap guides (useful UX reference alongside Clavis's `Modules/DesktopCards/`).

---

## 8. Post-Format Quick Resume Checklist (For the Next Agent)

After the user reinstalls their OS and clones `robert-flo/quickshell`:

```bash
# 1. Checkout the feature branch
git clone https://github.com/robert-flo/quickshell.git /opt/src/quickshell
cd /opt/src/quickshell
git checkout feat/music-visualizer

# 2. Ensure temporary prototype runtime dependency (until Phase 2 C++ port)
sudo pacman -S --needed python-numpy cava qt6-shadertools

# 3. Point user-local Quickshell clavis override to this checkout for live iteration
mkdir -p ~/.config/quickshell
ln -sfn /opt/src/quickshell ~/.config/quickshell/clavis
systemctl --user restart clavis-shell.service

# 4. Verify live IPC & open studio panel
qs -c clavis ipc call visualizer status
qs -c clavis ipc call visualizer panel
```

If `.frag` shaders are modified, recompile them with:
```bash
./scripts/build/compile-musicvisualizer-shaders.sh
```
