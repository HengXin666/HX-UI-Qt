// NoticeLedger: the notices of one NoticeHost and their lifecycle, QtCore only (tests drive it directly).
// One row per notice in arrival order. States:
//   offered   handed to the NoticeHandoff, waiting up to handoffTimeout for it to accept; no floating card yet
//   deferred  the other surface shows it; no floating card
//   shown     a floating card
//   hidden    closed by the user without an answer (the app keeps it, e.g. in its tray); reveal() shows it again
// resolve() answers a notice exactly once, from whichever surface, then removes it and withdraws it from the
// handoff. A notice that needs the keyboard (password entry) is never deferred: only the floating card takes text.
#pragma once

#include <QAbstractListModel>
#include <QPointer>
#include <QTimer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <memory>

namespace hxui {

class NoticeHandoff;

class NoticeLedger : public QAbstractListModel {
    Q_OBJECT
    QML_ANONYMOUS
    Q_PROPERTY(int count READ count NOTIFY countsChanged)
    Q_PROPERTY(int shownCount READ shownCount NOTIFY countsChanged)
    Q_PROPERTY(bool wantsKeyboard READ wantsKeyboard NOTIFY countsChanged)
public:
    enum class State { Offered, Deferred, Shown, Hidden };
    Q_ENUM(State)
    enum Role {
        KeyRole = Qt::UserRole + 1, TitleRole, TextRole, IconRole, ToneRole, ActionsRole, TimeoutRole,
        KeyboardRole, DataRole, StateRole, ShownRole
    };

    explicit NoticeLedger(QObject *parent = nullptr);
    ~NoticeLedger() override;
    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setHandoff(NoticeHandoff *handoff);
    NoticeHandoff *handoff() const { return handoff_; }
    void setHandoffTimeout(int ms) { handoffTimeout_ = ms; }
    int handoffTimeout() const { return handoffTimeout_; }

    // notice: key (made up when missing), title, text, icon, tone (info | success | warning | destructive; "danger" still works),
    // actions [{ id, label, style: primary | danger | plain }], timeoutMs (0 = stays until answered),
    // keyboard (needs text input), handoff (false: never offered), data (anything for the app's delegate).
    // Posting an existing key updates it. Returns the key.
    QString post(const QVariantMap &notice);
    bool update(const QString &key, const QVariantMap &changes);
    bool resolve(const QString &key, const QString &action, const QString &source = QStringLiteral("card"));
    bool withdraw(const QString &key); // gone without an answer (ended elsewhere); no resolved()
    bool reveal(const QString &key);
    bool hide(const QString &key);
    void hold(const QString &key, bool on); // pointer over the card: the timeout waits
    bool contains(const QString &key) const { return rowOf(key) >= 0; }
    State state(const QString &key) const;
    QVariantMap notice(const QString &key) const;
    QStringList keys() const;
    int count() const { return int(rows_.size()); }
    int shownCount() const;
    bool wantsKeyboard() const;
    static QString stateName(State s);

signals:
    void countsChanged();
    void stateChanged(const QString &key, hxui::NoticeLedger::State state);
    void resolved(const QString &key, const QString &action, const QString &source);
    void expired(const QString &key);
    void removed(const QString &key);

private:
    struct Row {
        QString key;
        QVariantMap notice;
        State state = State::Shown;
        bool offered = false; // the handoff knows it (withdraw it when it goes)
        bool held = false;
        std::unique_ptr<QTimer> timer; // handoff answer while offered, then the expiry while shown
    };
    int rowOf(const QString &key) const;
    void setState(int row, State s);
    void armExpiry(int row);
    void onTimer(const QString &key);
    void removeRow(int row);
    void onAvailableChanged();
    void onAccepted(const QString &key);
    void onDeclined(const QString &key);

    std::vector<Row> rows_;
    QPointer<NoticeHandoff> handoff_;
    QList<QMetaObject::Connection> handoffConns_;
    int handoffTimeout_ = 300;
    int nextKey_ = 1;
};

} // namespace hxui
