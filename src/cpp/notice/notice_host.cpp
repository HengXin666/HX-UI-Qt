#include "notice_host.h"

#include <QCursor>
#include <QGuiApplication>
#include <QScreen>

namespace hxui {

namespace {
bool onWayland() { return QGuiApplication::platformName().startsWith(QLatin1String("wayland")); }

QRect rectOf(const QVariantMap &m, const char *x, const char *y, const char *w, const char *h) {
    return QRect(m.value(QLatin1String(x)).toInt(), m.value(QLatin1String(y)).toInt(),
                 m.value(QLatin1String(w)).toInt(), m.value(QLatin1String(h)).toInt());
}

QVariantMap rectMap(const QRect &r) {
    return {{QStringLiteral("x"), r.x()}, {QStringLiteral("y"), r.y()}, {QStringLiteral("width"), r.width()},
            {QStringLiteral("height"), r.height()}};
}
} // namespace

NoticeHost::NoticeHost(QObject *parent) : QObject(parent) {
    connect(&ledger_, &NoticeLedger::countsChanged, this, &NoticeHost::onCounts);
    connect(&ledger_, &NoticeLedger::resolved, this, &NoticeHost::resolved);
    connect(&ledger_, &NoticeLedger::expired, this, &NoticeHost::expired);
    connect(&ledger_, &NoticeLedger::stateChanged, this,
            [this](const QString &key, NoticeLedger::State s) { emit stateChanged(key, NoticeLedger::stateName(s)); });
    if (auto *app = qobject_cast<QGuiApplication *>(QCoreApplication::instance())) {
        connect(app, &QGuiApplication::screenAdded, this, [this](QScreen *s) {
            watchScreen(s);
            place(); // an X11 desktop can shift every screen's origin when one is added
        });
        connect(app, &QGuiApplication::screenRemoved, this, &NoticeHost::onScreenRemoved);
        connect(app, &QGuiApplication::primaryScreenChanged, this, [this] { place(); });
        for (QScreen *s : QGuiApplication::screens())
            watchScreen(s);
    }
}

NoticeHost::~NoticeHost() = default;

void NoticeHost::setHandoff(NoticeHandoff *h) {
    if (ledger_.handoff() == h)
        return;
    ledger_.setHandoff(h);
    emit handoffChanged();
}

void NoticeHost::setHandoffTimeout(int ms) {
    ledger_.setHandoffTimeout(ms);
    emit settingsChanged();
}

void NoticeHost::setCorner(const QString &c) {
    params_.corner = notice::cornerFromString(c);
    setupShell();
    place();
    emit settingsChanged();
}

QString NoticeHost::screenPolicy() const {
    switch (policy_) {
    case notice::ScreenPolicy::Cursor: return QStringLiteral("cursor");
    case notice::ScreenPolicy::Primary: return QStringLiteral("primary");
    case notice::ScreenPolicy::Active: break;
    }
    return QStringLiteral("active");
}

void NoticeHost::setScreenPolicy(const QString &p) {
    policy_ = notice::policyFromString(p);
    setupShell();
    emit settingsChanged();
}

void NoticeHost::setMargin(int m) {
    params_.margin = qMax(0, m);
    setupShell();
    place();
    emit settingsChanged();
}

QString NoticeHost::stateOf(const QString &key) const {
    return ledger_.contains(key) ? NoticeLedger::stateName(ledger_.state(key)) : QString();
}

void NoticeHost::setWindow(QWindow *w) {
    if (window_ == w)
        return;
    if (window_)
        disconnect(window_, nullptr, this, nullptr);
    window_ = w;
    if (w) {
        connect(w, &QWindow::widthChanged, this, &NoticeHost::place);
        connect(w, &QWindow::heightChanged, this, &NoticeHost::place);
        connect(w, &QWindow::screenChanged, this, &NoticeHost::place);
        connect(w, &QWindow::visibleChanged, this, [this](bool on) {
            place();
            if (on && keyboard_)
                window_->requestActivate();
        });
        setupShell();
        chooseScreen();
        place();
    }
    emit windowChanged();
}

void NoticeHost::watchScreen(QScreen *s) {
    connect(s, &QScreen::geometryChanged, this, &NoticeHost::place);
    connect(s, &QScreen::availableGeometryChanged, this, &NoticeHost::place);
    connect(s, &QScreen::logicalDotsPerInchChanged, this, &NoticeHost::place);
    connect(s, &QScreen::physicalDotsPerInchChanged, this, &NoticeHost::place);
}

void NoticeHost::onScreenRemoved(QScreen *s) {
    if (!window_ || window_->screen() != s) {
        place();
        return;
    }
    // the stack's screen is gone (a layer surface on it is closed by the compositor): remap on a fresh choice
    const bool up = window_->isVisible();
    if (up)
        window_->hide();
    QScreen *fallback = QGuiApplication::primaryScreen();
    if (fallback == s) {
        const auto all = QGuiApplication::screens();
        fallback = nullptr;
        for (QScreen *o : all)
            if (o != s)
                fallback = o;
    }
    if (fallback)
        window_->setScreen(fallback);
    chooseScreen();
    if (up && wanted_)
        window_->show();
    place();
}

void NoticeHost::onCounts() {
    const bool want = ledger_.shownCount() > 0;
    if (want && !wanted_)
        chooseScreen(); // before the window maps, so its surface is created on the right screen
    const bool keyboard = ledger_.wantsKeyboard();
    const bool keyChanged = keyboard != keyboard_;
    keyboard_ = keyboard;
    if (want != wanted_) {
        wanted_ = want;
        emit windowWantedChanged();
    }
    if (keyChanged)
        applyKeyboard();
    emit countsChanged();
}

void NoticeHost::chooseScreen() {
    if (!window_ || window_->isVisible())
        return; // never jump screens while the stack is up
    if (compositorPicksScreen_)
        return;
    const QList<notice::ScreenDesc> descs = describeAll();
    notice::ScreenHints hints;
    QWindow *focus = QGuiApplication::focusWindow();
    if (focus && focus != window_ && focus->screen())
        hints.activeWindowScreen = focus->screen()->name();
    if (!onWayland()) // Wayland clients only know the cursor over their own surfaces
        hints.cursor = QCursor::pos();
    const int i = notice::chooseScreen(descs, policy_, hints);
    const auto screens = QGuiApplication::screens();
    if (i >= 0 && i < screens.size() && window_->screen() != screens.at(i))
        window_->setScreen(screens.at(i));
}

void NoticeHost::place() {
    if (!window_)
        return;
    QScreen *s = window_->screen() ? window_->screen() : QGuiApplication::primaryScreen();
    if (!s)
        return;
    const QList<notice::ScreenDesc> one{describe(s)};
    const notice::Layout l = notice::layout(one, 0, {window_->size()}, params_);
    if (!layerShell_ && window_->size() != QSize(0, 0))
        window_->setPosition(l.window.topLeft());
    if (l.maxHeight != maxHeight_ || screenName_ != s->name()) {
        maxHeight_ = l.maxHeight;
        screenName_ = s->name();
        emit placementChanged();
    }
}

notice::ScreenDesc NoticeHost::describe(const QScreen *s) {
    notice::ScreenDesc d;
    if (!s)
        return d;
    d.name = s->name();
    d.geometry = s->geometry();
    d.available = s->availableGeometry();
    d.dpr = s->devicePixelRatio();
    d.primary = s == QGuiApplication::primaryScreen();
    return d;
}

QList<notice::ScreenDesc> NoticeHost::describeAll() {
    QList<notice::ScreenDesc> out;
    for (const QScreen *s : QGuiApplication::screens())
        out << describe(s);
    return out;
}

QVariantMap NoticeHost::preview(const QVariantList &screens, const QVariantMap &hints, const QVariantList &sizes,
                                const QVariantMap &options) {
    QList<notice::ScreenDesc> descs;
    for (const QVariant &v : screens) {
        const QVariantMap m = v.toMap();
        notice::ScreenDesc d;
        d.name = m.value(QStringLiteral("name")).toString();
        d.geometry = rectOf(m, "x", "y", "width", "height");
        d.available = m.contains(QStringLiteral("availableWidth"))
                          ? rectOf(m, "availableX", "availableY", "availableWidth", "availableHeight")
                          : d.geometry;
        d.dpr = m.value(QStringLiteral("dpr"), 1.0).toReal();
        d.primary = m.value(QStringLiteral("primary")).toBool();
        descs << d;
    }
    notice::ScreenHints h;
    h.activeWindowScreen = hints.value(QStringLiteral("activeScreen")).toString();
    if (hints.contains(QStringLiteral("cursorX")))
        h.cursor = QPoint(hints.value(QStringLiteral("cursorX")).toInt(), hints.value(QStringLiteral("cursorY")).toInt());
    notice::Params p;
    p.corner = notice::cornerFromString(options.value(QStringLiteral("corner")).toString());
    p.margin = options.value(QStringLiteral("margin"), 12).toInt();
    p.spacing = options.value(QStringLiteral("spacing"), 8).toInt();
    p.newestAtCorner = options.value(QStringLiteral("newestAtCorner")).toBool();
    QList<QSize> zs;
    for (const QVariant &v : sizes) {
        const QVariantMap m = v.toMap();
        zs << QSize(m.value(QStringLiteral("width")).toInt(), m.value(QStringLiteral("height")).toInt());
    }
    const int i = notice::chooseScreen(descs, notice::policyFromString(options.value(QStringLiteral("policy")).toString()), h);
    const notice::Layout l = notice::layout(descs, i, zs, p);
    QVariantList cards;
    for (const QRect &r : l.cards)
        cards << rectMap(r);
    return {{QStringLiteral("screen"), l.screen},
            {QStringLiteral("window"), rectMap(l.window)},
            {QStringLiteral("cards"), cards},
            {QStringLiteral("maxHeight"), l.maxHeight},
            {QStringLiteral("overflow"), l.overflow}};
}

} // namespace hxui
