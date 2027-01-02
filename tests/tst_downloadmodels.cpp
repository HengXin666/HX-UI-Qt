// Download helpers: SegmentCells lays segments and pieces onto cells (write positions, failures, partial tint,
// averaging), FileTreeModel builds folders from paths and keeps tri-state folder checks, sizes and the checked file
// list right through toggles, select all / none / invert and a restored choice.
#include "filetreemodel.h"
#include "segmentcells.h"

#include <QAbstractItemModelTester>
#include <QSignalSpy>
#include <QTest>

using hxui::FileTreeModel;
using hxui::SegmentCells;
using Cell = SegmentCells::Cell;

class TestDownloadModels : public QObject {
    Q_OBJECT

    static QString states(const QList<Cell> &cells) {
        QString s;
        for (const Cell &c : cells) s += QStringLiteral("_DASF").at(c.state);
        return s;
    }
    static QModelIndex find(const FileTreeModel &m, const QString &path, const QModelIndex &parent = {}) {
        for (int r = 0; r < m.rowCount(parent); ++r) {
            const QModelIndex i = m.index(r, 0, parent);
            if (i.data(FileTreeModel::PathRole).toString() == path) return i;
            if (const QModelIndex hit = find(m, path, i); hit.isValid()) return hit;
        }
        return {};
    }

private slots:
    void segmentsOntoCells() {
        using S = SegmentCells::Segment;
        // 4 segments of 100 bytes over 10 cells of 40 bytes
        const QList<S> segs{{0, 100, 100, SegmentCells::Done},
                            {100, 200, 50, SegmentCells::Active},
                            {200, 300, 20, SegmentCells::Failed},
                            {300, 400, 0, SegmentCells::Pending}};
        const QList<Cell> cells = SegmentCells::fromSegments(segs, 400, 10);
        QCOMPARE(cells.size(), 10);
        // 0-120 written (cell 2 by two segments); the write head at 150 is in cell 3 (120-160); the failed
        // segment's unwritten 220-300 covers cells 5..7; cell 4 and the last two are untouched
        QCOMPARE(states(cells), QStringLiteral("DDDA_FFF__"));
        QCOMPARE(cells.at(2).level, quint8(255));
        QCOMPARE(cells.at(3).level, quint8(191)); // 30 of 40 bytes, tinted under the write head
        QCOMPARE(cells.at(4).level, quint8(0));
        QCOMPARE(cells.at(5).level, quint8(128)); // 200-220 written before the failure
    }

    void segmentEdges() {
        using S = SegmentCells::Segment;
        // a live segment whose head sits exactly at the end of the file stays inside the last cell
        QCOMPARE(states(SegmentCells::fromSegments({{0, 100, 99, SegmentCells::Slow}}, 100, 4)), QStringLiteral("DDDS"));
        // no total or no cells: nothing to lay out
        QVERIFY(SegmentCells::fromSegments({{0, 10, 5, SegmentCells::Active}}, 0, 4).at(0) == Cell{});
        QVERIFY(SegmentCells::fromSegments({}, 100, 0).isEmpty());
        // parsing at the boundary: done is clamped to the range, "done" fills it, unknown states are pending
        const S s = SegmentCells::parseSegment({{"begin", 10}, {"end", 20}, {"done", 50}, {"state", "downloading"}});
        QCOMPARE(s.done, 10.0);
        QCOMPARE(s.state, SegmentCells::Active);
        QCOMPARE(SegmentCells::parseSegment({{"begin", 0}, {"end", 8}, {"state", "done"}}).done, 8.0);
        QCOMPARE(SegmentCells::parseState(QStringLiteral("whatever")), SegmentCells::Pending);
    }

    void levelsOntoCells() {
        // fewer pieces than cells: one cell per piece
        QByteArray few("\xff\x00\x80", 3);
        QList<Cell> cells = SegmentCells::fromLevels(few, 10);
        QCOMPARE(cells.size(), 3);
        QCOMPARE(states(cells), QStringLiteral("D__"));
        QCOMPARE(cells.at(2).level, quint8(128));
        // more pieces than cells: averaged, and a cell is done only when every piece in it is
        QByteArray many(8, char(0xff));
        many[5] = 0;
        cells = SegmentCells::fromLevels(many, 4);
        QCOMPARE(states(cells), QStringLiteral("DD_D"));
        QCOMPARE(cells.at(2).level, quint8(128));
    }

    void itemRepaintsOnlyOnChange() {
        SegmentCells item;
        item.setSize({100, 8}); // cellSize 8 + gap 1: 11 columns
        QSignalSpy cellsSpy(&item, &SegmentCells::cellsChanged);
        item.setLevels(QVariantList{255, 255, 0, 0});
        QCOMPARE(item.cellCount(), 4);
        QCOMPARE(item.progress(), 0.5);
        QCOMPARE(cellsSpy.size(), 1);
        const QVariantMap c = item.cellAt(60, 4);
        QCOMPARE(c.value("index").toInt(), 2);
        QCOMPARE(c.value("state").toString(), QStringLiteral("pending"));
        QCOMPARE(c.value("begin").toInt(), 2);
        item.setLevels(QVariantList{255, 255, 0, 0}); // same cells: no new progress
        QCOMPARE(cellsSpy.size(), 1);
        QCOMPARE(item.cellAt(-1, 4).value("index").toInt(), -1);
        // grid: rows x columns that fit
        item.setRows(3);
        item.setSegments({QVariantMap{{"begin", 0}, {"end", 1000}, {"done", 500}, {"state", "active"}}});
        item.setTotal(1000);
        QCOMPARE(item.cellCount(), 33);
        QCOMPARE(item.columns(), 11);
        QCOMPARE(item.progress(), 0.5);
    }

    void treeFromPaths() {
        FileTreeModel m;
        QAbstractItemModelTester tester(&m, QAbstractItemModelTester::FailureReportingMode::QtTest);
        m.setFiles({QVariantMap{{"path", "Show/S1/e01.mkv"}, {"size", 100}},
                    QVariantMap{{"path", "Show/S1/e02.mkv"}, {"size", 200}},
                    QVariantMap{{"path", "Show/readme.txt"}, {"size", 1}},
                    QVariantMap{{"path", "Show\\Extras\\op.mkv"}, {"size", 50}},
                    QStringLiteral("loose.nfo")});
        QCOMPARE(m.fileCount(), 5);
        QCOMPARE(m.totalSize(), 351.0);
        QCOMPARE(m.rowCount(), 2); // Show/ then loose.nfo
        const QModelIndex show = m.index(0, 0);
        QCOMPARE(show.data().toString(), QStringLiteral("Show"));
        // folders first, then files, input order kept: S1, Extras, readme.txt
        QCOMPARE(m.index(0, 0, show).data().toString(), QStringLiteral("S1"));
        QCOMPARE(m.index(1, 0, show).data().toString(), QStringLiteral("Extras"));
        QCOMPARE(m.index(2, 0, show).data().toString(), QStringLiteral("readme.txt"));
        QCOMPARE(show.data(FileTreeModel::SizeRole).toDouble(), 351.0);
        QCOMPARE(show.data(FileTreeModel::FileCountRole).toInt(), 4);
        const QModelIndex e02 = find(m, QStringLiteral("Show/S1/e02.mkv"));
        QVERIFY(e02.isValid());
        QCOMPARE(e02.data(FileTreeModel::FileIndexRole).toInt(), 1);
        QCOMPARE(m.parent(e02).data().toString(), QStringLiteral("S1"));
        QCOMPARE(m.indexOfFile(1), e02);
        QCOMPARE(m.checkedFiles(), (QList<int>{0, 1, 2, 3, 4})); // all checked to start
    }

    void sortLargestFirst() {
        FileTreeModel m;
        QAbstractItemModelTester tester(&m, QAbstractItemModelTester::FailureReportingMode::QtTest);
        m.setFiles({QVariantMap{{"path", "Show/S1/e01.mkv"}, {"size", 100}},
                    QVariantMap{{"path", "Show/S1/e02.mkv"}, {"size", 200}},
                    QVariantMap{{"path", "Show/readme.txt"}, {"size", 120}},
                    QVariantMap{{"path", "Show/Extras/op.mkv"}, {"size", 50}},
                    QVariantMap{{"path", "big.iso"}, {"size", 500}},
                    QVariantMap{{"path", "same.txt"}, {"size", 50}}});
        auto names = [&m](const QModelIndex &parent) {
            QStringList out;
            for (int r = 0; r < m.rowCount(parent); ++r) out << m.index(r, 0, parent).data().toString();
            return out;
        };
        QCOMPARE(m.sortOrder(), FileTreeModel::FoldersFirst);
        QCOMPARE(names({}), (QStringList{"Show", "big.iso", "same.txt"}));
        QPersistentModelIndex e02(find(m, QStringLiteral("Show/S1/e02.mkv")));
        QPersistentModelIndex show(m.index(0, 0));
        QSignalSpy layout(&m, &QAbstractItemModel::layoutChanged);
        QSignalSpy reset(&m, &QAbstractItemModel::modelReset);
        QSignalSpy changed(&m, &FileTreeModel::sortOrderChanged);
        m.setSortOrder(FileTreeModel::LargestFirst);
        QCOMPARE(changed.size(), 1);
        QCOMPARE(layout.size(), 1);
        QCOMPARE(reset.size(), 0); // re-sorted in place
        // every level by size, folders by their total and mixed with files
        QCOMPARE(names({}), (QStringList{"big.iso", "Show", "same.txt"}));
        QCOMPARE(names(show), (QStringList{"S1", "readme.txt", "Extras"}));
        QCOMPARE(names(m.index(0, 0, show)), (QStringList{"e02.mkv", "e01.mkv"}));
        // persistent indexes follow their rows
        QCOMPARE(show.row(), 1);
        QCOMPARE(e02.data().toString(), QStringLiteral("e02.mkv"));
        QCOMPARE(e02.row(), 0);
        QCOMPARE(QModelIndex(e02), m.indexOfFile(1));
        // checks and file indices are untouched
        QCOMPARE(m.checkedFiles(), (QList<int>{0, 1, 2, 3, 4, 5}));
        QCOMPARE(m.index(0, 0).data(FileTreeModel::FileIndexRole).toInt(), 4);
        m.setSortOrder(FileTreeModel::LargestFirst);
        QCOMPARE(changed.size(), 1); // same order: nothing
        m.setSortOrder(FileTreeModel::FoldersFirst);
        QCOMPARE(names({}), (QStringList{"Show", "big.iso", "same.txt"}));
        QCOMPARE(names(show), (QStringList{"S1", "Extras", "readme.txt"}));
        QCOMPARE(e02.row(), 1);
        // new files keep the order
        m.setSortOrder(FileTreeModel::LargestFirst);
        m.setFiles({QStringLiteral("a"), QVariantMap{{"path", "b"}, {"size", 9}}});
        QCOMPARE(names({}), (QStringList{"b", "a"}));
    }

    void triState() {
        FileTreeModel m;
        QAbstractItemModelTester tester(&m, QAbstractItemModelTester::FailureReportingMode::QtTest);
        m.setFiles({QVariantMap{{"path", "A/x/1"}, {"size", 10}}, QVariantMap{{"path", "A/x/2"}, {"size", 20}},
                    QVariantMap{{"path", "A/3"}, {"size", 30}}});
        const QModelIndex a = find(m, "A"), x = find(m, "A/x"), f1 = find(m, "A/x/1");
        QSignalSpy changed(&m, &QAbstractItemModel::dataChanged);
        QSignalSpy selection(&m, &FileTreeModel::selectionChanged);

        m.toggle(f1); // one file off: both ancestors partial
        QCOMPARE(m.checkState(f1), Qt::Unchecked);
        QCOMPARE(m.checkState(x), Qt::PartiallyChecked);
        QCOMPARE(m.checkState(a), Qt::PartiallyChecked);
        QCOMPARE(changed.size(), 3); // the file and its two folders, nothing else
        QCOMPARE(selection.size(), 1);
        QCOMPARE(m.selectedSize(), 50.0);
        QCOMPARE(m.selectedCount(), 2);

        m.toggle(x); // a partial folder checks everything under it
        QCOMPARE(m.checkState(x), Qt::Checked);
        QCOMPARE(m.checkState(a), Qt::Checked);
        m.setChecked(x, false);
        QCOMPARE(m.checkedFiles(), (QList<int>{2}));
        QCOMPARE(m.checkState(a), Qt::PartiallyChecked);
        QCOMPARE(a.data(FileTreeModel::CheckRole).toInt(), int(Qt::PartiallyChecked));

        m.invert();
        QCOMPARE(m.checkedFiles(), (QList<int>{0, 1}));
        QCOMPARE(m.checkState(x), Qt::Checked);
        m.selectNone();
        QCOMPARE(m.checkState(a), Qt::Unchecked);
        QCOMPARE(m.selectedSize(), 0.0);
        const int before = selection.size();
        m.selectNone(); // no change: no signals
        QCOMPARE(selection.size(), before);
        m.selectAll();
        QCOMPARE(m.selectedSize(), 60.0);

        m.setCheckedFiles({2, 7, -1}); // out-of-range indices are ignored
        QCOMPARE(m.checkedFiles(), (QList<int>{2}));
        QVERIFY(m.setData(f1, int(Qt::Checked), Qt::CheckStateRole));
        QCOMPARE(m.checkedFiles(), (QList<int>{0, 2}));
    }
};

QTEST_MAIN(TestDownloadModels)
#include "tst_downloadmodels.moc"
