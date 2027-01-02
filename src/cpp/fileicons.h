// FileIcons: VS Code file icon themes for FileIcon. A port of HX-UI 2.28 src/components/ui/file-icon-theme.ts
// (commit 2e2006b): names resolve as VS Code does (fileNames -> fileExtensions, longest multi-part first ->
// languageIds through a small extension table -> file; folders: folderNames(Expanded) -> folder(Expanded)), the
// `light` section wins item by item on a light theme, and a semantic kind (skill, readme, src, ...) probes the theme
// with representative names (KIND_PROBES), so any theme lands it on its own icon.
// Exposed to QML as the singleton `FileIcons`:
//   FileIcons.theme = ""                                    // the bundled Material Icon Theme 5.41.0 (MIT), default
//   FileIcons.theme = "/home/me/.vscode/extensions/x/dist/material-icons.json"   // any VS Code icon theme JSON
//   FileIcons.source("package.json")                        -> "qrc:/hxui/file-icons/material/icons/nodejs.svg"
//   FileIcons.source("src", true, true, !Theme.dark)        // an open folder, light variant
//   FileIcons.resolve("a.d.ts")                             -> { id: "typescript-def", match: "extension", source: ... }
// A theme that fails to load leaves `error` set and resolves to "" (FileIcon then draws nothing).
#pragma once

#include <QHash>
#include <QJsonObject>
#include <QObject>
#include <QString>
#include <QUrl>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class FileIcons : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    // "" = the bundled Material Icon Theme; else a path or url of a VS Code file icon theme JSON
    Q_PROPERTY(QString theme READ theme WRITE setTheme NOTIFY themeChanged)
    Q_PROPERTY(QString error READ error NOTIFY themeChanged)
    // bumps on every theme change: bind it into a source expression so images re-resolve
    Q_PROPERTY(int revision READ revision NOTIFY themeChanged)
public:
    explicit FileIcons(QObject *parent = nullptr);

    static constexpr const char *builtinTheme = ":/hxui/file-icons/material/material-icons.json";

    QString theme() const { return theme_; }
    void setTheme(const QString &theme);
    QString error() const { return error_; }
    int revision() const { return revision_; }

    // the icon's image source (qrc: or file: url), "" when the theme has none
    Q_INVOKABLE QString source(const QString &name, bool folder = false, bool open = false, bool light = false,
                               const QString &kind = QString()) const;
    // { id, match: name | extension | language | default, source }
    Q_INVOKABLE QVariantMap resolve(const QString &name, bool folder = false, bool open = false, bool light = false,
                                    const QString &kind = QString()) const;
    // the VS Code language id for a file name (the extension table), "" when none
    Q_INVOKABLE static QString languageOf(const QString &name);
    Q_INVOKABLE int iconCount() const { return defs_.size(); }

    // pure resolution on a theme JSON (tests and hosts with their own theme object)
    struct Match { QString id; QString match; };
    static Match resolveIcon(const QJsonObject &theme, const QString &path, bool folder, bool open, bool light,
                             const QString &languageId = QString());
    static Match resolveFileIcon(const QJsonObject &theme, const QString &name, bool folder, bool open, bool light,
                                 const QString &kind);
    static QStringList extensionsOf(const QString &name);
    static QString baseName(const QString &path);

signals:
    void themeChanged();

private:
    bool load(const QString &theme);
    QString iconUrl(const QString &id) const;

    QString theme_;
    QString error_;
    int revision_ = 0;
    QJsonObject json_;
    QHash<QString, QString> defs_; // icon id -> iconPath
    QUrl base_;                    // the theme JSON's url: iconPath resolves against it
    mutable QHash<QString, QVariantMap> cache_;
};

} // namespace hxui
