// GitHub Release URL helpers: when the API is rate limited, fall back to the web release pages.
// From HXLoLi-Studio's src/update/github.{h,cpp}, unchanged apart from the namespace.
#pragma once

#include <QByteArray>
#include <QString>
#include <QStringList>
#include <QUrl>

namespace hxui::update {

// The API without a token allows 60 requests an hour, then answers 403 or 429
bool isRateLimited(int httpStatus);
// api.github.com/repos/<o>/<r>/releases/latest -> github.com/<o>/<r>/releases/latest; other hosts only drop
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

} // namespace hxui::update
