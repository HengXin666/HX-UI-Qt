// MenuSeparator: hairline between groups of MenuItems.
import QtQuick
import QtQuick.Controls.Basic as B

B.MenuSeparator {
    topPadding: 4
    bottomPadding: 4
    leftPadding: 8
    rightPadding: 8
    contentItem: Rectangle { implicitHeight: Theme.hairline; color: Theme.divider }
}
