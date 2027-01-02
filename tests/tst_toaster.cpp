// Toaster: action button runs its callback once and dismisses, plain toasts keep working, top / bottom position,
// placements (corners, sides) put the stack against the right edge and side toasts slide in from beyond it.
#include <HxUi/HxUi.h>

#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>

class TestToaster : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;
    QQuickWindow *window_ = nullptr;
    QQuickItem *toaster_ = nullptr;

    // Repeater delegates have no QObject parent, so walk the item tree
    static void collect(QQuickItem *item, const QString &text, QList<QQuickItem *> &out) {
        if (item->inherits("QQuickAbstractButton") && item->property("text").toString() == text && item->isVisible())
            out << item;
        for (QQuickItem *c : item->childItems())
            collect(c, text, out);
    }
    QList<QQuickItem *> buttons(const QString &text) const {
        QList<QQuickItem *> out;
        collect(window_->contentItem(), text, out);
        return out;
    }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                property int undone: 0
                width: 500; height: 300; visible: true
                Toaster { objectName: "toaster" }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        window_ = qobject_cast<QQuickWindow *>(win_.get());
        QVERIFY(QTest::qWaitForWindowExposed(window_));
        toaster_ = win_->findChild<QQuickItem *>(QStringLiteral("toaster"));
        QVERIFY(toaster_);
        engine_.singletonInstance<QObject *>("HxUi", "Theme")->setProperty("reducedMotion", true);
    }

    void actionRunsOnce() {
        QJSValue cb = engine_.evaluate(QStringLiteral("(function(w) { return function() { w.undone += 1; }; })"))
                          .call({engine_.newQObject(win_.get())});
        QQmlEngine::setObjectOwnership(win_.get(), QQmlEngine::CppOwnership);
        QMetaObject::invokeMethod(toaster_, "show", Q_ARG(QVariant, QString::fromUtf8("已移到回收站")),
                                  Q_ARG(QVariant, QStringLiteral("info")), Q_ARG(QVariant, 60000),
                                  Q_ARG(QVariant, QString::fromUtf8("撤销")), Q_ARG(QVariant, QVariant::fromValue(cb)));
        QMetaObject::invokeMethod(toaster_, "show", Q_ARG(QVariant, QStringLiteral("plain")), Q_ARG(QVariant, QVariant()),
                                  Q_ARG(QVariant, QVariant()), Q_ARG(QVariant, QVariant()), Q_ARG(QVariant, QVariant()));
        QTRY_COMPARE(buttons(QString::fromUtf8("撤销")).size(), 1);
        QQuickItem *undo = buttons(QString::fromUtf8("撤销")).first();
        QMetaObject::invokeMethod(undo, "clicked");
        QCOMPARE(win_->property("undone").toInt(), 1);
        QTRY_COMPARE(buttons(QString::fromUtf8("撤销")).size(), 0); // dismissed
        QCOMPARE(win_->property("undone").toInt(), 1);
    }

    void position() {
        QMetaObject::invokeMethod(toaster_, "clear");
        QMetaObject::invokeMethod(toaster_, "show", Q_ARG(QVariant, QStringLiteral("x")), Q_ARG(QVariant, QVariant()),
                                  Q_ARG(QVariant, 60000), Q_ARG(QVariant, QVariant()), Q_ARG(QVariant, QVariant()));
        QQuickItem *column = toaster_->childItems().constLast();
        QTRY_VERIFY(column->height() > 0);
        QVERIFY(column->y() > window_->height() / 2);
        toaster_->setProperty("position", QStringLiteral("top"));
        QCOMPARE(column->y(), 24.0);
    }

    QQuickItem *firstToast() const {
        QQuickItem *column = toaster_->childItems().constLast();
        for (QQuickItem *c : column->childItems())
            if (c->property("slide").isValid())
                return c;
        return nullptr;
    }
    void showOne() {
        QMetaObject::invokeMethod(toaster_, "show", Q_ARG(QVariant, QStringLiteral("x")), Q_ARG(QVariant, QVariant()),
                                  Q_ARG(QVariant, 60000), Q_ARG(QVariant, QVariant()), Q_ARG(QVariant, QVariant()));
    }

    void placementGeometry() {
        QMetaObject::invokeMethod(toaster_, "clear");
        toaster_->setProperty("position", QStringLiteral("bottom"));
        QQuickItem *column = toaster_->childItems().constLast();
        struct Case { const char *placement; int hx; int vy; }; // hx: -1 left, 0 centre, 1 right; vy: -1 top, 0 middle, 1 bottom
        const Case cases[] = {{"bottom", 0, 1}, {"bottom-right", 1, 1}, {"top-right", 1, -1}, {"top", 0, -1},
                              {"right", 1, 0}, {"left", -1, 0}, {"top-left", -1, -1}};
        showOne();
        QTRY_VERIFY(column->height() > 0);
        const qreal W = window_->width(), H = window_->height();
        for (const Case &k : cases) {
            toaster_->setProperty("placement", QString::fromLatin1(k.placement));
            const qreal cx = column->x() + column->width() / 2, cy = column->y() + column->height() / 2;
            if (k.hx > 0) QCOMPARE(column->x() + column->width(), W - 24);
            if (k.hx < 0) QCOMPARE(column->x(), 24.0);
            if (k.hx == 0) QCOMPARE(cx, W / 2);
            if (k.vy < 0) QCOMPARE(column->y(), 24.0);
            if (k.vy > 0) QCOMPARE(column->y() + column->height(), H - 24);
            if (k.vy == 0) QCOMPARE(cy, H / 2);
        }
        toaster_->setProperty("placement", QString());
    }

    void sideSlidesInHorizontally() {
        QObject *theme = engine_.singletonInstance<QObject *>("HxUi", "Theme");
        theme->setProperty("reducedMotion", false);
        for (const char *pl : {"right", "left", "bottom"}) {
            QMetaObject::invokeMethod(toaster_, "clear");
            toaster_->setProperty("placement", QString::fromLatin1(pl));
            showOne();
            QQuickItem *t = nullptr;
            QTRY_VERIFY((t = firstToast()));
            QTest::qWait(30);
            const qreal early = t->property("slide").toReal();
            const int sign = QByteArray(pl) == "right" ? 1 : QByteArray(pl) == "left" ? -1 : 0;
            QCOMPARE(early, 0.0); // the target; the Translate eases from beyond the edge
            QObject *translate = nullptr;
            for (QObject *o : t->findChildren<QObject *>())
                if (o->inherits("QQuickTranslate")) translate = o;
            QVERIFY(translate);
            const qreal x0 = translate->property("x").toReal();
            if (sign > 0) QVERIFY2(x0 > 20, qPrintable(QString::number(x0)));
            if (sign < 0) QVERIFY2(x0 < -20, qPrintable(QString::number(x0)));
            if (sign == 0) QCOMPARE(x0, 0.0);
            QTRY_COMPARE(translate->property("x").toReal(), 0.0);
            // dismissing leaves by the same edge
            QMetaObject::invokeMethod(t, "dismiss");
            QCOMPARE(t->property("slide").toReal() * sign >= 0, true);
            if (sign) QVERIFY(qAbs(t->property("slide").toReal()) > 100);
        }
        theme->setProperty("reducedMotion", true);
        toaster_->setProperty("placement", QString());
    }
};

QTEST_MAIN(TestToaster)
#include "tst_toaster.moc"
