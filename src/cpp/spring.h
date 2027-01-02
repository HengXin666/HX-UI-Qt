// SpringValue: a number that follows `target` on a critically damped spring (the fastest approach with no
// overshoot). Changing the target mid-flight keeps the current value and velocity, so a morph that reverses bends
// round instead of jumping. `settleTime` (ms) is how long a move from rest takes to come within 1 % of its target;
// 0 (Theme durations under reduced motion) lands on the target at once. Driven by Qt's animation timer (the
// window's vsync), not by script; it stops at rest, so nothing ticks while idle.
// `dampingRatio` below 1 makes it underdamped: it overshoots and rings, settling (envelope within 1 %) in
// settleTime. `preset` takes one of Theme's spring tokens (Theme.springSnappy / springSmooth / springBouncy /
// springGentle: { settle, ratio }) and sets both; under reduced motion their settle is 0, so it lands at once.
//   SpringValue { id: w; target: open ? 420 : 120; settleTime: Theme.durSlow * 0.8 }
//   Rectangle { width: w.value }
//   SpringValue { id: x; target: cur.x; preset: Theme.springBouncy }   // a sliding indicator that overshoots
#pragma once

#include <QAbstractAnimation>
#include <QObject>
#include <QQmlParserStatus>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>
#include <cmath>

namespace hxui {

namespace spring {
// ωt at which a critically damped move from rest is within 1 % of its target: (1 + x) e^-x = 0.01
inline constexpr double kSettleOmegaT = 6.638352067993813;
// at rest: closer than this to the target and slower than kRestVelocity per second
inline constexpr double kRestOffset = 0.3;
inline constexpr double kRestVelocity = 6.0;

struct State {
    double offset = 0;   // value - target
    double velocity = 0; // per second
};

inline double omegaFor(double settleMs) { return settleMs > 0 ? kSettleOmegaT * 1000.0 / settleMs : 0; }

// the state `t` seconds after `s`: y(t) = (y0 + (v0 + ω y0) t) e^-ωt
inline State advance(State s, double omega, double t) {
    const double c = s.velocity + omega * s.offset;
    const double e = std::exp(-omega * t);
    return {(s.offset + c * t) * e, (s.velocity - omega * c * t) * e};
}

// underdamped (0 < zeta < 1): x(t) = e^-zw t (x0 cos wd t + (v0 + zw x0) / wd sin wd t); zeta >= 1 is critical
inline double omegaFor(double settleMs, double zeta) {
    if (zeta >= 1 || zeta <= 0)
        return omegaFor(settleMs);
    return settleMs > 0 ? 4.605170185988091 * 1000.0 / (zeta * settleMs) : 0; // e^-zwT = 0.01
}
inline State advance(State s, double omega, double zeta, double t) {
    if (zeta >= 1 || zeta <= 0)
        return advance(s, omega, t);
    const double a = zeta * omega, wd = omega * std::sqrt(1 - zeta * zeta);
    const double e = std::exp(-a * t), c = std::cos(wd * t), sn = std::sin(wd * t);
    const double b = (s.velocity + a * s.offset) / wd;
    const double x = e * (s.offset * c + b * sn);
    const double v = e * (-a * (s.offset * c + b * sn) + (-s.offset * wd * sn + b * wd * c));
    return {x, v};
}

inline bool atRest(State s) { return std::abs(s.offset) < kRestOffset && std::abs(s.velocity) < kRestVelocity; }
} // namespace spring

class SpringValue : public QObject, public QQmlParserStatus {
    Q_OBJECT
    QML_ELEMENT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(qreal target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(int settleTime READ settleTime WRITE setSettleTime NOTIFY settleTimeChanged)
    Q_PROPERTY(qreal dampingRatio READ dampingRatio WRITE setDampingRatio NOTIFY settleTimeChanged)
    Q_PROPERTY(QVariantMap preset READ preset WRITE setPreset NOTIFY settleTimeChanged)
    Q_PROPERTY(qreal value READ value NOTIFY valueChanged)
    Q_PROPERTY(qreal velocity READ velocity NOTIFY valueChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
public:
    explicit SpringValue(QObject *parent = nullptr);

    qreal target() const { return target_; }
    void setTarget(qreal t);
    int settleTime() const { return settleTime_; }
    void setSettleTime(int ms);
    qreal dampingRatio() const { return ratio_; }
    void setDampingRatio(qreal r);
    QVariantMap preset() const { return preset_; }
    void setPreset(const QVariantMap &p);
    // jump to `v` at rest (no motion), e.g. to place an indicator before it is shown
    Q_INVOKABLE void snap(qreal v);
    qreal value() const { return value_; }
    qreal velocity() const { return velocity_; }
    bool running() const;

    void classBegin() override {}
    void componentComplete() override { complete_ = true; }

signals:
    void targetChanged();
    void settleTimeChanged();
    void valueChanged();
    void runningChanged();

private:
    class Ticker : public QAbstractAnimation {
    public:
        explicit Ticker(SpringValue *s) : QAbstractAnimation(s), spring_(s) {}
        int duration() const override { return -1; }

    protected:
        void updateCurrentTime(int ms) override { spring_->tick(ms); }

    private:
        SpringValue *spring_;
    };

    void tick(int ms);
    void land();
    void set(qreal value, qreal velocity);

    Ticker ticker_{this};
    qreal target_ = 0;
    qreal value_ = 0;
    qreal velocity_ = 0;
    int settleTime_ = 0;
    qreal ratio_ = 1;
    QVariantMap preset_;
    bool complete_ = false;
    spring::State from_; // the state at segStart_, relative to target_
    int segStart_ = 0;   // ticker time (ms) the current move started from
};

} // namespace hxui
