#include "filetreemodel.h"

#include <QHash>
#include <QRegularExpression>
#include <algorithm>

namespace hxui {

FileTreeModel::FileTreeModel(QObject *parent) : QAbstractItemModel(parent) {
    nodes_.append(Node{});
}

void FileTreeModel::setFiles(const QVariantList &files) {
    beginResetModel();
    filesIn_ = files;
    nodes_ = {Node{}};
    fileNodes_.clear();
    fileChecked_.clear();
    QHash<QString, int> folders; // "<parent node>/<name>" -> node
    for (qsizetype f = 0; f < files.size(); ++f) {
        const QVariant &entry = files.at(f);
        const QVariantMap m = entry.toMap();
        const QString path = m.isEmpty() ? entry.toString() : m.value(QStringLiteral("path")).toString();
        QStringList parts = path.split(QRegularExpression(QStringLiteral("[/\\\\]")), Qt::SkipEmptyParts);
        if (parts.isEmpty()) parts << path;
        int parent = 0;
        for (qsizetype i = 0; i + 1 < parts.size(); ++i) {
            const QString key = QString::number(parent) + QLatin1Char('/') + parts.at(i);
            auto it = folders.find(key);
            if (it == folders.end()) {
                Node folder;
                folder.name = parts.at(i);
                folder.parent = parent;
                nodes_.append(folder);
                nodes_[parent].children.append(int(nodes_.size() - 1));
                it = folders.insert(key, int(nodes_.size() - 1));
            }
            parent = *it;
        }
        Node file;
        file.name = parts.last();
        file.parent = parent;
        file.file = int(f);
        file.size = std::max(0.0, m.value(QStringLiteral("size")).toDouble());
        nodes_.append(file);
        nodes_[parent].children.append(int(nodes_.size() - 1));
        fileNodes_.append(int(nodes_.size() - 1));
        fileChecked_.append(true);
    }
    recount();
    arrange();
    endResetModel();
    emit filesChanged();
    emit selectionChanged();
}

void FileTreeModel::recount() {
    for (qsizetype i = nodes_.size() - 1; i >= 0; --i) {
        Node &n = nodes_[i];
        if (n.file >= 0) {
            n.leaves = 1;
            n.checked = fileChecked_.at(n.file) ? 1 : 0;
        } else {
            n.leaves = n.checked = 0;
            n.size = 0;
            for (const int c : std::as_const(n.children)) {
                n.leaves += nodes_.at(c).leaves;
                n.checked += nodes_.at(c).checked;
                n.size += nodes_.at(c).size;
            }
        }
    }
}

void FileTreeModel::arrange() {
    for (qsizetype i = 0; i < nodes_.size(); ++i) {
        QList<int> kids = nodes_.at(i).children;
        std::sort(kids.begin(), kids.end()); // input order: nodes are made in the order their paths come
        if (sortOrder_ == LargestFirst)
            std::stable_sort(kids.begin(), kids.end(), [this](int a, int b) { return nodes_.at(a).size > nodes_.at(b).size; });
        else
            std::stable_partition(kids.begin(), kids.end(), [this](int c) { return nodes_.at(c).file < 0; });
        for (qsizetype r = 0; r < kids.size(); ++r) nodes_[kids.at(r)].row = int(r);
        nodes_[i].children = kids;
    }
}

void FileTreeModel::setSortOrder(SortOrder order) {
    if (order == sortOrder_) return;
    sortOrder_ = order;
    if (nodes_.size() > 1) {
        emit layoutAboutToBeChanged();
        const QModelIndexList from = persistentIndexList();
        arrange();
        QModelIndexList to;
        to.reserve(from.size());
        for (const QModelIndex &i : from) to.append(i.isValid() ? indexOfNode(nodeOf(i)) : QModelIndex());
        changePersistentIndexList(from, to);
        emit layoutChanged();
    }
    emit sortOrderChanged();
}

void FileTreeModel::apply(const std::function<bool(int, bool)> &rule) {
    bool changed = false;
    for (qsizetype f = 0; f < fileChecked_.size(); ++f) {
        const bool next = rule(int(f), fileChecked_.at(f));
        changed |= next != fileChecked_.at(f);
        fileChecked_[f] = next;
    }
    if (!changed) return;
    QList<int> before(nodes_.size());
    for (qsizetype i = 0; i < nodes_.size(); ++i) before[i] = nodes_.at(i).checked;
    recount();
    for (qsizetype i = 1; i < nodes_.size(); ++i) {
        if (nodes_.at(i).checked == before.at(i)) continue;
        const QModelIndex idx = indexOfNode(int(i));
        emit dataChanged(idx, idx, {CheckRole});
    }
    emit selectionChanged();
}

QModelIndex FileTreeModel::indexOfNode(int node) const {
    if (node <= 0 || node >= nodes_.size()) return {};
    return createIndex(nodes_.at(node).row, 0, quintptr(node));
}

QModelIndex FileTreeModel::index(int row, int column, const QModelIndex &parent) const {
    const int p = nodeOf(parent);
    if (column != 0 || p >= nodes_.size() || row < 0 || row >= nodes_.at(p).children.size()) return {};
    return createIndex(row, 0, quintptr(nodes_.at(p).children.at(row)));
}

QModelIndex FileTreeModel::parent(const QModelIndex &child) const {
    return child.isValid() ? indexOfNode(nodes_.at(nodeOf(child)).parent) : QModelIndex();
}

int FileTreeModel::rowCount(const QModelIndex &parent) const {
    if (parent.column() > 0) return 0;
    return int(nodes_.at(nodeOf(parent)).children.size());
}

int FileTreeModel::columnCount(const QModelIndex &) const { return 1; }

Qt::CheckState FileTreeModel::checkState(const QModelIndex &index) const {
    const Node &n = nodes_.at(nodeOf(index));
    return n.checked == 0 ? Qt::Unchecked : n.checked == n.leaves ? Qt::Checked : Qt::PartiallyChecked;
}

QVariant FileTreeModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid()) return {};
    const int id = nodeOf(index);
    const Node &n = nodes_.at(id);
    switch (role) {
    case Qt::DisplayRole: return n.name;
    case SizeRole: return n.size;
    case CheckRole:
    case Qt::CheckStateRole: return int(checkState(index));
    case FolderRole: return n.file < 0;
    case FileIndexRole: return n.file;
    case FileCountRole: return n.leaves;
    case PathRole: {
        QStringList parts;
        for (int p = id; p > 0; p = nodes_.at(p).parent) parts.prepend(nodes_.at(p).name);
        return parts.join(QLatin1Char('/'));
    }
    default: return {};
    }
}

bool FileTreeModel::setData(const QModelIndex &index, const QVariant &value, int role) {
    if (!index.isValid() || (role != CheckRole && role != Qt::CheckStateRole)) return false;
    setChecked(index, value.toInt() != Qt::Unchecked);
    return true;
}

Qt::ItemFlags FileTreeModel::flags(const QModelIndex &index) const {
    if (!index.isValid()) return Qt::NoItemFlags;
    return Qt::ItemIsEnabled | Qt::ItemIsSelectable | Qt::ItemIsUserCheckable |
           (nodes_.at(nodeOf(index)).file < 0 ? Qt::ItemIsAutoTristate : Qt::ItemNeverHasChildren);
}

QHash<int, QByteArray> FileTreeModel::roleNames() const {
    return {{Qt::DisplayRole, "display"}, {SizeRole, "size"},         {CheckRole, "checkState"},
            {FolderRole, "isFolder"},     {PathRole, "path"},         {FileIndexRole, "fileIndex"},
            {FileCountRole, "fileCount"}};
}

double FileTreeModel::totalSize() const { return nodes_.at(0).size; }
int FileTreeModel::selectedCount() const { return nodes_.at(0).checked; }

double FileTreeModel::selectedSize() const {
    double s = 0;
    for (qsizetype f = 0; f < fileChecked_.size(); ++f)
        if (fileChecked_.at(f)) s += nodes_.at(fileNodes_.at(f)).size;
    return s;
}

QList<int> FileTreeModel::checkedFiles() const {
    QList<int> out;
    for (qsizetype f = 0; f < fileChecked_.size(); ++f)
        if (fileChecked_.at(f)) out.append(int(f));
    return out;
}

void FileTreeModel::setCheckedFiles(const QList<int> &files) {
    QList<bool> want(fileChecked_.size(), false);
    for (const int f : files)
        if (f >= 0 && f < want.size()) want[f] = true;
    apply([&want](int f, bool) { return want.at(f); });
}

void FileTreeModel::setChecked(const QModelIndex &index, bool checked) {
    if (!index.isValid()) return;
    QList<bool> under(fileChecked_.size(), false);
    QList<int> stack{nodeOf(index)};
    while (!stack.isEmpty()) {
        const Node &n = nodes_.at(stack.takeLast());
        if (n.file >= 0) under[n.file] = true;
        stack.append(n.children);
    }
    apply([&](int f, bool was) { return under.at(f) ? checked : was; });
}

void FileTreeModel::toggle(const QModelIndex &index) { setChecked(index, checkState(index) != Qt::Checked); }
void FileTreeModel::selectAll() { apply([](int, bool) { return true; }); }
void FileTreeModel::selectNone() { apply([](int, bool) { return false; }); }
void FileTreeModel::invert() { apply([](int, bool was) { return !was; }); }

QModelIndex FileTreeModel::indexOfFile(int fileIndex) const {
    return fileIndex >= 0 && fileIndex < fileNodes_.size() ? indexOfNode(fileNodes_.at(fileIndex)) : QModelIndex();
}

} // namespace hxui
