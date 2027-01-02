#include "fuzzy.h"

#include <QHash>
#include <QVariantMap>
#include <algorithm>

namespace hxui {

namespace {
bool isBoundary(const QString &t, int i) {
    if (i == 0)
        return true;
    const QChar p = t.at(i - 1), c = t.at(i);
    if (!p.isLetterOrNumber())
        return true;
    if (p.isLower() && c.isUpper())
        return true; // camelCase
    return c.script() == QChar::Script_Han; // every CJK character starts a "word"
}
} // namespace

int HxFuzzy::match(const QString &query, const QString &text, QList<int> *positions) {
    const QString q = query.trimmed().toLower();
    if (q.isEmpty())
        return 0;
    const QString t = text.toLower();
    // a contiguous hit at a word start scores best; a contiguous hit mid-word competes with the subsequence below
    int best = -1;
    QList<int> bestPos;
    const int sub = t.indexOf(q);
    if (sub >= 0) {
        const bool boundary = isBoundary(text, sub);
        best = boundary ? 100 + 10 * int(q.size()) + (sub == 0 ? 60 : 0) : 40 + 8 * int(q.size());
        best -= std::min(int(t.size() - q.size()), 30) / (boundary ? 1 : 2);
        best = std::max(best, 1);
        for (int k = 0; k < q.size(); ++k)
            bestPos.append(sub + k);
        if (boundary) {
            if (positions)
                *positions = bestPos;
            return best;
        }
    }
    // greedy subsequence preferring word starts: look ahead for a boundary occurrence before taking a plain one
    QList<int> pos;
    int i = 0;
    for (const QChar c : q) {
        if (c.isSpace())
            continue;
        int plain = -1, boundary = -1;
        for (int j = i; j < t.size(); ++j) {
            if (t.at(j) != c)
                continue;
            if (plain < 0)
                plain = j;
            if (isBoundary(text, j)) {
                boundary = j;
                break;
            }
        }
        // take the boundary hit unless the plain one continues the current run
        int at = plain;
        if (boundary >= 0 && !(plain >= 0 && !pos.isEmpty() && plain == pos.last() + 1))
            at = boundary;
        if (at < 0) {
            if (best >= 0 && positions)
                *positions = bestPos;
            return best;
        }
        pos.append(at);
        i = at + 1;
    }
    int s = 10;
    for (int k = 0; k < pos.size(); ++k) {
        if (isBoundary(text, pos[k]))
            s += 20;
        if (k > 0 && pos[k] == pos[k - 1] + 1)
            s += 8;
        else if (k > 0)
            s -= std::min(pos[k] - pos[k - 1] - 1, 6);
    }
    if (!pos.isEmpty() && pos.first() == 0)
        s += 15;
    s -= std::min(int(t.size()) / 4, 10);
    s = std::max(s, 1);
    if (best > s) {
        s = best;
        pos = bestPos;
    }
    if (positions)
        *positions = pos;
    return s;
}

QVariantList HxFuzzy::rank(const QVariantList &items, const QString &query, const QStringList &fields,
                           const QString &groupField) {
    const QStringList words = query.simplified().split(QLatin1Char(' '), Qt::SkipEmptyParts);
    struct Hit { QVariantMap item; int score; int order; };
    QList<Hit> hits;
    for (int n = 0; n < items.size(); ++n) {
        QVariantMap m = items.at(n).toMap();
        int total = 0;
        QList<int> firstPos;
        bool ok = true;
        for (const QString &w : words) {
            int best = -1;
            for (int f = 0; f < fields.size(); ++f) {
                QList<int> p;
                int s = match(w, m.value(fields.at(f)).toString(), &p);
                if (s < 0)
                    continue;
                if (f > 0)
                    s = s * 2 / 3; // secondary fields (keywords, group) weigh less than the title
                if (s > best) {
                    best = s;
                    if (f == 0)
                        firstPos.append(p);
                }
            }
            if (best < 0) { ok = false; break; }
            total += best;
        }
        if (!ok)
            continue;
        std::sort(firstPos.begin(), firstPos.end());
        firstPos.erase(std::unique(firstPos.begin(), firstPos.end()), firstPos.end());
        QVariantList mv;
        for (int p : firstPos)
            mv.append(p);
        m.insert(QStringLiteral("score"), total);
        m.insert(QStringLiteral("matches"), mv);
        hits.append({m, total, n});
    }
    if (!words.isEmpty())
        std::stable_sort(hits.begin(), hits.end(), [](const Hit &a, const Hit &b) { return a.score > b.score; });
    if (!groupField.isEmpty()) {
        // groups in order of first appearance (= best item when sorted), items keep their order inside
        QHash<QString, int> groupRank;
        for (const Hit &h : hits) {
            const QString g = h.item.value(groupField).toString();
            if (!groupRank.contains(g))
                groupRank.insert(g, int(groupRank.size()));
        }
        std::stable_sort(hits.begin(), hits.end(), [&](const Hit &a, const Hit &b) {
            return groupRank.value(a.item.value(groupField).toString()) < groupRank.value(b.item.value(groupField).toString());
        });
    }
    QVariantList out;
    out.reserve(hits.size());
    for (const Hit &h : hits)
        out.append(h.item);
    return out;
}

} // namespace hxui
