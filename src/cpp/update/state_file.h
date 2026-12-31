// StateFile: a JSON object on disk with a schema version, read and written so that no upgrade, downgrade or
// broken file loses data:
// - load() checks the version: a file of a newer schema is read but never written; a file that does not parse is
//   moved aside to <path>.corrupt-<time> and reported, so the next save cannot overwrite it
// - save() reads the file on disk again first; when it is newer or corrupt it keeps a copy (<path>.v<N>.bak or
//   <path>.corrupt-<time>), refuses and leaves the file as it is
// - top-level keys outside knownKeys that the last load of a same-schema file saw are written back, so an additive
//   change survives a downgrade and an upgrade again (an empty knownKeys carries nothing)
// - the first save over a file of an older schema keeps it as <path>.pre-v<schema>; the newest 3 are kept
// - the write is atomic (QSaveFile): the path holds the old or the new file, never half of one
// A file without the schema key is version 0 (written before it had one).
//
//   StateFile f(dir + "/progress.json", 2, {"items", "lastOpened"}, "version");
//   auto l = f.load();
//   if (l.status == StateFile::Status::Newer) readOnly = true;   // show the data, write nothing
//   ...
//   if (!f.save(obj)) qWarning() << f.error();
#pragma once

#include <QJsonObject>
#include <QString>
#include <QStringList>

namespace hxui::update {

class StateFile {
public:
    enum class Status {
        Missing, // no file yet; save() creates it
        Ok,      // this schema
        Older,   // an older schema: migrate data, then save() writes this schema
        Newer,   // a newer schema: data is readable, save() refuses
        Corrupt, // unreadable: moved to backupPath, data is empty and save() starts over
    };
    struct Loaded {
        Status status = Status::Missing;
        int version = 0;     // the file's schema, 0 when missing or corrupt
        QJsonObject data;    // the whole object as read, schema key included
        QString backupPath;  // Corrupt: where the file went
        QString error;       // Corrupt: why it did not parse
    };

    StateFile(QString path, int schema, QStringList knownKeys = {},
              QString schemaKey = QStringLiteral("schema"));

    Loaded load();
    // Writes data with the schema key set to schema(). Returns false and sets error() when the file on disk is newer
    // or corrupt, or the write failed; the file is then unchanged.
    bool save(QJsonObject data);

    QString path() const { return path_; }
    int schema() const { return schema_; }
    QString error() const { return error_; }
    // Snapshot kept before the first save over a file of an older schema
    QString preMigrationPath() const;

private:
    struct Disk {
        Status status = Status::Missing;
        int version = 0;
        QJsonObject data;
        QString error;
    };
    Disk readDisk() const;
    QString moveAsideCorrupt();
    bool keepCopy(const QString &to);
    void pruneSnapshots() const;

    QString path_;
    int schema_;
    QStringList knownKeys_;
    QString schemaKey_;
    QJsonObject carried_;
    QString error_;
};

} // namespace hxui::update
