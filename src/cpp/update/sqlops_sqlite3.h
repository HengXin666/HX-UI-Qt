// SqlOps over a sqlite3 handle (the C API). Header-only: include it where sqlite3 is linked.
#pragma once

#include "sqlite_migrator.h"

#include <memory>
#include <sqlite3.h>

namespace hxui::update {

inline SqlOps sqlOps(sqlite3 *db) {
    auto error = std::make_shared<QString>();
    SqlOps ops;
    ops.exec = [db, error](const QString &sql) {
        char *msg = nullptr;
        if (sqlite3_exec(db, sql.toUtf8().constData(), nullptr, nullptr, &msg) == SQLITE_OK)
            return true;
        *error = QString::fromUtf8(msg ? msg : sqlite3_errmsg(db));
        sqlite3_free(msg);
        return false;
    };
    ops.scalar = [db, error](const QString &sql) -> std::optional<qint64> {
        sqlite3_stmt *stmt = nullptr;
        if (sqlite3_prepare_v2(db, sql.toUtf8().constData(), -1, &stmt, nullptr) != SQLITE_OK) {
            *error = QString::fromUtf8(sqlite3_errmsg(db));
            return std::nullopt;
        }
        std::optional<qint64> v;
        if (sqlite3_step(stmt) == SQLITE_ROW)
            v = sqlite3_column_int64(stmt, 0);
        else
            *error = QString::fromUtf8(sqlite3_errmsg(db));
        sqlite3_finalize(stmt);
        return v;
    };
    ops.lastError = [error] { return *error; };
    return ops;
}

} // namespace hxui::update
