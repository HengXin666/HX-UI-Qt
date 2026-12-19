#include "listtablemodel.h"

namespace hxui {

int ListTableModel::rowCount(const QModelIndex &parent) const {
    return parent.isValid() || !source_ ? 0 : source_->rowCount();
}

int ListTableModel::columnCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : int(columns_.size());
}

QVariant ListTableModel::data(const QModelIndex &index, int role) const {
    if (!source_ || !index.isValid() || index.column() >= roles_.size())
        return {};
    if (role == RowDataRole)
        return rowAt(index.row());
    const int r = roles_.at(index.column());
    const QVariant v = r < 0 ? QVariant() : source_->data(source_->index(index.row(), 0), r);
    switch (role) {
    case Qt::DisplayRole: return v.toString();
    case ValueRole: return v;
    default: return {};
    }
}

QHash<int, QByteArray> ListTableModel::roleNames() const {
    return {{Qt::DisplayRole, "display"}, {ValueRole, "value"}, {RowDataRole, "rowData"}};
}

QVariantMap ListTableModel::rowAt(int row) const {
    QVariantMap m;
    if (!source_ || row < 0 || row >= source_->rowCount())
        return m;
    const QModelIndex i = source_->index(row, 0);
    const auto names = source_->roleNames();
    for (auto it = names.cbegin(); it != names.cend(); ++it)
        m.insert(QString::fromUtf8(it.value()), source_->data(i, it.key()));
    return m;
}

void ListTableModel::resolveRoles() {
    roles_.clear();
    const auto names = source_ ? source_->roleNames() : QHash<int, QByteArray>();
    for (const QString &c : columns_)
        roles_ << names.key(c.toUtf8(), -1);
}

void ListTableModel::setColumns(const QStringList &columns) {
    if (columns == columns_)
        return;
    beginResetModel();
    columns_ = columns;
    resolveRoles();
    endResetModel();
    emit columnsChanged();
}

void ListTableModel::setSource(QAbstractItemModel *source) {
    if (source == source_)
        return;
    beginResetModel();
    if (source_)
        disconnect(source_, nullptr, this, nullptr);
    source_ = source;
    resolveRoles();
    if (source_) {
        auto *s = source_.data();
        const auto last = [this] { return qMax(0, int(columns_.size()) - 1); };
        connect(s, &QAbstractItemModel::rowsAboutToBeInserted, this,
                [this](const QModelIndex &p, int a, int b) { if (!p.isValid()) beginInsertRows({}, a, b); });
        connect(s, &QAbstractItemModel::rowsInserted, this, [this](const QModelIndex &p) {
            if (p.isValid()) return;
            endInsertRows();
            emit countChanged();
        });
        connect(s, &QAbstractItemModel::rowsAboutToBeRemoved, this,
                [this](const QModelIndex &p, int a, int b) { if (!p.isValid()) beginRemoveRows({}, a, b); });
        connect(s, &QAbstractItemModel::rowsRemoved, this, [this](const QModelIndex &p) {
            if (p.isValid()) return;
            endRemoveRows();
            emit countChanged();
        });
        connect(s, &QAbstractItemModel::rowsAboutToBeMoved, this,
                [this](const QModelIndex &, int a, int b, const QModelIndex &, int to) { beginMoveRows({}, a, b, {}, to); });
        connect(s, &QAbstractItemModel::rowsMoved, this, [this] { endMoveRows(); });
        connect(s, &QAbstractItemModel::dataChanged, this, [this, last](const QModelIndex &a, const QModelIndex &b) {
            if (!columns_.isEmpty())
                emit dataChanged(index(a.row(), 0), index(b.row(), last()));
        });
        connect(s, &QAbstractItemModel::modelAboutToBeReset, this, [this] { beginResetModel(); });
        connect(s, &QAbstractItemModel::modelReset, this, [this] {
            resolveRoles();
            endResetModel();
            emit countChanged();
        });
        connect(s, &QAbstractItemModel::layoutAboutToBeChanged, this, [this] { emit layoutAboutToBeChanged(); });
        connect(s, &QAbstractItemModel::layoutChanged, this, [this] {
            // rows keep their place in this flat table; the cells read the source again
            emit layoutChanged();
            if (rowCount() > 0 && !columns_.isEmpty())
                emit dataChanged(index(0, 0), index(rowCount() - 1, int(columns_.size()) - 1));
        });
        connect(s, &QObject::destroyed, this, [this] {
            beginResetModel();
            roles_.clear();
            endResetModel();
        });
    }
    endResetModel();
    emit sourceChanged();
    emit countChanged();
}

} // namespace hxui
