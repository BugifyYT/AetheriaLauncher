// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/Modpack.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QSaveFile>
#include <QtConcurrentRun>

#include "Application.h"
#include "FileSystem.h"
#include "InstanceList.h"
#include "minecraft/LaunchProfile.h"
#include "minecraft/MinecraftInstance.h"
#include "minecraft/PackProfile.h"
#include "minecraft/mod/Mod.h"
#include "minecraft/mod/tasks/LocalModParseTask.h"

namespace {
constexpr int kRecheckMs = 30 * 60 * 1000;
const QString kFileList = "aetheria-files.json";

/// "sodium-fabric-0.6.9+mc1.21.11.jar" reads better as "Sodium".
QString nameFromFile(const QString& file)
{
    static const QRegularExpression noise(R"((?:[-_+. ]?(?:mc|v)?\d+(?:[.x]\d*)*.*$)|(?:[-_](?:fabric|quilt|forge|neoforge|merged|all)\b))",
                                          QRegularExpression::CaseInsensitiveOption);
    QString base = QFileInfo(file).completeBaseName();
    QString name = base;
    name.remove(noise);
    name.replace(QRegularExpression("[-_]+"), " ");
    name = name.trimmed();
    if (name.isEmpty()) {
        return base;
    }
    name[0] = name[0].toUpper();
    return name;
}

struct ModEntry {
    QString name;
    QString file;
    qint64 size;
};

QVariantList toVariants(QList<ModEntry> entries)
{
    std::ranges::sort(entries, [](const ModEntry& a, const ModEntry& b) { return a.name.compare(b.name, Qt::CaseInsensitive) < 0; });
    QVariantList out;
    for (const auto& e : entries) {
        out.append(QVariantMap{ { "name", e.name }, { "file", e.file }, { "size", double(e.size) } });
    }
    return out;
}
}  // namespace

Modpack::Modpack(QObject* parent) : QObject(parent)
{
    connect(APPLICATION->instances(), &InstanceList::instancesChanged, this, &Modpack::findInstance);
    m_recheck.callOnTimeout(this, &Modpack::checkQuietly);
    m_recheck.start(kRecheckMs);
    m_minute.callOnTimeout(this, &Modpack::lastCheckedChanged);
    m_minute.start(60 * 1000);
    findInstance();
    loadMods();
}

Modpack::~Modpack()
{
    if (m_task) {
        m_task->disconnect(this);
        m_task->abort();
        delete m_task;
        APPLICATION->updateIsRunning(false);
    }
    if (m_reply) {
        m_reply->disconnect(this);
        m_reply->abort();
    }
}

MinecraftInstance* Modpack::instance() const
{
    return m_instanceId.isEmpty() ? nullptr : APPLICATION->instances()->getInstanceById(m_instanceId);
}

void Modpack::findInstance()
{
    const QString before = m_instanceId;
    m_instanceId.clear();
    auto* list = APPLICATION->instances();
    for (int i = 0; i < list->count(); ++i) {
        if (list->at(i)->getManagedPackType() == "aetheria") {
            m_instanceId = list->at(i)->id();
            break;
        }
    }
    if (m_instanceId != before) {
        if (auto* inst = instance(); inst && inst->getPackProfile()->getComponentVersion("net.minecraft").isEmpty()) {
            // The component list is read on first use; the versions in it are on screen from the start.
            if (auto result = inst->getPackProfile()->reload(Net::Mode::Offline); !result) {
                qWarning() << "Could not read the Aetheria profile:" << result.error();
            }
        }
        loadMods();
        measureDownload();
        emit changed();
    }
}

QString Modpack::phase() const
{
    if (m_task) {
        return "working";
    }
    return instance() ? "ready" : "absent";
}

bool Modpack::updateAvailable() const
{
    const auto* inst = instance();
    return inst && m_manifest && m_manifest->version != inst->getManagedPackVersionName();
}

QString Modpack::version() const
{
    const auto* inst = instance();
    return inst ? inst->getManagedPackVersionName() : QString();
}

QString Modpack::mcVersion() const
{
    if (auto* inst = instance()) {
        return inst->getPackProfile()->getComponentVersion("net.minecraft");
    }
    return m_manifest ? m_manifest->mcVersion : QString();
}

QString Modpack::fabricVersion() const
{
    if (auto* inst = instance()) {
        return inst->getPackProfile()->getComponentVersion("net.fabricmc.fabric-loader");
    }
    return m_manifest ? m_manifest->fabricVersion : QString();
}

QString Modpack::lastChecked() const
{
    if (!m_checkedAt.isValid()) {
        return {};
    }
    const qint64 minutes = m_checkedAt.secsTo(QDateTime::currentDateTime()) / 60;
    if (minutes < 1) {
        return tr("just now");
    }
    if (minutes == 1) {
        return tr("a minute ago");
    }
    if (minutes < 60) {
        return tr("%1 minutes ago").arg(minutes);
    }
    return tr("at %1").arg(QLocale().toString(m_checkedAt.time(), QLocale::ShortFormat));
}

bool Modpack::canCancel() const
{
    return m_task && m_task->canAbort();
}

// ---- Looking for a newer modpack

void Modpack::check()
{
    fetchManifest(true);
}

void Modpack::checkQuietly()
{
    if (!m_task) {
        fetchManifest(false);
    }
}

void Modpack::fetchManifest(bool byHand)
{
    if (checking()) {
        return;
    }
    QNetworkRequest request(AetheriaModpackTask::manifestUrl());
    request.setRawHeader("User-Agent", "Aetheria-Launcher");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);
    request.setTransferTimeout(30000);
    auto* reply = m_network.get(request);
    m_reply = reply;
    connect(reply, &QNetworkReply::finished, this, [this, reply, byHand] { onManifest(reply, byHand); });
    emit changed();
}

void Modpack::onManifest(QNetworkReply* reply, bool byHand)
{
    m_reply = nullptr;
    reply->deleteLater();
    if (reply->error() != QNetworkReply::NoError) {
        qWarning() << "Modpack check failed:" << reply->errorString();
        m_checkError = reply->error() == QNetworkReply::HostNotFoundError ? tr("No internet connection") : reply->errorString();
        emit changed();
        return;
    }
    auto manifest = AetheriaModpackTask::parseManifest(reply->readAll());
    if (!manifest) {
        qWarning() << "Modpack manifest is not usable:" << manifest.error();
        m_checkError = tr("The modpack description could not be read");
        emit changed();
        return;
    }
    m_checkError.clear();
    m_manifest = manifest.value();
    m_checkedAt = QDateTime::currentDateTime();

    // Launchers before 1.1 did not write down which files belong to the pack.
    if (auto* inst = instance(); inst && !updateAvailable() && !QFile::exists(FS::PathCombine(inst->instanceRoot(), kFileList))) {
        rememberFiles(*m_manifest);
    }

    if (!instance()) {
        loadMods();
    }
    measureDownload();
    emit lastCheckedChanged();
    if (byHand && !updateAvailable()) {
        lookForDamage();
    }
    emit changed();
}

void Modpack::measureDownload()
{
    const int request = ++m_sizeRequest;
    m_downloadSize = 0;
    if (!m_manifest) {
        return;
    }
    auto* inst = instance();
    if (!inst) {
        for (const auto& file : m_manifest->files) {
            m_downloadSize += file.size;
        }
        return;
    }
    if (!updateAvailable()) {
        return;
    }
    // An update only fetches what changed, so say how much that really is.
    QtConcurrent::run([files = m_manifest->files, root = inst->gameRoot()] {
        qint64 bytes = 0;
        for (const auto& file : files) {
            const auto path = AetheriaModpackTask::validateFilePath(file.path);
            if (path && !AetheriaModpackTask::isExistingFileValid(file, FS::PathCombine(root, path.value()))) {
                bytes += file.size;
            }
        }
        return bytes;
    }).then(this, [this, request](qint64 bytes) {
        if (request == m_sizeRequest) {
            m_downloadSize = bytes;
            emit changed();
        }
    });
}

void Modpack::lookForDamage()
{
    auto* inst = instance();
    if (!inst || inst->isRunning() || m_task || m_verifying) {
        return;
    }
    auto* components = inst->getPackProfile();
    if (auto result = components->reload(Net::Mode::Offline); !result) {
        qWarning() << "Could not reload the Aetheria profile:" << result.error();
        emit repairOffered();
        return;
    }
    const auto profile = components->getProfile();
    if (!profile || profile->getMinecraftVersion().isEmpty() || !profile->getMainJar()) {
        emit repairOffered();
        return;
    }

    m_verifying = true;
    QtConcurrent::run([profile, context = inst->runtimeContext(), libraries = inst->getLocalLibraryPath(), jarMods = inst->jarModsDir(),
                       files = m_manifest->files, root = inst->gameRoot()] {
        if (!profile->verifyLibraryFiles(context, libraries, jarMods, true).isEmpty()) {
            return true;
        }
        for (const auto& file : files) {
            const auto path = AetheriaModpackTask::validateFilePath(file.path);
            if (!path || !file.required) {
                continue;
            }
            const QFileInfo here(FS::PathCombine(root, path.value()));
            const bool switchedOff = QFile::exists(here.filePath() + ".disabled");
            if (!switchedOff && (!here.exists() || (file.size > 0 && here.size() != file.size))) {
                return true;
            }
        }
        return false;
    }).then(this, [this](bool damaged) {
        m_verifying = false;
        emit changed();
        if (damaged) {
            emit repairOffered();
        }
    });
}

// ---- Doing the work

void Modpack::install()
{
    if (!instance()) {
        begin("install");
    }
}

void Modpack::update()
{
    if (instance()) {
        begin("update");
    }
}

void Modpack::repair()
{
    if (instance()) {
        begin("repair");
    }
}

void Modpack::cancel()
{
    if (m_task) {
        m_task->abort();
    }
}

void Modpack::begin(const QString& job)
{
    auto* inst = instance();
    if (m_task || (inst && inst->isRunning())) {
        return;
    }
    auto* pack = new AetheriaModpackTask(QString(), APPLICATION->settings(), nullptr);
    if (inst) {
        pack->setOverrideTarget(inst->id());
    }
    m_job = job;
    m_progress = 0;
    m_statusText = tr("Asking for the newest modpack");
    m_packTask = pack;
    // The wrapper moves the finished files into place, so its result is the one that counts.
    m_task = APPLICATION->instances()->wrapInstanceTask(pack);
    connect(pack, &AetheriaModpackTask::overallProgress, this, [this](double fraction, const QString& text) {
        m_progress = fraction;
        m_statusText = text;
        emit progressChanged();
    });
    connect(m_task, &Task::abortStatusChanged, this, &Modpack::progressChanged);
    connect(m_task, &Task::succeeded, this, [this] { finish(true, {}); }, Qt::QueuedConnection);
    connect(m_task, &Task::failed, this, [this](const QString& reason) { finish(false, reason); }, Qt::QueuedConnection);
    connect(m_task, &Task::aborted, this, [this] { finish(false, {}); }, Qt::QueuedConnection);
    APPLICATION->updateIsRunning(true);
    emit changed();
    emit progressChanged();
    m_task->start();
}

void Modpack::finish(bool succeeded, const QString& reason)
{
    if (!m_task) {
        return;
    }
    const QString job = m_job;
    std::optional<AetheriaManifest> manifest;
    if (succeeded && m_packTask) {
        manifest = m_packTask->manifest();
    }
    m_task->disconnect(this);
    m_task->deleteLater();
    m_task = nullptr;
    APPLICATION->updateIsRunning(false);

    if (!succeeded) {
        emit changed();
        emit progressChanged();
        if (!reason.isEmpty()) {
            emit failed(job == "install" ? tr("Aetheria could not be installed")
                        : job == "update" ? tr("The modpack could not be updated")
                                          : tr("The modpack could not be repaired"),
                        reason);
        }
        return;
    }

    if (manifest) {
        m_manifest = manifest;
        m_checkedAt = QDateTime::currentDateTime();
    }
    findInstance();
    if (auto* inst = instance()) {
        // InstanceList keeps the existing object with its old settings in memory. Reload them
        // so the new version shows at once instead of the same update being offered again.
        inst->reloadSettings();
        if (auto res = inst->getPackProfile()->reload(Net::Mode::Offline); !res) {
            qWarning() << "Could not reload the updated Aetheria profile:" << res.error();
        }
        inst->updateRuntimeContext();
        if (m_manifest) {
            removeRetiredFiles(*m_manifest);
            rememberFiles(*m_manifest);
        }
    }
    loadMods();
    measureDownload();
    emit lastCheckedChanged();
    emit changed();
    emit progressChanged();
    if (job == "install") {
        emit installed();
    } else {
        emit done(job == "update" ? tr("Modpack updated to %1").arg(version()) : tr("Modpack repaired"));
    }
}

void Modpack::rememberFiles(const AetheriaManifest& manifest)
{
    auto* inst = instance();
    if (!inst) {
        return;
    }
    QJsonArray files;
    for (const auto& file : manifest.files) {
        files.append(QJsonObject{ { "path", file.path }, { "sha256", QString::fromLatin1(file.hash.toHex()) } });
    }
    QSaveFile out(FS::PathCombine(inst->instanceRoot(), kFileList));
    if (out.open(QIODevice::WriteOnly)) {
        out.write(QJsonDocument(QJsonObject{ { "version", manifest.version }, { "files", files } }).toJson());
        out.commit();
    }
}

void Modpack::removeRetiredFiles(const AetheriaManifest& manifest)
{
    // A mod that was renamed or dropped would otherwise stay next to its replacement.
    // Only untouched files that came from an earlier pack are removed.
    auto* inst = instance();
    QFile in(FS::PathCombine(inst->instanceRoot(), kFileList));
    if (!in.open(QIODevice::ReadOnly)) {
        return;
    }
    QSet<QString> current;
    for (const auto& file : manifest.files) {
        if (const auto path = AetheriaModpackTask::validateFilePath(file.path)) {
            current.insert(path.value());
        }
    }
    const auto old = QJsonDocument::fromJson(in.readAll()).object().value("files").toArray();
    for (const auto& value : old) {
        AetheriaFile file;
        file.hash = QByteArray::fromHex(value.toObject().value("sha256").toString().toLatin1());
        const auto path = AetheriaModpackTask::validateFilePath(value.toObject().value("path").toString());
        if (!path || file.hash.isEmpty() || current.contains(path.value())) {
            continue;
        }
        const QString onDisk = FS::PathCombine(inst->gameRoot(), path.value());
        if (AetheriaModpackTask::isExistingFileValid(file, onDisk) && QFile::remove(onDisk)) {
            qInfo() << "Removed" << path.value() << "because it is no longer part of the modpack";
        }
    }
}

void Modpack::loadMods()
{
    const int request = ++m_modsRequest;
    auto* inst = instance();
    if (!inst) {
        QList<ModEntry> entries;
        if (m_manifest) {
            for (const auto& file : m_manifest->files) {
                if (file.path.endsWith(".jar", Qt::CaseInsensitive)) {
                    entries.append({ nameFromFile(file.path), QFileInfo(file.path).fileName(), file.size });
                }
            }
        }
        m_mods = toVariants(entries);
        emit modsChanged();
        return;
    }
    QtConcurrent::run([dir = inst->modsRoot()] {
        QList<ModEntry> entries;
        const auto files = QDir(dir).entryInfoList({ "*.jar" }, QDir::Files);
        for (const auto& info : files) {
            Mod mod(info);
            QString name;
            if (ModUtils::process(mod, ModUtils::ProcessingLevel::BasicInfoOnly)) {
                name = mod.name();
            }
            if (name.isEmpty() || name == info.fileName() || name == info.completeBaseName()) {
                name = nameFromFile(info.fileName());
            }
            entries.append({ name, info.fileName(), info.size() });
        }
        return toVariants(entries);
    }).then(this, [this, request](const QVariantList& mods) {
        if (request == m_modsRequest) {
            m_mods = mods;
            emit modsChanged();
        }
    });
}
