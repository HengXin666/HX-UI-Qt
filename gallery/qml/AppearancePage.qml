// 外观: the library's ThemeEditor on a Page: edits the theme primitives live (Theme.engine), per variant, with
// presets, a preview, a colour picker and sharing. The gallery saves the result (Theme.engine.persistent).
import QtQuick
import HxUi

Page {
    id: page
    title: "外观"
    subtitle: "主题由几项原语推导出全部颜色, 圆角, 间距和动效. 改动立即作用于整个应用, 可以导出分享."

    function find(item, name) {
        if (item.objectName === name)
            return item;
        for (let i = 0; i < item.children.length; ++i) {
            const hit = find(item.children[i], name);
            if (hit)
                return hit;
        }
        return null;
    }
    // screenshot hooks
    function openPicker() { const f = find(editor, "colorField:accent"); if (f) { scrollTo(f); f.openPicker(); } }
    function editOther() { editor.variant = Theme.dark ? "light" : "dark"; contentY = 0; }
    function closeAll() {
        const f = find(editor, "colorField:accent");
        if (f) f.popupOpen = false;
        editor.variant = Qt.binding(() => Theme.dark ? "dark" : "light");
        contentY = 0;
    }

    ThemeEditor { id: editor }
}
