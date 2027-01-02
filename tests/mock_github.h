// A tiny HTTP/1.1 server standing in for github.com and api.github.com (HXUI_GITHUB_BASE=base()): each path gets a
// status, headers and a body; every request line and its headers are kept, so a test can say which endpoints were
// asked and with what (If-None-Match, HEAD). One request per connection.
#pragma once

#include <memory>

#include <QHash>
#include <QList>
#include <QTcpServer>
#include <QTcpSocket>

struct MockAnswer {
    int status = 200;
    QList<QPair<QByteArray, QByteArray>> headers;
    QByteArray body;
};

class MockGitHub : public QObject {
public:
    QHash<QByteArray, MockAnswer> routes; // path (with query) -> answer; anything else is a 404
    QList<QByteArray> requests;           // "GET /o/r/releases.atom\r\nheaders..." in arrival order

    MockGitHub() {
        server_.listen(QHostAddress::LocalHost);
        connect(&server_, &QTcpServer::newConnection, this, [this] {
            QTcpSocket *s = server_.nextPendingConnection();
            auto buf = std::make_shared<QByteArray>();
            connect(s, &QTcpSocket::readyRead, s, [this, s, buf] {
                *buf += s->readAll();
                if (!buf->contains("\r\n\r\n"))
                    return;
                requests << buf->left(buf->indexOf("\r\n\r\n"));
                const QList<QByteArray> line = buf->left(buf->indexOf("\r\n")).split(' ');
                const bool head = line.value(0) == "HEAD";
                const MockAnswer a = routes.value(line.value(1), MockAnswer{404, {}, "not found"});
                QByteArray out = "HTTP/1.1 " + QByteArray::number(a.status) + " X\r\nConnection: close\r\n";
                for (const auto &[k, v] : a.headers)
                    out += k + ": " + v + "\r\n";
                if (a.status != 304)
                    out += "Content-Length: " + QByteArray::number(a.body.size()) + "\r\n";
                out += "\r\n";
                if (!head && a.status != 304)
                    out += a.body;
                s->write(out);
                s->disconnectFromHost();
            });
            connect(s, &QTcpSocket::disconnected, s, &QObject::deleteLater);
        });
    }
    QByteArray base() const { return "http://127.0.0.1:" + QByteArray::number(server_.serverPort()); }
    // how many requests started with `prefix` ("GET /api/", "HEAD /o/r/releases/latest")
    int count(const QByteArray &prefix) const {
        int n = 0;
        for (const QByteArray &r : requests)
            n += r.startsWith(prefix);
        return n;
    }

private:
    QTcpServer server_;
};
