#include "github.h"

#include <QXmlStreamReader>

namespace hxui::update {

namespace {

const QString kLatest = QStringLiteral("/releases/latest");

} // namespace

bool isRateLimited(int httpStatus) {
    return httpStatus == 403 || httpStatus == 429;
}

QUrl webReleaseUrl(const QUrl &apiUrl) {
    const QString path = apiUrl.path();
    if (!path.startsWith(QStringLiteral("/repos/")) || !path.endsWith(kLatest))
        return {};
    QUrl web(apiUrl);
    web.setPath(path.mid(6));
    if (apiUrl.host() == QStringLiteral("api.github.com"))
        web.setHost(QStringLiteral("github.com"));
    return web;
}

QString tagFromReleaseUrl(const QUrl &url) {
    const QString path = url.path();
    const QString marker = QStringLiteral("/releases/tag/");
    const qsizetype at = path.lastIndexOf(marker);
    if (at < 0)
        return {};
    return path.mid(at + marker.size()).section(QLatin1Char('/'), 0, 0);
}

QUrl assetDownloadUrl(const QUrl &webUrl, const QString &tag, const QString &name) {
    QUrl url(webUrl);
    const QString path = webUrl.path();
    url.setPath(path.left(path.size() - kLatest.size()) + QStringLiteral("/releases/download/") + tag +
                QLatin1Char('/') + name);
    return url;
}

QByteArray githubToken() {
    const QByteArray token = qgetenv("GITHUB_TOKEN");
    return token.isEmpty() ? qgetenv("GH_TOKEN") : token;
}

QUrl releasesFeedUrl(const QString &owner, const QString &repo) {
    return QUrl(QStringLiteral("https://github.com/%1/%2/releases.atom").arg(owner, repo));
}

QStringList tagsFromReleasesFeed(const QByteArray &atom) {
    QStringList tags;
    QXmlStreamReader xml(atom);
    bool inEntry = false;
    while (!xml.atEnd()) {
        xml.readNext();
        if (xml.isStartElement() && xml.name() == QLatin1String("entry")) {
            inEntry = true;
        } else if (xml.isEndElement() && xml.name() == QLatin1String("entry")) {
            inEntry = false;
        } else if (inEntry && xml.isStartElement() && xml.name() == QLatin1String("link")) {
            const QString tag = tagFromReleaseUrl(QUrl(xml.attributes().value(QLatin1String("href")).toString()));
            if (!tag.isEmpty() && !tags.contains(tag))
                tags << tag;
        }
    }
    return tags;
}

QUrl webAssetUrl(const QString &owner, const QString &repo, const QString &tag, const QString &name) {
    return QUrl(QStringLiteral("https://github.com/%1/%2/releases/download/%3/%4").arg(owner, repo, tag, name));
}

} // namespace hxui::update
