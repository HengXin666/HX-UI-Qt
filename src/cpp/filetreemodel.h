// FileTreeModel: a checkable tree of files built from a flat list of paths with sizes (a torrent's or an archive's
// file list), for FileTreeSelector. Folders come from the paths ("a/b/c.mkv", '/' or '\\'). sortOrder FoldersFirst
// (default) lists folders before files and keeps the input order otherwise; LargestFirst lists each level by size,
// largest first, folders by the total under them and mixed with files (ties keep the input order). Changing it
// re-sorts in place (layoutChanged: persistent indexes, so a view's expanded folders and current row, survive). A file is checked or not; a folder's check state is derived from the files
// under it (unchecked, partially checked, checked), and checking a folder checks every file under it.
//   FileTreeModel { files: [{ path: "Show/S01E01.mkv", size: 1.4e9 }, "Show/notes.txt"] }   // all checked
// Roles: display (name), size (bytes; a folder's is the sum under it), checkState (Qt.Unchecked /
// PartiallyChecked / Checked), isFolder, path, fileIndex (position in `files`, -1 for a folder), fileCount.
#pragma once

#include <QAbstractItemModel>
#include <QList>
#include <QVariant>
#include <functional>
#include <QtQml/qqmlregistration.h>

namespace hxui {

class FileTreeModel : public QAbstractItemModel {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantList files READ files WRITE setFiles NOTIFY filesChanged)
    Q_PROPERTY(int fileCount READ fileCount NOTIFY filesChanged)
    Q_PROPERTY(double totalSize READ totalSize NOTIFY filesChanged)
    Q_PROPERTY(int selectedCount READ selectedCount NOTIFY selectionChanged)
    Q_PROPERTY(double selectedSize READ selectedSize NOTIFY selectionChanged)
    // checked file indices (into `files`), ascending; writable so a host can restore a saved choice
    Q_PROPERTY(QList<int> checkedFiles READ checkedFiles WRITE setCheckedFiles NOTIFY selectionChanged)
    Q_PROPERTY(SortOrder sortOrder READ sortOrder WRITE setSortOrder NOTIFY sortOrderChanged)
public:
    enum Role { SizeRole = Qt::UserRole + 1, CheckRole, FolderRole, PathRole, FileIndexRole, FileCountRole };
    Q_ENUM(Role)
    enum SortOrder { FoldersFirst, LargestFirst };
    Q_ENUM(SortOrder)

    explicit FileTreeModel(QObject *parent = nullptr);

    QModelIndex index(int row, int column, const QModelIndex &parent = {}) const override;
    QModelIndex parent(const QModelIndex &child) const override;
    int rowCount(const QModelIndex &parent = {}) const override;
    int columnCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    bool setData(const QModelIndex &index, const QVariant &value, int role) override;
    Qt::ItemFlags flags(const QModelIndex &index) const override;
    QHash<int, QByteArray> roleNames() const override;

    QVariantList files() const { return filesIn_; }
    void setFiles(const QVariantList &files);
    int fileCount() const { return int(fileNodes_.size()); }
    double totalSize() const;
    int selectedCount() const;
    double selectedSize() const;
    QList<int> checkedFiles() const;
    void setCheckedFiles(const QList<int> &files);
    SortOrder sortOrder() const { return sortOrder_; }
    void setSortOrder(SortOrder order);

    Q_INVOKABLE Qt::CheckState checkState(const QModelIndex &index) const;
    // checks or unchecks the file, or every file under the folder
    Q_INVOKABLE void setChecked(const QModelIndex &index, bool checked);
    // unchecked or partial -> checked, checked -> unchecked
    Q_INVOKABLE void toggle(const QModelIndex &index);
    Q_INVOKABLE void selectAll();
    Q_INVOKABLE void selectNone();
    Q_INVOKABLE void invert();
    Q_INVOKABLE QModelIndex indexOfFile(int fileIndex) const;

signals:
    void filesChanged();
    void selectionChanged();
    void sortOrderChanged();

private:
    struct Node {
        QString name;
        int parent = -1;
        int row = 0;
        int file = -1; // index in files, -1 for a folder (and the root)
        double size = 0;
        int leaves = 0;  // files under (1 for a file)
        int checked = 0; // checked files under
        QList<int> children;
    };
    int nodeOf(const QModelIndex &index) const { return index.isValid() ? int(index.internalId()) : 0; }
    QModelIndex indexOfNode(int node) const;
    void recount();
    void arrange(); // orders every node's children by sortOrder_ and renumbers their rows
    void apply(const std::function<bool(int file, bool checked)> &rule);

    QVariantList filesIn_;
    QList<Node> nodes_;     // 0 is the invisible root
    QList<int> fileNodes_;  // file index -> node
    QList<bool> fileChecked_;
    SortOrder sortOrder_ = FoldersFirst;
};

} // namespace hxui
