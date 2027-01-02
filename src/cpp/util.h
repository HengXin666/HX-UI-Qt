// HxUtil: small helpers the QML components call (avatar initials, clipboard, byte formatting, desktop settings).
// Exposed to QML as the singleton `HxUtil`; the pure functions are static so tests call them directly.
#pragma once

#include <QColor>
#include <QFont>
#include <QList>
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class HxUtil : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(QString tokensVersion READ tokensVersion CONSTANT)
    Q_PROPERTY(bool systemReducedMotion READ systemReducedMotion CONSTANT)
    Q_PROPERTY(QString monoFamily READ monoFamily CONSTANT)
    // family + every installed CJK / script / emoji / symbol fallback (fonts.h); bind to font.families
    Q_PROPERTY(QStringList sansFamilies READ sansFamilies CONSTANT)
    Q_PROPERTY(QStringList monoFamilies READ monoFamilies CONSTANT)
    // Text.RenderType every text item uses (hxui::init() also makes it the window default): see textRenderType()
    Q_PROPERTY(int textRenderType READ textRenderType CONSTANT)
public:
    explicit HxUtil(QObject *parent = nullptr) : QObject(parent) {}

    // First letter or digit of a name, upper-cased (one grapheme, so CJK and accented letters stay whole);
    // emoji, symbols, punctuation and spaces are skipped. Empty when the name has none.
    Q_INVOKABLE static QString initialOf(const QString &name);
    // Stable 0..count-1 bucket for a name (avatar fallback colour)
    Q_INVOKABLE static int bucketOf(const QString &name, int count);
    // 1536 -> "1.5 KB"; binary units, one decimal under 100
    Q_INVOKABLE static QString formatBytes(double bytes);
    // Media time: 65 -> "1:05", 3723 -> "1:02:03"; hours also shown when reference >= 1 h, so "0:04:05" lines
    // up with a "1:20:00" duration. Fractions are floored; negative, NaN and infinite read "0:00"
    Q_INVOKABLE static QString formatDuration(double seconds, double reference = 0);
    // Transfer rate: 1536 -> "1.5 KB/s" (formatBytes + "/s"); negative, NaN and infinite read "0 B/s"
    Q_INVOKABLE static QString formatSpeed(double bytesPerSecond);
    // Time left, two units at most: 42 -> "42 秒", 200 -> "3 分 20 秒", 3900 -> "1 时 05 分", 93600 -> "1 天 2 时";
    // unknown (negative, NaN, infinite) -> "—"
    Q_INVOKABLE static QString formatEta(double seconds);
    // Seconds left at a rate: (total - done) / speed; -1 when the rate is 0 or the total unknown (<= 0)
    Q_INVOKABLE static double etaSeconds(double done, double total, double bytesPerSecond);
    // Kind of a file from its name's extension: video | audio | image | archive | document | code | app | disc |
    // torrent | file (anything else); case-insensitive, "a.tar.gz" is an archive
    Q_INVOKABLE static QString fileKind(const QString &name);
    // Axis ticks 0, s, 2s, ... up to the first multiple of s >= max, s a 1/2/5 x 10^n step chosen so there are
    // at most maxTicks ticks. base > 1 (e.g. 1024 for bytes): s is nice in the largest power of base <= max,
    // so the labels read 200 KB, 1 MB rather than 1.5 MB
    Q_INVOKABLE static QList<qreal> niceTicks(qreal max, int maxTicks = 5, qreal base = 10);
    Q_INVOKABLE static void copyText(const QString &text);
    // Font fallback checks (fonts.h): sample strings, tofu count of a text in the application font, full report
    Q_INVOKABLE static QStringList fontSamples();
    Q_INVOKABLE static int missingGlyphs(const QString &text);
    Q_INVOKABLE static QString fontReport();
    // Cap height of a font in logical px, unrounded (QFontMetricsF::capHeight): Icon centres on half of it. QML's
    // FontMetrics has none, and its tightBoundingRect("H") is rounded out to whole pixels (up to 1.2 px too tall)
    Q_INVOKABLE static qreal capHeight(const QFont &font);
    // Runs the engine's pending asynchronous incubation for up to msecs now (PageHost calls it once a frame while a
    // page loads: the window's own controller gives incubation ~1/3 of a frame, which at 144-240 Hz takes a big page
    // hundreds of ms). No-op without an incubation controller.
    Q_INVOKABLE void incubateFor(int msecs);

    static QString version();
    static QString tokensVersion();
    // HXUI_REDUCED_MOTION=1|0 wins; else KDE's AnimationDurationFactor=0 in kdeglobals means reduced
    static bool systemReducedMotion();
    // First installed family of the HX-UI mono stack
    static QString monoFamily();
    // First installed family of the HX-UI sans stack (empty when none is installed)
    static QString sansFamily();
    static QStringList sansFamilies();
    static QStringList monoFamilies();
    // HXUI_TEXT_RENDER=native|qt|curve wins; else NativeRendering (FreeType glyphs rasterised at the device size,
    // unhinted) on Linux and Windows, where distance-field text smears at 12-14 px under fractional scaling,
    // and QtRendering elsewhere. Values are QML Text.RenderType (0 Qt, 1 Native, 2 Curve).
    static int textRenderType();
};

} // namespace hxui
