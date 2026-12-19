#include "tablemodel.h"

#include <QCollator>
#include <algorithm>

namespace hxui {

int TableRowsModel::rowCount(const QModelIndex &parent) const { return parent.isValid() ? 0 : int(rows_.size()); }
int TableRowsModel::columnCount(const QModelIndex &parent) const {
    return parent.isValid() ? 0 : int(columns_.size());
}

QVariant TableRowsModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() >= rows_.size() || index.column() >= columns_.size())
        return {};
    const QVariantMap row = rows_.at(index.row()).toMap();
    const QVariant v = row.value(columns_.at(index.column()));
    switch (role) {
    case Qt::DisplayRole: return v.toString();
    case ValueRole: return v;
    case RowDataRole: return row;
    default: return {};
    }
}

QHash<int, QByteArray> TableRowsModel::roleNames() const {
    return {{Qt::DisplayRole, "display"}, {ValueRole, "value"}, {RowDataRole, "rowData"}};
}

void TableRowsModel::setRows(const QVariantList &rows) {
    beginResetModel();
    rows_ = rows;
    endResetModel();
    emit rowsChanged();
}

void TableRowsModel::setColumns(const QStringList &columns) {
    if (columns == columns_)
        return;
    beginResetModel();
    columns_ = columns;
    endResetModel();
    emit columnsChanged();
}

void TableRowsModel::sortBy(const QString &key, bool ascending) {
    QCollator coll;
    coll.setNumericMode(true);
    beginResetModel();
    std::stable_sort(rows_.begin(), rows_.end(), [&](const QVariant &a, const QVariant &b) {
        const QVariant x = a.toMap().value(key), y = b.toMap().value(key);
        bool nx = false, ny = false;
        const double dx = x.toDouble(&nx), dy = y.toDouble(&ny);
        const int c = (nx && ny) ? (dx < dy ? -1 : dx > dy ? 1 : 0) : coll.compare(x.toString(), y.toString());
        return ascending ? c < 0 : c > 0;
    });
    endResetModel();
    emit rowsChanged();
}

QVariantMap TableRowsModel::rowAt(int row) const { return rows_.value(row).toMap(); }

} // namespace hxui
