// HxGlassBackdrop: the wallpaper tier of a Glass material. Paints the part of a wallpaper image that lies under
// this item, heavily blurred and saturated (vibrancy), clipped to a rounded rect with antialiased edges.
// The wallpaper is placed over `sceneRect` (window coordinates; empty = the window's screen, so the image lines
// up with the real desktop and follows window moves), cropped to fill like a desktop does.
//   HxGlassBackdrop { anchors.fill: parent; source: HxWallpaper.path; radius: 14; saturation: 1.6 }
// Cost: the image is decoded, downsampled, blurred and saturated once per (file, blur, saturation) and cached
// process-wide; a paint only scales that small image. Nothing repaints while idle: a window move repaints at most
// every 33 ms, a scene move (sidebar collapse) repaints on the frames that moved it.
#pragma once

#include <QImage>
#include <QMetaObject>
#include <QQuickPaintedItem>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

class HxGlassBackdrop : public QQuickPaintedItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY changed)
    Q_PROPERTY(QRectF sceneRect READ sceneRect WRITE setSceneRect NOTIFY changed)
    Q_PROPERTY(qreal radius READ radius WRITE setRadius NOTIFY changed)
    Q_PROPERTY(bool roundLeft READ roundLeft WRITE setRoundLeft NOTIFY changed)
    Q_PROPERTY(bool roundRight READ roundRight WRITE setRoundRight NOTIFY changed)
    Q_PROPERTY(qreal blur READ blur WRITE setBlur NOTIFY changed)             // radius as a share of the width
    Q_PROPERTY(qreal saturation READ saturation WRITE setSaturation NOTIFY changed)
    Q_PROPERTY(qreal grain READ grain WRITE setGrain NOTIFY changed)           // 0..1, very low noise
    Q_PROPERTY(bool ready READ ready NOTIFY readyChanged)                      // an image is loaded

public:
    explicit HxGlassBackdrop(QQuickItem *parent = nullptr);

    void paint(QPainter *painter) override;

    QString source() const { return source_; }
    void setSource(const QString &s);
    QRectF sceneRect() const { return sceneRect_; }
    void setSceneRect(const QRectF &r);
    qreal radius() const { return radius_; }
    void setRadius(qreal r);
    bool roundLeft() const { return roundLeft_; }
    void setRoundLeft(bool v);
    bool roundRight() const { return roundRight_; }
    void setRoundRight(bool v);
    qreal blur() const { return blur_; }
    void setBlur(qreal b);
    qreal saturation() const { return saturation_; }
    void setSaturation(qreal s);
    qreal grain() const { return grain_; }
    void setGrain(qreal g);
    bool ready() const { return !image_.isNull(); }

    // the processed backdrop (cached): downsampled to `width` px, box-blurred three times, saturated, grained
    static QImage processed(const QString &source, qreal blur, qreal saturation, qreal grain, int width = 320);

signals:
    void changed();
    void readyChanged();

protected:
    void geometryChange(const QRectF &n, const QRectF &o) override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void reprocess();
    void watchWindow(QQuickWindow *w);
    QRectF wallRect() const; // where the wallpaper lies, in item coordinates

    QString source_;
    QRectF sceneRect_;
    qreal radius_ = 0, blur_ = 0.03, saturation_ = 1.6, grain_ = 0.25;
    bool roundLeft_ = true, roundRight_ = true;
    QImage image_;
    QPointF lastScene_;
    QTimer moveTimer_;
    QMetaObject::Connection cx_, cy_, frame_;
};
