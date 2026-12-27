#include "notice_ledger.h"

#include "notice_handoff.h"

namespace hxui {

namespace {
const QString kKey = QStringLiteral("key");
const QString kKeyboard = QStringLiteral("keyboard");
const QString kTimeout = QStringLiteral("timeoutMs");
const QString kHandoff = QStringLiteral("handoff");
} // namespace

NoticeLedger::NoticeLedger(QObject *parent) : QAbstractListModel(parent) {}

NoticeLedger::~NoticeLedger() {
    for (const auto &c : std::as_const(handoffConns_))
        disconnect(c);
}

int NoticeLedger::rowCount(const QModelIndex &parent) const { return parent.isValid() ? 0 : int(rows_.size()); }

QVariant NoticeLedger::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() >= int(rows_.size()))
        return {};
    const Row &r = rows_.at(size_t(index.row()));
    switch (role) {
    case KeyRole: return r.key;
    case TitleRole: return r.notice.value(QStringLiteral("title")).toString();
    case TextRole: return r.notice.value(QStringLiteral("text")).toString();
    case IconRole: return r.notice.value(QStringLiteral("icon"), QStringLiteral("bell")).toString();
    case ToneRole: return r.notice.value(QStringLiteral("tone"), QStringLiteral("info")).toString();
    case ActionsRole: return r.notice.value(QStringLiteral("actions")).toList();
    case TimeoutRole: return r.notice.value(kTimeout).toInt();
    case KeyboardRole: return r.notice.value(kKeyboard).toBool();
    case DataRole: return r.notice.value(QStringLiteral("data"));
    case StateRole: return stateName(r.state);
    case ShownRole: return r.state == State::Shown;
    default: return {};
    }
}

QHash<int, QByteArray> NoticeLedger::roleNames() const {
    return {{KeyRole, "key"},         {TitleRole, "title"},     {TextRole, "text"},       {IconRole, "icon"},
            {ToneRole, "tone"},       {ActionsRole, "actions"}, {TimeoutRole, "timeoutMs"}, {KeyboardRole, "keyboard"},
            {DataRole, "payload"},    {StateRole, "state"},     {ShownRole, "shown"}};
}

QString NoticeLedger::stateName(State s) {
    switch (s) {
    case State::Offered: return QStringLiteral("offered");
    case State::Deferred: return QStringLiteral("deferred");
    case State::Hidden: return QStringLiteral("hidden");
    case State::Shown: break;
    }
    return QStringLiteral("shown");
}

void NoticeLedger::setHandoff(NoticeHandoff *handoff) {
    if (handoff_ == handoff)
        return;
    for (const auto &c : std::as_const(handoffConns_))
        disconnect(c);
    handoffConns_.clear();
    handoff_ = handoff;
    if (!handoff) {
        onAvailableChanged();
        return;
    }
    handoffConns_ << connect(handoff, &NoticeHandoff::availableChanged, this, &NoticeLedger::onAvailableChanged)
                  << connect(handoff, &NoticeHandoff::accepted, this, &NoticeLedger::onAccepted)
                  << connect(handoff, &NoticeHandoff::declined, this, &NoticeLedger::onDeclined)
                  << connect(handoff, &NoticeHandoff::revealRequested, this, &NoticeLedger::reveal)
                  << connect(handoff, &NoticeHandoff::resolved, this,
                             [this](const QString &key, const QString &action) {
                                 resolve(key, action, QStringLiteral("handoff"));
                             })
                  << connect(handoff, &QObject::destroyed, this, [this] { onAvailableChanged(); });
}

int NoticeLedger::rowOf(const QString &key) const {
    for (size_t i = 0; i < rows_.size(); ++i)
        if (rows_[i].key == key)
            return int(i);
    return -1;
}

QString NoticeLedger::post(const QVariantMap &notice) {
    QString key = notice.value(kKey).toString();
    if (key.isEmpty()) {
        do
            key = QStringLiteral("n%1").arg(nextKey_++);
        while (rowOf(key) >= 0);
    }
    if (rowOf(key) >= 0) {
        update(key, notice);
        return key;
    }
    Row r;
    r.key = key;
    r.notice = notice;
    r.notice.insert(kKey, key);
    r.timer = std::make_unique<QTimer>();
    r.timer->setSingleShot(true);
    connect(r.timer.get(), &QTimer::timeout, this, [this, key] { onTimer(key); });
    const bool offer = handoff_ && handoff_->available() && notice.value(kHandoff, true).toBool() &&
                       !notice.value(kKeyboard).toBool();
    r.state = offer ? State::Offered : State::Shown;
    r.offered = offer;
    const int row = int(rows_.size());
    beginInsertRows({}, row, row);
    rows_.push_back(std::move(r));
    endInsertRows();
    if (offer) {
        rows_.back().timer->start(qMax(0, handoffTimeout_));
        handoff_->offer(key, rows_.back().notice); // may accept right here
    } else {
        armExpiry(row);
    }
    emit stateChanged(key, state(key));
    emit countsChanged();
    return key;
}

bool NoticeLedger::update(const QString &key, const QVariantMap &changes) {
    const int row = rowOf(key);
    if (row < 0)
        return false;
    Row &r = rows_[size_t(row)];
    const bool hadKeyboard = r.notice.value(kKeyboard).toBool();
    for (auto it = changes.cbegin(); it != changes.cend(); ++it)
        if (it.key() != kKey)
            r.notice.insert(it.key(), it.value());
    if (r.offered && handoff_)
        handoff_->offer(key, r.notice); // the other surface sees the new content
    emit dataChanged(index(row), index(row));
    // now needs text input: only the floating card can take it, even if the other surface has it (or it was closed)
    if (!hadKeyboard && r.notice.value(kKeyboard).toBool())
        setState(row, State::Shown);
    emit countsChanged();
    return true;
}

void NoticeLedger::setState(int row, State s) {
    Row &r = rows_[size_t(row)];
    if (r.state == s)
        return;
    r.state = s;
    r.timer->stop();
    if (s == State::Shown)
        armExpiry(row);
    emit dataChanged(index(row), index(row), {StateRole, ShownRole});
    emit stateChanged(r.key, s);
    emit countsChanged();
}

void NoticeLedger::armExpiry(int row) {
    Row &r = rows_[size_t(row)];
    const int ms = r.notice.value(kTimeout).toInt();
    if (ms > 0 && !r.held && r.state == State::Shown)
        r.timer->start(ms);
}

void NoticeLedger::onTimer(const QString &key) {
    const int row = rowOf(key);
    if (row < 0)
        return;
    if (rows_[size_t(row)].state == State::Offered) {
        setState(row, State::Shown); // the other surface did not answer in time
        return;
    }
    if (rows_[size_t(row)].state == State::Shown) {
        emit expired(key);
        withdraw(key);
    }
}

void NoticeLedger::hold(const QString &key, bool on) {
    const int row = rowOf(key);
    if (row < 0 || rows_[size_t(row)].held == on)
        return;
    rows_[size_t(row)].held = on;
    if (rows_[size_t(row)].state != State::Shown)
        return;
    if (on)
        rows_[size_t(row)].timer->stop();
    else
        armExpiry(row);
}

bool NoticeLedger::resolve(const QString &key, const QString &action, const QString &source) {
    const int row = rowOf(key);
    if (row < 0)
        return false; // answered already, from this surface or the other: exactly once
    removeRow(row);
    emit resolved(key, action, source);
    emit removed(key);
    return true;
}

bool NoticeLedger::withdraw(const QString &key) {
    const int row = rowOf(key);
    if (row < 0)
        return false;
    removeRow(row);
    emit removed(key);
    return true;
}

void NoticeLedger::removeRow(int row) {
    const QString key = rows_[size_t(row)].key;
    const bool offered = rows_[size_t(row)].offered;
    beginRemoveRows({}, row, row);
    rows_.erase(rows_.begin() + row);
    endRemoveRows();
    if (offered && handoff_)
        handoff_->withdraw(key);
    emit countsChanged();
}

bool NoticeLedger::reveal(const QString &key) {
    const int row = rowOf(key);
    if (row < 0)
        return false;
    setState(row, State::Shown);
    return true;
}

bool NoticeLedger::hide(const QString &key) {
    const int row = rowOf(key);
    if (row < 0)
        return false;
    setState(row, State::Hidden);
    return true;
}

void NoticeLedger::onAccepted(const QString &key) {
    const int row = rowOf(key);
    // a late answer (the card already showed after the timeout) leaves the card where it is: nothing moves away
    // from under the pointer
    if (row >= 0 && rows_[size_t(row)].state == State::Offered)
        setState(row, State::Deferred);
}

void NoticeLedger::onDeclined(const QString &key) {
    const int row = rowOf(key);
    if (row >= 0 && (rows_[size_t(row)].state == State::Offered || rows_[size_t(row)].state == State::Deferred))
        setState(row, State::Shown);
}

void NoticeLedger::onAvailableChanged() {
    if (handoff_ && handoff_->available())
        return; // notices already showing stay where they are
    for (Row &r : rows_)
        r.offered = false;
    for (const QString &key : keys()) { // a slot may remove rows while this runs
        const int row = rowOf(key);
        if (row >= 0 && (rows_[size_t(row)].state == State::Offered || rows_[size_t(row)].state == State::Deferred))
            setState(row, State::Shown);
    }
}

NoticeLedger::State NoticeLedger::state(const QString &key) const {
    const int row = rowOf(key);
    return row < 0 ? State::Hidden : rows_.at(size_t(row)).state;
}

QVariantMap NoticeLedger::notice(const QString &key) const {
    const int row = rowOf(key);
    return row < 0 ? QVariantMap() : rows_.at(size_t(row)).notice;
}

QStringList NoticeLedger::keys() const {
    QStringList out;
    for (const Row &r : rows_)
        out << r.key;
    return out;
}

int NoticeLedger::shownCount() const {
    int n = 0;
    for (const Row &r : rows_)
        n += r.state == State::Shown ? 1 : 0;
    return n;
}

bool NoticeLedger::wantsKeyboard() const {
    for (const Row &r : rows_)
        if (r.state == State::Shown && r.notice.value(kKeyboard).toBool())
            return true;
    return false;
}

void ScriptedHandoff::setAvailable(bool on) {
    if (available_ == on)
        return;
    available_ = on;
    if (!on && !offered_.isEmpty()) {
        offered_.clear();
        emit offeredChanged();
    }
    emit availableChanged();
}

void ScriptedHandoff::offer(const QString &key, const QVariantMap &) {
    if (!offered_.contains(key)) {
        offered_ << key;
        emit offeredChanged();
    }
    if (!autoAccept_)
        return;
    if (acceptDelay_ <= 0)
        emit accepted(key);
    else
        QTimer::singleShot(acceptDelay_, this, [this, key] { emit accepted(key); });
}

void ScriptedHandoff::withdraw(const QString &key) {
    if (offered_.removeAll(key))
        emit offeredChanged();
}

} // namespace hxui
