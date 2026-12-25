// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QCryptographicHash>
#include <QFile>
#include <QNetworkAccessManager>
#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QUrl>

class QNetworkReply;

/// Updates of the launcher itself, from its GitHub releases.
/// Knows nothing about the modpack; that is Modpack.
class Updater : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString state READ state NOTIFY changed)
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(QString latest READ latest NOTIFY changed)
    Q_PROPERTY(QString notes READ notes NOTIFY changed)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(QString error READ error NOTIFY changed)

   public:
    struct Release {
        QString version;
        QString notes;
        QUrl page;
        QUrl setup;
        qint64 size = 0;
        QByteArray sha256;
    };

    explicit Updater(QObject* parent = nullptr);
    ~Updater() override;

    /// True when `candidate` is a later version than `current`; both like "1.2.0" or "v1.2".
    static bool isNewer(const QString& candidate, const QString& current);
    /// Reads GitHub's "latest release" answer. Empty version when it is not usable.
    /// `suffix` is how the file for this system ends; without one there is nothing to download, only a page to open.
    static Release parseRelease(const QByteArray& json, const QString& suffix);
    /// "setup.exe" on Windows, ".AppImage" when running as one, otherwise empty.
    static QString downloadSuffix();

    QString state() const { return m_state; }
    static QString version();
    QString latest() const { return m_release.version; }
    QString notes() const { return m_release.notes; }
    double progress() const { return m_progress; }
    QString error() const { return m_error; }

    Q_INVOKABLE void check(bool byHand);
    Q_INVOKABLE void download();
    Q_INVOKABLE void install();

   signals:
    void changed();
    void progressChanged();
    /// The new version is about to start and waits for this process to end.
    void readyToQuit();

   private:
    void setState(const QString& state);
    void fail(const QString& reason);
    void onDownloaded(QNetworkReply* reply);

    QNetworkAccessManager m_network;
    QPointer<QNetworkReply> m_reply;
    QTimer m_recheck;
    QString m_state = "idle";
    Release m_release;
    QString m_error;
    double m_progress = 0;
    QFile m_file;
    QCryptographicHash m_hash{ QCryptographicHash::Sha256 };
};
