#include "topology_layout.h"

#include <QTimer>
#include <algorithm>
#include <climits>
#include <cmath>
#include <limits>

namespace hxui {

namespace topology {

namespace {

constexpr int kSweeps = 3;
constexpr double kKeepBias = 1.25;     // a shown node stays shown until a folded one outweighs it by this much
constexpr double kReorderGain = 0.8;   // a new order replaces the remembered one only below this share of its crossings

struct Work {
    QString id;
    int column = 0;
    double value = 0;
    QStringList members;
};

using Columns = QList<QList<int>>; // node indexes per column, top to bottom

struct Edge {
    int s = 0, t = 0;
    double v = 0;
};

QList<double> positions(const Columns &cols, int count) {
    QList<double> pos(count, 0);
    for (const auto &col : cols)
        for (int i = 0; i < col.size(); ++i)
            pos[col[i]] = (i + 0.5) / col.size();
    return pos;
}

double crossings(const Columns &cols, const QList<Work> &nodes, const QList<Edge> &edges) {
    const QList<double> pos = positions(cols, int(nodes.size()));
    double total = 0;
    for (int a = 0; a < edges.size(); ++a) {
        const Edge &ea = edges[a];
        for (int b = a + 1; b < edges.size(); ++b) {
            const Edge &eb = edges[b];
            if (nodes[ea.s].column != nodes[eb.s].column || nodes[ea.t].column != nodes[eb.t].column)
                continue;
            if ((pos[ea.s] - pos[eb.s]) * (pos[ea.t] - pos[eb.t]) < 0)
                total += std::max(ea.v, 1e-9) * std::max(eb.v, 1e-9);
        }
    }
    return total;
}

// barycentre sweeps, forward over in-links then backward over out-links; an "other" node stays last
Columns sweep(Columns cols, const QList<Work> &nodes, const QList<Edge> &edges) {
    QList<QList<int>> in(nodes.size()), out(nodes.size());
    for (int e = 0; e < edges.size(); ++e) {
        out[edges[e].s].append(e);
        in[edges[e].t].append(e);
    }
    QList<double> pos = positions(cols, int(nodes.size()));
    QList<double> key(nodes.size(), 0);
    const int n = int(cols.size());
    for (int s = 0; s < kSweeps; ++s) {
        for (const bool forward : {true, false}) {
            for (int step = 0; step < n; ++step) {
                auto &col = cols[forward ? step : n - 1 - step];
                for (int i : std::as_const(col)) {
                    double sum = 0, weight = 0;
                    for (int e : (forward ? in[i] : out[i])) {
                        const double w = std::max(edges[e].v, 1e-6);
                        sum += pos[forward ? edges[e].s : edges[e].t] * w;
                        weight += w;
                    }
                    key[i] = !nodes[i].members.isEmpty() ? std::numeric_limits<double>::max() : weight > 0 ? sum / weight : pos[i];
                }
                std::stable_sort(col.begin(), col.end(), [&](int a, int b) { return key[a] < key[b]; });
                for (int i = 0; i < col.size(); ++i)
                    pos[col[i]] = (i + 0.5) / col.size();
            }
        }
    }
    return cols;
}

// pixels per unit so that every node of the column fits, nodes below the minimum drawn at the minimum
double columnScale(const QList<double> &values, double avail, double minH) {
    QList<double> big;
    for (double v : values)
        if (v > 0)
            big.append(v);
    if (big.isEmpty())
        return std::numeric_limits<double>::infinity();
    std::sort(big.begin(), big.end());
    int small = int(values.size() - big.size());
    double k = 0;
    while (!big.isEmpty()) {
        double sum = 0;
        for (double v : big)
            sum += v;
        k = (avail - minH * small) / sum;
        if (k * big.first() >= minH)
            break;
        big.removeFirst();
        ++small;
    }
    return std::max(0.0, k);
}

} // namespace

QString otherId(int column) { return QStringLiteral("~other:%1").arg(column); }

Result layout(const QList<Node> &inNodes, const QList<Link> &inLinks, const Params &p, const Memory &prev) {
    Result out;
    const int ncols = std::max(1, p.columns);
    const int cap = std::max(2, p.maxPerColumn);

    QList<Work> nodes;
    QHash<QString, int> index;
    for (const Node &n : inNodes) {
        if (n.id.isEmpty() || index.contains(n.id))
            continue;
        index.insert(n.id, int(nodes.size()));
        nodes.append({n.id, std::clamp(n.column, 0, ncols - 1), std::max(0.0, n.value), {}});
    }

    // forward links only, duplicates merged
    auto mergeLinks = [&](const QList<Link> &src, const QHash<QString, QString> &alias) {
        QList<Link> merged;
        QHash<QString, int> seen;
        for (const Link &l : src) {
            const QString s = alias.value(l.source, l.source), t = alias.value(l.target, l.target);
            if (!index.contains(s) || !index.contains(t) || nodes[index[s]].column >= nodes[index[t]].column)
                continue;
            const QString key = s + QChar(0x1f) + t;
            if (seen.contains(key)) {
                merged[seen[key]].value += std::max(0.0, l.value);
                continue;
            }
            seen.insert(key, int(merged.size()));
            merged.append({s, t, std::max(0.0, l.value)});
        }
        return merged;
    };
    QList<Link> links = mergeLinks(inLinks, {});
    {
        QList<double> in(nodes.size(), 0), outv(nodes.size(), 0);
        for (const Link &l : links) {
            outv[index[l.source]] += l.value;
            in[index[l.target]] += l.value;
        }
        for (int i = 0; i < nodes.size(); ++i)
            nodes[i].value = std::max({nodes[i].value, in[i], outv[i]});
    }

    // fold each column past the cap into one node
    QHash<QString, QString> alias;
    for (int c = 0; c < ncols; ++c) {
        QList<int> col;
        for (int i = 0; i < nodes.size(); ++i)
            if (nodes[i].column == c)
                col.append(i);
        if (col.size() <= cap)
            continue;
        auto score = [&](int i) { return nodes[i].value * (prev.shown.contains(nodes[i].id) ? kKeepBias : 1.0); };
        std::stable_sort(col.begin(), col.end(), [&](int a, int b) {
            if (score(a) != score(b))
                return score(a) > score(b);
            return nodes[a].id < nodes[b].id;
        });
        Work other{otherId(c), c, 0, {}};
        for (int k = cap - 1; k < col.size(); ++k) {
            other.value += nodes[col[k]].value;
            other.members.append(nodes[col[k]].id);
            alias.insert(nodes[col[k]].id, other.id);
        }
        index.insert(other.id, int(nodes.size()));
        nodes.append(other);
    }
    if (!alias.isEmpty()) {
        QList<Work> kept;
        for (const Work &w : std::as_const(nodes))
            if (!alias.contains(w.id))
                kept.append(w);
        nodes = kept;
        index.clear();
        for (int i = 0; i < nodes.size(); ++i)
            index.insert(nodes[i].id, i);
        links = mergeLinks(links, alias);
    }

    // seed: remembered slots, then by value; an "other" node last
    Columns seed(ncols);
    for (int i = 0; i < nodes.size(); ++i)
        seed[nodes[i].column].append(i);
    for (auto &col : seed) {
        std::stable_sort(col.begin(), col.end(), [&](int a, int b) {
            const bool oa = !nodes[a].members.isEmpty(), ob = !nodes[b].members.isEmpty();
            if (oa != ob)
                return ob;
            const int sa = prev.slot.value(nodes[a].id, INT_MAX), sb = prev.slot.value(nodes[b].id, INT_MAX);
            if (sa != sb)
                return sa < sb;
            if (nodes[a].value != nodes[b].value)
                return nodes[a].value > nodes[b].value;
            return nodes[a].id < nodes[b].id;
        });
    }
    QList<Edge> edges;
    for (const Link &l : std::as_const(links))
        edges.append({index[l.source], index[l.target], l.value});
    const Columns swept = sweep(seed, nodes, edges);
    Columns order = swept;
    if (!prev.slot.isEmpty() && crossings(swept, nodes, edges) >= kReorderGain * crossings(seed, nodes, edges))
        order = seed;

    // sizes: one scale for the whole graph so a ribbon keeps its width from end to end
    const double usable = std::max(0.0, p.height);
    QList<double> gap(ncols, p.nodeGap), minH(ncols, p.minNodeHeight);
    double k = std::numeric_limits<double>::infinity();
    for (int c = 0; c < ncols; ++c) {
        const int n = int(order[c].size());
        if (n == 0)
            continue;
        if (n > 1 && n * minH[c] + (n - 1) * gap[c] > usable)
            gap[c] = std::max(2.0, (usable - n * minH[c]) / (n - 1));
        minH[c] = std::min(minH[c], std::max(1.0, (usable - (n - 1) * gap[c]) / n));
        QList<double> values;
        for (int i : order[c])
            values.append(nodes[i].value);
        k = std::min(k, columnScale(values, usable - (n - 1) * gap[c], minH[c]));
    }
    if (p.maxNodeHeight > 0) {
        double top = 0;
        for (const Work &w : std::as_const(nodes))
            top = std::max(top, w.value);
        if (top > 0)
            k = std::min(k, std::max(p.maxNodeHeight, p.minNodeHeight) / top);
    }
    if (!std::isfinite(k))
        k = 0;
    out.scale = k;

    const double span = ncols > 1 ? (std::max(p.width, p.nodeWidth) - p.nodeWidth) / (ncols - 1) : 0;
    QHash<QString, int> placed;
    for (int c = 0; c < ncols; ++c) {
        double total = 0;
        for (int i : order[c])
            total += std::max(minH[c], k * nodes[i].value);
        total += std::max<qsizetype>(0, order[c].size() - 1) * gap[c];
        double y = std::max(0.0, (usable - total) / 2);
        for (int r = 0; r < order[c].size(); ++r) {
            const Work &w = nodes[order[c][r]];
            const double h = std::max(minH[c], k * w.value);
            placed.insert(w.id, int(out.nodes.size()));
            out.nodes.append({w.id, c, c * span, y, p.nodeWidth, h, w.value, w.members});
            out.memory.slot.insert(w.id, r);
            if (w.members.isEmpty())
                out.memory.shown.insert(w.id);
            y += h + gap[c];
        }
    }

    // ports: a node's links stack in the order of the node at their other end, centred on the node
    for (const Link &l : std::as_const(links)) {
        const PlacedNode &s = out.nodes[placed[l.source]], &t = out.nodes[placed[l.target]];
        out.links.append({l.source, l.target, l.value, s.x + s.w, 0, t.x, 0, k * l.value});
    }
    QHash<QString, QList<int>> outOf, into;
    for (int i = 0; i < out.links.size(); ++i) {
        outOf[out.links[i].source].append(i);
        into[out.links[i].target].append(i);
    }
    auto stack = [&](bool outgoing) {
        for (const PlacedNode &n : std::as_const(out.nodes)) {
            QList<int> mine = (outgoing ? outOf : into).value(n.id);
            double sum = 0;
            for (int i : std::as_const(mine))
                sum += out.links[i].width;
            auto other = [&](int i) -> const PlacedNode & { return out.nodes[placed[outgoing ? out.links[i].target : out.links[i].source]]; };
            std::stable_sort(mine.begin(), mine.end(), [&](int a, int b) {
                const PlacedNode &na = other(a), &nb = other(b);
                return na.y + na.h / 2 < nb.y + nb.h / 2;
            });
            double y = n.y + (n.h - sum) / 2;
            for (int i : std::as_const(mine)) {
                (outgoing ? out.links[i].y0 : out.links[i].y1) = y + out.links[i].width / 2;
                y += out.links[i].width;
            }
        }
    };
    stack(true);
    stack(false);
    return out;
}

double weightedCrossings(const Result &r) {
    double total = 0;
    for (int a = 0; a < r.links.size(); ++a)
        for (int b = a + 1; b < r.links.size(); ++b) {
            const PlacedLink &la = r.links[a], &lb = r.links[b];
            if (la.x0 != lb.x0 || la.x1 != lb.x1)
                continue;
            if ((la.y0 - lb.y0) * (la.y1 - lb.y1) < 0)
                total += std::max(la.value, 1e-9) * std::max(lb.value, 1e-9);
        }
    return total;
}

} // namespace topology

KeyedListModel::KeyedListModel(const QList<QByteArray> &roles, QObject *parent) : QAbstractListModel(parent), roles_(roles) {}

int KeyedListModel::rowCount(const QModelIndex &parent) const { return parent.isValid() ? 0 : int(rows_.size()); }

QVariant KeyedListModel::data(const QModelIndex &index, int role) const {
    const int r = role - Qt::UserRole - 1;
    if (!index.isValid() || index.row() >= rows_.size() || r < 0 || r >= rows_[index.row()].size())
        return {};
    return rows_[index.row()][r];
}

QHash<int, QByteArray> KeyedListModel::roleNames() const {
    QHash<int, QByteArray> names;
    for (int i = 0; i < roles_.size(); ++i)
        names.insert(Qt::UserRole + 1 + i, roles_[i]);
    return names;
}

void KeyedListModel::sync(const QList<QVariantList> &rows) {
    QHash<QString, int> incoming;
    for (int i = 0; i < rows.size(); ++i)
        incoming.insert(rows[i].value(0).toString(), i);
    for (int r = int(rows_.size()) - 1; r >= 0; --r) {
        if (incoming.contains(rows_[r].value(0).toString()))
            continue;
        beginRemoveRows({}, r, r);
        rows_.removeAt(r);
        endRemoveRows();
    }
    QSet<QString> present;
    for (int r = 0; r < rows_.size(); ++r) {
        const QString key = rows_[r].value(0).toString();
        present.insert(key);
        const QVariantList &next = rows[incoming[key]];
        QList<int> changed;
        for (int i = 0; i < roles_.size(); ++i)
            if (rows_[r].value(i) != next.value(i))
                changed.append(Qt::UserRole + 1 + i);
        if (changed.isEmpty())
            continue;
        rows_[r] = next;
        emit dataChanged(index(r), index(r), changed);
    }
    QList<QVariantList> added;
    for (const QVariantList &row : rows)
        if (!present.contains(row.value(0).toString()))
            added.append(row);
    if (added.isEmpty())
        return;
    beginInsertRows({}, int(rows_.size()), int(rows_.size() + added.size() - 1));
    rows_.append(added);
    endInsertRows();
}

TopologyLayout::TopologyLayout(QObject *parent)
    : QObject(parent),
      nodeModel_(new KeyedListModel({"key", "column", "nx", "ny", "nw", "nh", "value", "label", "sublabel", "icon", "brand", "tone",
                                     "folded", "node"},
                                    this)),
      linkModel_(new KeyedListModel({"key", "source", "target", "value", "x0", "y0", "x1", "y1", "band", "label",
                                     "sourceTone", "targetTone"},
                                    this)) {}

void TopologyLayout::schedule() {
    if (pending_)
        return;
    pending_ = true;
    QTimer::singleShot(0, this, [this] {
        if (pending_)
            relayout();
    });
}

void TopologyLayout::relayout() {
    pending_ = false;
    QList<topology::Node> nodes;
    QHash<QString, QVariantMap> input;
    for (const QVariant &v : std::as_const(nodes_)) {
        const QVariantMap m = v.toMap();
        const QString id = m.value(QStringLiteral("id")).toString();
        input.insert(id, m);
        nodes.append({id, m.value(QStringLiteral("column")).toInt(), m.value(QStringLiteral("value")).toDouble()});
    }
    QList<topology::Link> links;
    QHash<QString, QString> &linkLabels = linkLabels_;
    linkLabels.clear();
    for (const QVariant &v : std::as_const(links_)) {
        const QVariantMap m = v.toMap();
        const QString s = m.value(QStringLiteral("source")).toString(), t = m.value(QStringLiteral("target")).toString();
        links.append({s, t, m.value(QStringLiteral("value")).toDouble()});
        if (m.contains(QStringLiteral("label")))
            linkLabels.insert(s + QChar(0x1f) + t, m.value(QStringLiteral("label")).toString());
    }
    const topology::Params params{width_, height_, columns_, nodeWidth_, nodeGap_, minNodeHeight_, maxNodeHeight_, maxPerColumn_};
    const topology::Result r = topology::layout(nodes, links, params, memory_);
    memory_ = r.memory;

    QHash<QString, QString> tone;
    placedNodes_.clear();
    labels_.clear();
    QList<QVariantList> nodeRows;
    for (const topology::PlacedNode &n : r.nodes) {
        const bool folded = !n.members.isEmpty();
        const QVariantMap in = input.value(n.id);
        const QString t = folded ? QStringLiteral("neutral") : in.value(QStringLiteral("tone")).toString();
        tone.insert(n.id, t);
        placedNodes_.insert(n.id, n);
        labels_.insert(n.id, folded ? otherLabel_.arg(n.members.size()) : in.value(QStringLiteral("label"), n.id).toString());
        nodeRows.append({n.id, n.column, n.x, n.y, n.w, n.h, n.value, labels_.value(n.id),
                         in.value(QStringLiteral("sublabel")).toString(),
                         folded ? QStringLiteral("ellipsis") : in.value(QStringLiteral("icon")).toString(),
                         in.value(QStringLiteral("brand")).toString(), t, int(n.members.size()),
                         folded ? QVariantMap{{"id", n.id}, {"members", n.members}} : in});
    }
    QList<QVariantList> linkRows;
    flowing_ = false;
    for (const topology::PlacedLink &l : r.links) {
        const QString key = l.source + QChar(0x1f) + l.target;
        flowing_ = flowing_ || l.value > 0;
        linkRows.append({key, l.source, l.target, l.value, l.x0, l.y0, l.x1, l.y1, l.width, linkLabels.value(key),
                         tone.value(l.source), tone.value(l.target)});
    }
    placedLinks_ = r.links;
    nodeModel_->sync(nodeRows);
    linkModel_->sync(linkRows);
    ++revision_;
    emit laidOut();
}

QVariantMap TopologyLayout::describe(const QString &key) const {
    if (placedNodes_.contains(key)) {
        const topology::PlacedNode &n = placedNodes_[key];
        return {{"title", labels_.value(key)}, {"value", n.value}, {"detail", n.members.isEmpty() ? QString() : QString::number(n.members.size()) + QStringLiteral(" 项")},
                {"x", n.x}, {"y", n.y}, {"w", n.w}};
    }
    for (const topology::PlacedLink &l : placedLinks_) {
        if (l.source + QChar(0x1f) + l.target != key)
            continue;
        return {{"title", labels_.value(l.source) + QStringLiteral(" → ") + labels_.value(l.target)}, {"value", l.value},
                {"detail", linkLabels_.value(key)}, {"x", (l.x0 + l.x1) / 2}, {"y", (l.y0 + l.y1) / 2}, {"w", 0}};
    }
    return {};
}

QVariantMap TopologyLayout::trace(const QString &nodeId) const {
    QVariantMap nodes, links;
    if (nodeId.isEmpty())
        return {};
    nodes.insert(nodeId, true);
    for (const bool down : {true, false}) {
        QList<QString> queue{nodeId};
        QSet<QString> seen{nodeId};
        while (!queue.isEmpty()) {
            const QString at = queue.takeFirst();
            for (const topology::PlacedLink &l : placedLinks_) {
                if ((down ? l.source : l.target) != at)
                    continue;
                const QString next = down ? l.target : l.source;
                links.insert(l.source + QChar(0x1f) + l.target, true);
                nodes.insert(next, true);
                if (!seen.contains(next)) {
                    seen.insert(next);
                    queue.append(next);
                }
            }
        }
    }
    return {{QStringLiteral("nodes"), nodes}, {QStringLiteral("links"), links}};
}

} // namespace hxui
