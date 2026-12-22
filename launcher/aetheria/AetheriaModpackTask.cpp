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

#include "AetheriaModpackTask.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QTimer>

#include "Application.h"
#include "FileSystem.h"
#include "InstanceList.h"
#include "minecraft/LaunchProfile.h"
#include "minecraft/Library.h"
#include "minecraft/MinecraftInstance.h"
#include "minecraft/MinecraftLoadAndCheck.h"
#include "minecraft/PackProfile.h"
#include "settings/INISettingsObject.h"
#include "settings/SettingsObject.h"
#include "tasks/SequentialTask.h"
#include "net/ApiRequest.h"
#include "net/ChecksumValidator.h"
#include "net/Request.h"
#include "net/SizeValidator.h"

namespace {

const QString AETHERIA_MANIFEST_URL =
    "https://github.com/BugifyYT/AetheriaPrivateModpack/releases/download/manifest/manifest.json";
const QString AETHERIA_FILES_BASE =
    "https://github.com/BugifyYT/AetheriaPrivateModpack/releases/download/files";

const QString AETHERIA_INSTANCE_NAME = "Aetheria";
const QString FABRIC_LOADER_UID = "net.fabricmc.fabric-loader";
constexpr int kMaxManifestAttempts = 3;

bool isOfflineNetworkError(QNetworkReply::NetworkError error)
{
    switch (error) {
        case QNetworkReply::HostNotFoundError:
        case QNetworkReply::NetworkSessionFailedError:
        case QNetworkReply::TemporaryNetworkFailureError:
        case QNetworkReply::UnknownNetworkError:
        case QNetworkReply::ConnectionRefusedError:
        case QNetworkReply::RemoteHostClosedError:
        case QNetworkReply::TimeoutError:
        case QNetworkReply::ProxyConnectionRefusedError:
        case QNetworkReply::ProxyConnectionClosedError:
        case QNetworkReply::ProxyNotFoundError:
        case QNetworkReply::ProxyTimeoutError:
        case QNetworkReply::UnknownProxyError:
            return true;
        default:
            return false;
    }
}

QString formatProblems(QStringList problems, int maxItems = 20)
{
    if (problems.size() > maxItems) {
        const int extra = problems.size() - maxItems;
        problems = problems.mid(0, maxItems);
        problems.append(QObject::tr("... and %1 more").arg(extra));
    }
    return problems.join("\n");
}

}  // namespace

AetheriaModpackTask::AetheriaModpackTask(const QString& stagingPath, SettingsObject* globalSettings, QWidget* parent)
    : m_parent(parent), m_globalSettings(globalSettings)
{
    setParentSettings(globalSettings);
    setStagingPath(stagingPath);

    m_manifestRetryTimer.setSingleShot(true);
    connect(&m_manifestRetryTimer, &QTimer::timeout, this, &AetheriaModpackTask::fetchManifest);
}

AetheriaModpackTask::~AetheriaModpackTask()
{
    m_manifestRetryTimer.stop();
    if (m_downloadJob) {
        m_downloadJob->disconnect(this);
        m_downloadJob->abort();
        delete m_downloadJob;
        m_downloadJob = nullptr;
    }
    if (m_manifestReply) {
        m_manifestReply->disconnect(this);
        m_manifestReply->abort();
        m_manifestReply->deleteLater();
        m_manifestReply = nullptr;
    }
}

bool AetheriaModpackTask::abort()
{
    if (!canAbort()) {
        return false;
    }
    m_aborted = true;
    m_manifestRetryTimer.stop();
    if (m_manifestReply) {
        m_manifestReply->disconnect(this);
        m_manifestReply->abort();
        m_manifestReply->deleteLater();
        m_manifestReply = nullptr;
    }
    if (m_downloadJob) {
        m_downloadJob->disconnect(this);
        m_downloadJob->abort();
    }
    if (m_gameFilesTask) {
        m_gameFilesTask->disconnect(this);
        m_gameFilesTask->abort();
    }
    if (isRunning()) {
        emitAborted();
    }
    return true;
}

void AetheriaModpackTask::executeTask()
{
    setStatus(tr("Fetching Aetheria modpack manifest..."));
    setProgress(0, 0);
    setAbortable(true);

    // If updating an existing instance, set override so the staged instance replaces it
    if (!m_instanceIdToOverride.isEmpty()) {
        setOverride(true, m_instanceIdToOverride);
    }

    m_manifestAttempts = 0;
    fetchManifest();
}

void AetheriaModpackTask::fetchManifest()
{
    if (m_aborted) {
        return;
    }

    m_manifestAttempts++;
    if (m_manifestAttempts > 1) {
        setStatus(tr("Fetching Aetheria modpack manifest (attempt %1 of %2)...").arg(m_manifestAttempts).arg(kMaxManifestAttempts));
    } else {
        setStatus(tr("Fetching Aetheria modpack manifest..."));
    }

    QNetworkRequest request{QUrl(AETHERIA_MANIFEST_URL)};
    request.setRawHeader("User-Agent", "Aetheria-Launcher");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setTransferTimeout(30000);

    m_manifestReply = m_networkManager.get(request);
    connect(m_manifestReply, &QNetworkReply::finished, this, &AetheriaModpackTask::onManifestReplyFinished);
}

void AetheriaModpackTask::onManifestReplyFinished()
{
    QNetworkReply* reply = m_manifestReply;
    m_manifestReply = nullptr;
    if (!reply) {
        return;
    }
    reply->deleteLater();

    if (m_aborted) {
        return;
    }

    const auto netError = reply->error();
    const int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (netError != QNetworkReply::NoError || httpStatus != 200) {
        QString errorText;
        if (netError != QNetworkReply::NoError) {
            errorText = reply->errorString();
            if (httpStatus > 0) {
                errorText += QString(" (HTTP %1)").arg(httpStatus);
            }
        } else {
            errorText = tr("HTTP %1").arg(httpStatus);
        }

        const bool retryable = httpStatus != 404 && httpStatus != 403 && httpStatus != 401;
        if (m_manifestAttempts < kMaxManifestAttempts && retryable) {
            const int delayMs = 1500 * m_manifestAttempts;
            setStatus(tr("Manifest download failed (%1). Retrying in %2 s (attempt %3 of %4)...")
                          .arg(errorText)
                          .arg(delayMs / 1000)
                          .arg(m_manifestAttempts + 1)
                          .arg(kMaxManifestAttempts));
            m_manifestRetryTimer.start(delayMs);
            return;
        }

        QString message = tr("Failed to download the Aetheria modpack manifest: %1").arg(errorText);
        if ((netError != QNetworkReply::NoError && isOfflineNetworkError(netError)) || httpStatus == 0) {
            message = tr("An Internet connection is required for the first installation of Aetheria.\n\n") + message;
        }
        emitDownloadError(message);
        return;
    }

    const QByteArray data = reply->readAll();
    auto parseResult = parseManifest(data);
    if (!parseResult) {
        emitDownloadError(tr("Failed to parse the Aetheria modpack manifest: %1").arg(parseResult.error()));
        return;
    }

    m_manifest = parseResult.value();
    if (m_manifest.mcVersion.trimmed().isEmpty() || m_manifest.fabricVersion.trimmed().isEmpty()) {
        emitDownloadError(tr("The Aetheria modpack manifest is missing the Minecraft or Fabric version."));
        return;
    }

    setStatus(tr("Preparing Aetheria installation (Minecraft %1 + Fabric %2)...")
                  .arg(m_manifest.mcVersion, m_manifest.fabricVersion));

    // Create the Minecraft instance with pack profile components
    createAetheriaInstance(m_manifest);

    // Set original name so instance directory isn't "(1)"
    setOriginalName(AETHERIA_INSTANCE_NAME, m_manifest.version);

    startDownloads();
}

Result<AetheriaManifest> AetheriaModpackTask::parseManifest(const QByteArray& jsonData)
{
    QJsonDocument doc = QJsonDocument::fromJson(jsonData);
    if (doc.isNull() || !doc.isObject()) {
        return std::unexpected("Invalid manifest JSON");
    }

    QJsonObject root = doc.object();
    AetheriaManifest manifest;

    if (root.contains("version") && root["version"].isString()) {
        manifest.version = root["version"].toString();
    } else {
        return std::unexpected("Manifest missing 'version' field");
    }

    if (root.contains("mcVersion") && root["mcVersion"].isString()) {
        manifest.mcVersion = root["mcVersion"].toString();
    }

    if (root.contains("fabricVersion") && root["fabricVersion"].isString()) {
        manifest.fabricVersion = root["fabricVersion"].toString();
    } else {
        return std::unexpected("Manifest missing 'fabricVersion' field");
    }

    if (root.contains("changelog") && root["changelog"].isString()) {
        manifest.changelog = root["changelog"].toString();
    }

    if (root.contains("files") && root["files"].isArray()) {
        QJsonArray filesArray = root["files"].toArray();
        for (const QJsonValue& fileVal : filesArray) {
            if (!fileVal.isObject()) {
                continue;
            }
            QJsonObject fileObj = fileVal.toObject();

            AetheriaFile file;
            if (fileObj.contains("path") && fileObj["path"].isString()) {
                file.path = fileObj["path"].toString();
            } else {
                continue;  // Skip files without a path
            }

            if (fileObj.contains("sha256") && fileObj["sha256"].isString()) {
                file.hash = QByteArray::fromHex(fileObj["sha256"].toString().toUtf8());
                if (file.hash.isEmpty()) {
                    continue;  // Skip files with invalid hash
                }
            }

            if (fileObj.contains("url") && fileObj["url"].isString()) {
                file.url = QUrl(fileObj["url"].toString());
            }
            if (!file.url.isValid() || file.url.isEmpty()) {
                // Construct URL from files base + percent-encoded path
                const QString encodedPath = QString::fromLatin1(QUrl::toPercentEncoding(file.path, "/"));
                file.url = QUrl(AETHERIA_FILES_BASE + "/" + encodedPath);
            }

            if (fileObj.contains("size") && fileObj["size"].isDouble()) {
                file.size = fileObj["size"].toInteger();
            }

            file.required = fileObj.value("required").toBool(true);

            manifest.files.append(file);
        }
    }

    return manifest;
}

Result<QString> AetheriaModpackTask::validateFilePath(const QString& path) const
{
    // Reject empty paths
    if (path.isEmpty()) {
        return std::unexpected("Empty file path");
    }

    // Normalize path separators
    QString normalized = path;
    normalized.replace("\\", "/");

    // Reject paths that escape the instance directory (traversal)
    if (normalized.startsWith("/") || normalized.startsWith("..") ||
        normalized.contains("../") || normalized.contains("..\\")) {
        return std::unexpected(QString("Path traversal detected: %1").arg(path));
    }

    // Reject absolute paths
    if (QFileInfo(normalized).isAbsolute()) {
        return std::unexpected(QString("Absolute path not allowed: %1").arg(path));
    }

    // Reject executables
    QString lower = normalized.toLower();
    if (lower.endsWith(".exe") || lower.endsWith(".bat") || lower.endsWith(".cmd") ||
        lower.endsWith(".com") || lower.endsWith(".ps1") || lower.endsWith(".sh")) {
        return std::unexpected(QString("Executable file not allowed: %1").arg(path));
    }

    return normalized;
}

bool AetheriaModpackTask::isExistingFileValid(const AetheriaFile& file, const QString& filePath) const
{
    const QFileInfo fileInfo(filePath);
    if (!fileInfo.exists() || !fileInfo.isFile() || fileInfo.size() <= 0) {
        return false;
    }
    if (file.size > 0 && fileInfo.size() != file.size) {
        return false;
    }
    if (!file.hash.isEmpty()) {
        QFile localFile(filePath);
        if (!localFile.open(QIODevice::ReadOnly)) {
            return false;
        }
        QCryptographicHash hash(file.hashAlgorithm);
        if (!hash.addData(&localFile)) {
            return false;
        }
        return hash.result() == file.hash;
    }
    return true;
}

void AetheriaModpackTask::startDownloads()
{
    if (m_aborted) {
        return;
    }

    // Validate every path before starting any download.
    for (const auto& file : m_manifest.files) {
        auto pathResult = validateFilePath(file.path);
        if (!pathResult) {
            emitDownloadError(QString("Invalid file path in the Aetheria modpack manifest: %1").arg(pathResult.error()));
            return;
        }
    }

    if (m_manifest.files.isEmpty()) {
        setStatus(tr("No modpack files listed in manifest, downloading game files..."));
        startGameFilesDownload();
        return;
    }

    m_skippedFiles = 0;
    m_totalDownloadSteps = 0;

    m_downloadJob = new NetJob(tr("Aetheria Modpack Download"), APPLICATION->network());
    m_downloadJob->setAskRetry(false);

    // Modpack paths in the manifest are relative to the Minecraft game directory (instance/minecraft).
    const QString gameRoot = FS::PathCombine(m_stagingPath, "minecraft");
    int addedActions = 0;
    for (auto& file : m_manifest.files) {
        auto pathResult = validateFilePath(file.path);
        if (!pathResult) {
            emitDownloadError(QString("Invalid file path in the Aetheria modpack manifest: %1").arg(pathResult.error()));
            return;
        }

        const QString filePath = FS::PathCombine(gameRoot, pathResult.value());

        // Skip if the file already exists and matches the manifest size and hash.
        if (isExistingFileValid(file, filePath)) {
            qDebug() << "Skipping already-downloaded file:" << file.path;
            file.downloaded = true;
            m_skippedFiles++;
            continue;
        }

        // Ensure parent directory exists
        const QString parentDir = QFileInfo(filePath).absolutePath();
        QDir().mkpath(parentDir);

        auto dl = Net::ApiRequest::makeFile(file.url, filePath, Net::Request::Option::AutoRetry);
        if (!file.hash.isEmpty()) {
            dl->addValidator(new Net::ChecksumValidator(file.hashAlgorithm, file.hash));
        }
        if (file.size > 0) {
            dl->addValidator(new Net::SizeValidator(file.size));
        }
        m_downloadJob->addNetAction(dl);
        addedActions++;
    }

    m_totalDownloadSteps = m_skippedFiles + addedActions;
    if (addedActions == 0) {
        delete m_downloadJob;
        m_downloadJob = nullptr;
        setProgress(m_totalDownloadSteps, m_totalDownloadSteps);
        setStatus(tr("All modpack files are already present, downloading game files..."));
        startGameFilesDownload();
        return;
    }

    connect(m_downloadJob, &NetJob::succeeded, this, [this]() {
        if (m_aborted) {
            return;
        }
        setProgress(m_totalDownloadSteps, m_totalDownloadSteps);
        setDetails(QString());
        setStatus(tr("Modpack files downloaded, downloading game libraries and assets..."));
        startGameFilesDownload();
    });
    connect(m_downloadJob, &NetJob::failed, this, &AetheriaModpackTask::onPackDownloadFailed);
    connect(m_downloadJob, &NetJob::aborted, this, [this]() {
        if (m_aborted) {
            return;
        }
        m_aborted = true;
        if (isRunning()) {
            emitAborted();
        }
    });
    connect(m_downloadJob, &NetJob::progress, this, &AetheriaModpackTask::onPackDownloadProgress);
    connect(m_downloadJob, &NetJob::stepProgress, this, &AetheriaModpackTask::onPackDownloadStepProgress);

    setProgress(m_skippedFiles, m_totalDownloadSteps);
    setStatus(tr("Downloading modpack files (%1 of %2)...").arg(m_skippedFiles).arg(m_totalDownloadSteps));
    m_downloadJob->start();
}

void AetheriaModpackTask::onPackDownloadProgress(qint64 current, qint64 total)
{
    Q_UNUSED(total);
    if (m_aborted || m_totalDownloadSteps <= 0) {
        return;
    }
    const qint64 done = qMin<qint64>(m_skippedFiles + current, m_totalDownloadSteps);
    setProgress(done, m_totalDownloadSteps);
    setStatus(tr("Downloading modpack files (%1 of %2)...").arg(done).arg(m_totalDownloadSteps));
}

void AetheriaModpackTask::onPackDownloadStepProgress(const TaskStepProgress& step)
{
    if (m_aborted || step.state != TaskStepState::Running) {
        return;
    }
    QStringList lines;
    if (!step.status.isEmpty()) {
        lines.append(step.status);
    }
    if (!step.details.isEmpty()) {
        lines.append(step.details);
    }
    if (!lines.isEmpty()) {
        setDetails(lines.join("\n"));
    }
}

void AetheriaModpackTask::onPackDownloadFailed(const QString& reason)
{
    if (m_aborted) {
        return;
    }

    QStringList failures;
    bool offline = false;
    if (m_downloadJob) {
        for (auto* request : m_downloadJob->getFailedActions()) {
            if (!request) {
                continue;
            }
            if (isOfflineNetworkError(request->error())) {
                offline = true;
            }
            QString requestError = request->failReason();
            if (requestError.isEmpty()) {
                requestError = request->errorString();
            }
            failures.append(QString(" - %1 (%2)").arg(request->url().toString(), requestError));
            if (failures.size() >= 10) {
                break;
            }
        }
    }

    QString message = tr("Failed to download the Aetheria modpack files: %1").arg(reason);
    if (!failures.isEmpty()) {
        message += "\n\n" + failures.join("\n");
    }
    if (offline) {
        message = tr("An Internet connection is required for the first installation of Aetheria.\n\n") + message;
    }
    emitDownloadError(message);
}

void AetheriaModpackTask::startGameFilesDownload()
{
    if (m_aborted) {
        return;
    }
    if (!m_newInstance) {
        emitDownloadError(tr("Internal error: the Aetheria instance was not created."));
        return;
    }

    // Use Prism's existing metadata loading and update pipeline:
    // MinecraftLoadAndCheck(Online) resolves the component list, then
    // FoldersTask, LibrariesTask, LegacyFMLLibrariesTask and AssetUpdateTask
    // download every required file.
    auto updateTasks = m_newInstance->createUpdateTask();
    if (updateTasks.isEmpty()) {
        emitDownloadError(tr("No game file update tasks are available for this instance."));
        return;
    }

    QList<Task::Ptr> steps;
    steps.append(makeShared<MinecraftLoadAndCheck>(m_newInstance.get(), Net::Mode::Online));
    for (const auto& updateTask : updateTasks) {
        steps.append(updateTask);
    }

    const int totalSteps = steps.size();
    QHash<QUuid, int> stepIndices;
    for (int i = 0; i < steps.size(); ++i) {
        stepIndices.insert(steps[i]->getUid(), i);
    }

    auto task = makeShared<SequentialTask>();
    for (const auto& step : steps) {
        task->addTask(step);
    }

    connect(task.get(), &Task::stepProgress, this, [this, stepIndices, totalSteps](const TaskStepProgress& step) {
        if (m_aborted) {
            return;
        }
        const int index = stepIndices.value(step.uid, -1);
        if (index < 0 || step.state != TaskStepState::Running) {
            return;
        }
        QStringList lines;
        if (!step.status.isEmpty()) {
            lines.append(step.status);
        }
        if (!step.details.isEmpty()) {
            lines.append(step.details);
        }
        if (!lines.isEmpty()) {
            setDetails(lines.join("\n"));
        }
        if (!step.status.isEmpty()) {
            setStatus(step.status);
        } else {
            setStatus(tr("Downloading game files (step %1 of %2)...").arg(index + 1).arg(totalSteps));
        }
        double fraction = 0.0;
        if (step.total > 0 && step.current >= 0) {
            fraction = qBound(0.0, static_cast<double>(step.current) / static_cast<double>(step.total), 1.0);
        }
        setProgress(static_cast<qint64>((index + fraction) * 1000.0), static_cast<qint64>(totalSteps) * 1000);
    });
    connect(task.get(), &Task::finished, this, &AetheriaModpackTask::onGameFilesFinished);

    setStatus(tr("Downloading game libraries and assets..."));
    setDetails(tr("Preparing Minecraft %1 + Fabric %2").arg(m_manifest.mcVersion, m_manifest.fabricVersion));
    setProgress(0, static_cast<qint64>(totalSteps) * 1000);

    m_gameFilesTask = task;
    m_gameFilesTask->start();
}

void AetheriaModpackTask::onGameFilesFinished()
{
    if (m_aborted) {
        if (isRunning()) {
            emitAborted();
        }
        return;
    }

    if (!m_gameFilesTask || !m_gameFilesTask->wasSuccessful()) {
        QString reason = m_gameFilesTask ? m_gameFilesTask->failReason() : tr("Unknown error");
        if (reason.trimmed().isEmpty()) {
            reason = tr("Game file download failed");
        }
        const QString message =
            tr("An Internet connection is required for the first installation of Aetheria so that Minecraft, Fabric and all required "
               "libraries and assets can be downloaded.\n\nCould not download all required game files: %1")
                .arg(reason);
        emitDownloadError(message);
        return;
    }

    verifyInstallationAndFinish();
}

void AetheriaModpackTask::verifyInstallationAndFinish()
{
    if (m_aborted) {
        return;
    }
    if (!m_newInstance) {
        emitDownloadError(tr("Internal error: the Aetheria instance was not created."));
        return;
    }

    setStatus(tr("Verifying downloaded game files..."));
    setDetails(QString());

    // Verify that every modpack file from the manifest is present and matches its hash/size.
    const QString gameRoot = FS::PathCombine(m_stagingPath, "minecraft");
    QStringList packProblems;
    for (const auto& file : m_manifest.files) {
        auto pathResult = validateFilePath(file.path);
        if (!pathResult) {
            packProblems.append(tr("%1 (invalid path)").arg(file.path));
            continue;
        }
        const QString filePath = FS::PathCombine(gameRoot, pathResult.value());
        if (!isExistingFileValid(file, filePath)) {
            packProblems.append(tr("%1 (missing or invalid)").arg(file.path));
        }
    }
    if (!packProblems.isEmpty()) {
        emitDownloadError(tr("Aetheria installation is incomplete: %1 modpack file(s) are missing or invalid:\n%2\n\n"
                             "Please check your Internet connection and try again.")
                              .arg(packProblems.size())
                              .arg(formatProblems(packProblems)));
        return;
    }

    // Persist the resolved component list (Minecraft, Fabric Loader, Intermediary, LWJGL 3)
    // before the staged instance is committed.
    m_newInstance->saveNow();

    const auto profile = m_newInstance->getPackProfile()->getProfile();
    if (!profile) {
        emitDownloadError(tr("Could not load the Aetheria version profile after downloading game files."));
        return;
    }

    const QStringList problems = profile->verifyLibraryFiles(m_newInstance->runtimeContext(), m_newInstance->getLocalLibraryPath(),
                                                             m_newInstance->jarModsDir(), true);
    if (!problems.isEmpty()) {
        emitDownloadError(tr("Aetheria installation is incomplete: %1 required library file(s) are missing or invalid:\n%2\n\n"
                             "Please check your Internet connection and try again.")
                              .arg(problems.size())
                              .arg(formatProblems(problems)));
        return;
    }

    setProgress(1000, 1000);
    setDetails(QString());
    setStatus(tr("Aetheria installation complete"));
    emitSucceeded();
}

void AetheriaModpackTask::createAetheriaInstance(const AetheriaManifest& manifest)
{
    QString configPath = FS::PathCombine(m_stagingPath, "instance.cfg");
    // When updating or repairing an existing instance, start from its settings so
    // Java configuration, memory settings, etc. are preserved across the override.
    if (!m_instanceIdToOverride.isEmpty()) {
        if (auto* existing = APPLICATION->instances()->getInstanceById(m_instanceIdToOverride)) {
            const QString existingConfig = FS::PathCombine(existing->instanceRoot(), "instance.cfg");
            if (QFile::exists(existingConfig) && QFile::copy(existingConfig, configPath)) {
                qDebug() << "Preserved existing instance settings for Aetheria update/repair";
            }
        }
    }
    auto instanceSettings = std::make_unique<INISettingsObject>(configPath);
    m_newInstance = std::make_unique<MinecraftInstance>(m_globalSettings,
                                                        std::move(instanceSettings),
                                                        m_stagingPath);

    auto* components = m_newInstance->getPackProfile();
    components->buildingFromScratch();
    components->setComponentVersion("net.minecraft", manifest.mcVersion, true);

    if (!manifest.fabricVersion.isEmpty()) {
        components->setComponentVersion(FABRIC_LOADER_UID, manifest.fabricVersion);
    }

    m_newInstance->setName(AETHERIA_INSTANCE_NAME);
    m_newInstance->setIconKey("fabric");

    m_newInstance->setManagedPack("aetheria", "AetheriaPrivateModpack", AETHERIA_INSTANCE_NAME,
                                  manifest.version, manifest.version);

    // Save the pack profile so components are persisted
    m_newInstance->saveNow();
}

void AetheriaModpackTask::emitDownloadError(const QString& reason)
{
    qCritical() << "Aetheria download error:" << reason;
    if (isRunning()) {
        emitFailed(reason);
    }
}
