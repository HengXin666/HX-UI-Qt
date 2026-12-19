// RoundedImage: a local picture (qrc:/, file:, or a plain path) clipped to a rounded rectangle, painted on the CPU.
// Avatar uses it instead of a MultiEffect mask: the shader mask drew nothing on some GPU / Wayland setups (the
// HX-Pxy sidebar icon was a blank square), a painted item draws the same on every scene graph backend.
// Remote (http) sources are not loaded; `ready` stays false and the caller shows its fallback.
//   RoundedImage { anchors.fill: parent; source: "qrc:/icons/app.png"; radius: width / 2 }
#pragma once

#include <QImage>
#include <QQuickPaintedItem>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class RoundedImage : public QQuickPaintedItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QUrl source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(qreal radius READ radius WRITE setRadius NOTIFY radiusChanged)
    Q_PROPERTY(bool ready READ ready NOTIFY readyChanged)
public:
    explicit RoundedImage(QQuickItem *parent = nullptr);
    void paint(QPainter *p) override;

    QUrl source() const { return source_; }
    void setSource(const QUrl &url);
    qreal radius() const { return radius_; }
    void setRadius(qreal r);
    bool ready() const { return !image_.isNull(); }

    // qrc:/x -> ":/x", file:///x -> "/x", a relative or plain path as is; empty for anything remote
    static QString localPath(const QUrl &url);

signals:
    void sourceChanged();
    void radiusChanged();
    void readyChanged();

private:
    QUrl source_;
    qreal radius_ = 0;
    QImage image_;
};

} // namespace hxui
