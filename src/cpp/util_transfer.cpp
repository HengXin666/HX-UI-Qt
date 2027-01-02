// HxUtil's download helpers: speed, time left and file kind (util.h).
#include "util.h"

#include <QHash>
#include <cmath>

namespace hxui {

QString HxUtil::formatSpeed(double bytesPerSecond) {
    const bool real = std::isfinite(bytesPerSecond) && bytesPerSecond > 0;
    return formatBytes(real ? bytesPerSecond : 0) + QStringLiteral("/s");
}

QString HxUtil::formatEta(double seconds) {
    if (!std::isfinite(seconds) || seconds < 0)
        return QStringLiteral("—");
    const qint64 t = qint64(std::ceil(seconds));
    const auto two = [](qint64 v) { return QStringLiteral("%1").arg(v, 2, 10, QLatin1Char('0')); };
    if (t < 60)
        return QStringLiteral("%1 秒").arg(t);
    if (t < 3600)
        return QStringLiteral("%1 分 %2 秒").arg(t / 60).arg(two(t % 60));
    if (t < 86400)
        return QStringLiteral("%1 时 %2 分").arg(t / 3600).arg(two(t % 3600 / 60));
    return QStringLiteral("%1 天 %2 时").arg(t / 86400).arg(t % 86400 / 3600);
}

double HxUtil::etaSeconds(double done, double total, double bytesPerSecond) {
    if (!(total > 0) || !(bytesPerSecond > 0) || !std::isfinite(bytesPerSecond))
        return -1;
    return std::max(0.0, total - done) / bytesPerSecond;
}

QString HxUtil::fileKind(const QString &name) {
    static const QHash<QString, QString> kinds = [] {
        QHash<QString, QString> k;
        const auto add = [&k](const char *kind, std::initializer_list<const char *> exts) {
            for (const char *e : exts)
                k.insert(QString::fromLatin1(e), QString::fromLatin1(kind));
        };
        add("video", {"mp4", "mkv", "avi", "mov", "webm", "flv", "wmv", "m4v", "ts", "m2ts", "rmvb", "3gp"});
        add("audio", {"mp3", "flac", "wav", "aac", "ogg", "opus", "m4a", "ape", "wma", "alac"});
        add("image", {"jpg", "jpeg", "png", "gif", "webp", "bmp", "svg", "avif", "heic", "tif", "tiff", "ico"});
        add("archive", {"zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz", "zst", "lz", "cab"});
        add("document", {"pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "md", "epub", "odt", "csv", "rtf", "srt", "ass", "ssa", "vtt", "nfo"});
        add("code", {"c", "cpp", "h", "hpp", "py", "js", "json", "xml", "html", "css", "rs", "go", "java", "sh", "qml"});
        add("app", {"exe", "msi", "apk", "dmg", "pkg", "deb", "rpm", "appimage", "flatpak", "snap", "bin", "run"});
        add("disc", {"iso", "img", "vhd", "vmdk", "qcow2"});
        add("torrent", {"torrent"});
        return k;
    }();
    const qsizetype dot = name.lastIndexOf(QLatin1Char('.'));
    const qsizetype slash = std::max(name.lastIndexOf(QLatin1Char('/')), name.lastIndexOf(QLatin1Char('\\')));
    if (dot <= slash + 1 || dot == name.size() - 1)
        return QStringLiteral("file");
    return kinds.value(name.mid(dot + 1).toLower(), QStringLiteral("file"));
}

} // namespace hxui
