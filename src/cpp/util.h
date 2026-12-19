// HxUtil: small helpers the QML components call (avatar initials, clipboard, byte formatting, desktop settings).
// Exposed to QML as the singleton `HxUtil`; the pure functions are static so tests call them directly.
#pragma once

#include <QColor>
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
public:
    explicit HxUtil(QObject *parent = nullptr) : QObject(parent) {}

    // First letter or digit of a name, upper-cased (one grapheme, so CJK and accented letters stay whole);
    // emoji, symbols, punctuation and spaces are skipped. Empty when the name has none.
    Q_INVOKABLE static QString initialOf(const QString &name);
    // Stable 0..count-1 bucket for a name (avatar fallback colour)
    Q_INVOKABLE static int bucketOf(const QString &name, int count);
    // 1536 -> "1.5 KB"; binary units, one decimal under 100
    Q_INVOKABLE static QString formatBytes(double bytes);
    Q_INVOKABLE static void copyText(const QString &text);

    static QString version();
    static QString tokensVersion();
    // HXUI_REDUCED_MOTION=1|0 wins; else KDE's AnimationDurationFactor=0 in kdeglobals means reduced
    static bool systemReducedMotion();
    // First installed family of the HX-UI mono stack
    static QString monoFamily();
    // First installed family of the HX-UI sans stack (empty when none is installed)
    static QString sansFamily();
};

} // namespace hxui
