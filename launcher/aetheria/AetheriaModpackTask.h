// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Aetheria Launcher - Minecraft Launcher
 *  Copyright (C) 2026 Aetheria Contributors
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License
 *  along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

#pragma once

#include <QCryptographicHash>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QString>
#include <QTimer>
#include <QUrl>
#include <QVector>

#include "BaseInstance.h"
#include "InstanceTask.h"
#include "Result.h"
#include "settings/SettingsObject.h"
#include "net/NetJob.h"

class MinecraftInstance;

struct AetheriaFile {
    QString path;
    QCryptographicHash::Algorithm hashAlgorithm = QCryptographicHash::Sha256;
    QByteArray hash;
    QUrl url;
    qint64 size = 0;
    bool required = true;
    bool downloaded = false;
};

struct AetheriaManifest {
    QString version;
    QString mcVersion = "1.21.11";
    QString fabricVersion;
    QString changelog;
    QVector<AetheriaFile> files;
};

class AetheriaModpackTask final : public InstanceTask {
    Q_OBJECT

   public:
    AetheriaModpackTask(const QString& stagingPath, SettingsObject* globalSettings, QWidget* parent);
    ~AetheriaModpackTask() override;

    bool abort() override;

    void executeTask() override;

    /// Set the existing instance ID to override during update
    void setOverrideTarget(const QString& instanceId) { m_instanceIdToOverride = instanceId; }

   private slots:
    void fetchManifest();
    void onManifestReplyFinished();
    void onPackDownloadProgress(qint64 current, qint64 total);
    void onPackDownloadStepProgress(const TaskStepProgress& step);
    void onPackDownloadFailed(const QString& reason);
    void onGameFilesFinished();

   private:
    Result<AetheriaManifest> parseManifest(const QByteArray& jsonData);
    Result<QString> validateFilePath(const QString& path) const;
    bool isExistingFileValid(const AetheriaFile& file, const QString& filePath) const;
    void startDownloads();
    void startGameFilesDownload();
    void verifyInstallationAndFinish();
    void createAetheriaInstance(const AetheriaManifest& manifest);
    void emitDownloadError(const QString& reason);

    QWidget* m_parent = nullptr;
    SettingsObject* m_globalSettings = nullptr;
    QNetworkAccessManager m_networkManager;
    QTimer m_manifestRetryTimer;

    AetheriaManifest m_manifest;
    std::unique_ptr<MinecraftInstance> m_newInstance;
    NetJob* m_downloadJob = nullptr;
    QNetworkReply* m_manifestReply = nullptr;
    int m_manifestAttempts = 0;
    int m_skippedFiles = 0;
    int m_totalDownloadSteps = 0;
    bool m_aborted = false;
    QString m_instanceIdToOverride;
};
