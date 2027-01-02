#include "spring.h"

namespace hxui {

SpringValue::SpringValue(QObject *parent) : QObject(parent) {
    connect(&ticker_, &QAbstractAnimation::stateChanged, this, &SpringValue::runningChanged);
}

bool SpringValue::running() const { return ticker_.state() == QAbstractAnimation::Running; }

void SpringValue::setTarget(qreal t) {
    if (t == target_)
        return;
    target_ = t;
    if (!complete_ || settleTime_ <= 0) { // the first value, or reduced motion: no move
        land();
    } else { // carry on from where the spring is now, at its current speed, towards the new target
        from_ = {value_ - t, velocity_};
        segStart_ = running() ? ticker_.currentTime() : 0;
        if (!running())
            ticker_.start();
    }
    emit targetChanged();
}

void SpringValue::setSettleTime(int ms) {
    if (ms == settleTime_)
        return;
    settleTime_ = ms;
    if (ms <= 0 && running())
        land();
    else if (running()) { // keep the motion, change only how fast it closes from here
        segStart_ = ticker_.currentTime();
        from_ = {value_ - target_, velocity_};
    }
    emit settleTimeChanged();
}

void SpringValue::setDampingRatio(qreal r) {
    r = qBound<qreal>(0.05, r, 1.0);
    if (r == ratio_)
        return;
    ratio_ = r;
    if (running()) {
        segStart_ = ticker_.currentTime();
        from_ = {value_ - target_, velocity_};
    }
    emit settleTimeChanged();
}

void SpringValue::setPreset(const QVariantMap &p) {
    preset_ = p;
    if (p.contains(QStringLiteral("ratio")))
        setDampingRatio(p.value(QStringLiteral("ratio")).toReal());
    if (p.contains(QStringLiteral("settle")))
        setSettleTime(p.value(QStringLiteral("settle")).toInt());
    emit settleTimeChanged();
}

void SpringValue::snap(qreal v) {
    target_ = v;
    land();
    emit targetChanged();
}

void SpringValue::tick(int ms) {
    if (settleTime_ <= 0) {
        land();
        return;
    }
    const spring::State s = spring::advance(from_, spring::omegaFor(settleTime_, ratio_), ratio_, (ms - segStart_) / 1000.0);
    if (spring::atRest(s)) {
        land();
        return;
    }
    set(target_ + s.offset, s.velocity);
}

void SpringValue::land() {
    ticker_.stop();
    set(target_, 0);
}

void SpringValue::set(qreal value, qreal velocity) {
    velocity_ = velocity;
    if (value == value_)
        return;
    value_ = value;
    emit valueChanged();
}

} // namespace hxui
