#include "shooter.h"

#include <QDir>
#include <algorithm>
#include <QImage>
#include <QQuickWindow>
#include <QTimer>
#include <QVariantMap>

Shooter::Shooter(QQuickWindow *window, QString dir, QObject *parent)
    : QObject(parent), window_(window), dir_(std::move(dir)) {}

void Shooter::start() {
    QDir().mkpath(dir_);
    QVariant list;
    QMetaObject::invokeMethod(window_, "shotList", Q_RETURN_ARG(QVariant, list));
    shots_ = list.toList();
    // HXUI_SHOT_FILTER=a,b keeps only the shots whose file name contains one of the words (quick iteration)
    const QStringList only = qEnvironmentVariable("HXUI_SHOT_FILTER").split(QLatin1Char(','), Qt::SkipEmptyParts);
    if (!only.isEmpty()) {
        QVariantList kept;
        for (const QVariant &v : std::as_const(shots_)) {
            const QString file = v.toMap().value(QStringLiteral("file")).toString();
            if (std::any_of(only.begin(), only.end(), [&](const QString &w) { return file.contains(w); }))
                kept.append(v);
        }
        shots_ = kept;
    }
    // let the first frame, fonts and images land
    QTimer::singleShot(800, this, &Shooter::next);
}

void Shooter::next() {
    if (index_ >= shots_.size()) {
        qInfo("[shooter] %d shots, %d failed", int(shots_.size()), failures_);
        emit finished(failures_);
        return;
    }
    const QVariantMap shot = shots_.at(index_).toMap();
    QMetaObject::invokeMethod(window_, "prepareShot", Q_ARG(QVariant, shot));
    QTimer::singleShot(shot.value(QStringLiteral("wait"), 450).toInt(), this, [this, shot] {
        const QImage img = window_->grabWindow();
        const QString path = dir_ + QLatin1Char('/') + shot.value(QStringLiteral("file")).toString() + QStringLiteral(".png");
        if (img.isNull() || !img.save(path)) {
            ++failures_;
            qWarning("[shooter] failed: %s", qPrintable(path));
        } else {
            qInfo("[shooter] %s", qPrintable(path));
        }
        QMetaObject::invokeMethod(window_, "finishShot", Q_ARG(QVariant, shot));
        ++index_;
        QTimer::singleShot(60, this, &Shooter::next);
    });
}
