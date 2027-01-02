// SwitchBench (hxui-gallery --bench-switch N): measures page switching on the real window. It keeps the window
// rendering every frame (update() after each animate pass), switches page every 900 ms through N rounds of the
// gallery's pages and prints, per switch, the longest GUI-thread frame interval in the 700 ms after the click and
// how many frames took over 20 ms (and when the longest ended); then a summary per round (round 1 creates pages,
// later rounds may hit a cache), the same reading over 7 s with no switch (the machine's noise floor), and quits. With the page area's PageHost (objectName pageHost) it also prints when the new page's motion started.
// --bench-grab DIR also saves the frames of one extra switch (overview -> charts) to DIR as PNGs.
#pragma once

#include <QCoreApplication>
#include <QDir>
#include <QElapsedTimer>
#include <QQuickWindow>
#include <QTimer>
#include <algorithm>
#include <cstdio>

class SwitchBench : public QObject {
public:
    SwitchBench(QQuickWindow *w, int rounds, QString grabDir) : QObject(w), w_(w), rounds_(rounds), grab_(std::move(grabDir)) {
        connect(w_, &QQuickWindow::afterAnimating, this, [this] {
            const qint64 now = clock_.nsecsElapsed();
            if (inWindow_ && last_ > 0) {
                frames_.push_back((now - last_) / 1e6);
                ends_.push_back((now - clickAt_) / 1e6);
            }
            last_ = now;
            if (host_ && shownAt_ < 0 && host_->property("currentKey").toString() == target_)
                shownAt_ = (now - clickAt_) / 1e6;
            // grab the frame before the click, then every frame the page host is moving (grabs are slow, so the
            // frames between them are skipped, not the motion)
            if (grabbing_ && (shots_.empty() || (host_ && host_->property("transitioning").toBool())))
                QTimer::singleShot(0, this, [this] { if (grabbing_) shots_.push_back(w_->grabWindow()); });
            w_->update();
        });
        host_ = w_->findChild<QObject *>(QStringLiteral("pageHost"));
        const int n = w_->property("pages").toList().size();
        for (int r = 0; r < rounds_; ++r)
            for (int i = 1; i <= n; ++i)
                order_.push_back(i % n);
        clock_.start();
        QTimer::singleShot(2000, this, [this] { next(); });
        w_->update();
    }

private:
    void next() {
        if (step_ > 0)
            report();
        if (step_ >= int(order_.size()))
            return idle();
        frames_.clear();
        ends_.clear();
        inWindow_ = true;
        last_ = clock_.nsecsElapsed();
        clickAt_ = last_;
        shownAt_ = host_ ? -1 : 0;
        target_ = w_->property("pages").toList().value(order_[step_]).toMap().value(QStringLiteral("file")).toString();
        w_->setProperty("page", order_[step_]);
        QTimer::singleShot(700, this, [this] { inWindow_ = false; });
        ++step_;
        QTimer::singleShot(900, this, [this] { next(); });
    }
    void report() {
        const auto it = std::max_element(frames_.begin(), frames_.end());
        const double mx = it == frames_.end() ? 0 : *it, at = it == frames_.end() ? 0 : ends_[it - frames_.begin()];
        const int slow = int(std::count_if(frames_.begin(), frames_.end(), [](double f) { return f > 20; }));
        const int pages = int(order_.size()) / rounds_, round = (step_ - 1) / pages;
        std::printf("switch r%d -> %-3d max %6.1f ms at %4.0f ms  >20ms %d  frames %zu  shown after %.0f ms\n", round + 1,
                    order_[step_ - 1], mx, at, slow, frames_.size(), shownAt_);
        shown_.push_back(shownAt_);
        roundMax_.resize(rounds_);
        roundMax_[round].push_back(mx);
        std::fflush(stdout);
    }
    // the noise floor: the same 700 ms windows with no switch, on the page the rounds ended on
    void idle() {
        frames_.clear();
        ends_.clear();
        inWindow_ = true;
        last_ = clickAt_ = clock_.nsecsElapsed();
        QTimer::singleShot(7000, this, [this] {
            inWindow_ = false;
            const double mx = frames_.empty() ? 0 : *std::max_element(frames_.begin(), frames_.end());
            int windows = 0;
            for (int w = 0; w < 10; ++w)
                for (size_t i = 0; i < frames_.size(); ++i)
                    if (ends_[i] >= w * 700 && ends_[i] < (w + 1) * 700 && frames_[i] > 20) { ++windows; break; }
            std::printf("idle (no switch, 10 x 700 ms): worst %.1f ms  frames %zu  windows with a frame >20ms %d/10\n", mx,
                        frames_.size(), windows);
            grab();
        });
    }
    void grab() {
        for (int r = 0; r < rounds_; ++r) {
            auto v = roundMax_[r];
            std::sort(v.begin(), v.end());
            const int over = int(std::count_if(v.begin(), v.end(), [](double f) { return f > 20; }));
            std::printf("round %d: switches %zu  worst %.1f ms  median-of-max %.1f ms  switches with a frame >20ms %d\n",
                        r + 1, v.size(), v.back(), v[v.size() / 2], over);
        }
        if (!shown_.empty()) {
            auto v = shown_;
            std::sort(v.begin(), v.end());
            std::printf("page shown after the click: median %.0f ms  worst %.0f ms (0 = no PageHost)\n", v[v.size() / 2], v.back());
        }
        std::fflush(stdout);
        if (grab_.isEmpty())
            return QCoreApplication::quit();
        const QVariantList pages = w_->property("pages").toList();
        auto index = [&](const char *f) {
            for (int i = 0; i < pages.size(); ++i)
                if (pages[i].toMap().value(QStringLiteral("file")).toString() == QLatin1String(f))
                    return i;
            return 0;
        };
        const int from = index("overview"), to = index("charts");
        w_->setProperty("page", from);
        QTimer::singleShot(1200, this, [this, to] {
            grabbing_ = true;
            QTimer::singleShot(50, this, [this, to] { w_->setProperty("page", to); });
            QTimer::singleShot(2500, this, [this] {
                grabbing_ = false;
                QDir().mkpath(grab_);
                for (int i = 0; i < int(shots_.size()); ++i)
                    shots_[i].save(QStringLiteral("%1/frame-%2.png").arg(grab_).arg(i, 3, 10, QLatin1Char('0')));
                std::printf("grabbed %zu frames to %s\n", shots_.size(), qPrintable(grab_));
                std::fflush(stdout);
                QCoreApplication::quit();
            });
        });
    }

    QQuickWindow *w_;
    int rounds_;
    QString grab_;
    QElapsedTimer clock_;
    qint64 last_ = 0, clickAt_ = 0;
    double shownAt_ = 0;
    QObject *host_ = nullptr;
    QString target_;
    std::vector<double> shown_;
    bool inWindow_ = false, grabbing_ = false;
    int step_ = 0;
    std::vector<int> order_;
    std::vector<double> frames_, ends_;
    std::vector<std::vector<double>> roundMax_;
    std::vector<QImage> shots_;
};
