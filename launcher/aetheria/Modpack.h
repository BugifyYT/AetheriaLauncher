// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QDateTime>
#include <QNetworkAccessManager>
#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QVariantList>
#include <optional>

#include "aetheria/AetheriaModpackTask.h"

class MinecraftInstance;
class QNetworkReply;

/// Installing, updating and repairing the Aetheria modpack.
/// Knows nothing about updates of the launcher itself; that is Updater.
class Modpack : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString phase READ phase NOTIFY changed)
    Q_PROPERTY(QString job READ job NOTIFY changed)
    Q_PROPERTY(bool updateAvailable READ updateAvailable NOTIFY changed)
    Q_PROPERTY(bool checking READ checking NOTIFY changed)
    Q_PROPERTY(QString checkError READ checkError NOTIFY changed)
    Q_PROPERTY(QString lastChecked READ lastChecked NOTIFY lastCheckedChanged)
    Q_PROPERTY(QString version READ version NOTIFY changed)
    Q_PROPERTY(QString latestVersion READ latestVersion NOTIFY changed)
    Q_PROPERTY(QString mcVersion READ mcVersion NOTIFY changed)
    Q_PROPERTY(QString fabricVersion READ fabricVersion NOTIFY changed)
    Q_PROPERTY(QString changelog READ changelog NOTIFY changed)
    Q_PROPERTY(int modCount READ modCount NOTIFY modsChanged)
    Q_PROPERTY(double downloadSize READ downloadSize NOTIFY changed)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY progressChanged)
    Q_PROPERTY(bool canCancel READ canCancel NOTIFY progressChanged)
    Q_PROPERTY(QVariantList mods READ mods NOTIFY modsChanged)

   public:
    explicit Modpack(QObject* parent);
    ~Modpack() override;

    /// The installed Aetheria instance, or null.
    MinecraftInstance* instance() const;

    QString phase() const;
    bool working() const { return m_task != nullptr; }
    QString job() const { return m_job; }
    bool updateAvailable() const;
    bool checking() const { return m_reply != nullptr || m_verifying; }
    QString checkError() const { return m_checkError; }
    QString lastChecked() const;
    QString version() const;
    QString latestVersion() const { return m_manifest ? m_manifest->version : QString(); }
    QString mcVersion() const;
    QString fabricVersion() const;
    QString changelog() const { return m_manifest ? m_manifest->changelog.trimmed() : QString(); }
    int modCount() const { return int(m_mods.size()); }
    double downloadSize() const { return double(m_downloadSize); }
    double progress() const { return m_progress; }
    QString statusText() const { return m_statusText; }
    bool canCancel() const;
    QVariantList mods() const { return m_mods; }

    Q_INVOKABLE void install();
    Q_INVOKABLE void update();
    Q_INVOKABLE void repair();
    Q_INVOKABLE void cancel();
    /// Asked for by hand, so it also looks for missing files.
    Q_INVOKABLE void check();
    void checkQuietly();

   signals:
    void changed();
    void modsChanged();
    void progressChanged();
    void lastCheckedChanged();
    void repairOffered();

    void installed();
    void failed(const QString& title, const QString& reason);
    void done(const QString& text);

   private:
    void fetchManifest(bool byHand);
    void onManifest(QNetworkReply* reply, bool byHand);
    void begin(const QString& job);
    void finish(bool succeeded, const QString& reason);
    void findInstance();
    void loadMods();
    void measureDownload();
    void lookForDamage();
    void removeRetiredFiles(const AetheriaManifest& manifest);
    void rememberFiles(const AetheriaManifest& manifest);

    QNetworkAccessManager m_network;
    QPointer<QNetworkReply> m_reply;
    QTimer m_recheck;
    QTimer m_minute;
    QDateTime m_checkedAt;
    std::optional<AetheriaManifest> m_manifest;
    QString m_instanceId;
    QString m_checkError;
    bool m_verifying = false;
    qint64 m_downloadSize = 0;
    int m_sizeRequest = 0;
    QVariantList m_mods;
    int m_modsRequest = 0;

    Task* m_task = nullptr;
    QPointer<AetheriaModpackTask> m_packTask;
    QString m_job;
    double m_progress = 0;
    QString m_statusText;
};
