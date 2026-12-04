pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.Widgets.common
import "../../Common/NiriActionNames.js" as ActionNames

PanelWindow {
    id: root

    signal dismissed
    property var targetScreen: null
    property var shortcutMapConfig: ({})
    screen: targetScreen
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    color: "transparent"
    WlrLayershell.namespace: "clavis-shell-shortcut-map"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function applyShortcutMapConfig(text) {
        if (!text || text.trim() === "") {
            shortcutMapConfig = ({});
            return;
        }
        try {
            const parsed = JSON.parse(text);
            shortcutMapConfig = parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : (
                                                                                                     {});

        } catch (error) {
            console.warn("ShortcutMap: invalid shortcut-map.json:", error);
            shortcutMapConfig = ({});
        }
    }

    function overrideCategories(key) {
        const categories = shortcutMapConfig.categories || ({});
        if (!Object.prototype.hasOwnProperty.call(categories, key))
            return null;
        const value = categories[key];
        if (Array.isArray(value))
            return value.filter(category => typeof category === "string" && category.trim() !== "");
        return typeof value === "string" && value.trim() !== "" ? [value] : null;
    }

    function isHidden(key) {
        const hidden = shortcutMapConfig.hidden;
        return Array.isArray(hidden) && hidden.indexOf(key) >= 0;
    }

    function categoryTitle(title) {
        const titles = shortcutMapConfig.titles || ({});
        return Object.prototype.hasOwnProperty.call(titles, title) ? titles[title] : title;
    }

    function effectiveCategoryOrder() {
        const order = shortcutMapConfig.order;
        return Array.isArray(order) && order.length ? order : categoryOrder;
    }

    function extraEntries(bindings) {
        const extras = shortcutMapConfig.extra;
        if (!Array.isArray(extras))
            return [];
        const result = [];
        for (const extra of extras) {
            if (!extra || typeof extra.key !== "string" || extra.key === "" || isHidden(extra.key))
                continue;
            if (bindings.some(binding => binding.key === extra.key))
                continue;
            const categories = (Array.isArray(extra.categories) ? extra.categories :
                                                                  [extra.categories]).filter(category
                                                                                             => typeof category
                                                                                                === "string"
                                                                                                && category.trim(
                                                                                                    ) !== "").map(
                      category => categoryTitle(category));
            if (!categories.length)
                continue;
            result.push({
                            key: extra.key,
                            categories: categories,
                            name: typeof extra.name === "string" && extra.name !== "" ? extra.name : extra.key
                        });
        }
        return result;
    }

    readonly property var entries: {
        const names = {};
        NiriConfigService.actionCatalog.forEach(action => names[action.expression + ";"]
                                                          = ActionNames.translated(action.name));
        return NiriConfigService.bindings.filter(binding => !root.isHidden(binding.key)).map(binding => ({
            key: binding.key,
            categories: (root.overrideCategories(binding.key) || [root.category(binding.action,
                                                                                binding.key)]).map(category
                                                                                                   => root.categoryTitle(
                                                                                                          category)),
            name: binding.props["hotkey-overlay-title"] || names[binding.group] || root.actionName(
                binding.action)
        })).filter(entry => entry.categories.length > 0).concat(root.extraEntries(
        NiriConfigService.bindings));
    }

        function category(expression, key) {
        if (/wheelscroll|touchpadscroll|tabletstylusbutton/i.test(key || ""))
        return qsTr("Mouse");
        if (/^(?:Super|Mod)\+F\d+$/.test(key || ""))
        return qsTr("Function keys");
        const command = expression.split(/\s/)[0].replace(/;$/, "");
        if (command === "spawn" || command === "spawn-sh") {
        if (/wallpaper/.test(expression))
        return qsTr("Wallpaper");
        if (/"(?:qs|key)".*"ipc".*"call"/.test(expression))
        return qsTr("Shell");
        if (/\b(?:wpctl|pactl|pamixer|playerctl|amixer|brightnessctl|meeting-mode)\b/.test(expression))
        return qsTr("Media and hardware");
        if (/screenshot|capture-text|pick-color/.test(expression))
        return qsTr("Screenshots and recording");
        if (/reset-window-height/.test(expression))
        return qsTr("Window size");
        if (/toggle-windowed-fullscreen|maximize-window-to-edges/.test(expression))
        return qsTr("Window management");
        if (/expand-toggle|sticky-toggle/.test(expression))
        return qsTr("Window management");
        if (/kitty-opacity|scratch-toggle|kitty-grid/.test(expression))
        return qsTr("Desktop toggles");
        if (/cycle-animations|toggle-bars|toggle-maximize/.test(expression))
        return qsTr("Desktop toggles");
        if (/niri msg action/.test(expression))
        return qsTr("Window management");
        if (/clavis-reload|translate|time-notice|toggle-night|toggle-transparency/.test(expression))
        return qsTr("System");
        return qsTr("Applications");
    }
        if (/^(?:focus-workspace|focus-window-or-workspace)/.test(command))
        return qsTr("Workspace focus");
        if (/^move-(?:column|window)-.*workspace/.test(command))
        return qsTr("Move to workspace");
        if (/^move-workspace/.test(command))
        return qsTr("Move workspace");
        if (/workspace/.test(command))
        return qsTr("Workspaces");
        if (/screenshot|cast/.test(command))
        return qsTr("Screenshots and recording");
        if (/quit|suspend|power-off|power-on/.test(command))
        return qsTr("Session");
        if (/monitor|output/.test(command))
        return qsTr("Displays");
        if (/debug|overlay|inhibit|layout/.test(command))
        return qsTr("System");
        if (/^(?:focus-column|focus-window)-/.test(command))
        return qsTr("Window focus");
        if (/^(?:move-column|move-window)-|^consume-or-expel/.test(command))
        return qsTr("Window movement");
        if (/^(?:set-column-width|set-window-height)$/.test(command))
        return qsTr("Window size");
        if (/^(?:switch-preset-column-width|switch-preset-window-height)$/.test(command))
        return qsTr("Window size");
        return qsTr("Window management");
    }

        readonly property var categoryOrder: [qsTr("Shell"), qsTr("Applications"), qsTr("Function keys"), qsTr(
        "Window management"), qsTr("Window focus"), qsTr("Window movement"), qsTr("Window size"), qsTr(
        "Desktop toggles"), qsTr("Workspace focus"), qsTr("Move to workspace"), qsTr("Move workspace"), qsTr(
        "Workspaces"), qsTr("Displays"), qsTr("Mouse"), qsTr("Media and hardware"), qsTr("Wallpaper"), qsTr(
        "Screenshots and recording"), qsTr("System"), qsTr("Session")]

        readonly property var sections: {
        const result = [];
        const byCategory = {};
        for (const entry of entries) {
        for (const category of entry.categories) {
        if (!byCategory[category]) {
        byCategory[category] = {
        title: category,
        entries: []
    };
        result.push(byCategory[category]);
    }
        byCategory[category].entries.push(entry);
    }
    }
        const order = effectiveCategoryOrder();
        const position = title => {
        const index = order.indexOf(title);
        return index < 0 ? order.length : index;
    };
        return result.sort((a, b) => position(a.title) - position(b.title));
    }

        function actionName(expression) {
        const knownCommand = ActionNames.commandName(expression);
        if (knownCommand)
        return knownCommand;
        const command = expression.split(/\s/)[0];
        const entry = NiriConfigService.actionCatalog.find(action => action.category === "niri"
        && action.expression.split(/\s/)[0] === command);
        if (entry) {
        const argumentsText = expression.substring(command.length).replace(/;\s*$/, "").trim();
        return argumentsText ? qsTr("%1: %2").arg(ActionNames.translated(entry.name)).arg(argumentsText) :
        ActionNames.translated(entry.name);
    }
        const program = expression.match(/^spawn\s+"([^"]+)"/);
        return program ? qsTr("Run %1").arg(program[1].split("/").pop()) : expression;
    }

        function keys(value) {
        const aliases = {
        space: "Space",
        return: "Enter",
        escape: "Esc",
        left: "←",
        right: "→",
        up: "↑",
        down: "↓",
        comma: ",",
        period: ".",
        minus: "−",
        equal: "=",
        page_up: "PgUp",
        page_down: "PgDn",
        wheelscrollup: "Wheel ↑",
        wheelscrolldown: "Wheel ↓",
        wheelscrollleft: "Wheel ←",
        wheelscrollright: "Wheel →",
        touchpadscrollup: "Touchpad ↑",
        touchpadscrolldown: "Touchpad ↓",
        touchpadscrollleft: "Touchpad ←",
        touchpadscrollright: "Touchpad →"
    };
        return value.split("+").map(key => {
        if (key.toLowerCase() === "mod")
        return NiriConfigService.snapshot.modKey || "Super";
        return aliases[key.toLowerCase()] || key;
    });
    }

        MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
    }

        FileView {
        id: shortcutMapFile
        path: Paths.configHome + "/shortcut-map.json"
        watchChanges: true
        onLoaded: root.applyShortcutMapConfig(text())
        onLoadFailed: root.applyShortcutMapConfig("")
    }

        Rectangle {
        anchors.centerIn: parent
        width: Math.max(0, Math.min(1600, root.width * 0.94, root.width - 32))
        height: Math.max(0, Math.min(900, root.height * 0.88, root.height - 32))
        radius: Appearance.rounding.large
        color: Appearance.m3colors.m3surfaceContainerLow
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
        MouseArea {
        anchors.fill: parent
    }

        ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 32
        anchors.rightMargin: 32
        anchors.topMargin: 24
        anchors.bottomMargin: 24
        spacing: 20
        Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 56
        Text {
        anchors.centerIn: parent
        width: Math.max(0, parent.width - 96)
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("Shortcut map")
        color: Appearance.colors.colOnSurface
        font.family: Fonts.ui
        font.pixelSize: 30
        font.weight: Font.Bold
        elide: Text.ElideRight
    }
        IconButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        iconName: "close"
        accessibleName: qsTr("Close")
        onClicked: root.dismissed()
    }
    }
        InlineStatusBanner {
        Layout.fillWidth: true
        visible: NiriConfigService.error.length > 0
        message: NiriConfigService.error
        tone: "error"
    }
        Text {
        visible: root.entries.length === 0
        text: qsTr("No shortcuts assigned")
        color: Appearance.colors.colOnSurfaceVariant
        font.family: Fonts.ui
    }
        ListView {
        id: pages
        Layout.fillWidth: true
        Layout.fillHeight: true
        orientation: ListView.Horizontal
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        readonly property var sectionColumns: {
        const columns = [];
        let blocks = [];
        let used = 0;
        const available = Math.max(120, height - 20);
        for (const section of root.sections) {
        let offset = 0;
        while (offset < section.entries.length) {
        const gap = blocks.length ? 36 : 0;
        const headerHeight = offset === 0 ? 56 : 0;
        const count = Math.floor((available - used - gap - headerHeight) / 58);
        if (count < 1) {
        columns.push(blocks);
        blocks = [];
        used = 0;
        continue;
    }
        const entries = section.entries.slice(offset, offset + count);
        const blockHeight = headerHeight + entries.length * 58;
        blocks.push({
        title: section.title,
        headerHeight: headerHeight,
        entries: entries,
        y: used + gap,
        height: blockHeight
    });
        used += gap + blockHeight;
        offset += entries.length;
    }
    }
        if (blocks.length)
        columns.push(blocks);
        return columns;
    }
        readonly property int columnWidth: Math.max(0, Math.min(560, width))
        function stepColumn(direction) {
        if (count <= 0)
        return;
        const current = Math.max(0, indexAt(Math.min(contentX + columnWidth / 2, Math.max(0, contentWidth - 1)),
        height / 2));
        const target = Math.max(0, Math.min(count - 1, current + direction));
        positionViewAtIndex(target, ListView.Beginning);
    }
        model: sectionColumns
        spacing: 40
        ScrollBar.horizontal: StyledScrollBar {
        policy: ScrollBar.AsNeeded
    }
        focus: true
        Keys.onEscapePressed: root.dismissed()
        Keys.onRightPressed: pages.stepColumn(1)
        Keys.onLeftPressed: pages.stepColumn(-1)
        WheelScrollController {
        flickable: pages
        orientation: Qt.Horizontal
        enabled: pages.interactive
    }
        delegate: Item {
        id: page
        required property var modelData
        width: pages.columnWidth
        height: pages.height
        Repeater {
        model: page.modelData
        delegate: Item {
        id: sectionBlock
        required property var modelData
        width: pages.columnWidth
        height: modelData.height
        y: modelData.y
        Text {
        width: parent.width
        visible: sectionBlock.modelData.headerHeight > 0
        text: sectionBlock.modelData.title
        font.family: Fonts.ui
        font.pixelSize: 24
        font.weight: Font.Bold
        color: Appearance.colors.colOnSurface
        elide: Text.ElideRight
    }
        Grid {
        y: sectionBlock.modelData.headerHeight
        columns: 1
        columnSpacing: 24
        rowSpacing: 10
        Repeater {
        model: sectionBlock.modelData.entries
        delegate: RowLayout {
        id: entryCell
        required property var modelData
        width: pages.columnWidth
        height: 48
        spacing: 16
        Flickable {
        Layout.preferredWidth: entryCell.width * 0.46
        Layout.preferredHeight: 34
        contentWidth: keyRow.width
        contentHeight: height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Row {
        id: keyRow
        spacing: 4
        Repeater {
        model: root.keys(entryCell.modelData.key)
        delegate: Row {
        required property string modelData
        required property int index
        spacing: 4
        Text {
        visible: parent.index > 0
        text: "+"
        height: 32
        verticalAlignment: Text.AlignVCenter
        color: Appearance.colors.colOnSurfaceVariant
        font.family: Fonts.mono
        font.pixelSize: 16
    }
        ShortcutKeycap {
        keyText: parent.modelData
    }
    }
    }
    }
    }
        Text {
        Layout.fillWidth: true
        text: entryCell.modelData.name
        color: Appearance.colors.colOnSurface
        font.family: Fonts.ui
        font.pixelSize: 17
        maximumLineCount: 2
        wrapMode: Text.Wrap
        elide: Text.ElideRight
    }
    }
    }
    }
    }
    }
    }
    }
    }
    }
    }
