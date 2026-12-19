// TopologyLayout: places a layered flow graph (columns left to right, Sankey style) for TopologyGraph.
// topology::layout() is the pure algorithm (tests call it); TopologyLayout runs it for QML and publishes the
// result as two keyed list models, so node and link delegates survive updates and animate to new positions
#pragma once

#include <QAbstractListModel>
#include <QHash>
#include <QList>
#include <QSet>
#include <QStringList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace hxui {

namespace topology {

struct Node {
    QString id;
    int column = 0;
    double value = 0; // bytes/s or any weight; raised to the larger of its in / out link sums
};

struct Link {
    QString source;
    QString target;
    double value = 0;
};

struct Params {
    double width = 0;
    double height = 0;
    int columns = 4;
    double nodeWidth = 140;
    double nodeGap = 10;
    double minNodeHeight = 32;
    double maxNodeHeight = 0; // 0 = the busiest column fills the height
    int maxPerColumn = 12; // the rest of a column folds into one "other" node
};

// what one layout decided, fed into the next so nodes keep their slots
struct Memory {
    QHash<QString, int> slot; // index within its column
    QSet<QString> shown;      // ids that were not folded
};

struct PlacedNode {
    QString id;
    int column = 0;
    double x = 0, y = 0, w = 0, h = 0;
    double value = 0;
    QStringList members; // non-empty only for a folded "other" node
};

struct PlacedLink {
    QString source;
    QString target;
    double value = 0;
    double x0 = 0, y0 = 0, x1 = 0, y1 = 0; // centre of the ribbon at its source and target edge
    double width = 0;
};

struct Result {
    QList<PlacedNode> nodes; // column by column, top to bottom
    QList<PlacedLink> links;
    double scale = 0; // pixels per unit of value
    Memory memory;
};

QString otherId(int column);
Result layout(const QList<Node> &nodes, const QList<Link> &links, const Params &params, const Memory &previous = {});
double weightedCrossings(const Result &result);

} // namespace topology

// list model keyed by its first role; sync() updates rows in place, so a Repeater keeps its delegates
class KeyedListModel : public QAbstractListModel {
    Q_OBJECT
public:
    explicit KeyedListModel(const QList<QByteArray> &roles, QObject *parent = nullptr);
    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    void sync(const QList<QVariantList> &rows); // one value per role, in role order

private:
    QList<QByteArray> roles_;
    QList<QVariantList> rows_;
};

class TopologyLayout : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList nodes MEMBER nodes_ WRITE setNodes NOTIFY inputChanged)
    Q_PROPERTY(QVariantList links MEMBER links_ WRITE setLinks NOTIFY inputChanged)
    Q_PROPERTY(int columns MEMBER columns_ WRITE setColumns NOTIFY inputChanged)
    Q_PROPERTY(qreal width MEMBER width_ WRITE setWidth NOTIFY inputChanged)
    Q_PROPERTY(qreal height MEMBER height_ WRITE setHeight NOTIFY inputChanged)
    Q_PROPERTY(qreal nodeWidth MEMBER nodeWidth_ WRITE setNodeWidth NOTIFY inputChanged)
    Q_PROPERTY(qreal nodeGap MEMBER nodeGap_ WRITE setNodeGap NOTIFY inputChanged)
    Q_PROPERTY(qreal minNodeHeight MEMBER minNodeHeight_ WRITE setMinNodeHeight NOTIFY inputChanged)
    Q_PROPERTY(qreal maxNodeHeight MEMBER maxNodeHeight_ WRITE setMaxNodeHeight NOTIFY inputChanged)
    Q_PROPERTY(int maxPerColumn MEMBER maxPerColumn_ WRITE setMaxPerColumn NOTIFY inputChanged)
    Q_PROPERTY(QString otherLabel MEMBER otherLabel_ WRITE setOtherLabel NOTIFY inputChanged) // %1 = folded count
    Q_PROPERTY(QAbstractItemModel *nodeModel READ nodeModel CONSTANT)
    Q_PROPERTY(QAbstractItemModel *linkModel READ linkModel CONSTANT)
    Q_PROPERTY(int linkCount READ linkCount NOTIFY laidOut)
    Q_PROPERTY(bool flowing READ flowing NOTIFY laidOut) // some link carries a value > 0
    Q_PROPERTY(int revision READ revision NOTIFY laidOut)
public:
    explicit TopologyLayout(QObject *parent = nullptr);

    void setNodes(const QVariantList &v) { set(nodes_, v); }
    void setLinks(const QVariantList &v) { set(links_, v); }
    void setColumns(int v) { set(columns_, v); }
    void setWidth(qreal v) { set(width_, v); }
    void setHeight(qreal v) { set(height_, v); }
    void setNodeWidth(qreal v) { set(nodeWidth_, v); }
    void setNodeGap(qreal v) { set(nodeGap_, v); }
    void setMinNodeHeight(qreal v) { set(minNodeHeight_, v); }
    void setMaxNodeHeight(qreal v) { set(maxNodeHeight_, v); }
    void setMaxPerColumn(int v) { set(maxPerColumn_, v); }
    void setOtherLabel(const QString &v) { set(otherLabel_, v); }

    QAbstractItemModel *nodeModel() const { return nodeModel_; }
    QAbstractItemModel *linkModel() const { return linkModel_; }
    int linkCount() const { return int(placedLinks_.size()); }
    bool flowing() const { return flowing_; }
    int revision() const { return revision_; }

    // every node and link on a path through one node: { nodes: {id: true}, links: {key: true} }
    Q_INVOKABLE QVariantMap trace(const QString &nodeId) const;
    // what the tooltip shows for a node id or a link key: { title, value, detail, x, y, w } in layout pixels
    Q_INVOKABLE QVariantMap describe(const QString &key) const;
    Q_INVOKABLE void relayout(); // runs now; property changes run it once on the next event loop turn

signals:
    void inputChanged();
    void laidOut();

private:
    template <typename T> void set(T &field, const T &v) {
        if (field == v)
            return;
        field = v;
        emit inputChanged();
        schedule();
    }
    void schedule();

    QVariantList nodes_, links_;
    int columns_ = 4;
    qreal width_ = 0, height_ = 0, nodeWidth_ = 140, nodeGap_ = 10, minNodeHeight_ = 32, maxNodeHeight_ = 0;
    int maxPerColumn_ = 12;
    QString otherLabel_ = QStringLiteral("其他 %1 项");
    bool pending_ = false;
    bool flowing_ = false;
    int revision_ = 0;
    topology::Memory memory_;
    QList<topology::PlacedLink> placedLinks_;
    QHash<QString, topology::PlacedNode> placedNodes_;
    QHash<QString, QString> labels_, linkLabels_;
    KeyedListModel *nodeModel_;
    KeyedListModel *linkModel_;
};

} // namespace hxui
