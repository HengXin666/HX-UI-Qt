// NoticeHost's window shell: a layer-shell surface on Wayland when LayerShellQt was found at build time
// (HXUI_LAYER_SHELL), else a frameless tool window. Kept apart so notice_host.cpp builds without LayerShellQt.
#include "notice_host.h"

#include <QGuiApplication>
#include <QLoggingCategory>
#include <QScreen>

#ifdef HXUI_LAYER_SHELL
#include <LayerShellQt/Window>
#endif

Q_LOGGING_CATEGORY(lcNotice, "hxui.notice")

namespace hxui {

namespace {
constexpr Qt::WindowFlags kToolFlags = Qt::Tool | Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint;
}

bool NoticeHost::layerShellBuiltIn() {
#ifdef HXUI_LAYER_SHELL
    return true;
#else
    return false;
#endif
}

void NoticeHost::setupShell() {
    if (!window_)
        return;
#ifdef HXUI_LAYER_SHELL
    if (QGuiApplication::platformName().startsWith(QLatin1String("wayland"))) {
        if (auto *ls = LayerShellQt::Window::get(window_)) {
            using LS = LayerShellQt::Window;
            const bool top = notice::isTop(params_.corner);
            const bool right = notice::isRight(params_.corner);
            ls->setLayer(LS::LayerTop);
            ls->setAnchors(LS::Anchors((top ? LS::AnchorTop : LS::AnchorBottom) |
                                       (right ? LS::AnchorRight : LS::AnchorLeft)));
            // exclusive zone 0: the compositor keeps the surface off the panels' exclusive zones, on any edge
            ls->setExclusiveZone(0);
            QScreen *s = window_->screen() ? window_->screen() : QGuiApplication::primaryScreen();
            ls->setMargins(notice::layerMargins(describe(s), params_.corner, params_.margin, true));
            // keyboard only when clicked (or when a password card asks for it), never grabbed
            ls->setKeyboardInteractivity(LS::KeyboardInteractivityOnDemand);
#ifdef HXUI_LAYER_SHELL_ACTIVATE_ON_SHOW
            ls->setActivateOnShow(false);
#endif
            ls->setCloseOnDismissed(false); // an output going away must not close the window; onScreenRemoved remaps
            ls->setScope(layerScope_);
            // "the screen the user works on" is the compositor's active output: a Wayland client cannot see the
            // cursor or other apps' windows. Primary policy keeps Qt's choice.
            compositorPicksScreen_ = policy_ != notice::ScreenPolicy::Primary;
            ls->setScreenConfiguration(compositorPicksScreen_ ? LS::ScreenFromCompositor : LS::ScreenFromQWindow);
            if (!layerShell_)
                qCInfo(lcNotice) << "notices use layer-shell";
            layerShell_ = true;
            return;
        }
    }
#endif
    if (!layerShell_ && !(window_->flags() & Qt::Tool))
        qCInfo(lcNotice) << "notices use a frameless tool window";
    layerShell_ = false;
    compositorPicksScreen_ = false;
    window_->setFlags(kToolFlags | (keyboard_ ? Qt::WindowFlags() : Qt::WindowDoesNotAcceptFocus));
}

void NoticeHost::applyKeyboard() {
    if (!window_)
        return;
    if (!layerShell_)
        window_->setFlags(kToolFlags | (keyboard_ ? Qt::WindowFlags() : Qt::WindowDoesNotAcceptFocus));
    // a password card: take the keyboard once, so typing goes to it (the one case where focus moves)
    if (keyboard_ && window_->isVisible())
        window_->requestActivate();
}

} // namespace hxui
