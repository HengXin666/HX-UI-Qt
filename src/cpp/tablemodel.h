// TableRowsModel: the model DataTable feeds TableView with. `rows` is a JS array of objects, `columns`
// the object keys shown, one per column. Cell roles: display (the value as text), value (raw), rowData.
// sortBy() sorts a copy in place (numbers numerically, text with locale collation) for hosts that do not
// sort themselves; DataTable emits sortRequested either way.
#pragma once

#include <QAbstractTableModel>
#include <QStringList>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class TableRowsModel : public QAbstractTableModel {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList rows READ rows WRITE setRows NOTIFY rowsChanged)
    Q_PROPERTY(QStringList columns READ columns WRITE setColumns NOTIFY columnsChanged)
    Q_PROPERTY(int count READ count NOTIFY rowsChanged)
public:
    enum Role { ValueRole = Qt::UserRole + 1, RowDataRole };
    using QAbstractTableModel::QAbstractTableModel;

    int rowCount(const QModelIndex &parent = {}) const override;
    int columnCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    QVariantList rows() const { return rows_; }
    void setRows(const QVariantList &rows);
    QStringList columns() const { return columns_; }
    void setColumns(const QStringList &columns);
    int count() const { return int(rows_.size()); }

    Q_INVOKABLE void sortBy(const QString &key, bool ascending);
    Q_INVOKABLE QVariantMap rowAt(int row) const;

signals:
    void rowsChanged();
    void columnsChanged();

private:
    QVariantList rows_;
    QStringList columns_;
};

} // namespace hxui
