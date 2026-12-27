#include "notice_placement.h"

#include <QtGlobal>
#include <limits>

namespace hxui::notice {

namespace {

int primaryOrFirst(const QList<ScreenDesc> &screens) {
    for (int i = 0; i < screens.size(); ++i)
        if (screens.at(i).primary)
            return i;
    return screens.isEmpty() ? -1 : 0;
}

qint64 distance2(const QRect &r, const QPoint &p) {
    const qint64 dx = p.x() < r.left() ? r.left() - p.x() : p.x() > r.right() ? p.x() - r.right() : 0;
    const qint64 dy = p.y() < r.top() ? r.top() - p.y() : p.y() > r.bottom() ? p.y() - r.bottom() : 0;
    return dx * dx + dy * dy;
}

int byCursor(const QList<ScreenDesc> &screens, const QPoint &c) {
    int best = -1;
    qint64 bestD = std::numeric_limits<qint64>::max();
    for (int i = 0; i < screens.size(); ++i) {
        const qint64 d = distance2(screens.at(i).geometry, c);
        if (d < bestD) { // the first screen containing it wins a tie (overlapping X11 mixed-scale layouts)
            bestD = d;
            best = i;
        }
    }
    return best;
}

} // namespace

bool isTop(Corner c) { return c == Corner::TopRight || c == Corner::TopLeft; }
bool isRight(Corner c) { return c == Corner::TopRight || c == Corner::BottomRight; }

Corner cornerFromString(const QString &s) {
    if (s == QLatin1String("top-left"))
        return Corner::TopLeft;
    if (s == QLatin1String("bottom-right"))
        return Corner::BottomRight;
    if (s == QLatin1String("bottom-left"))
        return Corner::BottomLeft;
    return Corner::TopRight;
}

QString cornerToString(Corner c) {
    switch (c) {
    case Corner::TopLeft: return QStringLiteral("top-left");
    case Corner::BottomRight: return QStringLiteral("bottom-right");
    case Corner::BottomLeft: return QStringLiteral("bottom-left");
    case Corner::TopRight: break;
    }
    return QStringLiteral("top-right");
}

ScreenPolicy policyFromString(const QString &s) {
    if (s == QLatin1String("cursor"))
        return ScreenPolicy::Cursor;
    if (s == QLatin1String("primary"))
        return ScreenPolicy::Primary;
    return ScreenPolicy::Active;
}

int chooseScreen(const QList<ScreenDesc> &screens, ScreenPolicy policy, const ScreenHints &hints) {
    if (screens.isEmpty())
        return -1;
    if (policy == ScreenPolicy::Active && !hints.activeWindowScreen.isEmpty()) {
        for (int i = 0; i < screens.size(); ++i)
            if (screens.at(i).name == hints.activeWindowScreen)
                return i;
    }
    if (policy != ScreenPolicy::Primary && hints.cursor)
        return byCursor(screens, *hints.cursor);
    return primaryOrFirst(screens);
}

QRect usableArea(const ScreenDesc &s) {
    const QRect a = s.available;
    if (a.isEmpty() || !s.geometry.contains(a) || a.width() * 2 < s.geometry.width() ||
        a.height() * 2 < s.geometry.height())
        return s.geometry;
    return a;
}

QMargins panelInsets(const ScreenDesc &s) {
    const QRect g = s.geometry;
    const QRect a = usableArea(s);
    return {a.left() - g.left(), a.top() - g.top(), g.right() - a.right(), g.bottom() - a.bottom()};
}

Layout layout(const QList<ScreenDesc> &screens, int index, const QList<QSize> &sizes, const Params &p) {
    Layout out;
    if (index < 0 || index >= screens.size())
        return out;
    out.screen = index;
    const ScreenDesc &s = screens.at(index);
    const QRect area = usableArea(s);
    const int m = qMax(0, p.margin);
    const int widthCap = qMax(1, p.maxWidth > 0 ? qMin(p.maxWidth, area.width() - 2 * m) : area.width() - 2 * m);
    out.maxHeight = qMax(1, area.height() - 2 * m);

    int w = 0;
    int content = 0;
    for (const QSize &z : sizes) {
        w = qMax(w, qMin(z.width(), widthCap));
        content += qMax(0, z.height());
    }
    if (!sizes.isEmpty())
        content += qMax(0, p.spacing) * int(sizes.size() - 1);
    out.contentHeight = content;
    out.overflow = content > out.maxHeight;
    const int h = qMax(1, qMin(content, out.maxHeight));
    w = qMax(1, w);

    const bool top = isTop(p.corner);
    const bool right = isRight(p.corner);
    const int x = right ? area.x() + area.width() - m - w : area.x() + m;
    const int y = top ? area.y() + m : area.y() + area.height() - m - h;
    out.window = QRect(x, y, w, h);

    // content runs from the corner outwards; `order` is the sequence of cards from the corner
    QList<int> order;
    for (int i = 0; i < sizes.size(); ++i)
        order << (p.newestAtCorner ? int(sizes.size()) - 1 - i : i);
    out.cards.resize(sizes.size());
    int along = 0;
    for (int k : order) {
        const QSize z = sizes.at(k);
        const int cw = qMin(z.width(), w);
        const int cx = right ? x + w - cw : x;
        const int cy = top ? y + along : y + h - along - z.height();
        out.cards[k] = QRect(cx, cy, cw, z.height());
        along += z.height() + qMax(0, p.spacing);
    }
    return out;
}

QMargins layerMargins(const ScreenDesc &s, Corner corner, int margin, bool compositorAvoidsPanels) {
    const QMargins in = compositorAvoidsPanels ? QMargins() : panelInsets(s);
    QMargins out;
    if (isTop(corner))
        out.setTop(in.top() + margin);
    else
        out.setBottom(in.bottom() + margin);
    if (isRight(corner))
        out.setRight(in.right() + margin);
    else
        out.setLeft(in.left() + margin);
    return out;
}

} // namespace hxui::notice
