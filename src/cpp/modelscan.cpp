#include "modelscan.h"

#include <QAbstractItemModel>
#include <QHash>
#include <QList>

namespace hxui {

namespace {

int roleId(const QAbstractItemModel *m, const QString &role) {
    const QByteArray name = role.toUtf8();
    const auto names = m->roleNames();
    for (auto it = names.cbegin(); it != names.cend(); ++it)
        if (it.value() == name)
            return it.key();
    return -1;
}

QString keyText(const QVariant &v) { return v.isValid() ? v.toString() : QString(); }

} // namespace

int HxModelScan::findPrefix(QObject *model, const QString &role, const QString &prefix, int from) {
    auto *m = qobject_cast<QAbstractItemModel *>(model);
    if (!m || prefix.isEmpty())
        return -1;
    const int id = roleId(m, role), n = m->rowCount();
    if (id < 0 || n <= 0)
        return -1;
    from = ((from % n) + n) % n;
    for (int k = 0; k < n; ++k) {
        const int r = (from + k) % n;
        if (m->data(m->index(r, 0), id).toString().startsWith(prefix, Qt::CaseInsensitive))
            return r;
    }
    return -1;
}

QVariantList HxModelScan::valuesAt(QObject *model, const QString &role, const QVariantList &rows) {
    QVariantList out;
    out.reserve(rows.size());
    auto *m = qobject_cast<QAbstractItemModel *>(model);
    const int id = m ? roleId(m, role) : -1;
    const int n = m ? m->rowCount() : 0;
    for (const QVariant &r : rows) {
        const int row = r.toInt();
        out << (id >= 0 && row >= 0 && row < n ? m->data(m->index(row, 0), id) : QVariant());
    }
    return out;
}

QVariantList HxModelScan::rowsOf(QObject *model, const QString &role, const QVariantList &keys) {
    QVariantList out(keys.size(), -1);
    auto *m = qobject_cast<QAbstractItemModel *>(model);
    const int id = m ? roleId(m, role) : -1;
    if (id < 0 || keys.isEmpty())
        return out;
    QHash<QString, QList<int>> want; // key -> its slots in `keys` (the current row's key is often also selected)
    want.reserve(keys.size());
    for (int i = 0; i < keys.size(); ++i)
        if (keys[i].isValid())
            want[keyText(keys[i])].append(i);
    qsizetype left = want.size();
    for (int r = 0, n = m->rowCount(); r < n && left > 0; ++r) {
        const auto it = want.find(keyText(m->data(m->index(r, 0), id)));
        if (it == want.end())
            continue;
        for (int slot : std::as_const(it.value()))
            out[slot] = r;
        want.erase(it); // the first row holding a key wins
        --left;
    }
    return out;
}

} // namespace hxui
