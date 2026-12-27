// Toaster: action button runs its callback once and dismisses, plain toasts keep working, top / bottom position.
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
};

QTEST_MAIN(TestToaster)
#include "tst_toaster.moc"
