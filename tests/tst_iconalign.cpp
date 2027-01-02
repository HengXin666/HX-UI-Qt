// Icon beside text at a fractional scale (run at QT_SCALE_FACTOR 1.6 and 1.7): the centre of every icon's drawing
// sits within 0.5 logical px of the visual centre (half the cap height above the baseline) of the text it labels,
// in SettingRow (first: the owner's case, with and without a hint), SidebarItem (one and two lines), Button,
// MenuItem, DisclosureRow, Tag, SegmentedControl, TabBar, WorkbenchTabs, ServiceCard, PathBar and the TitleBar chip.
// The drawn size is a whole number of device pixels.
#include <HxUi/HxUi.h>

#include <QFontMetricsF>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTest>
#include <cmath>
#include <functional>

class TestIconAlign : public QObject {
    Q_OBJECT
    QQmlEngine engine_;
    QScopedPointer<QObject> win_;

    static bool isIcon(QObject *o) { return o->metaObject()->indexOfProperty("alignText") >= 0 && o->metaObject()->indexOfProperty("capCentre") >= 0; }
    static double textCentre(QQuickItem *t) {
        const QFont f = t->property("font").value<QFont>();
        return t->mapToScene(QPointF(0, t->property("baselineOffset").toDouble())).y() - QFontMetricsF(f).capHeight() / 2;
    }
    static double iconCentre(QQuickItem *i) {
        return i->mapToScene(QPointF(0, i->property("shift").toDouble() + i->property("size").toDouble() / 2)).y();
    }
    void check(QQuickItem *icon, QQuickItem *text, const QString &what) {
        QVERIFY2(icon && text, qPrintable(what));
        const double d = iconCentre(icon) - textCentre(text);
        qInfo("%s: icon centre - text visual centre = %+.3f px", qPrintable(what), d);
        QVERIFY2(std::abs(d) <= 0.5, qPrintable(QStringLiteral("%1 off by %2 px").arg(what).arg(d)));
        const double dpr = qobject_cast<QQuickWindow *>(win_.get())->effectiveDevicePixelRatio();
        const double dev = icon->property("drawSize").toDouble() * dpr;
        QVERIFY2(std::abs(dev - std::round(dev)) < 1e-6, qPrintable(what + QStringLiteral(": drawn size not whole device px")));
    }
    QQuickItem *named(const char *n) { return win_->findChild<QQuickItem *>(QString::fromLatin1(n)); }

private slots:
    void initTestCase() {
        QQmlComponent c(&engine_);
        c.setData(R"(
            import QtQuick
            import HxUi
            Window {
                id: w; width: 700; height: 900; visible: true
                Column {
                    width: 600; spacing: 6
                    SettingRow { objectName: "set1"; width: 600; iconName: "link"; title: "控制面地址 Host"; TextField { implicitWidth: 200 } }
                    SettingRow { objectName: "set2"; width: 600; iconName: "bell"; title: "通知 Notify"; text: "一段较长的说明，会换行到标题下面 hint"; ToggleSwitch {} }
                    SidebarItem { objectName: "side1"; width: 240; text: "节点 Nodes"; iconName: "globe" }
                    SidebarItem { objectName: "side2"; width: 240; text: "会话 Session"; iconName: "folder"; subtitle: "hx-proxy"; subtitleIcon: "folder" }
                    Button { objectName: "alignable"; text: "保存 Save"; iconName: "check" }
                    Button { text: "小 Small"; iconName: "plus"; size: "sm" }
                    MenuItem { width: 240; text: "复制 Copy"; iconName: "copy" }
                    DisclosureRow { width: 300; text: "思考过程 Thinking"; iconName: "brain"; leadingChevron: "right"; chevron: "right" }
                    Tag { text: "标签 Tag"; iconName: "tag"; removable: true }
                    SegmentedControl { model: [{ text: "列表 List", icon: "list" }, { text: "网格", icon: "grid" }] }
                    TabBar { model: [{ text: "概览 Home", icon: "home" }, "其它"] }
                    WorkbenchTabs { width: 400; tabs: [{ title: "文件 Files", icon: "folder" }] }
                    ServiceCard { width: 400; title: "服务 Svc"; titleIcon: "info"; actionText: "映射"; actionIcon: "link"; forceHover: true }
                    PathBar { width: 400; segments: ["/home/a", "/home/a/Pictures"]; rootIcon: "house"; rootLabel: "主目录" }
                    TitleBar { window: w; width: 500; chip: "分支 main"; chipIcon: "git-branch" }
                }
            })",
                  QUrl());
        win_.reset(c.create());
        QVERIFY2(win_, qPrintable(c.errorString()));
        QVERIFY(QTest::qWaitForWindowExposed(qobject_cast<QQuickWindow *>(win_.get())));
        QTest::qWait(50);
    }
    void settingRow() {
        for (const char *row : {"set1", "set2"}) {
            QQuickItem *r = named(row);
            check(r->findChild<QQuickItem *>("settingIcon"), r->findChild<QQuickItem *>("settingTitle"), QString::fromLatin1(row));
        }
    }
    void sidebarItem() {
        for (const char *row : {"side1", "side2"}) {
            QQuickItem *r = named(row);
            check(r->findChild<QQuickItem *>("sidebarIcon"), r->findChild<QQuickItem *>("sidebarLabel"), QString::fromLatin1(row));
        }
    }
    // every visible Icon that names the Text it labels (alignText)
    void siblings() {
        int n = 0;
        QList<QQuickItem *> items; // the visual tree (Repeater delegates are not QObject children of the window)
        std::function<void(QQuickItem *)> walk = [&](QQuickItem *it) { items << it; for (QQuickItem *c : it->childItems()) walk(c); };
        walk(qobject_cast<QQuickWindow *>(win_.get())->contentItem());
        for (QQuickItem *i : items) {
            if (!isIcon(i) || !i->isVisible())
                continue;
            auto *t = i->property("alignText").value<QQuickItem *>();
            if (!t || !t->isVisible())
                continue;
            QString owner;
            for (QQuickItem *p = i->parentItem(); p && owner.isEmpty(); p = p->parentItem())
                if (QString(p->metaObject()->className()).contains(QLatin1String("_QMLTYPE")))
                    owner = QString::fromLatin1(p->metaObject()->className()).section(QLatin1Char('_'), 0, 0);
            check(i, t, owner + QStringLiteral("/") + i->property("name").toString());
            ++n;
        }
        QVERIFY2(n >= 14, qPrintable(QString::number(n)));
    }
};

QTEST_MAIN(TestIconAlign)
#include "tst_iconalign.moc"
