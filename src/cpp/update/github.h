// GitHub Release URL helpers: when the API is rate limited, fall back to the web release pages.
// From HXLoLi-Studio's src/update/github.{h,cpp}, unchanged apart from the namespace.
#pragma once

#include <QByteArray>
#include <QString>
#include <QStringList>
#include <QUrl>

#include "release_notes.h"

class QNetworkReply;

namespace hxui::update {

// The API without a token allows 60 requests an hour, then answers 403 or 429
bool isRateLimited(int httpStatus);
// api.github.com/repos/<o>/<r>/releases/latest -> github.com/<o>/<r>/releases/latest; other hosts only drop
// /api (HXUI_GITHUB_BASE) and
// /repos; empty when the path is not /repos/.../releases/latest
QUrl webReleaseUrl(const QUrl &apiUrl);
// The tag in .../releases/tag/<tag> (where releases/latest redirects to), empty when absent
QString tagFromReleaseUrl(const QUrl &url);
// webReleaseUrl's result -> .../releases/download/<tag>/<name>
QUrl assetDownloadUrl(const QUrl &webUrl, const QString &tag, const QString &name);
// GITHUB_TOKEN, else GH_TOKEN
QByteArray githubToken();

// The web side needs no API quota: github.com/<o>/<r>/releases.atom lists published releases newest first,
// and github.com/<o>/<r>/releases/download/<tag>/<name> serves a fixed asset name.
QUrl releasesFeedUrl(const QString &owner, const QString &repo);
// Tags of the feed's entries in feed order (newest first), from each entry's releases/tag/<tag> link
QStringList tagsFromReleasesFeed(const QByteArray &atom);
QUrl webAssetUrl(const QString &owner, const QString &repo, const QString &tag, const QString &name);

// https://github.com and https://api.github.com; HXUI_GITHUB_BASE=<url> (tests, mirrors) serves both, the API under
// <url>/api, so a mock server can stand in for GitHub
QString githubWebBase();
QString githubApiBase();

// The API quota is per exit IP (60 an hour without a token), and every HX app behind the same proxy exit shares it.
// When one app is refused, the time the quota comes back is kept in a file all of them read
// ($XDG_CACHE_HOME/hxui/github-api.json), so none asks again before then.
// The second until which the API refused us, from Retry-After, else X-RateLimit-Reset; 0 when the reply is not a rate
// limit (a 403 with quota left is a plain refusal). Without either header: now + 60 s.
qint64 rateLimitedUntil(int httpStatus, const QByteArray &retryAfter, const QByteArray &remaining,
                        const QByteArray &reset, qint64 now);
qint64 rateLimitedUntil(const QNetworkReply *reply, qint64 now);
QString apiGateFile();
// 0 when the API may be asked now
qint64 apiBlockedUntil(qint64 now);
void setApiBlockedUntil(qint64 until);
// "GitHub API 额度用完 (...), 19:42 后恢复"
QString apiBlockedText(qint64 until);
// True when the reply never reached an HTTP server (no DNS, refused, timeout, proxy down): "网络不通", not "GitHub 拒绝"
bool isNetworkDown(const QNetworkReply *reply);
// One line for a failed reply: 网络不通 (...) / GitHub 返回 HTTP 404 / the API quota text
QString replyErrorText(const QNetworkReply *reply);

// releases.atom as releases (newest first, at most the feed's 10): tag from the entry link, title, updated date, and
// the HTML content turned back into Markdown bullets and headings, so the notes still show when the API is out
QList<Release> parseReleasesFeed(const QByteArray &atom, const QString &tagPrefix, const QString &revisionTag = {});
// the small HTML GitHub renders a release body into -> Markdown (headings, bullets, links, code, paragraphs)
QString htmlToMarkdown(const QString &html);

} // namespace hxui::update
