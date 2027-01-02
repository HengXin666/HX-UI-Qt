// Button API parity with HX-UI (docs/api-parity.md), names only: `variant` words, size "default", the deprecated
// `kind` alias on Button / IconButton / TitleBarButton / HoldButton (maps to the same look, warns once), and the one
// tone vocabulary of Badge / Banner / NoticeCard (old words map and warn once; the new words never warn).
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QRegularExpression>
#include <QTest>

class TestButtonApi : public QObject {
    Q_OBJECT
    QQmlEngine engine_;

    QObject *make(const QByteArray &body) {
        QQmlComponent c(&engine_);
        c.setData("import QtQuick\nimport HxUi\nItem {\n property var themeProbe: Theme\n" + body + "\n}", QUrl());
        QObject *o = c.create();
        if (!o)
            qWarning() << c.errorString();
        return o;
    }
    static QObject *child(QObject *root, const char *name) { return root->findChild<QObject *>(QString::fromLatin1(name)); }
    static QString v(QObject *root, const char *name) { return child(root, name)->property("resolvedVariant").toString(); }
    static QString t(QObject *root, const char *name) { return child(root, name)->property("resolvedTone").toString(); }
    static qreal prop(QObject *root, const char *name, const char *p) { return child(root, name)->property(p).toReal(); }

private slots:
    void newWordsNeverWarn() {
        QTest::failOnWarning(QRegularExpression(QStringLiteral("deprecated")));
        QScopedPointer<QObject> r(make(R"(
            Column {
                Button { objectName: "def"; variant: "default"; text: "a" }
                Button { objectName: "plain"; text: "a" }
                Button { objectName: "md"; size: "md"; text: "a" }
                Button { objectName: "sizeDefault"; size: "default"; text: "a" }
                IconButton { objectName: "ib"; variant: "destructive-ghost"; iconName: "x" }
                TitleBarButton { objectName: "tb"; variant: "secondary"; iconName: "pin" }
                HoldButton { objectName: "hb"; variant: "destructive"; text: "a" }
                Badge { objectName: "badge"; tone: "destructive"; text: "a" }
                Badge { objectName: "badgeDefault"; text: "a" }
                Banner { objectName: "banner"; tone: "destructive"; title: "a" }
                NoticeCard { objectName: "notice"; tone: "destructive"; title: "a" }
            })"));
        QVERIFY(r);
        QCOMPARE(v(r.get(), "def"), QStringLiteral("default"));
        QCOMPARE(v(r.get(), "plain"), QStringLiteral("secondary")); // Qt keeps secondary as its default
        QObject *theme = r->property("themeProbe").value<QObject *>();
        const int md = theme->property("controlHeight").toInt();
        QCOMPARE(prop(r.get(), "md", "implicitHeight"), qreal(md));
        QCOMPARE(prop(r.get(), "sizeDefault", "implicitHeight"), qreal(md)); // "default" is the old "md"
        QCOMPARE(prop(r.get(), "sizeDefault", "implicitWidth"), prop(r.get(), "md", "implicitWidth"));
        QCOMPARE(v(r.get(), "ib"), QStringLiteral("destructive-ghost"));
        QCOMPARE(v(r.get(), "tb"), QStringLiteral("secondary"));
        QCOMPARE(v(r.get(), "hb"), QStringLiteral("destructive"));
        QCOMPARE(t(r.get(), "badge"), QStringLiteral("destructive"));
        QCOMPARE(t(r.get(), "badgeDefault"), QStringLiteral("muted"));
        QCOMPARE(t(r.get(), "banner"), QStringLiteral("destructive"));
        QCOMPARE(t(r.get(), "notice"), QStringLiteral("destructive"));
    }

    void oldWordsMapAndWarnOnce() {
        const char *warnings[] = {
            R"(Button: kind "primary" is deprecated since 0.31, use variant: "default")",
            R"(Button: kind "danger" is deprecated since 0.31, use variant: "destructive-secondary")",
            R"(IconButton: kind "filled" is deprecated since 0.31, use variant: "default")",
            R"(IconButton: kind "danger" is deprecated since 0.31, use variant: "destructive-ghost")",
            R"(TitleBarButton: kind "filled" is deprecated since 0.31, use variant: "secondary")",
            R"(HoldButton: kind "danger" is deprecated since 0.31, use variant: "destructive")",
            R"(Badge: tone "neutral" is deprecated since 0.31, use tone: "muted")",
            R"(Badge: tone "danger" is deprecated since 0.31, use tone: "destructive")",
            R"(Banner: tone "error" is deprecated since 0.31, use tone: "destructive")",
            R"(NoticeCard: tone "danger" is deprecated since 0.31, use tone: "destructive")",
        };
        for (const char *w : warnings)
            QTest::ignoreMessage(QtWarningMsg, QRegularExpression(QRegularExpression::escape(QString::fromUtf8(w)) + "$"));
        QScopedPointer<QObject> r(make(R"(
            Column {
                Button { objectName: "primary"; kind: "primary"; text: "a" }
                Button { objectName: "danger"; kind: "danger"; text: "a" }
                IconButton { objectName: "filled"; kind: "filled"; iconName: "play" }
                IconButton { objectName: "close"; kind: "danger"; iconName: "x" }
                TitleBarButton { objectName: "tb"; kind: "filled"; iconName: "pin" }
                HoldButton { objectName: "hb"; kind: "danger"; text: "a" }
                Badge { objectName: "neutral"; tone: "neutral"; text: "a" }
                Badge { objectName: "bad"; tone: "danger"; text: "a" }
                Banner { objectName: "banner"; tone: "error"; title: "a" }
                NoticeCard { objectName: "notice"; tone: "danger"; title: "a" }
            })"));
        QVERIFY(r);
        QCOMPARE(v(r.get(), "primary"), QStringLiteral("default"));
        QCOMPARE(v(r.get(), "danger"), QStringLiteral("destructive-secondary"));
        QCOMPARE(v(r.get(), "filled"), QStringLiteral("default"));
        QVERIFY(child(r.get(), "filled")->property("filled").toBool());
        QCOMPARE(v(r.get(), "close"), QStringLiteral("destructive-ghost"));
        QCOMPARE(v(r.get(), "tb"), QStringLiteral("secondary"));
        QCOMPARE(v(r.get(), "hb"), QStringLiteral("destructive"));
        QCOMPARE(t(r.get(), "neutral"), QStringLiteral("muted"));
        QCOMPARE(t(r.get(), "bad"), QStringLiteral("destructive"));
        QCOMPARE(t(r.get(), "banner"), QStringLiteral("destructive"));
        QCOMPARE(t(r.get(), "notice"), QStringLiteral("destructive"));
        // the alias keeps the old look: same fill and ink as the new word
        QScopedPointer<QObject> n(make(R"(Button { objectName: "n"; variant: "destructive-secondary"; text: "a" })"));
        QVERIFY(n);
        QObject *oldB = child(r.get(), "danger"), *newB = child(n.get(), "n");
        QVERIFY(newB);
        QCOMPARE(oldB->property("fill"), newB->property("fill"));
        QCOMPARE(oldB->property("ink"), newB->property("ink"));
        // a second change on the same instance does not warn again
        QTest::failOnWarning(QRegularExpression(QStringLiteral("deprecated")));
        child(r.get(), "primary")->setProperty("kind", QStringLiteral("ghost"));
        QCOMPARE(v(r.get(), "primary"), QStringLiteral("ghost"));
    }
};

QTEST_MAIN(TestButtonApi)
#include "tst_buttonapi.moc"
