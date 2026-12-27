// NoticeHandoff: the hook through which a NoticeHost hands a notice to another surface that can show and answer
// it (a dynamic island, a phone, a panel applet). The host offers every notice that allows it; while the other
// surface has it, the floating card stays away. Not tied to any app: subclass it in C++ for a real surface, or use
// ScriptedHandoff from QML for demos and tests.
//
// Protocol (all keys are the host's notice keys):
//   host  -> offer(key, notice)   only while available(); answer with accepted(key) once the other surface really
//                                 shows it, or declined(key). No answer within the host's handoffTimeout (300 ms)
//                                 counts as declined and the floating card shows.
//   host  -> withdraw(key)        the notice was answered, expired or withdrawn: drop it from the other surface.
//   other -> resolved(key, action) the user answered there; the host resolves it once (a second answer from either
//                                 surface is ignored) and withdraws it everywhere.
//   other -> revealRequested(key) "open" on the other surface: show the floating card too (it stays offered there).
//   availableChanged()            when available() turns false every notice it held shows as a floating card.
#pragma once

#include <QObject>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class NoticeHandoff : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("NoticeHandoff is an interface; use ScriptedHandoff or a C++ subclass")
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
public:
    using QObject::QObject;
    virtual bool available() const = 0;
    virtual void offer(const QString &key, const QVariantMap &notice) = 0;
    virtual void withdraw(const QString &key) { Q_UNUSED(key) }

signals:
    void availableChanged();
    void accepted(const QString &key);
    void declined(const QString &key);
    void resolved(const QString &key, const QString &action);
    void revealRequested(const QString &key);
};

// A handoff driven from QML (gallery, tests): `available` is writable, `autoAccept` answers every offer after
// `acceptDelay` ms; accept() / decline() / answer() / open() play the other surface by hand.
class ScriptedHandoff : public NoticeHandoff {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool available READ available WRITE setAvailable NOTIFY availableChanged)
    Q_PROPERTY(bool autoAccept MEMBER autoAccept_ NOTIFY settingsChanged)
    Q_PROPERTY(int acceptDelay MEMBER acceptDelay_ NOTIFY settingsChanged)
    Q_PROPERTY(QStringList offered READ offered NOTIFY offeredChanged)
public:
    using NoticeHandoff::NoticeHandoff;
    bool available() const override { return available_; }
    void setAvailable(bool on);
    void offer(const QString &key, const QVariantMap &notice) override;
    void withdraw(const QString &key) override;
    QStringList offered() const { return offered_; }

    Q_INVOKABLE void accept(const QString &key) { emit accepted(key); }
    Q_INVOKABLE void decline(const QString &key) { emit declined(key); }
    Q_INVOKABLE void answer(const QString &key, const QString &action) { emit resolved(key, action); }
    Q_INVOKABLE void open(const QString &key) { emit revealRequested(key); }

signals:
    void settingsChanged();
    void offeredChanged();

private:
    bool available_ = false;
    bool autoAccept_ = true;
    int acceptDelay_ = 0;
    QStringList offered_;
};

} // namespace hxui
