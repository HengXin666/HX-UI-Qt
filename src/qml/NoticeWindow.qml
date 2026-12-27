// NoticeWindow: the desktop window of a NoticeHost: transparent, sized to its NoticeStack, shown while the host has
// a shown notice. The host places it (layer-shell on Wayland, a frameless tool window elsewhere) in its corner of the
// screen the user works on, below / beside the panels, and keeps focus away unless a card needs the keyboard.
//   NoticeHost { id: host; handoff: island }
//   NoticeWindow { host: host }                         // then host.post({ title: ..., actions: [...] })
//   NoticeWindow { host: host; delegate: MyCard {} }    // custom cards, see NoticeStack
// Declare it outside any Item (the root, a QtObject property, an Instantiator): a Window inside an Item becomes that
// item's embedded child window (Qt 6.7+).
import QtQuick

Window {
    id: win
    required property NoticeHost host
    property alias delegate: stack.delegate
    property int cardWidth: 380
    property bool forceVisible: false // screenshots
    readonly property int pad: Theme.space3 // room for the card shadow; the host's margin is outside it

    title: "Notices"
    color: "transparent"
    width: cardWidth + 2 * pad
    height: Math.max(1, stack.implicitHeight + 2 * pad)
    visible: forceVisible || (!!host && host.windowWanted)
    Component.onCompleted: if (host) host.window = win
    onHostChanged: if (host) host.window = win

    NoticeStack {
        id: stack
        host: win.host
        x: win.pad
        y: win.pad
        width: win.cardWidth
        maxHeight: Math.max(120, (win.host && win.host.maxHeight > 0 ? win.host.maxHeight : 800) - 2 * win.pad)
    }
}
