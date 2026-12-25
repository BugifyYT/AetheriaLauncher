// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/Updater.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QProcess>
#include <QStandardPaths>
#include <QVersionNumber>

#include <filesystem>

#include "BuildConfig.h"
#include "DesktopServices.h"

namespace {
const QUrl kLatestRelease("https://api.github.com/repos/BugifyYT/AetheriaLauncher/releases/latest");
constexpr int kRecheckMs = 6 * 60 * 60 * 1000;

QVersionNumber parseVersion(QString text)
{
    text = text.trimmed();
    if (text.startsWith('v', Qt::CaseInsensitive)) {
        text.remove(0, 1);
    }
    return QVersionNumber::fromString(text).normalized();
}
}  // namespace

Updater::Updater(QObject* parent) : QObject(parent)
{
    m_recheck.callOnTimeout(this, [this] { check(false); });
    m_recheck.start(kRecheckMs);
}

Updater::~Updater()
{
    if (m_reply) {
        m_reply->disconnect(this);
        m_reply->abort();
    }
}

bool Updater::isNewer(const QString& candidate, const QString& current)
{
    const auto a = parseVersion(candidate);
    return !a.isNull() && a > parseVersion(current);
}

QString Updater::version()
{
    // Lets a build rehearse the whole update against the real release page.
    const QString rehearsed = qEnvironmentVariable("AETHERIA_REHEARSE_VERSION");
    if (!rehearsed.isEmpty()) {
        return rehearsed;
    }
    return QString("%1.%2.%3").arg(BuildConfig.VERSION_MAJOR).arg(BuildConfig.VERSION_MINOR).arg(BuildConfig.VERSION_PATCH);
}

QString Updater::downloadSuffix()
{
#if defined(Q_OS_WIN)
    return "setup.exe";
#elif defined(Q_OS_LINUX)
    return qEnvironmentVariableIsEmpty("APPIMAGE") ? QString() : QString(".AppImage");
#else
    return {};
#endif
}

Updater::Release Updater::parseRelease(const QByteArray& json, const QString& suffix)
{
    const auto root = QJsonDocument::fromJson(json).object();
    Release release;
    release.version = root.value("tag_name").toString().trimmed();
    if (release.version.startsWith('v', Qt::CaseInsensitive)) {
        release.version.remove(0, 1);
    }
    release.notes = root.value("body").toString().trimmed();
    release.page = QUrl(root.value("html_url").toString());
    const auto assets = root.value("assets").toArray();
    for (const auto& value : assets) {
        const auto asset = value.toObject();
        const QUrl url(asset.value("browser_download_url").toString());
        if (suffix.isEmpty() || !asset.value("name").toString().endsWith(suffix, Qt::CaseInsensitive) || url.scheme() != "https" || url.host() != "github.com") {
            continue;
        }
        release.setup = url;
        release.size = asset.value("size").toInteger();
        const QString digest = asset.value("digest").toString();
        if (digest.startsWith("sha256:")) {
            release.sha256 = QByteArray::fromHex(digest.mid(7).toLatin1());
        }
        break;
    }
    return release;
}

void Updater::setState(const QString& state)
{
    m_state = state;
    emit changed();
}

void Updater::fail(const QString& reason)
{
    qWarning() << "Launcher update failed:" << reason;
    m_error = reason;
    setState("failed");
}

void Updater::check(bool byHand)
{
    if (m_state == "checking" || m_state == "downloading" || m_state == "ready") {
        return;
    }
    if (!byHand && m_state == "available") {
        return;
    }
    const QString before = m_state;
    if (byHand) {
        setState("checking");
    }
    QNetworkRequest request(kLatestRelease);
    request.setRawHeader("User-Agent", "Aetheria-Launcher");
    request.setRawHeader("Accept", "application/vnd.github+json");
    request.setTransferTimeout(20000);
    auto* reply = m_network.get(request);
    m_reply = reply;
    connect(reply, &QNetworkReply::finished, this, [this, reply, byHand, before] {
        reply->deleteLater();
        if (m_reply == reply) {
            m_reply = nullptr;
        }
        if (reply->error() != QNetworkReply::NoError) {
            qWarning() << "Launcher update check failed:" << reply->errorString();
            // Nobody asked, so nobody needs to hear about it.
            if (byHand) {
                fail(reply->error() == QNetworkReply::HostNotFoundError ? tr("No internet connection") : tr("GitHub did not answer the way it should"));
            } else {
                setState(before);
            }
            return;
        }
        m_error.clear();
        const auto release = parseRelease(reply->readAll(), downloadSuffix());
        if (!isNewer(release.version, version())) {
            setState("current");
            return;
        }
        m_release = release;
        setState("available");
    });
}

void Updater::download()
{
    if (m_state == "downloading" || m_state == "ready") {
        return;
    }
    if (m_release.version.isEmpty()) {
        check(true);
        return;
    }
    if (!m_release.setup.isValid()) {
        // Installed some other way, by a package manager perhaps: the release page is the way.
        DesktopServices::openUrl(m_release.page);
        return;
    }
#ifdef Q_OS_LINUX
    // Next to the AppImage it replaces, so that swapping them is a single rename.
    const QDir folder(QFileInfo(qEnvironmentVariable("APPIMAGE")).canonicalPath());
    m_file.setFileName(folder.filePath(QString(".AetheriaLauncher-%1.part").arg(parseVersion(m_release.version).toString())));
#else
    const QDir folder(QStandardPaths::writableLocation(QStandardPaths::TempLocation));
    m_file.setFileName(folder.filePath(QString("AetheriaLauncher-%1-Setup.exe").arg(parseVersion(m_release.version).toString())));
#endif
    if (!m_file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        fail(tr("The download could not be saved in %1").arg(QDir::toNativeSeparators(folder.path())));
        return;
    }
    m_hash.reset();
    m_error.clear();
    m_progress = 0;
    QNetworkRequest request(m_release.setup);
    request.setRawHeader("User-Agent", "Aetheria-Launcher");
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setTransferTimeout(30000);
    auto* reply = m_network.get(request);
    m_reply = reply;
    connect(reply, &QNetworkReply::readyRead, this, [this, reply] {
        const auto bytes = reply->readAll();
        m_hash.addData(bytes);
        if (m_file.write(bytes) != bytes.size()) {
            reply->abort();
        }
    });
    connect(reply, &QNetworkReply::downloadProgress, this, [this](qint64 current, qint64 total) {
        const qint64 whole = m_release.size > 0 ? m_release.size : total;
        m_progress = whole > 0 ? qBound(0.0, double(current) / double(whole), 1.0) : 0;
        emit progressChanged();
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply] { onDownloaded(reply); });
    setState("downloading");
    emit progressChanged();
}

void Updater::onDownloaded(QNetworkReply* reply)
{
    reply->deleteLater();
    m_reply = nullptr;
    m_file.close();
    const bool written = m_file.error() == QFileDevice::NoError;
    const qint64 size = m_file.size();
    if (!written || reply->error() != QNetworkReply::NoError) {
        m_file.remove();
        fail(written ? tr("The download was interrupted: %1").arg(reply->errorString()) : tr("The download could not be saved"));
        return;
    }
    if ((m_release.size > 0 && size != m_release.size) || (!m_release.sha256.isEmpty() && m_hash.result() != m_release.sha256)) {
        m_file.remove();
        fail(tr("The download arrived damaged, so it was thrown away"));
        return;
    }
    setState("ready");
}

void Updater::install()
{
    if (m_state != "ready") {
        return;
    }
#ifdef Q_OS_LINUX
    const QString program = QFileInfo(qEnvironmentVariable("APPIMAGE")).canonicalFilePath();
    if (!m_file.setPermissions(QFileInfo(program).permissions() | QFileDevice::ExeOwner | QFileDevice::ExeUser)) {
        fail(tr("The new version could not be made executable"));
        return;
    }
    std::error_code error;
    std::filesystem::rename(m_file.fileName().toStdString(), program.toStdString(), error);
    if (error) {
        fail(tr("The new version could not take the place of the old one: %1").arg(QString::fromStdString(error.message())));
        return;
    }
    // Only one launcher runs at a time, so the new one starts once this one is gone.
    const QString wait = "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; exec \"$0\"";
    if (!QProcess::startDetached("/bin/sh", { "-c", wait, program, QString::number(QCoreApplication::applicationPid()) })) {
        fail(tr("The update is in place. Close the launcher and open it again."));
        return;
    }
#else
    // Quiet, and /RELAUNCH tells our installer to open the launcher again afterwards.
    if (!QProcess::startDetached(m_file.fileName(), { "/SILENT", "/SP-", "/NORESTART", "/CLOSEAPPLICATIONS", "/RELAUNCH" })) {
        fail(tr("Windows did not start the installer"));
        return;
    }
#endif
    emit readyToQuit();
}
