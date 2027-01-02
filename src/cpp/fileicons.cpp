#include "fileicons.h"

#include <QFile>
#include <QJsonDocument>

// Port of HX-UI src/components/ui/file-icon-theme.ts (2.28, commit 2e2006b); file:line on each part.

namespace hxui {

namespace {

// file-icon-theme.ts:69 EXT_LANGUAGE: extension / file name -> VS Code built-in language id, used only when the
// theme's fileNames / fileExtensions miss (many themes, Material included, list common languages by id only)
const QHash<QString, QString> &extLanguage() {
    static const QHash<QString, QString> map{
        {"ts", "typescript"}, {"mts", "typescript"}, {"cts", "typescript"}, {"tsx", "typescriptreact"}, {"js", "javascript"},
        {"mjs", "javascript"}, {"cjs", "javascript"}, {"jsx", "javascriptreact"}, {"json", "json"}, {"jsonc", "jsonc"},
        {"json5", "json5"}, {"jsonl", "jsonl"}, {"md", "markdown"}, {"markdown", "markdown"}, {"txt", "plaintext"},
        {"py", "python"}, {"pyi", "python"}, {"rb", "ruby"}, {"php", "php"}, {"pl", "perl"}, {"lua", "lua"},
        {"r", "r"}, {"sh", "shellscript"}, {"bash", "shellscript"}, {"zsh", "shellscript"}, {"ps1", "powershell"},
        {"bat", "bat"}, {"cmd", "bat"}, {"c", "c"}, {"h", "c"}, {"cpp", "cpp"}, {"cc", "cpp"}, {"cxx", "cpp"},
        {"hpp", "cpp"}, {"hh", "cpp"}, {"cs", "csharp"}, {"fs", "fsharp"}, {"java", "java"}, {"kt", "kotlin"},
        {"scala", "scala"}, {"groovy", "groovy"}, {"go", "go"}, {"rs", "rust"}, {"swift", "swift"}, {"dart", "dart"},
        {"m", "objective-c"}, {"mm", "objective-cpp"}, {"jl", "julia"}, {"ex", "elixir"}, {"exs", "elixir"},
        {"erl", "erlang"}, {"hs", "haskell"}, {"clj", "clojure"}, {"html", "html"}, {"htm", "html"}, {"xml", "xml"},
        {"svg", "svg"}, {"css", "css"}, {"scss", "scss"}, {"sass", "sass"}, {"less", "less"}, {"yml", "yaml"},
        {"yaml", "yaml"}, {"toml", "toml"}, {"ini", "ini"}, {"sql", "sql"}, {"graphql", "graphql"}, {"gql", "graphql"},
        {"vue", "vue"}, {"svelte", "svelte"}, {"tex", "latex"}, {"diff", "diff"}, {"patch", "diff"}, {"log", "log"},
        {"csv", "csv"}, {"tsv", "tsv"}, {"dockerfile", "dockerfile"}, {"makefile", "makefile"}, {"gitignore", "ignore"},
        {"dockerignore", "ignore"},
    };
    return map;
}

// file-icon-theme.ts:148 KIND_PROBES: a semantic kind -> representative names tried in order; the first to hit
// by name wins, else the last one's result ("lang:<id>" probes by language id)
const QHash<QString, QStringList> &fileProbes() {
    static const QHash<QString, QStringList> map{
        {"skill", {"SKILL.md"}}, {"memory", {"MEMORY.md", "memory.json", "lang:context"}}, {"wiki", {"wiki.md", "x.md"}},
        {"context", {"AGENTS.md", "CLAUDE.md", "instructions.md"}}, {"rules", {"AGENTS.md", "CLAUDE.md", "instructions.md"}},
        {"readme", {"README.md"}}, {"license", {"LICENSE"}}, {"package", {"package.json"}}, {"docker", {"Dockerfile"}},
        {"git", {".gitignore"}}, {"env", {".env"}}, {"lock", {"x.lock"}}, {"markdown", {"x.md"}}, {"mdx", {"x.mdx"}},
        {"json", {"x.json"}}, {"yaml", {"x.yaml"}}, {"toml", {"x.toml"}}, {"text", {"x.txt"}}, {"ts", {"x.ts"}},
        {"js", {"x.js"}}, {"tsx", {"x.tsx"}}, {"jsx", {"x.jsx"}}, {"css", {"x.css"}}, {"scss", {"x.scss"}},
        {"html", {"x.html"}}, {"svg", {"x.svg"}}, {"image", {"x.png"}}, {"python", {"x.py"}}, {"shell", {"x.sh"}},
        {"rust", {"x.rs"}}, {"go", {"x.go"}}, {"java", {"x.java"}}, {"kotlin", {"x.kt"}}, {"c", {"x.c"}},
        {"cpp", {"x.cpp"}}, {"header", {"x.h"}}, {"sql", {"x.sql"}}, {"file", {""}},
    };
    return map;
}
const QHash<QString, QStringList> &folderProbes() {
    static const QHash<QString, QStringList> map{
        {"skills", {"skills"}}, {"skill", {"skills"}}, {"memory", {"memory", "memories", "context"}}, {"wiki", {"wiki", "docs"}},
        {"context", {"rules", "context"}}, {"rules", {"rules", "context"}}, {"claude", {".claude"}}, {".claude", {".claude"}},
        {"src", {"src"}}, {"docs", {"docs"}}, {"test", {"tests", "test"}}, {"tests", {"tests"}}, {"github", {".github"}},
        {".github", {".github"}}, {"node_modules", {"node_modules"}}, {"assets", {"assets"}}, {"folder", {""}},
    };
    return map;
}

// file-icon-theme.ts:106 lookup: the light section first (item by item) on a light theme; a string table answers
// only a lookup without a name, an object table only one with a name
QString lookup(const QJsonObject &theme, bool light, const QString &key, const QString *name) {
    QList<QJsonObject> layers;
    if (light && theme.contains(QStringLiteral("light")))
        layers << theme[QStringLiteral("light")].toObject();
    layers << theme;
    for (const QJsonObject &layer : layers) {
        const QJsonValue v = layer.value(key);
        if (v.isUndefined())
            continue;
        if (v.isString()) {
            if (!name)
                return v.toString();
            continue;
        }
        if (name && v.isObject()) {
            const QJsonObject o = v.toObject();
            const auto it = o.constFind(*name);
            if (it != o.constEnd())
                return it->toString();
        }
    }
    return QString();
}

} // namespace

FileIcons::FileIcons(QObject *parent) : QObject(parent) {
    load(QString());
}

// file-icon-theme.ts:86 baseName: the last path segment, trailing separators dropped, lower-cased
QString FileIcons::baseName(const QString &path) {
    QString t = path;
    while (!t.isEmpty() && (t.endsWith(QLatin1Char('/')) || t.endsWith(QLatin1Char('\\'))))
        t.chop(1);
    const int cut = qMax(t.lastIndexOf(QLatin1Char('/')), t.lastIndexOf(QLatin1Char('\\')));
    return t.mid(cut + 1).toLower();
}

// file-icon-theme.ts:92 extensionsOf: every extension candidate, longest first ("a.d.ts" -> d.ts, ts)
QStringList FileIcons::extensionsOf(const QString &name) {
    QStringList out;
    for (int i = name.indexOf(QLatin1Char('.')); i >= 0 && i < name.size() - 1; i = name.indexOf(QLatin1Char('.'), i + 1))
        out << name.mid(i + 1);
    return out;
}

// file-icon-theme.ts:99 languageOf
QString FileIcons::languageOf(const QString &name) {
    const QString n = baseName(name);
    const auto &map = extLanguage();
    if (!n.contains(QLatin1Char('.')) && map.contains(n))
        return map.value(n);
    for (const QString &ext : extensionsOf(n))
        if (map.contains(ext))
            return map.value(ext);
    return QString();
}

// file-icon-theme.ts:121 resolveIcon
FileIcons::Match FileIcons::resolveIcon(const QJsonObject &theme, const QString &path, bool folder, bool open, bool light,
                                        const QString &languageId) {
    const QString name = baseName(path);
    if (folder) {
        QString named = open ? lookup(theme, light, QStringLiteral("folderNamesExpanded"), &name) : QString();
        if (named.isEmpty())
            named = lookup(theme, light, QStringLiteral("folderNames"), &name);
        if (!named.isEmpty()) {
            // a theme without folderNamesExpanded (HX-UI's trimmed copy) still opens: "<id>-open" when it exists
            return {named, QStringLiteral("name")};
        }
        QString fallback = open ? lookup(theme, light, QStringLiteral("folderExpanded"), nullptr) : QString();
        if (fallback.isEmpty())
            fallback = lookup(theme, light, QStringLiteral("folder"), nullptr);
        return {fallback, QStringLiteral("default")};
    }
    const QString byName = lookup(theme, light, QStringLiteral("fileNames"), &name);
    if (!byName.isEmpty())
        return {byName, QStringLiteral("name")};
    for (const QString &ext : extensionsOf(name)) {
        const QString byExt = lookup(theme, light, QStringLiteral("fileExtensions"), &ext);
        if (!byExt.isEmpty())
            return {byExt, QStringLiteral("extension")};
    }
    const QString lang = languageId.isEmpty() ? languageOf(name) : languageId;
    const QString byLang = lang.isEmpty() ? QString() : lookup(theme, light, QStringLiteral("languageIds"), &lang);
    if (!byLang.isEmpty())
        return {byLang, QStringLiteral("language")};
    return {lookup(theme, light, QStringLiteral("file"), nullptr), QStringLiteral("default")};
}

// file-icon-theme.ts:174 resolveFileIcon: a known kind goes through its probes, an unknown one by the name
FileIcons::Match FileIcons::resolveFileIcon(const QJsonObject &theme, const QString &name, bool folder, bool open,
                                            bool light, const QString &kind) {
    const auto &table = folder ? folderProbes() : fileProbes();
    const auto it = kind.isEmpty() ? table.constEnd() : table.constFind(kind.toLower());
    if (it == table.constEnd())
        return resolveIcon(theme, name, folder, open, light);
    Match last{QString(), QStringLiteral("default")};
    for (const QString &probe : *it) {
        const bool lang = probe.startsWith(QLatin1String("lang:"));
        last = lang ? resolveIcon(theme, QString(), folder, open, light, probe.mid(5))
                    : resolveIcon(theme, probe, folder, open, light);
        if (last.match == QLatin1String("name") || (lang && last.match == QLatin1String("language")))
            return last;
    }
    return last;
}

bool FileIcons::load(const QString &theme) {
    json_ = QJsonObject();
    defs_.clear();
    cache_.clear();
    error_.clear();
    QString path = theme.isEmpty() ? QString::fromLatin1(builtinTheme) : theme;
    if (path.startsWith(QLatin1String("qrc:")))
        path = path.mid(3);
    else if (path.startsWith(QLatin1String("file:")))
        path = QUrl(path).toLocalFile();
    base_ = path.startsWith(QLatin1Char(':')) ? QUrl(QLatin1String("qrc") + path) : QUrl::fromLocalFile(path);
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        error_ = tr("无法读取图标主题: %1").arg(path);
        return false;
    }
    QJsonParseError pe;
    const QJsonDocument doc = QJsonDocument::fromJson(f.readAll(), &pe);
    if (!doc.isObject() || !doc.object().contains(QStringLiteral("iconDefinitions"))) {
        error_ = tr("不是 VS Code 文件图标主题: %1").arg(pe.error != QJsonParseError::NoError ? pe.errorString() : path);
        return false;
    }
    json_ = doc.object();
    const QJsonObject defs = json_[QStringLiteral("iconDefinitions")].toObject();
    for (auto d = defs.begin(); d != defs.end(); ++d)
        defs_.insert(d.key(), d->toObject()[QStringLiteral("iconPath")].toString());
    return true;
}

void FileIcons::setTheme(const QString &theme) {
    if (theme == theme_)
        return;
    theme_ = theme;
    load(theme);
    ++revision_;
    emit themeChanged();
}

QString FileIcons::iconUrl(const QString &id) const {
    const QString p = defs_.value(id);
    return p.isEmpty() ? QString() : base_.resolved(QUrl(p)).toString();
}

QVariantMap FileIcons::resolve(const QString &name, bool folder, bool open, bool light, const QString &kind) const {
    const QString key = name + QLatin1Char('\x1f') + QChar(folder ? u'd' : u'f') + QChar(open ? u'o' : u'c')
                        + QChar(light ? u'l' : u'n') + kind;
    const auto hit = cache_.constFind(key);
    if (hit != cache_.constEnd())
        return *hit;
    const Match m = resolveFileIcon(json_, name, folder, open, light, kind);
    QString id = m.id;
    // a folder name the theme lists without an expanded table opens as "<id>-open" (HX-UI manifest.ts open()) when
    // the theme has that icon
    if (folder && open && m.match == QLatin1String("name") && !json_.contains(QStringLiteral("folderNamesExpanded"))) {
        const QString o = id.endsWith(QLatin1String("_light")) ? id.chopped(6) + QLatin1String("-open_light") : id + QLatin1String("-open");
        if (defs_.contains(o))
            id = o;
    }
    QVariantMap out{{QStringLiteral("id"), id}, {QStringLiteral("match"), m.match}, {QStringLiteral("source"), iconUrl(id)}};
    if (cache_.size() > 4096)
        cache_.clear();
    cache_.insert(key, out);
    return out;
}

QString FileIcons::source(const QString &name, bool folder, bool open, bool light, const QString &kind) const {
    return resolve(name, folder, open, light, kind).value(QStringLiteral("source")).toString();
}

} // namespace hxui
