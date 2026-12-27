// NoticeHost: desktop notification cards outside any app window (approval prompts, alerts). Owns the notices
// (`model`, a NoticeLedger), an optional NoticeHandoff to another surface (a dynamic island) and the placement of
// one stack window (`window`, usually a NoticeWindow) in a corner of the screen the user works on.
//
//   NoticeHost { id: host; corner: "top-right"; handoff: myIsland }   // see NoticeWindow.qml for the window
//   host.post({ title: "需要授权", text: "pacman -Syu", tone: "warning",
//               actions: [{ id: "deny", label: "拒绝", style: "danger" }, { id: "allow", label: "允许", style: "primary" }] })
//   onResolved: (key, action, source) => ...   // exactly once per notice, from the card or the handoff
//
// Screen: chosen each time the stack appears (it does not jump between screens while up): the active window's
// screen, else the cursor's, else primary (screenPolicy: active | cursor | primary). On Wayland with LayerShellQt the
// compositor picks the active output itself (clients cannot see the cursor or other apps' windows) and keeps the
// surface off the panels' exclusive zones; elsewhere the window is a frameless tool window positioned inside
// QScreen::availableGeometry. Re-placed on screen add / remove, geometry, available area and scale changes; a stack
// whose screen goes away moves to a fresh choice. The window never takes focus unless a shown notice needs the
// keyboard (password entry).
#pragma once

#include "notice_handoff.h"
#include "notice_ledger.h"
#include "notice_placement.h"

#include <QObject>
#include <QPointer>
#include <QVariantList>
#include <QWindow>
#include <QtQml/qqmlregistration.h>

class QScreen;

namespace hxui {

class NoticeHost : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(hxui::NoticeLedger *model READ model CONSTANT)
    Q_PROPERTY(hxui::NoticeHandoff *handoff READ handoff WRITE setHandoff NOTIFY handoffChanged)
    Q_PROPERTY(int handoffTimeout READ handoffTimeout WRITE setHandoffTimeout NOTIFY settingsChanged)
    Q_PROPERTY(QWindow *window READ window WRITE setWindow NOTIFY windowChanged)
    Q_PROPERTY(QString corner READ corner WRITE setCorner NOTIFY settingsChanged)
    Q_PROPERTY(QString screenPolicy READ screenPolicy WRITE setScreenPolicy NOTIFY settingsChanged)
    Q_PROPERTY(int margin READ margin WRITE setMargin NOTIFY settingsChanged)
    Q_PROPERTY(QString layerScope MEMBER layerScope_ NOTIFY settingsChanged)
    Q_PROPERTY(bool windowWanted READ windowWanted NOTIFY windowWantedChanged)
    Q_PROPERTY(int shownCount READ shownCount NOTIFY countsChanged)
    Q_PROPERTY(bool wantsKeyboard READ wantsKeyboard NOTIFY countsChanged)
    Q_PROPERTY(int maxHeight READ maxHeight NOTIFY placementChanged)
    Q_PROPERTY(QString screenName READ screenName NOTIFY placementChanged)
    Q_PROPERTY(bool layerShell READ layerShell NOTIFY windowChanged)
public:
    explicit NoticeHost(QObject *parent = nullptr);
    ~NoticeHost() override;

    NoticeLedger *model() { return &ledger_; }
    NoticeHandoff *handoff() const { return ledger_.handoff(); }
    void setHandoff(NoticeHandoff *h);
    int handoffTimeout() const { return ledger_.handoffTimeout(); }
    void setHandoffTimeout(int ms);
    QWindow *window() const { return window_; }
    // call before the window is first shown: it is set up as a layer-shell surface or a frameless tool window
    void setWindow(QWindow *w);
    QString corner() const { return notice::cornerToString(params_.corner); }
    void setCorner(const QString &c);
    QString screenPolicy() const;
    void setScreenPolicy(const QString &p);
    int margin() const { return params_.margin; }
    void setMargin(int m);
    bool windowWanted() const { return wanted_; }
    int shownCount() const { return ledger_.shownCount(); }
    bool wantsKeyboard() const { return ledger_.wantsKeyboard(); }
    int maxHeight() const { return maxHeight_; }
    QString screenName() const { return screenName_; }
    bool layerShell() const { return layerShell_; }

    Q_INVOKABLE QString post(const QVariantMap &notice) { return ledger_.post(notice); }
    Q_INVOKABLE bool update(const QString &key, const QVariantMap &changes) { return ledger_.update(key, changes); }
    Q_INVOKABLE bool resolve(const QString &key, const QString &action) { return ledger_.resolve(key, action); }
    Q_INVOKABLE bool withdraw(const QString &key) { return ledger_.withdraw(key); }
    Q_INVOKABLE bool reveal(const QString &key) { return ledger_.reveal(key); }
    Q_INVOKABLE bool hide(const QString &key) { return ledger_.hide(key); }
    Q_INVOKABLE void hold(const QString &key, bool on) { ledger_.hold(key, on); }
    Q_INVOKABLE QString stateOf(const QString &key) const;

    // The placement math for a described desktop (gallery diagrams, consumers' tests). screens:
    // [{ name, x, y, width, height, availableX, availableY, availableWidth, availableHeight, dpr, primary }],
    // hints: { activeScreen, cursorX, cursorY }, sizes: [{ width, height }], options: { corner, policy, margin,
    // spacing, newestAtCorner }. Returns { screen, window: rect, cards: [rect], maxHeight, overflow }.
    Q_INVOKABLE static QVariantMap preview(const QVariantList &screens, const QVariantMap &hints,
                                           const QVariantList &sizes, const QVariantMap &options);

    static bool layerShellBuiltIn(); // HX-UI-Qt was built with LayerShellQt
    static notice::ScreenDesc describe(const QScreen *s);
    static QList<notice::ScreenDesc> describeAll();

signals:
    void handoffChanged();
    void windowChanged();
    void settingsChanged();
    void windowWantedChanged();
    void countsChanged();
    void placementChanged();
    void resolved(const QString &key, const QString &action, const QString &source);
    void expired(const QString &key);
    void stateChanged(const QString &key, const QString &state);

private:
    void onCounts();
    void watchScreen(QScreen *s);
    void onScreenRemoved(QScreen *s);
    void chooseScreen();
    void place();
    void applyKeyboard();
    void setupShell();

    NoticeLedger ledger_;
    QPointer<QWindow> window_;
    notice::Params params_;
    notice::ScreenPolicy policy_ = notice::ScreenPolicy::Active;
    QString layerScope_ = QStringLiteral("hxui-notices");
    QString screenName_;
    bool wanted_ = false;
    bool keyboard_ = false;
    bool layerShell_ = false;
    bool compositorPicksScreen_ = false;
    int maxHeight_ = 0;
};

} // namespace hxui
