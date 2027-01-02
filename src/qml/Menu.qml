// Menu: styled popup menu; use as a context menu with popup(), or open() it under a button.
//   Menu {
//       id: menu
//       MenuItem { text: "复制链接"; iconName: "copy"; shortcut: "Ctrl+C"; onTriggered: ... }
//       MenuSeparator {}
//       MenuItem { text: "删除"; iconName: "trash"; danger: true }
//   }
//   TapHandler { acceptedButtons: Qt.RightButton; onTapped: menu.popup() }
// Or fed by a model (after any declared items), e.g. a file manager's context menu built per click:
//   Menu { id: ctx; onTriggered: id => run(id)
//          model: [ { id: "open", text: "打开", icon: "folder-open", shortcut: "Enter" }, { separator: true },
//                   { id: "copy", text: "复制", icon: "copy", shortcut: "Ctrl+C", enabled: canCopy },
//                   { text: "新建", icon: "plus", children: [ { id: "dir", text: "文件夹" } ] },
//                   { id: "del", text: "删除", icon: "trash", danger: true } ] }
// Programs and other non-Lucide icons, drawn in their own colours:
//   { id: "app/firefox", text: "Firefox", themeIcon: "firefox", icon: "app-window" } // theme name, Lucide fallback
//   { id: "app/x", text: "X", icon: "/opt/x/x.png" }  or  icon: "image://my-provider/x"
// Entry keys: id, text, icon (Lucide name, or an image: a url with a scheme or an absolute path), themeIcon (a
// freedesktop icon theme name; when the theme lacks it, icon is used), shortcut (a hint), enabled (default true),
// separator, children (a submenu, same keys), and checkable / checked / danger as on MenuItem. triggered(id) fires for any entry,
// submenus included. A new model array rebuilds the items.
// `liquid` (Theme.liquidFx: the liquid material) makes it a Liquid Glass menu that springs out of its trigger:
// a LiquidGlass surface with a specular rim, scale 0.5 -> 1 on Theme.springBouncy from `origin` (the corner at the
// trigger: B.Popup.TopLeft for a menu opened under a button's left edge, TopRight for a right-aligned one).
//   Menu { id: more; origin: B.Popup.TopRight }   more.popup(btn, btn.width - more.width, btn.height + 4)
// Submenus keep a safe triangle (SafeTriangle, `safe`): heading diagonally for an open submenu, the rows crossed on
// the way do not take the highlight, so the submenu stays open.
import QtQuick
import QtQuick.Controls.Basic as B

B.Menu {
    id: menu
    property var model: null
    property bool liquid: Theme.liquidFx
    property int origin: B.Popup.TopLeft
    signal triggered(var id)

    padding: 4
    margins: 8
    // as wide as the widest entry (a long label with its shortcut), 180 to 360 px
    readonly property real widest: {
        let w = 0;
        for (let i = 0; i < count; ++i) {
            const it = itemAt(i);
            if (it) w = Math.max(w, it.implicitWidth);
        }
        return w;
    }
    implicitWidth: Math.min(360, Math.max(180, widest + leftPadding + rightPadding))

    delegate: MenuItem {}
    // the open submenu's surface, for the safe triangle (declared and model submenus alike)
    function openSubmenu() {
        for (let i = 0; i < count; ++i) {
            const m = menuAt(i);
            if (m && m.visible)
                return m.background;
        }
        return null;
    }
    // every pointer move over the menu feeds the triangle; rows (MenuItem) read safe.aiming
    function trackPointer(p) {
        safe.target = openSubmenu();
        safe.track(p);
    }
    readonly property SafeTriangle safe: SafeTriangle {}
    // every pointer move over the popup (rows included: hover reaches a parent's handlers) feeds the triangle. The
    // handler lives in an unplaced Item and moves onto the popup item: declared straight on the Menu it would have the
    // Menu (a QObject, not an Item) as its parent, which QQuickPointerHandler::setParentItem casts to an Item (a
    // segfault on Qt 6.12); an Item placed in contentItem would be taken in as a menu entry.
    readonly property Item tracker: Item {
        HoverHandler {
            parent: menu.contentItem ? menu.contentItem.parent : null
            onPointChanged: if (hovered) menu.trackPointer(point.scenePosition)
        }
    }
    onClosed: safe.reset()
    background: PopupSurface {
        implicitWidth: 180
        radius: Theme.skinValue("popupRadius", Theme.radiusLg)
        liquid: menu.liquid
    }
    // grows from the corner it opened at (the trigger or the pointer): scale 0.96 -> 1 and a fade; liquid: a spring
    transformOrigin: origin
    enter: liquid && !Theme.reducedMotion ? springIn : flatIn
    readonly property Transition flatIn: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    readonly property Transition springIn: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        SpringAnimation { property: "scale"; from: 0.5; to: 1; spring: Theme.springBouncy.spring; damping: Theme.springBouncy.damping; epsilon: 0.002 }
    }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast } }

    // { name, source } for an entry: a theme icon or image wins, else the Lucide name
    function iconOf(e) {
        const icon = e.icon || "";
        const image = icon.indexOf(":") > 1 || icon.startsWith("/");
        const source = e.themeIcon ? ThemeIcons.source(e.themeIcon) : "";
        return { name: image ? "" : icon, source: source !== "" ? source : image ? ThemeIcons.source(icon) : "" };
    }

    onModelChanged: build.rebuild()
    Component.onCompleted: build.rebuild()

    // the entries the model added (items, separators and submenus), dropped and made again on each new model
    readonly property QtObject build: QtObject {
        property var made: []
        readonly property Component item: Component { MenuItem {} }
        readonly property Component separator: Component { MenuSeparator {} }
        function rebuild() {
            if (!menu.contentItem)
                return;
            for (const m of made) { // both remove and destroy
                if (m.sub)
                    menu.removeMenu(m.obj);
                else
                    menu.removeItem(m.obj);
            }
            const out = [];
            for (const e of (menu.model || [])) {
                if (!e)
                    continue;
                if (e.separator) {
                    const s = separator.createObject(menu);
                    menu.addItem(s);
                    out.push({ obj: s, sub: false });
                } else if (e.children && e.children.length !== undefined) {
                    // a Menu.qml of its own, made at run time (a type cannot hold itself in its own file)
                    const sub = Qt.createComponent("Menu.qml").createObject(menu, { title: e.text || "", model: e.children });
                    sub.triggered.connect(id => menu.triggered(id));
                    menu.addMenu(sub);
                    out.push({ obj: sub, sub: true });
                    const row = menu.itemAt(menu.count - 1);
                    if (row && row.iconName !== undefined) {
                        const ic = menu.iconOf(e);
                        row.iconName = ic.name;
                        row.iconSource = ic.source;
                    }
                } else {
                    const ic = menu.iconOf(e);
                    const it = item.createObject(menu, { text: e.text || "", iconName: ic.name, iconSource: ic.source,
                                                         shortcut: e.shortcut || "",
                                                         enabled: e.enabled !== false, danger: !!e.danger,
                                                         checkable: !!e.checkable, checked: !!e.checked });
                    const id = e.id;
                    it.triggered.connect(() => menu.triggered(id));
                    menu.addItem(it);
                    out.push({ obj: it, sub: false });
                }
            }
            made = out;
        }
    }
}
