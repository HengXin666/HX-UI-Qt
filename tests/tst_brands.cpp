// HxBrands: keyword matching of proxy group / rule names, table lookups, fallback glyph
#include "brands.h"

#include <QTest>

using hxui::HxBrands;

class TestBrands : public QObject {
    Q_OBJECT
private slots:
    void table() {
        const QStringList slugs = HxBrands::slugs();
        QVERIFY(slugs.size() >= 60);
        for (const QString &s : slugs) {
            QVERIFY2(HxBrands::path(s).startsWith(QLatin1Char('M')) || HxBrands::path(s).startsWith(QLatin1Char('m')),
                     qPrintable(s));
            QVERIFY2(HxBrands::color(s).isValid(), qPrintable(s));
            QVERIFY2(!HxBrands::title(s).isEmpty(), qPrintable(s));
        }
        QVERIFY(HxBrands::evenOdd(QStringLiteral("openai")));
        QVERIFY(!HxBrands::evenOdd(QStringLiteral("netflix")));
        QCOMPARE(HxBrands::layers(QStringLiteral("netflix")).size(), 1);
        const QVariantList doubao = HxBrands::layers(QStringLiteral("doubao"));
        QCOMPARE(doubao.size(), 3); // one opaque, two at 0.5, kept apart
        QCOMPARE(doubao.last().toMap().value(QStringLiteral("opacity")).toDouble(), 0.5);
        QVERIFY(HxBrands::layers(QStringLiteral("nope")).isEmpty());
        QVERIFY(!HxBrands::has(QStringLiteral("nope")));
        QCOMPARE(HxBrands::path(QStringLiteral("nope")), QString());
    }

    void brandFor_data() {
        QTest::addColumn<QString>("name");
        QTest::addColumn<QString>("slug");
        QTest::newRow("emoji + zh + en") << QStringLiteral("🎥 奈飞 Netflix") << QStringLiteral("netflix");
        QTest::newRow("网飞") << QStringLiteral("网飞") << QStringLiteral("netflix");
        QTest::newRow("油管") << QStringLiteral("📹 油管视频") << QStringLiteral("youtube");
        QTest::newRow("youtube music beats youtube") << QStringLiteral("YouTube Music") << QStringLiteral("youtubemusic");
        QTest::newRow("电报") << QStringLiteral("📲 电报消息") << QStringLiteral("telegram");
        QTest::newRow("推特") << QStringLiteral("🐦 推特") << QStringLiteral("x");
        QTest::newRow("twitter") << QStringLiteral("Twitter") << QStringLiteral("x");
        QTest::newRow("B站") << QStringLiteral("📺 B站") << QStringLiteral("bilibili");
        QTest::newRow("哔哩哔哩") << QStringLiteral("哔哩哔哩港澳台") << QStringLiteral("bilibili");
        QTest::newRow("谷歌") << QStringLiteral("谷歌服务") << QStringLiteral("google");
        QTest::newRow("gemini beats google") << QStringLiteral("Google Gemini") << QStringLiteral("googlegemini");
        QTest::newRow("bard") << QStringLiteral("Bard") << QStringLiteral("googlegemini");
        QTest::newRow("苹果") << QStringLiteral("🍎 苹果服务") << QStringLiteral("apple");
        QTest::newRow("apple music beats apple") << QStringLiteral("🎶 Apple Music") << QStringLiteral("applemusic");
        QTest::newRow("推送") << QStringLiteral("Apple 推送") << QStringLiteral("apple");
        QTest::newRow("游戏") << QStringLiteral("🎮 游戏平台") << QStringLiteral("steam");
        QTest::newRow("chatgpt") << QStringLiteral("🤖 ChatGPT") << QStringLiteral("openai");
        QTest::newRow("gpt word") << QStringLiteral("GPT-4o") << QStringLiteral("openai");
        QTest::newRow("openai") << QStringLiteral("OpenAI") << QStringLiteral("openai");
        QTest::newRow("深度求索") << QStringLiteral("深度求索") << QStringLiteral("deepseek");
        QTest::newRow("通义") << QStringLiteral("通义千问") << QStringLiteral("qwen");
        QTest::newRow("kimi") << QStringLiteral("Kimi") << QStringLiteral("moonshot");
        QTest::newRow("月之暗面") << QStringLiteral("月之暗面") << QStringLiteral("moonshot");
        QTest::newRow("豆包") << QStringLiteral("🫘 豆包") << QStringLiteral("doubao");
        QTest::newRow("xai") << QStringLiteral("xAI") << QStringLiteral("grok");
        QTest::newRow("grok") << QStringLiteral("Grok") << QStringLiteral("grok");
        QTest::newRow("perplexity") << QStringLiteral("Perplexity") << QStringLiteral("perplexity");
        QTest::newRow("firefox app") << QStringLiteral("Firefox firefox") << QStringLiteral("firefox");
        QTest::newRow("chrome app") << QStringLiteral("Google Chrome chrome") << QStringLiteral("googlechrome");
        QTest::newRow("node js") << QStringLiteral("MCP fetch (Node.js)") << QStringLiteral("nodedotjs");
        QTest::newRow("a node is not node js") << QStringLiteral("🇭🇰 HK Node 01") << QString();
        QTest::newRow("copilot") << QStringLiteral("Copilot") << QStringLiteral("copilot");
        QTest::newRow("github copilot") << QStringLiteral("GitHub Copilot") << QStringLiteral("githubcopilot");
        QTest::newRow("微软") << QStringLiteral("微软服务") << QStringLiteral("microsoft");
        QTest::newRow("claude") << QStringLiteral("🧠 Claude") << QStringLiteral("claude");
        QTest::newRow("抖音") << QStringLiteral("抖音") << QStringLiteral("tiktok");
        QTest::newRow("camel case word") << QStringLiteral("TikTok国际版") << QStringLiteral("tiktok");
        QTest::newRow("fullwidth") << QStringLiteral("ＮＥＴＦＬＩＸ") << QStringLiteral("netflix");
        QTest::newRow("explicit slug") << QStringLiteral("github") << QStringLiteral("github");
        QTest::newRow("battle.net") << QStringLiteral("Battle.net") << QStringLiteral("battledotnet");
        QTest::newRow("line whole word") << QStringLiteral("LINE") << QStringLiteral("line");
        QTest::newRow("not online") << QStringLiteral("Online 节点") << QString();
        QTest::newRow("x not in words") << QStringLiteral("Proxy 节点") << QString();
        QTest::newRow("x not next to digit") << QStringLiteral("节点 3x") << QString();
        QTest::newRow("no brand") << QStringLiteral("🇭🇰 香港节点") << QString();
        QTest::newRow("empty") << QString() << QString();
        QTest::newRow("emoji only") << QStringLiteral("🐟") << QString();
    }
    void brandFor() {
        QFETCH(QString, name);
        QFETCH(QString, slug);
        QCOMPARE(HxBrands::brandFor(name), slug);
    }

    void fallbackGlyph() {
        QCOMPARE(HxBrands::fallbackGlyph(QStringLiteral("🇭🇰 香港节点")), QStringLiteral("香"));
        QCOMPARE(HxBrands::fallbackGlyph(QStringLiteral("🚀 proxy")), QStringLiteral("P"));
        QCOMPARE(HxBrands::fallbackGlyph(QStringLiteral(" 🐟")), QStringLiteral("🐟"));
        QCOMPARE(HxBrands::fallbackGlyph(QStringLiteral("🇯🇵")), QStringLiteral("🇯🇵"));
        QCOMPARE(HxBrands::fallbackGlyph(QString()), QString());
    }
};

QTEST_GUILESS_MAIN(TestBrands)
#include "tst_brands.moc"
