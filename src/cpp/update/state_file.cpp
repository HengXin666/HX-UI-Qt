#include "state_file.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonParseError>
#include <QRegularExpression>
#include <QSaveFile>
#include <algorithm>
#include <cstdio>

namespace hxui::update {

namespace {

constexpr int kSnapshotsKept = 3;

bool renameOver(const QString &from, const QString &to) {
    return std::rename(QFile::encodeName(from).constData(), QFile::encodeName(to).constData()) == 0;
}

} // namespace

StateFile::StateFile(QString path, int schema, QStringList knownKeys, QString schemaKey)
    : path_(std::move(path)), schema_(schema), knownKeys_(std::move(knownKeys)), schemaKey_(std::move(schemaKey)) {}

QString StateFile::preMigrationPath() const { return path_ + QStringLiteral(".pre-v%1").arg(schema_); }

StateFile::Disk StateFile::readDisk() const {
    Disk d;
    QFile f(path_);
    if (!f.exists())
        return d;
    if (!f.open(QIODevice::ReadOnly)) {
        d.status = Status::Corrupt;
        d.error = f.errorString();
        return d;
    }
    QJsonParseError pe;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll(), &pe);
    if (pe.error != QJsonParseError::NoError || !doc.isObject()) {
        d.status = Status::Corrupt;
        d.error = pe.error != QJsonParseError::NoError ? pe.errorString() : QStringLiteral("not a JSON object");
        return d;
    }
    d.data = doc.object();
    const QJsonValue v = d.data.value(schemaKey_);
    if (!v.isUndefined()) {
        const double n = v.toDouble(-1);
        if (!v.isDouble() || n < 0 || n != double(qint64(n))) {
            d.status = Status::Corrupt;
            d.error = QStringLiteral("%1 is not a version number").arg(schemaKey_);
            d.data = {};
            return d;
        }
        d.version = int(n);
    }
    d.status = d.version == schema_ ? Status::Ok : d.version < schema_ ? Status::Older : Status::Newer;
    return d;
}

QString StateFile::moveAsideCorrupt() {
    const QString base = path_ + QStringLiteral(".corrupt-") +
                         QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd-HHmmss"));
    QString to = base;
    for (int i = 1; QFileInfo::exists(to); ++i)
        to = base + QStringLiteral("-%1").arg(i);
    return renameOver(path_, to) ? to : QString();
}

// A copy of the file at path_ under `to`, swapped in atomically; the original is not touched
bool StateFile::keepCopy(const QString &to) {
    const QString tmp = to + QStringLiteral(".tmp");
    QFile::remove(tmp);
    if (!QFile::copy(path_, tmp) || !renameOver(tmp, to)) {
        QFile::remove(tmp);
        return false;
    }
    return true;
}

void StateFile::pruneSnapshots() const {
    const QFileInfo fi(path_);
    const QRegularExpression re(QRegularExpression::anchoredPattern(
        QRegularExpression::escape(fi.fileName()) + QStringLiteral("\\.pre-v(\\d+)")));
    QList<std::pair<int, QString>> found;
    for (const QFileInfo &s : fi.absoluteDir().entryInfoList({fi.fileName() + QStringLiteral(".pre-v*")}, QDir::Files)) {
        const auto m = re.match(s.fileName());
        if (m.hasMatch())
            found.append({m.captured(1).toInt(), s.absoluteFilePath()});
    }
    std::sort(found.begin(), found.end(), [](const auto &a, const auto &b) { return a.first > b.first; });
    for (qsizetype i = kSnapshotsKept; i < found.size(); ++i)
        QFile::remove(found[i].second);
}

StateFile::Loaded StateFile::load() {
    Loaded l;
    carried_ = {};
    error_.clear();
    Disk d = readDisk();
    l.status = d.status;
    l.version = d.version;
    if (d.status == Status::Corrupt) {
        l.error = d.error;
        l.backupPath = moveAsideCorrupt();
        if (l.backupPath.isEmpty())
            error_ = QStringLiteral("cannot move the unreadable %1 aside").arg(path_);
        qWarning("[state] %s is unreadable (%s); kept as %s", qPrintable(path_), qPrintable(d.error),
                 qPrintable(l.backupPath));
        return l;
    }
    l.data = d.data;
    // only a file of this schema can hold keys of a newer build (an additive change); an older file's leftovers
    // are the app's to migrate
    if (d.status == Status::Ok && !knownKeys_.isEmpty())
        for (auto it = d.data.constBegin(); it != d.data.constEnd(); ++it)
            if (it.key() != schemaKey_ && !knownKeys_.contains(it.key()))
                carried_.insert(it.key(), it.value());
    return l;
}

bool StateFile::save(QJsonObject data) {
    error_.clear();
    const Disk d = readDisk();
    if (d.status == Status::Newer) {
        const QString copy = path_ + QStringLiteral(".v%1.bak").arg(d.version);
        keepCopy(copy);
        error_ = QStringLiteral("%1 has schema %2, newer than this build's %3; not written (copy in %4)")
                     .arg(path_)
                     .arg(d.version)
                     .arg(schema_)
                     .arg(copy);
        return false;
    }
    if (d.status == Status::Corrupt) {
        const QString aside = moveAsideCorrupt();
        error_ = QStringLiteral("%1 is unreadable (%2); not written, moved to %3")
                     .arg(path_, d.error, aside.isEmpty() ? QStringLiteral("(move failed)") : aside);
        return false;
    }
    if (d.status == Status::Older && !QFileInfo::exists(preMigrationPath())) {
        if (!keepCopy(preMigrationPath())) {
            error_ = QStringLiteral("cannot keep %1 before migrating it").arg(preMigrationPath());
            return false;
        }
        pruneSnapshots();
    }
    for (auto it = carried_.constBegin(); it != carried_.constEnd(); ++it)
        if (!data.contains(it.key()))
            data.insert(it.key(), it.value());
    data.insert(schemaKey_, schema_);

    QDir().mkpath(QFileInfo(path_).absolutePath());
    QSaveFile out(path_);
    if (!out.open(QIODevice::WriteOnly) || out.write(QJsonDocument(data).toJson(QJsonDocument::Indented)) < 0 ||
        !out.commit()) {
        error_ = QStringLiteral("cannot write %1: %2").arg(path_, out.errorString());
        return false;
    }
    return true;
}

} // namespace hxui::update
