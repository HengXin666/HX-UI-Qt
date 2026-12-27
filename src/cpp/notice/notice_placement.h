// Notice placement: the pure math behind NoticeHost (tests call it directly). Which screen a notice goes to,
// the usable area of that screen (panels on any edge cut it), and where a stack of cards sits in one of its
// corners. Every rectangle is in one screen's logical (device independent) coordinates: nothing is summed across
// screens, so mixed scales and the X11 "native origin, logical size" screen layout stay correct.
#pragma once

#include <QList>
#include <QMargins>
#include <QPoint>
#include <QRect>
#include <QSize>
#include <QString>
#include <optional>

namespace hxui::notice {

enum class Corner { TopRight, TopLeft, BottomRight, BottomLeft };
// Active: the screen of the active window, else the cursor's, else primary. Cursor: cursor, else primary.
enum class ScreenPolicy { Active, Cursor, Primary };

struct ScreenDesc {
    QString name;      // QScreen::name(), e.g. HDMI-A-3
    QRect geometry;    // QScreen::geometry()
    QRect available;   // QScreen::availableGeometry(): geometry minus panels / docks
    qreal dpr = 1;     // devicePixelRatio (informational: integer logical positions are what Qt takes)
    bool primary = false;
};

struct ScreenHints {
    QString activeWindowScreen;  // screen name of the window the user works in, when known
    std::optional<QPoint> cursor; // global cursor position, when the platform reports it (not on Wayland)
};

struct Params {
    Corner corner = Corner::TopRight;
    int margin = 12;          // from the usable area's edges
    int spacing = 8;          // between cards
    bool newestAtCorner = false; // false: the oldest card keeps the corner and newer ones stack away from it,
                                 // so a card never moves under the pointer when another one arrives
    int maxWidth = 0;         // 0: the usable width minus margins
};

struct Layout {
    int screen = -1;    // index into the screens given (-1: none)
    QRect window;       // where the stack window goes (clamped to maxHeight)
    QList<QRect> cards; // one per size given, same order (oldest first), unclipped content positions
    int contentHeight = 0;
    int maxHeight = 0;  // the tallest the stack may be on this screen
    bool overflow = false; // contentHeight > maxHeight: the stack scrolls
};

// -1 for an empty list. A cursor in no screen (a gap in a mixed-scale layout) picks the nearest screen.
int chooseScreen(const QList<ScreenDesc> &screens, ScreenPolicy policy, const ScreenHints &hints);
// The screen's available geometry, unless it is empty, outside the screen or smaller than half of it (bogus
// values seen on some platforms while outputs change), then the whole geometry.
QRect usableArea(const ScreenDesc &s);
// What panels take from each edge of the screen (geometry minus usable area).
QMargins panelInsets(const ScreenDesc &s);
// Lay `sizes` (oldest first) out in the corner of screen `index`.
Layout layout(const QList<ScreenDesc> &screens, int index, const QList<QSize> &sizes, const Params &p);
// Layer-shell anchors are relative to the whole output. A compositor that keeps a zone-0 surface off other
// surfaces' exclusive zones (KWin, wlroots) needs only the margin; otherwise the panel insets Qt reports are added.
QMargins layerMargins(const ScreenDesc &s, Corner corner, int margin, bool compositorAvoidsPanels);
bool isTop(Corner c);
bool isRight(Corner c);
Corner cornerFromString(const QString &s); // "top-right" (default), "top-left", "bottom-right", "bottom-left"
QString cornerToString(Corner c);
ScreenPolicy policyFromString(const QString &s); // "active" (default), "cursor", "primary"

} // namespace hxui::notice
