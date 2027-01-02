// HxReleaseNotes: the release notes of a GitHub repository for an 更新日志 page and a 版本对比 view.
// Reads /releases (up to maxPages pages of 100), keeps the answer in the XDG cache and shows the cache first, so the
// page opens instantly and still works offline or rate limited. Pure logic lives in release_notes.h.
// The API quota (60 an hour per exit IP without a token) is spent carefully: page 1 is asked with If-None-Match (a 304
// costs nothing); a rate-limited answer is remembered for every HX app until X-RateLimit-Reset (github.h) and, until
// then, the newest releases come from github.com/<o>/<r>/releases.atom, merged over the cache.
//
// QML:
//   HxReleaseNotes {
//       id: notes
//       owner: "HengXin666"; repo: "HX-MiteMite"
//       currentVersion: Qt.application.version
//       revisionTag: "r"                        // 0.1.0-r21 is a release, r9 < r10
//       urlEnv: "HX_MITEMITE_RELEASES_URL"      // a fake list (file or http URL) for tests and shots
//   }
//   ReleaseNotesView { notes: notes }  ReleaseCompareView { notes: notes }
//
// releases: newest first, each { tag, version, name, date ("2027-01-01"), body (Markdown), url, prerelease,
// current, newer }. Pre-releases are left out unless allowPrerelease.
#pragma once

#include <QJsonArray>
#include <QObject>
#include <QPointer>
#include <QUrl>
#include <QVariantList>

#include "release_notes.h"

class QNetworkAccessManager;
class QNetworkReply;

namespace hxui {

class HxReleaseNotes : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString owner MEMBER owner_ NOTIFY configChanged)
    Q_PROPERTY(QString repo MEMBER repo_ NOTIFY configChanged)
    Q_PROPERTY(QString tagPrefix MEMBER tagPrefix_ NOTIFY configChanged)
    Q_PROPERTY(QString revisionTag MEMBER revisionTag_ NOTIFY configChanged)
    Q_PROPERTY(bool allowPrerelease MEMBER allowPrerelease_ NOTIFY configChanged)
    Q_PROPERTY(QString currentVersion MEMBER currentVersion_ NOTIFY configChanged)
    Q_PROPERTY(QString urlEnv MEMBER urlEnv_ NOTIFY configChanged)
    Q_PROPERTY(QUrl releaseUrl MEMBER releaseUrl_ NOTIFY configChanged)
    Q_PROPERTY(int maxPages MEMBER maxPages_ NOTIFY configChanged)
    Q_PROPERTY(QString state READ state NOTIFY changed) // idle | loading | ready | error
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QVariantList releases READ releases NOTIFY changed)
    Q_PROPERTY(QStringList versions READ versions NOTIFY changed)
    Q_PROPERTY(QString latest READ latest NOTIFY changed)
    Q_PROPERTY(QString cacheFile READ cacheFile NOTIFY configChanged)
public:
    explicit HxReleaseNotes(QObject *parent = nullptr);
    ~HxReleaseNotes() override;

    // shows the cache at once (first call), then fetches; the views call it when first shown (state "idle")
    Q_INVOKABLE void refresh();
    // releases in (from, to], newest first (same shape as releases)
    Q_INVOKABLE QVariantList between(const QString &from, const QString &to) const;
    // the changes of (from, to] merged by kind, as Markdown
    Q_INVOKABLE QString summary(const QString &from, const QString &to) const;
    // the listed version nearest to `version` from below (itself when listed); "" when none is older
    Q_INVOKABLE QString floorVersion(const QString &version) const;

    QString state() const { return state_; }
    QString message() const { return message_; }
    QVariantList releases() const;
    QStringList versions() const;
    QString latest() const;
    QString cacheFile() const;
    QUrl effectiveUrl(int page = 1) const;
    // what releases holds, unfiltered by allowPrerelease
    const QList<update::Release> &all() const { return all_; }

signals:
    void configChanged();
    void changed();

private:
    QList<update::Release> shown() const;
    QVariantMap toMap(const update::Release &r) const;
    void fetch(int page);
    void fetchFeed(const QString &why);
    QString etagFile() const;
    void onPage(QNetworkReply *reply, int page);
    bool loadCache();
    void finish(const QString &state, const QString &message);

    QString owner_, repo_, currentVersion_, urlEnv_;
    QString tagPrefix_ = QStringLiteral("v");
    QString revisionTag_;
    bool allowPrerelease_ = false;
    int maxPages_ = 3;
    QUrl releaseUrl_;
    QString state_ = QStringLiteral("idle");
    QString message_;
    QList<update::Release> all_;
    QJsonArray pending_; // pages read so far
    QByteArray etag_;    // page 1's ETag, kept next to the cache for If-None-Match
    QNetworkAccessManager *net_;
    QPointer<QNetworkReply> reply_;
};

} // namespace hxui
