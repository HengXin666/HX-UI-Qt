// Font fallback: after hxui::init every sample (flags, CJK, kana, Hangul, Thai, arrows, box symbols) is drawn
// without tofu in both the sans and the mono list, and QML's font.families takes Theme's lists.
// Needs the fonts the HX desktops have (a CJK family, Noto Color Emoji, Noto Sans Thai); skips when absent.
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QtTest>

#include <HxUi/HxUi.h>
#include <fonts.h>

class TstFonts : public QObject {
    Q_OBJECT
private slots:
    void initTestCase() { hxui::init(*qGuiApp); }

    void listsStartWithTheFamilyAndHaveNoDuplicates() {
        const QStringList sans = hxui::fonts::sansFamilies();
        QVERIFY(!sans.isEmpty());
        QCOMPARE(QGuiApplication::font().families(), sans);
        QCOMPARE(QSet<QString>(sans.begin(), sans.end()).size(), sans.size());
        QVERIFY(!hxui::fonts::monoFamilies().isEmpty());
    }

    void samplesHaveNoTofu() {
        const QStringList have = QFontDatabase::families();
        for (const char *need : {"Noto Color Emoji", "Noto Sans CJK SC", "Noto Sans Thai"})
            if (!have.contains(QString::fromLatin1(need)))
                QSKIP(qPrintable(QStringLiteral("font %1 is not installed").arg(QString::fromLatin1(need))));
        QFont mono;
        mono.setFamilies(hxui::fonts::monoFamilies());
        for (const QString &s : hxui::fonts::sampleTexts()) {
            const auto sans = hxui::fonts::coverage(s, QGuiApplication::font());
            QVERIFY2(sans.glyphs > 0 && sans.missing == 0, qPrintable(QStringLiteral("sans: %1 via %2").arg(s, sans.usedFamilies.join('+'))));
            const auto m = hxui::fonts::coverage(s, mono);
            QVERIFY2(m.missing == 0, qPrintable(QStringLiteral("mono: %1 via %2").arg(s, m.usedFamilies.join('+'))));
        }
        // flags come from the colour emoji font, not from a fallback that draws two letters
        QVERIFY(hxui::fonts::coverage(QStringLiteral("🇯🇵"), QGuiApplication::font()).usedFamilies.contains(QStringLiteral("Noto Color Emoji")));
    }

    void tofuIsCounted() {
        // U+10FFFD is a private-use code point no font maps
        QVERIFY(hxui::fonts::coverage(QString::fromUcs4(U"\U0010FFFD"), QGuiApplication::font()).missing > 0);
    }

    void ownFamilyStillFallsBack() {
        // QML Text can only set font.family (one name); the per-script application fallbacks must still apply
        if (!QFontDatabase::families().contains(QStringLiteral("DejaVu Sans Mono")) || !QFontDatabase::families().contains(QStringLiteral("Noto Color Emoji")))
            QSKIP("DejaVu Sans Mono / Noto Color Emoji not installed");
        const QFont single(QStringLiteral("DejaVu Sans Mono"));
        for (const QString &s : hxui::fonts::sampleTexts()) {
            const auto c = hxui::fonts::coverage(s, single);
            QVERIFY2(c.missing == 0, qPrintable(QStringLiteral("%1 via %2").arg(s, c.usedFamilies.join('+'))));
        }
        QVERIFY(QFontDatabase::applicationFallbackFontFamilies(QChar::Script_Han).size() > 0);
    }

    void qmlFontFamilyBindsTheMonoName() {
        QQmlEngine engine;
        QQmlComponent c(&engine);
        c.setData("import QtQuick\nimport HxUi\nText { text: '日本 🇯🇵'; font.family: Theme.fontMono }", QUrl());
        std::unique_ptr<QObject> o(c.create());
        QVERIFY2(o, qPrintable(c.errorString()));
        QCOMPARE(o->property("font").value<QFont>().family(), hxui::fonts::monoFamilies().value(0));
    }
};

QTEST_MAIN(TstFonts)
#include "tst_fonts.moc"
