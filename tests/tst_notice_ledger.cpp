// NoticeLedger: handoff states (accepted, declined, no answer in time, late answer, surface gone), notices that need
// the keyboard, hide / reveal, expiry with hold, and once-only resolution from either surface.
#include <notice/notice_handoff.h>
#include <notice/notice_ledger.h>

#include <QSignalSpy>
#include <QTest>

using namespace hxui;
using State = NoticeLedger::State;

namespace {
QVariantMap approval(const QString &key) {
    return {{QStringLiteral("key"), key},
            {QStringLiteral("title"), QStringLiteral("需要授权")},
            {QStringLiteral("actions"), QVariantList{QVariantMap{{QStringLiteral("id"), QStringLiteral("allow")}}}}};
}
} // namespace

class TestNoticeLedger : public QObject {
    Q_OBJECT
private slots:
    void withoutHandoffShowsAtOnce() {
        NoticeLedger l;
        QSignalSpy counts(&l, &NoticeLedger::countsChanged);
        QCOMPARE(l.post(approval("a")), QStringLiteral("a"));
        QCOMPARE(l.state("a"), State::Shown);
        QCOMPARE(l.shownCount(), 1);
        QVERIFY(counts.count() >= 1);
        const QString made = l.post({{QStringLiteral("title"), QStringLiteral("x")}});
        QVERIFY(!made.isEmpty());
        QCOMPARE(l.count(), 2);
    }
    void acceptedIsDeferred() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        l.setHandoff(&h);
        l.post(approval("a"));
        QCOMPARE(l.state("a"), State::Deferred);
        QCOMPARE(l.shownCount(), 0);
        QCOMPARE(h.offered(), QStringList{"a"});
    }
    void unavailableHandoffShowsAtOnce() {
        NoticeLedger l;
        ScriptedHandoff h; // not available: no 300 ms wait
        l.setHandoff(&h);
        l.post(approval("a"));
        QCOMPARE(l.state("a"), State::Shown);
        QVERIFY(h.offered().isEmpty());
    }
    void noAnswerInTimeShows() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        h.setProperty("autoAccept", false);
        l.setHandoff(&h);
        l.setHandoffTimeout(40);
        l.post(approval("a"));
        QCOMPARE(l.state("a"), State::Offered);
        QCOMPARE(l.shownCount(), 0);
        QTRY_COMPARE_WITH_TIMEOUT(l.state("a"), State::Shown, 1000);
    }
    void lateAnswerKeepsTheCard() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        h.setProperty("acceptDelay", 120);
        l.setHandoff(&h);
        l.setHandoffTimeout(30);
        l.post(approval("a"));
        QTRY_COMPARE_WITH_TIMEOUT(l.state("a"), State::Shown, 1000);
        QTest::qWait(200); // the accept arrives now
        QCOMPARE(l.state("a"), State::Shown);
    }
    void declinedShows() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        h.setProperty("autoAccept", false);
        l.setHandoff(&h);
        l.post(approval("a"));
        h.decline("a");
        QCOMPARE(l.state("a"), State::Shown);
    }
    void surfaceGoneShowsEverything() {
        NoticeLedger l;
        auto *h = new ScriptedHandoff;
        h->setAvailable(true);
        l.setHandoff(h);
        l.post(approval("a"));
        l.post(approval("b"));
        QCOMPARE(l.shownCount(), 0);
        h->setAvailable(false);
        QCOMPARE(l.shownCount(), 2);
        h->setAvailable(true); // back: what shows stays shown
        QCOMPARE(l.shownCount(), 2);
        l.post(approval("c"));
        QCOMPARE(l.state("c"), State::Deferred);
        delete h; // the surface object itself goes away
        QCOMPARE(l.state("c"), State::Shown);
        l.post(approval("d"));
        QCOMPARE(l.state("d"), State::Shown);
    }
    void keyboardIsNeverDeferred() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        l.setHandoff(&h);
        QVariantMap pw = approval("pw");
        pw.insert(QStringLiteral("keyboard"), true);
        l.post(pw);
        QCOMPARE(l.state("pw"), State::Shown);
        QVERIFY(l.wantsKeyboard());
        // a deferred notice that turns into a password entry comes to the floating card
        l.post(approval("a"));
        QCOMPARE(l.state("a"), State::Deferred);
        l.update("a", {{QStringLiteral("keyboard"), true}});
        QCOMPARE(l.state("a"), State::Shown);
        // so does a hidden one
        l.post(approval("b"));
        l.hide("b");
        l.update("b", {{QStringLiteral("keyboard"), true}});
        QCOMPARE(l.state("b"), State::Shown);
    }
    void resolvesExactlyOnce() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        h.setProperty("autoAccept", false);
        l.setHandoff(&h);
        QSignalSpy resolved(&l, &NoticeLedger::resolved);
        l.post(approval("a"));
        h.open("a"); // "open" on the island: both surfaces show it now
        QCOMPARE(l.state("a"), State::Shown);
        QVERIFY(l.resolve("a", "allow"));
        h.answer("a", "deny"); // the island's click lands after the card's
        QVERIFY(!l.resolve("a", "allow"));
        QCOMPARE(resolved.count(), 1);
        QCOMPARE(resolved.at(0).at(1).toString(), QStringLiteral("allow"));
        QCOMPARE(resolved.at(0).at(2).toString(), QStringLiteral("card"));
        QVERIFY(h.offered().isEmpty()); // withdrawn from the island too
        QVERIFY(!l.contains("a"));

        l.post(approval("b"));
        h.answer("b", "deny"); // the island first
        QVERIFY(!l.resolve("b", "allow"));
        QCOMPARE(resolved.count(), 2);
        QCOMPARE(resolved.at(1).at(2).toString(), QStringLiteral("handoff"));
        QVERIFY(h.offered().isEmpty());
    }
    void withdrawIsNotAnAnswer() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        l.setHandoff(&h);
        QSignalSpy resolved(&l, &NoticeLedger::resolved);
        QSignalSpy removed(&l, &NoticeLedger::removed);
        l.post(approval("a"));
        QVERIFY(l.withdraw("a"));
        QVERIFY(!l.withdraw("a"));
        QCOMPARE(resolved.count(), 0);
        QCOMPARE(removed.count(), 1);
        QVERIFY(h.offered().isEmpty());
    }
    void hideAndReveal() {
        NoticeLedger l;
        l.post(approval("a"));
        l.hide("a");
        QCOMPARE(l.shownCount(), 0);
        QCOMPARE(l.count(), 1);
        l.reveal("a");
        QCOMPARE(l.state("a"), State::Shown);
        QVERIFY(!l.reveal("zzz"));
    }
    void expiresUnlessHeld() {
        NoticeLedger l;
        QSignalSpy expired(&l, &NoticeLedger::expired);
        QVariantMap n = approval("a");
        n.insert(QStringLiteral("timeoutMs"), 60);
        l.post(n);
        l.hold("a", true);
        QTest::qWait(150);
        QVERIFY(l.contains("a"));
        l.hold("a", false);
        QTRY_VERIFY_WITH_TIMEOUT(!l.contains("a"), 1000);
        QCOMPARE(expired.count(), 1);
    }
    void deferredDoesNotExpire() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        l.setHandoff(&h);
        QVariantMap n = approval("a");
        n.insert(QStringLiteral("timeoutMs"), 40);
        l.post(n);
        QTest::qWait(120);
        QCOMPARE(l.state("a"), State::Deferred); // the island owns its timing while it has it
    }
    void optOutOfHandoff() {
        NoticeLedger l;
        ScriptedHandoff h;
        h.setAvailable(true);
        l.setHandoff(&h);
        QVariantMap n = approval("a");
        n.insert(QStringLiteral("handoff"), false);
        l.post(n);
        QCOMPARE(l.state("a"), State::Shown);
        QVERIFY(h.offered().isEmpty());
    }
    void modelRoles() {
        NoticeLedger l;
        l.post(approval("a"));
        const QModelIndex i = l.index(0);
        QCOMPARE(i.data(NoticeLedger::KeyRole).toString(), QStringLiteral("a"));
        QCOMPARE(i.data(NoticeLedger::StateRole).toString(), QStringLiteral("shown"));
        QCOMPARE(i.data(NoticeLedger::ShownRole).toBool(), true);
        QCOMPARE(i.data(NoticeLedger::ToneRole).toString(), QStringLiteral("info"));
        QCOMPARE(i.data(NoticeLedger::ActionsRole).toList().size(), 1);
    }
};

QTEST_GUILESS_MAIN(TestNoticeLedger)
#include "tst_notice_ledger.moc"
