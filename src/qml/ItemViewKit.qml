// ItemViewKit: the selection, keep-by-key and type-to-jump shared by DetailList and ThumbnailGrid (internal).
//   ItemViewKit { id: kit; view: root; multiSelect: root.multiSelect; keyRole: root.keyRole }
// list / map are the selected rows; set(rows), select(i, modifiers), selectAll(). With keyRole set the key values of
// the selection and the current row are kept, and after a model reset, re-sort, insert or remove (or a new JS
// array) the rows holding those keys are selected again, one C++ pass (HxModelScan). typeAhead(text) collects the
// keys typed within a second and jumps to the next row whose typeAheadRole text starts with them, scanning only
// on the key press. Nothing here walks the model while scrolling.
import QtQuick

QtObject {
    id: kit
    required property Item view
    property bool multiSelect: true
    property string keyRole: ""
    property string typeAheadRole: ""
    property var list: []
    property var map: ({})
    property int anchor: -1
    property var keys: []           // keyRole values of list, taken when the selection or the model is about to change
    property var currentKey: undefined
    property var renameKey: undefined
    property string typed: ""
    property bool pending: false    // a restore is queued: later about-to signals must not re-read the moved rows
    // a JS array bound from QML can arrive as a sequence wrapper that Array.isArray does not recognise
    readonly property bool isArray: !!view.model && (Array.isArray(view.model)
                                    || (typeof view.model === "object" && typeof view.model.length === "number" && view.model.rowCount === undefined))
    readonly property bool isModel: !!view.model && typeof view.model === "object" && !isArray && view.model.rowCount !== undefined

    function valuesAt(role, rows) {
        if (!role)
            return rows.map(r => undefined);
        if (isArray)
            return rows.map(r => r >= 0 && r < view.model.length && view.model[r] ? view.model[r][role] : undefined);
        if (isModel)
            return HxModelScan.valuesAt(view.model, role, rows);
        return rows.map(r => undefined);
    }
    function valueAt(row, role) { return valuesAt(role, [row])[0]; }
    function rowsOf(role, wanted) {
        if (isModel)
            return HxModelScan.rowsOf(view.model, role, wanted);
        const out = wanted.map(k => -1);
        if (!isArray)
            return out;
        const slots = {}; // key -> its places in wanted (the current row's key is often also selected)
        wanted.forEach((k, i) => { if (k !== undefined) (slots[String(k)] = slots[String(k)] || []).push(i); });
        for (let r = 0; r < view.model.length; ++r) {
            const v = view.model[r] ? view.model[r][role] : undefined, at = v !== undefined ? slots[String(v)] : undefined;
            if (at) {
                at.forEach(i => out[i] = r);
                delete slots[String(v)]; // the first row holding a key wins
            }
        }
        return out;
    }

    function set(rows) {
        const m = {};
        rows.forEach(r => m[r] = true);
        map = m;
        list = rows.slice().sort((a, b) => a - b);
        snapshot();
    }
    function snapshot() {
        if (!keyRole)
            return;
        keys = valuesAt(keyRole, list);
        currentKey = view.currentIndex >= 0 ? valueAt(view.currentIndex, keyRole) : undefined;
        renameKey = view.renameIndex >= 0 ? valueAt(view.renameIndex, keyRole) : undefined;
    }
    // the model changed under the view: select the rows that now hold the kept keys
    function restore() {
        pending = false;
        if (!keyRole) {
            if (view.renameIndex >= view.count)
                view.renameIndex = -1;
            return;
        }
        const found = rowsOf(keyRole, keys.concat([currentKey, renameKey]));
        const cur = found[keys.length], ren = found[keys.length + 1];
        const rows = found.slice(0, keys.length).filter(r => r >= 0);
        const m = {};
        rows.forEach(r => m[r] = true);
        map = m;
        list = rows.sort((a, b) => a - b);
        anchor = cur;
        view.currentIndex = cur;
        if (view.renameIndex >= 0)
            view.moveRename(ren);
        snapshot();
    }
    function later() {
        pending = true;
        Qt.callLater(restore);
    }
    function modelReplaced() {
        if (keyRole) {
            restore();
        } else {
            set([]);
            anchor = -1;
        }
    }
    function countChanged() {
        if (!keyRole && list.length && list[list.length - 1] >= view.count)
            set(list.filter(k => k < view.count));
    }

    function select(i, modifiers) {
        if (i < 0 || i >= view.count)
            return;
        const mods = modifiers || 0;
        if (multiSelect && (mods & Qt.ShiftModifier)) {
            const a = anchor >= 0 ? anchor : i, out = (mods & Qt.ControlModifier) ? list.slice() : [];
            for (let k = Math.min(a, i); k <= Math.max(a, i); ++k)
                if (map[k] !== true || !(mods & Qt.ControlModifier))
                    out.push(k);
            set(out);
        } else if (multiSelect && (mods & Qt.ControlModifier)) {
            set(map[i] === true ? list.filter(k => k !== i) : list.concat([i]));
            anchor = i;
        } else {
            set([i]);
            anchor = i;
        }
        view.currentIndex = i;
        snapshot();
    }
    function selectAll() {
        const all = [];
        for (let i = 0; i < view.count; ++i)
            all.push(i);
        set(multiSelect ? all : (view.currentIndex >= 0 ? [view.currentIndex] : []));
    }

    // type-to-jump: true when the key was taken
    function findPrefix(prefix, from) {
        if (isModel)
            return HxModelScan.findPrefix(view.model, typeAheadRole, prefix, from);
        const n = isArray ? view.model.length : 0, p = prefix.toLowerCase();
        for (let k = 0; k < n; ++k) {
            const r = ((from + k) % n + n) % n, v = view.model[r] ? view.model[r][typeAheadRole] : undefined;
            if (v !== undefined && v !== null && String(v).toLowerCase().startsWith(p))
                return r;
        }
        return -1;
    }
    function typeAhead(text) {
        if (!typeAheadRole || view.count === 0 || !text || text.charCodeAt(0) < 32 || text.charCodeAt(0) === 127)
            return false;
        typed += text;
        typedReset.restart();
        const cur = Math.max(0, view.currentIndex);
        // a fresh key moves past the current row; more keys refine from it; the same key again cycles
        const cycling = typed.length > 1 && typed.split("").every(c => c === typed[0]);
        let hit = findPrefix(typed, typed.length === 1 ? cur + 1 : cur);
        if (hit < 0 && cycling)
            hit = findPrefix(typed[0], cur + 1);
        if (hit >= 0) {
            select(hit, 0);
            view.positionViewAtIndex(hit, ListView.Contain); // the same enum value on GridView
        }
        return true;
    }
    property Timer typedReset: Timer { interval: 1000; onTriggered: kit.typed = "" }

    // a C++ model tells us before it changes; take the keys then, since a rename changes them without a reselect
    property Connections modelWatch: Connections {
        target: kit.isModel ? kit.view.model : null
        ignoreUnknownSignals: true
        function onModelAboutToBeReset() { if (!kit.pending) kit.snapshot(); }
        function onLayoutAboutToBeChanged() { if (!kit.pending) kit.snapshot(); }
        function onRowsAboutToBeInserted() { if (!kit.pending) kit.snapshot(); }
        function onRowsAboutToBeRemoved() { if (!kit.pending) kit.snapshot(); }
        function onRowsAboutToBeMoved() { if (!kit.pending) kit.snapshot(); }
        function onModelReset() { kit.later(); }
        function onLayoutChanged() { kit.later(); }
        function onRowsInserted() { kit.later(); }
        function onRowsRemoved() { kit.later(); }
        function onRowsMoved() { kit.later(); }
    }
}
