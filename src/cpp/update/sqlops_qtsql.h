// SqlOps over a QSqlDatabase (QSQLITE). Header-only: include it where Qt6::Sql is linked.
#pragma once

#include "sqlite_migrator.h"

#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>
#include <QVariant>
#include <memory>

namespace hxui::update {

inline SqlOps sqlOps(const QSqlDatabase &db) {
    auto error = std::make_shared<QString>();
    SqlOps ops;
    ops.exec = [db, error](const QString &sql) {
        QSqlQuery q(db);
        if (q.exec(sql))
            return true;
        *error = q.lastError().text();
        return false;
    };
    ops.scalar = [db, error](const QString &sql) -> std::optional<qint64> {
        QSqlQuery q(db);
        if (!q.exec(sql)) {
            *error = q.lastError().text();
            return std::nullopt;
        }
        if (!q.next()) {
            *error = QStringLiteral("no row: ") + sql;
            return std::nullopt;
        }
        return q.value(0).toLongLong();
    };
    ops.lastError = [error] { return *error; };
    return ops;
}

} // namespace hxui::update
