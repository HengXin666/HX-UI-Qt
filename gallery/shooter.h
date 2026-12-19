// Shooter: drives the gallery through every shot the QML root lists (root.shotList()), waiting for each
// to settle, then saves window grabs as PNG files.
#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>

class QQuickWindow;

class Shooter : public QObject {
    Q_OBJECT
public:
    Shooter(QQuickWindow *window, QString dir, QObject *parent = nullptr);
    void start();

signals:
    void finished(int failures);

private:
    void next();
    QQuickWindow *window_;
    QString dir_;
    QVariantList shots_;
    int index_ = 0;
    int failures_ = 0;
};
