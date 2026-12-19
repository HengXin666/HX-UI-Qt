// ListTableModel: shows a list model (QAbstractListModel, a QSortFilterProxyModel, ...) as a table for
// DataTable: column i is the source role named columns[i]. Rows are forwarded live (inserts, removals,
// moves, dataChanged, resets, layout changes), so a host model that diffs its rows keeps the view's
// scroll position and delegates. Cell roles match TableRowsModel: display, value, rowData (every source
// role of the row by name; only read when a cell asks for it).
#pragma once

#include <QAbstractTableModel>
#include <QPointer>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class ListTableModel : public QAbstractTableModel {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QAbstractItemModel *source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QStringList columns READ columns WRITE setColumns NOTIFY columnsChanged)
    Q_PROPERTY(int count READ count NOTIFY countChanged)
public:
    enum Role { ValueRole = Qt::UserRole + 1, RowDataRole };
    using QAbstractTableModel::QAbstractTableModel;

    int rowCount(const QModelIndex &parent = {}) const override;
    int columnCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    QAbstractItemModel *source() const { return source_; }
    void setSource(QAbstractItemModel *source);
    QStringList columns() const { return columns_; }
    void setColumns(const QStringList &columns);
    int count() const { return rowCount(); }

    Q_INVOKABLE QVariantMap rowAt(int row) const;

signals:
    void sourceChanged();
    void columnsChanged();
    void countChanged();

private:
    void resolveRoles();

    QPointer<QAbstractItemModel> source_;
    QStringList columns_;
    QList<int> roles_; // source role per column, -1 when the source has no such role
};

} // namespace hxui
