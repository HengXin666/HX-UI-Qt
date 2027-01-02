// Genie: the macOS genie minimise as a reusable enter / exit. The surface pours into a target (a dock icon, the
// button that opened it) along a bending funnel and pours back out of it when shown. A ShaderEffect with a GridMesh
// and its own vertex shader (shaders/genie.vert) warps a live snapshot of the surface; the real surface is hidden
// only while the warp runs, and the effect exists only then, so nothing draws or ticks at rest.
//   Genie { id: genie; surface: dlg.contentItem.parent; target: dockIcon }
//   Dialog { id: dlg; motion: "genie"; origin: dockIcon }     // Dialog and CommandPalette build one themselves
//   B.Popup { enter: genie.enter; exit: genie.exit }           // any popup
//   Theme.popupMotion = "genie"                                 // every Dialog / CommandPalette without its own motion
// target null: the bottom centre of the window. Where shader effects cannot run (the software renderer) and under
// reduced motion, enter / exit fall back to the plain fade and scale (reduced motion lands at once).
import QtQuick

Item {
    id: root
    property Item surface: null          // what minimises: a popup's item (popup.contentItem.parent) or any Item
    property Item target: null
    property real progress: 0            // 0 shown .. 1 inside the target
    property int meshColumns: 8
    property int meshRows: 32
    readonly property bool supported: GraphicsInfo.api !== GraphicsInfo.Software
                                      && GraphicsInfo.shaderType === GraphicsInfo.RhiShader && !Theme.reducedMotion
    readonly property bool active: priv.active
    readonly property real pad: 24       // room round the surface for its shadow
    visible: false
    width: 0
    height: 0

    readonly property Transition enter: supported ? genieIn : plainIn
    readonly property Transition exit: supported ? genieOut : plainOut

    function begin() {
        if (!surface || !surface.parent)
            return;
        const host = surface.parent;
        effect.parent = host;
        effect.z = surface.z + 1;
        effect.x = surface.x - pad;
        effect.y = surface.y - pad;
        effect.width = surface.width + 2 * pad;
        effect.height = surface.height + 2 * pad;
        let t;
        if (target && target.visible) {
            const p = target.mapToItem(host, target.width / 2, target.height / 2);
            t = Qt.point(p.x - effect.x, p.y - effect.y);
            effect.targetWidth = Math.max(8, Math.min(target.width, effect.width * 0.2));
        } else {
            t = Qt.point(host.width / 2 - effect.x, host.height - effect.y);
            effect.targetWidth = 24;
        }
        effect.target = t;
        priv.active = true;
    }
    function end() { priv.active = false; }
    QtObject { id: priv; property bool active: false }

    ShaderEffectSource {
        id: snapshot
        sourceItem: priv.active ? root.surface : null
        hideSource: priv.active
        live: true
        sourceRect: root.surface ? Qt.rect(-root.pad, -root.pad, root.surface.width + 2 * root.pad, root.surface.height + 2 * root.pad)
                                 : Qt.rect(0, 0, 0, 0)
        visible: false
    }
    ShaderEffect {
        id: effect
        visible: priv.active
        property variant source: snapshot
        property real progress: root.progress
        property size size: Qt.size(width, height)
        property point target: Qt.point(0, 0)
        property real targetWidth: 24
        mesh: GridMesh { resolution: Qt.size(root.meshColumns, root.meshRows) }
        vertexShader: priv.active ? "qrc:/qt/qml/HxUi/shaders/genie.vert.qsb" : ""
        fragmentShader: priv.active ? "qrc:/qt/qml/HxUi/shaders/genie.frag.qsb" : ""
    }

    Transition {
        id: genieIn
        SequentialAnimation {
            ScriptAction { script: { root.progress = 1; root.begin(); } }
            NumberAnimation { target: root; property: "progress"; from: 1; to: 0; duration: Theme.durSlow + Theme.durBase
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
            ScriptAction { script: root.end() }
        }
    }
    Transition {
        id: genieOut
        SequentialAnimation {
            ScriptAction { script: { root.progress = 0; root.begin(); } }
            NumberAnimation { target: root; property: "progress"; from: 0; to: 1; duration: Theme.durSlow + Theme.durBase
                              easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeInOut }
            ScriptAction { script: { root.end(); root.progress = 0; } }
        }
    }
    Transition {
        id: plainIn
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Theme.durBase; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeOut }
    }
    Transition {
        id: plainOut
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: Theme.durFast }
        NumberAnimation { property: "scale"; from: 1; to: 0.98; duration: Theme.durFast }
    }
}
