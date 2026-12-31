// SegmentCells: the painted cells behind SegmentMap: a bar (rows 1) or grid of download segments or torrent pieces.
// QQuickPaintedItem that repaints only when its input, size or colours change, never per frame, so a map of
// thousands of cells costs one paint per progress tick. Two inputs, the last one set wins:
//   levels:   one 0..255 per piece (QByteArray or a list of numbers): 255 have, 0 missing, between partial;
//             more pieces than cells are averaged into a cell
//   segments: [{ begin, end, done, state }] byte ranges over `total`; done = bytes written from begin;
//             state active | slow | failed | done | pending
// The cell holding an active / slow segment's write position takes that state; cells a failed segment has not
// written are failed; a written cell is done; the rest are pending, tinted towards done by how much is written.
// A one-row bar with gap 0 is drawn seamless: a rounded track with runs of one colour as one rect.
#pragma once

#include <QByteArray>
#include <QColor>
#include <QList>
#include <QQuickPaintedItem>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class SegmentCells : public QQuickPaintedItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariant levels READ levels WRITE setLevels NOTIFY inputChanged)
    Q_PROPERTY(QVariantList segments READ segments WRITE setSegments NOTIFY inputChanged)
    Q_PROPERTY(double total READ total WRITE setTotal NOTIFY inputChanged)
    Q_PROPERTY(int rows READ rows WRITE setRows NOTIFY layoutChanged)
    Q_PROPERTY(qreal cellSize READ cellSize WRITE setCellSize NOTIFY layoutChanged)
    Q_PROPERTY(qreal gap READ gap WRITE setGap NOTIFY layoutChanged)
    Q_PROPERTY(qreal cellRadius READ cellRadius WRITE setCellRadius NOTIFY layoutChanged)
    Q_PROPERTY(int columns READ columns NOTIFY layoutChanged)
    Q_PROPERTY(int cellCount READ cellCount NOTIFY layoutChanged)
    Q_PROPERTY(QColor pendingColor MEMBER pending_ WRITE setPendingColor NOTIFY colorsChanged)
    Q_PROPERTY(QColor doneColor MEMBER done_ WRITE setDoneColor NOTIFY colorsChanged)
    Q_PROPERTY(QColor activeColor MEMBER active_ WRITE setActiveColor NOTIFY colorsChanged)
    Q_PROPERTY(QColor slowColor MEMBER slow_ WRITE setSlowColor NOTIFY colorsChanged)
    Q_PROPERTY(QColor failedColor MEMBER failed_ WRITE setFailedColor NOTIFY colorsChanged)
    // share of `total` written (segments) or mean level (levels), 0..1
    Q_PROPERTY(qreal progress READ progress NOTIFY cellsChanged)
public:
    enum State : quint8 { Pending, Done, Active, Slow, Failed };
    Q_ENUM(State)
    struct Cell {
        State state = Pending;
        quint8 level = 0; // written share, 255 = all
        bool operator==(const Cell &) const = default;
    };
    struct Segment {
        double begin = 0, end = 0, done = 0;
        State state = Pending;
    };

    explicit SegmentCells(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;

    // pure layout of the cells from either input; public for tests
    static QList<Cell> fromSegments(const QList<Segment> &segments, double total, int cells);
    static QList<Cell> fromLevels(const QByteArray &levels, int cells);
    static Segment parseSegment(const QVariantMap &m);
    static State parseState(const QString &s);

    // what lies under (x, y): { index, state ("done", ...), level (0..1), begin, end } (bytes or pieces);
    // index -1 off the cells
    Q_INVOKABLE QVariantMap cellAt(qreal x, qreal y) const;

    QVariant levels() const { return levelsIn_; }
    void setLevels(const QVariant &v);
    QVariantList segments() const { return segmentsIn_; }
    void setSegments(const QVariantList &v);
    double total() const { return total_; }
    void setTotal(double v);
    int rows() const { return rows_; }
    void setRows(int v);
    qreal cellSize() const { return cellSize_; }
    void setCellSize(qreal v);
    qreal gap() const { return gap_; }
    void setGap(qreal v);
    qreal cellRadius() const { return radius_; }
    void setCellRadius(qreal v);
    int columns() const;
    int cellCount() const;
    qreal progress() const { return progress_; }
    void setPendingColor(const QColor &c) { setColor(pending_, c); }
    void setDoneColor(const QColor &c) { setColor(done_, c); }
    void setActiveColor(const QColor &c) { setColor(active_, c); }
    void setSlowColor(const QColor &c) { setColor(slow_, c); }
    void setFailedColor(const QColor &c) { setColor(failed_, c); }

signals:
    void inputChanged();
    void layoutChanged();
    void colorsChanged();
    void cellsChanged();

protected:
    void geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) override;

private:
    enum class Source { None, Levels, Segments };
    void setColor(QColor &field, const QColor &c);
    void rebuild();
    QColor colorOf(const Cell &c) const;
    int fitCells() const; // cells the size allows: rows x columns that fit
    QRectF cellRect(int i, int cols) const;

    Source source_ = Source::None;
    QVariant levelsIn_;
    QByteArray levelBytes_;
    QVariantList segmentsIn_;
    QList<Segment> segs_;
    double total_ = 0;
    int rows_ = 1;
    qreal cellSize_ = 8;
    qreal gap_ = 1;
    qreal radius_ = 1.5;
    QColor pending_{Qt::lightGray}, done_{Qt::darkGreen}, active_{Qt::blue}, slow_{Qt::darkYellow}, failed_{Qt::red};
    QList<Cell> cells_;
    int lastSlots_ = -1;
    qreal progress_ = 0;
};

} // namespace hxui
