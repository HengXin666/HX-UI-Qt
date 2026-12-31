// Release notes as data: GitHub's /releases list parsed into versions, a range (from, to] of them, and their bullet
// lines merged into one Markdown summary by kind (新功能, 修复, 性能, 其他). Pure functions; HxReleaseNotes fetches.
//
// A bullet's kind comes from its conventional-commit type ("feat(player): ..."), else from the heading above it
// ("### 修复", "### Bug Fixes"), else 其他. GitHub's generated "* title by @who in <url>/pull/12" and a trailing
// "(#12)" or "([#12](url))" all give the PR number, which de-duplicates a change listed by two releases.
#pragma once

#include <QDateTime>
#include <QList>
#include <QString>

namespace hxui::update {

struct Release {
    QString tag;
    QString version; // tag without its prefix, normalised ("0.1.0-r21")
    QString name;
    QString body;    // Markdown
    QString url;     // the release page
    QDateTime published;
    bool prerelease = false; // GitHub's flag, or the version is one (isPrerelease with the revision tag)
};

struct NoteItem {
    QString kind;  // one of noteKinds()
    QString scope; // "player" of feat(player): ...; may be empty
    QString text;  // the description, Markdown, without type, scope and PR reference
    int pr = 0;    // PR number, 0 when the line names none
    QString prUrl;
};

// Display order of the kinds
QStringList noteKinds();
// "feat" -> 新功能, "fix" -> 修复, "perf" -> 性能; headings in Chinese or English; anything else -> 其他
QString kindOfType(const QString &type);

// A /releases JSON array (or one release object): drafts and tags without the prefix dropped, newest version first
QList<Release> parseReleases(const QByteArray &json, const QString &tagPrefix, const QString &revisionTag = {});
// Releases strictly newer than `from` and not newer than `to`, newest first; when from is newer than to they swap
QList<Release> releasesBetween(const QList<Release> &releases, const QString &from, const QString &to);
// The bullet lines of one release body
QList<NoteItem> noteItems(const QString &markdown);
// The items of all releases (newest first) merged: one "### <kind>" per kind present, each change once
QString summarize(const QList<Release> &releases);
// One item as a Markdown bullet: "- **scope** text ([#12](url))"
QString formatItem(const NoteItem &item);

} // namespace hxui::update
