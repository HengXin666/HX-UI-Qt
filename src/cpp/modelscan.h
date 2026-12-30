// HxModelScan: role lookups over a whole item model by role name, for DetailList / ThumbnailGrid (type-to-jump,
// keeping the selection by a key role across resets). One pass in C++, run only on a key press or a model change,
// so a 100 000 row folder stays cheap; JS arrays are scanned in QML (ItemViewKit).
#pragma once

#include <QObject>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

class QAbstractItemModel;

namespace hxui {

class HxModelScan : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit HxModelScan(QObject *parent = nullptr) : QObject(parent) {}

    // First row from `from` (wrapping) whose role text starts with prefix, case-insensitive; -1 when none
    Q_INVOKABLE static int findPrefix(QObject *model, const QString &role, const QString &prefix, int from);
    // The role values of rows (an invalid row gives undefined)
    Q_INVOKABLE static QVariantList valuesAt(QObject *model, const QString &role, const QVariantList &rows);
    // For each key, the first row whose role value equals it, or -1
    Q_INVOKABLE static QVariantList rowsOf(QObject *model, const QString &role, const QVariantList &keys);
};

} // namespace hxui
