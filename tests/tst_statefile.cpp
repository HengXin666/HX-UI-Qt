// StateFile: missing / ok / older / newer / corrupt reads; a newer or corrupt file is never overwritten (kept aside,
// save refused); unknown keys of a same-schema file survive; upgrade -> downgrade -> upgrade keeps every value;
// the pre-migration snapshot and its pruning; a file without the schema key is version 0
#include "update/state_file.h"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QTemporaryDir>
#include <QTest>

using hxui::update::StateFile;
using Status = StateFile::Status;

class TestStateFile : public QObject {
    Q_OBJECT

    QTemporaryDir tmp_;
    QString path_;

    static void write(const QString &path, const QByteArray &data) {
        QFile f(path);
        QVERIFY(f.open(QIODevice::WriteOnly | QIODevice::Truncate));
        f.write(data);
    }
    static QByteArray read(const QString &path) {
        QFile f(path);
        return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray();
    }
    static QJsonObject json(const QString &path) { return QJsonDocument::fromJson(read(path)).object(); }
    QStringList siblings(const QString &glob) const {
        return QDir(tmp_.path()).entryList({glob}, QDir::Files, QDir::Name);
    }

private slots:
    void init() {
        for (const QString &f : QDir(tmp_.path()).entryList(QDir::Files | QDir::Hidden))
            QFile::remove(tmp_.filePath(f));
        path_ = tmp_.filePath(QStringLiteral("progress.json"));
    }

    void missingThenSaved() {
        StateFile f(path_, 1, {QStringLiteral("items")});
        QCOMPARE(f.load().status, Status::Missing);
        QVERIFY(f.save({{QStringLiteral("items"), 3}}));
        const QJsonObject o = json(path_);
        QCOMPARE(o.value(QStringLiteral("schema")).toInt(), 1);
        QCOMPARE(o.value(QStringLiteral("items")).toInt(), 3);
        StateFile again(path_, 1);
        const auto l = again.load();
        QCOMPARE(l.status, Status::Ok);
        QCOMPARE(l.version, 1);
        QCOMPARE(l.data.value(QStringLiteral("items")).toInt(), 3);
    }

    void customSchemaKey() {
        write(path_, R"({"version": 1, "items": {"a": 5}})");
        StateFile f(path_, 1, {QStringLiteral("items")}, QStringLiteral("version"));
        const auto l = f.load();
        QCOMPARE(l.status, Status::Ok);
        QVERIFY(f.save(l.data));
        QCOMPARE(json(path_).value(QStringLiteral("version")).toInt(), 1);
        QVERIFY(!json(path_).contains(QStringLiteral("schema")));
    }

    void corruptIsMovedAsideNotOverwritten() {
        const QByteArray broken = R"({"schema": 1, "items": [1, 2,)";
        write(path_, broken);
        StateFile f(path_, 1, {QStringLiteral("items")});
        const auto l = f.load();
        QCOMPARE(l.status, Status::Corrupt);
        QVERIFY(l.data.isEmpty());
        QVERIFY(!l.error.isEmpty());
        QVERIFY(l.backupPath.contains(QStringLiteral(".corrupt-")));
        QCOMPARE(read(l.backupPath), broken);
        QVERIFY(!QFile::exists(path_));
        QVERIFY(f.save({{QStringLiteral("items"), 0}}));
        QCOMPARE(read(l.backupPath), broken);
    }

    void corruptAppearingBeforeSaveIsRefused() {
        StateFile f(path_, 1, {QStringLiteral("items")});
        QVERIFY(f.save({{QStringLiteral("items"), 1}}));
        write(path_, "garbage");
        QVERIFY(!f.save({{QStringLiteral("items"), 2}}));
        QVERIFY(f.error().contains(QStringLiteral("unreadable")));
        const QStringList aside = siblings(QStringLiteral("progress.json.corrupt-*"));
        QCOMPARE(aside.size(), 1);
        QCOMPARE(read(tmp_.filePath(aside.first())), QByteArray("garbage"));
        QVERIFY(!QFile::exists(path_));
    }

    void badVersionValueIsCorrupt() {
        write(path_, R"({"schema": "two", "items": 1})");
        StateFile f(path_, 1);
        QCOMPARE(f.load().status, Status::Corrupt);
        write(path_, R"([1, 2])");
        QCOMPARE(StateFile(path_, 1).load().status, Status::Corrupt);
    }

    void newerIsReadButNeverWritten() {
        const QByteArray newer = R"({"schema": 3, "items": 9, "shelves": ["a"]})";
        write(path_, newer);
        StateFile f(path_, 2, {QStringLiteral("items")});
        const auto l = f.load();
        QCOMPARE(l.status, Status::Newer);
        QCOMPARE(l.version, 3);
        QCOMPARE(l.data.value(QStringLiteral("items")).toInt(), 9);
        QVERIFY(!f.save({{QStringLiteral("items"), 1}}));
        QVERIFY(f.error().contains(QStringLiteral("newer")));
        QCOMPARE(read(path_), newer);
        QCOMPARE(read(path_ + QStringLiteral(".v3.bak")), newer);
    }

    void unknownKeysOfSameSchemaSurvive() {
        write(path_, R"({"schema": 1, "items": 1, "addedLater": {"x": true}})");
        StateFile f(path_, 1, {QStringLiteral("items")});
        QCOMPARE(f.load().status, Status::Ok);
        QVERIFY(f.save({{QStringLiteral("items"), 2}}));
        const QJsonObject o = json(path_);
        QCOMPARE(o.value(QStringLiteral("items")).toInt(), 2);
        QVERIFY(o.value(QStringLiteral("addedLater")).toObject().value(QStringLiteral("x")).toBool());
    }

    // v2 adds a key to schema 2; v1 sees a newer file and leaves it; v2 again finds everything
    void upgradeDowngradeUpgradeKeepsData() {
        StateFile v1(path_, 1, {QStringLiteral("items")});
        v1.load();
        QVERIFY(v1.save({{QStringLiteral("items"), 4}}));

        StateFile v2(path_, 2, {QStringLiteral("items"), QStringLiteral("ratings")});
        auto l = v2.load();
        QCOMPARE(l.status, Status::Older);
        QJsonObject migrated = l.data;
        migrated.insert(QStringLiteral("ratings"), QJsonObject{{QStringLiteral("a"), 5}});
        QVERIFY(v2.save(migrated));
        QCOMPARE(json(v2.preMigrationPath()).value(QStringLiteral("schema")).toInt(), 1);
        const QByteArray afterUpgrade = read(path_);

        StateFile back(path_, 1, {QStringLiteral("items")});
        QCOMPARE(back.load().status, Status::Newer);
        QVERIFY(!back.save({{QStringLiteral("items"), 0}}));
        QCOMPARE(read(path_), afterUpgrade);

        StateFile again(path_, 2, {QStringLiteral("items"), QStringLiteral("ratings")});
        l = again.load();
        QCOMPARE(l.status, Status::Ok);
        QCOMPARE(l.data.value(QStringLiteral("items")).toInt(), 4);
        QCOMPARE(l.data.value(QStringLiteral("ratings")).toObject().value(QStringLiteral("a")).toInt(), 5);
    }

    void olderLeftoversAreNotCarried() {
        write(path_, R"({"schema": 1, "watched": [1]})");
        StateFile f(path_, 2, {QStringLiteral("items")});
        QCOMPARE(f.load().status, Status::Older);
        QVERIFY(f.save({{QStringLiteral("items"), QJsonArray{1}}}));
        QVERIFY(!json(path_).contains(QStringLiteral("watched")));
        QVERIFY(json(f.preMigrationPath()).contains(QStringLiteral("watched")));
    }

    void noSchemaKeyIsVersionZero() {
        write(path_, R"({"views": []})");
        StateFile f(path_, 1, {QStringLiteral("views")});
        const auto l = f.load();
        QCOMPARE(l.status, Status::Older);
        QCOMPARE(l.version, 0);
        QVERIFY(f.save(l.data));
        QVERIFY(QFile::exists(path_ + QStringLiteral(".pre-v1")));
    }

    void snapshotsPruned() {
        for (int v = 1; v <= 5; ++v) {
            write(path_, QStringLiteral(R"({"schema": %1})").arg(v - 1).toUtf8());
            StateFile f(path_, v);
            QCOMPARE(f.load().status, Status::Older);
            QVERIFY(f.save({}));
        }
        QCOMPARE(siblings(QStringLiteral("progress.json.pre-v*")),
                 (QStringList{QStringLiteral("progress.json.pre-v3"), QStringLiteral("progress.json.pre-v4"),
                              QStringLiteral("progress.json.pre-v5")}));
    }
};

QTEST_GUILESS_MAIN(TestStateFile)
#include "tst_statefile.moc"
