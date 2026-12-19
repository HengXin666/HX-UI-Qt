// topology::layout: slots stay put across small updates, columns past the cap fold, heights follow value,
// nodes never overlap, crossings go down; TopologyLayout keeps delegates (rows) across updates
#include "topology_layout.h"

#include <QAbstractItemModel>
#include <QSignalSpy>
#include <QTest>

using namespace hxui;
using namespace hxui::topology;

namespace {

Params params(int maxPerColumn = 12) {
    Params p;
    p.width = 800;
    p.height = 400;
    p.columns = 3;
    p.maxPerColumn = maxPerColumn;
    return p;
}

QList<QString> column(const Result &r, int c) {
    QList<QString> ids;
    for (const PlacedNode &n : r.nodes)
        if (n.column == c)
            ids.append(n.id);
    return ids;
}

const PlacedNode &find(const Result &r, const QString &id) {
    for (const PlacedNode &n : r.nodes)
        if (n.id == id)
            return n;
    static PlacedNode none;
    return none;
}

// a 3-column proxy-like graph: 3 entries, 4 rules, 3 exits
void sample(QList<Node> &nodes, QList<Link> &links, double jitter = 0) {
    nodes = {{"a", 0, 0}, {"b", 0, 0}, {"c", 0, 0}, {"r1", 1, 0}, {"r2", 1, 0}, {"r3", 1, 0}, {"r4", 1, 0},
             {"x", 2, 0}, {"y", 2, 0}, {"z", 2, 0}};
    links = {{"a", "r3", 100 + jitter}, {"b", "r1", 300 - jitter}, {"c", "r2", 50}, {"a", "r4", 20},
             {"r1", "z", 300 - jitter}, {"r2", "x", 50}, {"r3", "y", 100 + jitter}, {"r4", "x", 20}};
}

} // namespace

class TestTopology : public QObject {
    Q_OBJECT
private slots:
    void reducesCrossings() {
        QList<Node> nodes;
        QList<Link> links;
        sample(nodes, links);
        Params p = params();
        p.maxPerColumn = 99;
        const Result r = layout(nodes, links, p);
        QCOMPARE(weightedCrossings(r), 0.0);
    }

    void slotsStayAcrossSmallChanges() {
        QList<Node> nodes;
        QList<Link> links;
        sample(nodes, links);
        const Result first = layout(nodes, links, params());
        Memory memory = first.memory;
        for (int t = 1; t <= 20; ++t) {
            sample(nodes, links, (t % 5) * 30); // values move, order by value flips (b falls below a at t % 5 == 4)
            const Result next = layout(nodes, links, params(), memory);
            for (int c = 0; c < 3; ++c)
                QCOMPARE(column(next, c), column(first, c));
            memory = next.memory;
        }
    }

    void newNodeKeepsOthersInPlace() {
        QList<Node> nodes;
        QList<Link> links;
        sample(nodes, links);
        const Result first = layout(nodes, links, params());
        nodes.append({"w", 2, 0});
        links.append({"r4", "w", 5});
        const Result next = layout(nodes, links, params(), first.memory);
        QList<QString> exits = column(next, 2);
        exits.removeAll("w");
        QCOMPARE(exits, column(first, 2));
    }

    void foldsPastTheCap() {
        QList<Node> nodes{{"src", 0, 0}};
        QList<Link> links;
        for (int i = 0; i < 9; ++i) {
            nodes.append({QStringLiteral("n%1").arg(i), 1, 0});
            links.append({"src", QStringLiteral("n%1").arg(i), double(100 - i * 10)});
        }
        Params p = params(5);
        p.columns = 2;
        const Result r = layout(nodes, links, p);
        const QList<QString> col = column(r, 1);
        QCOMPARE(col.size(), 5);
        QCOMPARE(col.last(), otherId(1));
        const PlacedNode &other = find(r, otherId(1));
        QCOMPARE(other.members.size(), 5);
        QCOMPARE(other.value, 60.0 + 50 + 40 + 30 + 20);
        for (const QString &kept : {"n0", "n1", "n2", "n3"})
            QVERIFY(col.contains(kept));
        int intoOther = 0;
        for (const PlacedLink &l : r.links)
            intoOther += l.target == otherId(1);
        QCOMPARE(intoOther, 1); // folded links merge into one
    }

    void foldKeepsShownNodesNearTheEdge() {
        QList<Node> nodes{{"src", 0, 0}, {"a", 1, 0}, {"b", 1, 0}, {"c", 1, 0}, {"d", 1, 0}};
        QList<Link> links{{"src", "a", 100}, {"src", "b", 50}, {"src", "c", 49}, {"src", "d", 10}};
        Params p = params(3);
        p.columns = 2;
        const Result first = layout(nodes, links, p);
        QVERIFY(first.memory.shown.contains("b"));
        links[2].value = 55; // c now outweighs b, but not by enough to swap them in and out every update
        const Result next = layout(nodes, links, p, first.memory);
        QVERIFY(next.memory.shown.contains("b"));
        QVERIFY(!next.memory.shown.contains("c"));
    }

    void heightsFollowValue() {
        QList<Node> nodes{{"s", 0, 0}, {"big", 1, 0}, {"mid", 1, 0}, {"tiny", 1, 0}};
        QList<Link> links{{"s", "big", 400}, {"s", "mid", 200}, {"s", "tiny", 1}};
        Params p = params();
        p.columns = 2;
        const Result r = layout(nodes, links, p);
        const PlacedNode &big = find(r, "big"), &mid = find(r, "mid"), &tiny = find(r, "tiny");
        QVERIFY(qAbs(big.h / mid.h - 2.0) < 1e-6);
        QCOMPARE(tiny.h, p.minNodeHeight);
        QVERIFY(qAbs(big.h - r.scale * 400) < 1e-6);
        for (const PlacedLink &l : r.links)
            QVERIFY(qAbs(l.width - r.scale * l.value) < 1e-6);

        p.maxNodeHeight = 120;
        const Result capped = layout(nodes, links, p);
        QCOMPARE(find(capped, "s").h, 120.0); // the largest node, 601
        QVERIFY(qAbs(find(capped, "big").h / find(capped, "mid").h - 2.0) < 1e-6);
    }

    void noOverlapAndInsideTheBox() {
        QList<Node> nodes;
        QList<Link> links;
        for (int c = 0; c < 4; ++c)
            for (int i = 0; i < 15; ++i)
                nodes.append({QStringLiteral("%1-%2").arg(c).arg(i), c, 0});
        for (int i = 0; i < 150; ++i) {
            const int c = i % 3;
            links.append({QStringLiteral("%1-%2").arg(c).arg((i * 7) % 15), QStringLiteral("%1-%2").arg(c + 1).arg((i * 11) % 15),
                          double(1 + (i * 37) % 500)});
        }
        Params p = params();
        p.columns = 4;
        const Result r = layout(nodes, links, p);
        for (int c = 0; c < 4; ++c) {
            double bottom = -1;
            for (const PlacedNode &n : r.nodes) {
                if (n.column != c)
                    continue;
                QVERIFY(n.y >= bottom);
                QVERIFY(n.y >= 0 && n.y + n.h <= p.height + 1e-6);
                QVERIFY(n.x >= 0 && n.x + n.w <= p.width + 1e-6);
                bottom = n.y + n.h;
            }
        }
        // a ribbon starts and ends inside its nodes
        for (const PlacedLink &l : r.links) {
            const PlacedNode &s = find(r, l.source), &t = find(r, l.target);
            QVERIFY(l.y0 - l.width / 2 >= s.y - 1e-6 && l.y0 + l.width / 2 <= s.y + s.h + 1e-6);
            QVERIFY(l.y1 - l.width / 2 >= t.y - 1e-6 && l.y1 + l.width / 2 <= t.y + t.h + 1e-6);
        }
    }

    void modelKeepsRowsAcrossUpdates() {
        TopologyLayout topo;
        topo.setWidth(800);
        topo.setHeight(400);
        topo.setColumns(2);
        topo.setNodes({QVariantMap{{"id", "a"}, {"column", 0}}, QVariantMap{{"id", "b"}, {"column", 1}, {"label", "B"}}});
        topo.setLinks({QVariantMap{{"source", "a"}, {"target", "b"}, {"value", 10}}});
        topo.relayout();
        QCOMPARE(topo.nodeModel()->rowCount(), 2);
        QCOMPARE(topo.linkCount(), 1);
        QVERIFY(topo.flowing());
        QSignalSpy removed(topo.nodeModel(), &QAbstractItemModel::rowsRemoved);
        QSignalSpy reset(topo.nodeModel(), &QAbstractItemModel::modelReset);
        QSignalSpy changed(topo.linkModel(), &QAbstractItemModel::dataChanged);
        topo.setLinks({QVariantMap{{"source", "a"}, {"target", "b"}, {"value", 0}}});
        topo.relayout();
        QCOMPARE(removed.count(), 0);
        QCOMPARE(reset.count(), 0);
        QVERIFY(changed.count() > 0);
        QVERIFY(!topo.flowing());
        const QVariantMap t = topo.trace("a");
        QVERIFY(t.value("nodes").toMap().contains("b"));
        QCOMPARE(topo.describe("b").value("title").toString(), QStringLiteral("B"));
    }
};

QTEST_MAIN(TestTopology)
#include "tst_topology.moc"
