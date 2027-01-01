// Self-update pure logic: version compare, SHA256SUMS parsing, release asset names and the new file name.
// Generalised from HXLoLi-Studio's src/update/version.{h,cpp} (asset name is a pattern instead of fixed).
#pragma once

#include <QByteArray>
#include <QHash>
#include <QString>
#include <QStringList>
#include <optional>

namespace hxui::update {

struct SemVer {
    int major = 0;
    int minor = 0;
    int patch = 0;
    QStringList pre; // 1.2.0-rc.1 -> rc, 1; empty for a release
};

// Accepts 1.2.3, v1.2.3, 1.2.3-rc.1, 1.2.3+build; nullopt otherwise
std::optional<SemVer> parseVersion(QString text);
// semver 2.0 precedence: <0 when a is older. One relaxation: identifiers starting with the same letters and a
// number ("r9" / "r10", "r9-gabc" / "r10") compare by that number first
int compareVersions(const SemVer &a, const SemVer &b);
// A pre-release, except that with revisionTag "r" a version whose only pre-release identifier is r<N>
// ("0.1.0-r21", a rolling build of main) counts as a release; "0.1.0-r21-gabc1234" is still a pre-release
bool isPrerelease(const SemVer &v, const QString &revisionTag = {});
// true when both parse and latest is newer
bool isNewer(const QString &latest, const QString &current);
// "1.2.3" or "1.2.3-rc.1"
QString formatVersion(const SemVer &v);
// tag minus prefix ("hx-pxy-v1.2.0" with prefix "hx-pxy-v" -> "1.2.0"); tags not starting with a non-empty
// prefix give an empty string; "v" prefix is optional (parseVersion takes it anyway)
QString versionFromTag(const QString &tag, const QString &prefix);

// sha256sum output: "<64 hex>  <name>" or "<hash> *<name>" -> name -> lower-case hash; bad lines skipped
QHash<QString, QByteArray> parseSha256Sums(const QByteArray &text);

// Expand an asset pattern: {version}, {arch} (x86_64, aarch64, ...) and {tag}
QString assetName(const QString &pattern, const QString &version, const QString &tag = {});
// Release arch name for this build: x86_64, aarch64, armhf, i686 or QSysInfo's name
QString releaseArch();
// When the current file name holds the old version, swap in the new one; otherwise keep the name
QString targetFileName(const QString &currentName, const QString &oldVersion, const QString &newVersion);

} // namespace hxui::update
