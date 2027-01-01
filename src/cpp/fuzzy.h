// HxFuzzy: the fuzzy matcher behind CommandPalette (and any "type to filter" list).
//   HxFuzzy.score("tgth", "Toggle theme")  -> > 0 (subsequence, word starts and runs score higher), -1 = no match
//   HxFuzzy.rank(items, query, ["title", "keywords"], "group")
//     items: [{ title, keywords, group, ... }]. Returns the matching items, best first, each a copy with `score` and
//     `matches` (the matched character positions in the first field, for highlighting). With a group field the
//     result is grouped: groups ordered by their best item, items by score inside. An empty query keeps every item
//     in its given order.
// Matching is case-insensitive; a query with spaces must match every word (in any field).
#pragma once

#include <QList>
#include <QObject>
#include <QStringList>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class HxFuzzy : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    using QObject::QObject;
    // score of `query` against `text`; -1 when query is not a subsequence. positions (optional) gets the matched
    // indices of the best alignment found.
    static int match(const QString &query, const QString &text, QList<int> *positions = nullptr);
    Q_INVOKABLE static int score(const QString &query, const QString &text) { return match(query, text); }
    Q_INVOKABLE static QVariantList rank(const QVariantList &items, const QString &query, const QStringList &fields,
                                         const QString &groupField = QString());
};

} // namespace hxui
