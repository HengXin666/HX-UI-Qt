// TrayIndicator: a glyph-level network speed indicator for a system tray, readable at 22 px. No digits: two columns,
// upload (arrow up) and download (arrow down), each an arrow head over four segments; how many segments are lit
// is the rate on a log scale (level()), the colours say the direction, the state recolours or greys the whole
// glyph. The exact numbers go in the tooltip and the menu header (tooltip(), rateText()).
//   QIcon icon = hxui::TrayIndicator::icon(up, down, hxui::TrayIndicator::Busy, {});
// In QML (gallery, previews): Image { source: "image://hxtray/<up>/<down>/<state>/<dark|light>/<size>" }
// after hxui::TrayIndicator::registerProvider(engine).
#pragma once

#include <QColor>
#include <QIcon>
#include <QImage>
#include <QString>

class QQmlEngine;

namespace hxui {

struct TrayIndicatorStyle {
    bool darkPanel = true;                  // the panel behind the icon (KDE Breeze dark: true)
    QColor up = QColor(0x81, 0x8c, 0xf8);   // indigo, Theme.chart1
    QColor down = QColor(0x22, 0xd3, 0xee); // cyan, Theme.chart2
    QColor slow = QColor(0xf5, 0x9e, 0x0b); // amber
};

class TrayIndicator {
public:
    enum State { Idle, Busy, Slow, Offline };

    using Style = TrayIndicatorStyle;

    // 0 (< 1 KB/s) .. 4 (>= 10 MB/s): 1 KB, 64 KB, 1 MB, 10 MB thresholds
    static int level(double bytesPerSecond);
    // One image of size x size logical pixels at the given device pixel ratio.
    static QImage render(double up, double down, State state, int size, qreal dpr = 1.0, const Style &style = {});
    // An icon with 16, 22, 24, 32, 48 px at 1x and 2x.
    static QIcon icon(double up, double down, State state, const Style &style = {});
    // "1.2 MB/s"
    static QString rateText(double bytesPerSecond);
    // "↑ 1.2 MB/s   ↓ 8.0 MB/s" (or the state's word when idle-less: 离线)
    static QString tooltip(double up, double down, State state);
    static State stateFromString(const QString &s);

    // image://hxtray/<up>/<down>/<idle|busy|slow|offline>/<dark|light>/<size>[@<dpr>]
    static void registerProvider(QQmlEngine *engine);
};

} // namespace hxui
