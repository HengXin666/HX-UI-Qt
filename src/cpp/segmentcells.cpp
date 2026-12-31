#include "segmentcells.h"

#include <QJSValue>
#include <QPainter>
#include <QPainterPath>
#include <algorithm>
#include <cmath>

namespace hxui {

namespace {

QColor mix(const QColor &a, const QColor &b, qreal t) {
    return QColor::fromRgbF(float(a.redF() + (b.redF() - a.redF()) * t), float(a.greenF() + (b.greenF() - a.greenF()) * t),
                            float(a.blueF() + (b.blueF() - a.blueF()) * t), float(a.alphaF() + (b.alphaF() - a.alphaF()) * t));
}

quint8 levelOf(double written, double length) {
    if (length <= 0 || written >= length - 0.5)
        return 255;
    return quint8(std::clamp(std::lround(255.0 * written / length), 0L, 254L));
}

const char *stateName(SegmentCells::State s) {
    switch (s) {
    case SegmentCells::Done: return "done";
    case SegmentCells::Active: return "active";
    case SegmentCells::Slow: return "slow";
    case SegmentCells::Failed: return "failed";
    case SegmentCells::Pending: break;
    }
    return "pending";
}

} // namespace

SegmentCells::SegmentCells(QQuickItem *parent) : QQuickPaintedItem(parent) {
    setAntialiasing(true);
}

SegmentCells::State SegmentCells::parseState(const QString &s) {
    if (s == u"done" || s == u"finished") return Done;
    if (s == u"active" || s == u"downloading" || s == u"running") return Active;
    if (s == u"slow") return Slow;
    if (s == u"failed" || s == u"error") return Failed;
    return Pending;
}

SegmentCells::Segment SegmentCells::parseSegment(const QVariantMap &m) {
    Segment s;
    s.begin = std::max(0.0, m.value(QStringLiteral("begin")).toDouble());
    s.end = std::max(s.begin, m.value(QStringLiteral("end")).toDouble());
    s.done = std::clamp(m.value(QStringLiteral("done")).toDouble(), 0.0, s.end - s.begin);
    s.state = parseState(m.value(QStringLiteral("state")).toString());
    if (s.state == Done)
        s.done = s.end - s.begin;
    return s;
}

QList<SegmentCells::Cell> SegmentCells::fromSegments(const QList<Segment> &segments, double total, int cells) {
    QList<Cell> out(std::max(0, cells));
    if (cells <= 0 || !(total > 0))
        return out;
    const double step = total / cells;
    const auto cellOf = [&](double pos) { return std::clamp(int(std::floor(pos / step)), 0, cells - 1); };
    QList<double> written(cells, 0.0);
    for (const Segment &s : segments) {
        const double a = std::min(s.begin, total), b = std::min(s.begin + s.done, total);
        if (b <= a) continue;
        for (int c = cellOf(a); c < cells && c * step < b; ++c)
            written[c] += std::min(b, (c + 1) * step) - std::max(a, c * step);
    }
    for (int c = 0; c < cells; ++c) {
        out[c].level = levelOf(written[c], std::min(total, (c + 1) * step) - c * step);
        out[c].state = out[c].level == 255 ? Done : Pending;
    }
    // failures first, so the write position of a live segment shows over a failed neighbour's cell
    for (const State pass : {Failed, Slow, Active}) {
        for (const Segment &s : segments) {
            if (s.state != pass || s.done >= s.end - s.begin || s.begin >= total) continue;
            const double head = s.begin + s.done;
            if (pass == Failed) {
                for (int c = cellOf(head); c < cells && c * step < std::min(s.end, total); ++c)
                    if (out[c].level < 255) out[c].state = Failed;
            } else {
                out[cellOf(head)].state = pass;
            }
        }
    }
    return out;
}

QList<SegmentCells::Cell> SegmentCells::fromLevels(const QByteArray &levels, int cells) {
    const qsizetype pieces = levels.size();
    const int n = int(std::min<qsizetype>(std::max(0, cells), pieces));
    QList<Cell> out(n);
    for (int c = 0; c < n; ++c) {
        const qsizetype a = pieces * c / n, b = std::max(a + 1, pieces * (c + 1) / n);
        qint64 sum = 0;
        for (qsizetype i = a; i < b; ++i) sum += quint8(levels.at(i));
        const qint64 count = b - a;
        out[c].level = sum == 255 * count ? 255 : quint8(std::min<qint64>(254, (sum + count / 2) / count));
        out[c].state = out[c].level == 255 ? Done : Pending;
    }
    return out;
}

void SegmentCells::setLevels(const QVariant &v) {
    levelsIn_ = v;
    if (v.metaType().id() == QMetaType::QByteArray) {
        levelBytes_ = v.toByteArray();
    } else {
        const QVariantList list = v.metaType() == QMetaType::fromType<QJSValue>() ? v.value<QJSValue>().toVariant().toList() : v.toList();
        levelBytes_.resize(list.size());
        for (qsizetype i = 0; i < list.size(); ++i)
            levelBytes_[i] = char(std::clamp(list.at(i).toInt(), 0, 255));
    }
    source_ = Source::Levels;
    emit inputChanged();
    rebuild();
}

void SegmentCells::setSegments(const QVariantList &v) {
    segmentsIn_ = v;
    segs_.clear();
    segs_.reserve(v.size());
    for (const QVariant &s : v) segs_.append(parseSegment(s.toMap()));
    source_ = Source::Segments;
    emit inputChanged();
    rebuild();
}

void SegmentCells::setTotal(double v) {
    if (v == total_) return;
    total_ = v;
    emit inputChanged();
    if (source_ == Source::Segments) rebuild();
}

void SegmentCells::setRows(int v) {
    v = std::max(1, v);
    if (v == rows_) return;
    rows_ = v;
    rebuild();
}

void SegmentCells::setCellSize(qreal v) {
    v = std::max<qreal>(2, v);
    if (v == cellSize_) return;
    cellSize_ = v;
    rebuild();
}

void SegmentCells::setGap(qreal v) {
    v = std::max<qreal>(0, v);
    if (v == gap_) return;
    gap_ = v;
    rebuild();
}

void SegmentCells::setCellRadius(qreal v) {
    if (v == radius_) return;
    radius_ = v;
    emit layoutChanged();
    update();
}

void SegmentCells::setColor(QColor &field, const QColor &c) {
    if (field == c) return;
    field = c;
    emit colorsChanged();
    update();
}

int SegmentCells::fitCells() const {
    if (width() <= 0) return 0;
    return rows_ * std::max(1, int(std::floor((width() + gap_) / (cellSize_ + gap_))));
}

int SegmentCells::cellCount() const { return int(cells_.size()); }

int SegmentCells::columns() const {
    const int n = cells_.isEmpty() ? fitCells() : int(cells_.size());
    return std::max(1, (n + rows_ - 1) / rows_);
}

void SegmentCells::rebuild() {
    const int n = fitCells();
    lastSlots_ = n;
    QList<Cell> next;
    qreal prog = 0;
    if (source_ == Source::Levels) {
        next = fromLevels(levelBytes_, n);
        qint64 sum = 0;
        for (const char b : std::as_const(levelBytes_)) sum += quint8(b);
        prog = levelBytes_.isEmpty() ? 0 : sum / (255.0 * levelBytes_.size());
    } else if (source_ == Source::Segments) {
        next = fromSegments(segs_, total_, n);
        double w = 0;
        for (const Segment &s : std::as_const(segs_)) w += s.done;
        prog = total_ > 0 ? std::min(1.0, w / total_) : 0;
    }
    const bool sized = next.size() != cells_.size();
    if (next != cells_) {
        cells_ = std::move(next);
        update();
    }
    if (prog != progress_ || sized) {
        progress_ = prog;
        emit cellsChanged();
    }
    emit layoutChanged();
}

void SegmentCells::geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) {
    QQuickPaintedItem::geometryChange(newGeometry, oldGeometry);
    if (newGeometry.size() == oldGeometry.size()) return;
    if (fitCells() != lastSlots_) rebuild();
    update();
}

QRectF SegmentCells::cellRect(int i, int cols) const {
    const qreal cw = (width() - gap_ * (cols - 1)) / cols;
    const qreal ch = (height() - gap_ * (rows_ - 1)) / rows_;
    return {(i % cols) * (cw + gap_), (i / cols) * (ch + gap_), cw, ch};
}

QColor SegmentCells::colorOf(const Cell &c) const {
    switch (c.state) {
    case Done: return done_;
    case Active: return active_;
    case Slow: return slow_;
    case Failed: return failed_;
    case Pending: break;
    }
    return c.level ? mix(pending_, done_, 0.25 + 0.6 * c.level / 255.0) : pending_;
}

void SegmentCells::paint(QPainter *p) {
    const int cols = columns();
    p->setPen(Qt::NoPen);
    if (rows_ == 1 && gap_ < 0.5) {
        // a seamless bar: the whole track rounded, runs of one colour drawn as one rect (no hairlines between cells)
        QPainterPath track;
        track.addRoundedRect(boundingRect(), height() / 2, height() / 2);
        p->setClipPath(track);
        p->fillRect(boundingRect(), pending_);
        for (int i = 0; i < cells_.size();) {
            const QColor col = colorOf(cells_.at(i));
            int j = i + 1;
            while (j < cells_.size() && colorOf(cells_.at(j)) == col) ++j;
            const QRectF a = cellRect(i, cols), b = cellRect(j - 1, cols);
            if (col != pending_) p->fillRect(QRectF(a.topLeft(), b.bottomRight()), col); // the track is already pending
            i = j;
        }
        return;
    }
    const qreal r = std::min<qreal>(radius_, cellSize_ / 2);
    for (int i = 0; i < cells_.size(); ++i) {
        p->setBrush(colorOf(cells_.at(i)));
        const QRectF box = cellRect(i, cols);
        const qreal br = std::min(r, box.height() / 2);
        if (br > 0.2) p->drawRoundedRect(box, br, br);
        else p->drawRect(box);
    }
}

QVariantMap SegmentCells::cellAt(qreal x, qreal y) const {
    const int n = int(cells_.size());
    const int cols = columns();
    QVariantMap out{{QStringLiteral("index"), -1}};
    if (n == 0 || x < 0 || y < 0 || x >= width() || y >= height()) return out;
    const QRectF first = cellRect(0, cols);
    const int col = std::min(cols - 1, int(x / (first.width() + gap_)));
    const int row = std::min(rows_ - 1, int(y / (first.height() + gap_)));
    const int i = row * cols + col;
    if (i >= n) return out;
    const double span = source_ == Source::Levels ? double(levelBytes_.size()) : total_;
    const double a = source_ == Source::Levels ? std::floor(span * i / n) : span * i / n;
    const double b = source_ == Source::Levels ? std::max(a + 1, std::floor(span * (i + 1) / n)) : span * (i + 1) / n;
    out.insert(QStringLiteral("index"), i);
    out.insert(QStringLiteral("state"), QString::fromLatin1(stateName(cells_.at(i).state)));
    out.insert(QStringLiteral("level"), cells_.at(i).level / 255.0);
    out.insert(QStringLiteral("begin"), a);
    out.insert(QStringLiteral("end"), b);
    return out;
}

} // namespace hxui
