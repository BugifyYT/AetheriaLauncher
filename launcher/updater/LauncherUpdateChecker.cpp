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

#include "LauncherUpdateChecker.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

#include "BuildConfig.h"

LauncherUpdateChecker::LauncherUpdateChecker(QObject* parent)
    : QObject(parent)
{
    // Default to the Aetheria launcher GitHub releases API.
    // This can be overridden via setUpdateUrl().
    m_updateUrl = QUrl(QStringLiteral(
        "https://api.github.com/repos/BugifyYT/AetheriaLauncher/releases/latest"));

    m_networkManager.setParent(this);
}

void LauncherUpdateChecker::checkForUpdates()
{
    if (m_reply) {
        m_reply->abort();
        m_reply->deleteLater();
        m_reply = nullptr;
    }

    QNetworkRequest request(m_updateUrl);
    request.setRawHeader("User-Agent", "Aetheria-Launcher");
    request.setRawHeader("Accept", "application/vnd.github.v3+json");

    m_reply = m_networkManager.get(request);
    connect(m_reply, &QNetworkReply::finished, this, &LauncherUpdateChecker::onReplyFinished);
    connect(m_reply,
            QOverload<QNetworkReply::NetworkError>::of(&QNetworkReply::errorOccurred),
            this,
            &LauncherUpdateChecker::onReplyError);
}

QString LauncherUpdateChecker::versionString()
{
    return QString("%1.%2.%3")
        .arg(BuildConfig.VERSION_MAJOR)
        .arg(BuildConfig.VERSION_MINOR)
        .arg(BuildConfig.VERSION_PATCH);
}

void LauncherUpdateChecker::onReplyFinished()
{
    auto* reply = m_reply;
    m_reply = nullptr;

    if (!reply) {
        return;
    }

    if (reply->error() != QNetworkReply::NoError) {
        QString error = reply->errorString();
        reply->deleteLater();
        Q_EMIT updateCheckFailed(error);
        Q_EMIT updateCheckFinished();
        return;
    }

    int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (httpStatus != 200) {
        QString error = QString("Update check returned HTTP %1").arg(httpStatus);
        reply->deleteLater();
        Q_EMIT updateCheckFailed(error);
        Q_EMIT updateCheckFinished();
        return;
    }

    QByteArray data = reply->readAll();
    reply->deleteLater();

    QJsonDocument doc = QJsonDocument::fromJson(data);
    if (doc.isNull() || !doc.isObject()) {
        Q_EMIT updateCheckFailed(tr("Failed to parse update response."));
        Q_EMIT updateCheckFinished();
        return;
    }

    QJsonObject root = doc.object();

    QString tagName = root.value("tag_name").toString();
    if (tagName.isEmpty()) {
        Q_EMIT updateCheckFailed(tr("Invalid release data: missing tag_name."));
        Q_EMIT updateCheckFinished();
        return;
    }

    // Strip leading 'v' if present (e.g. "v1.2.3" -> "1.2.3")
    if (tagName.startsWith('v')) {
        tagName = tagName.mid(1);
    }

    QString currentVersion = versionString();

    // Simple semantic version comparison
    auto currentParts = currentVersion.split('.', Qt::SkipEmptyParts);
    auto newParts = tagName.split('.', Qt::SkipEmptyParts);

    bool hasUpdate = false;
    for (int i = 0; i < qMin(currentParts.size(), newParts.size()); ++i) {
        int cur = currentParts.value(i).toInt();
        int nw = newParts.value(i).toInt();
        if (nw > cur) {
            hasUpdate = true;
            break;
        } else if (nw < cur) {
            break;
        }
    }
    // If all compared parts are equal, check if new version has more parts
    if (!hasUpdate && newParts.size() > currentParts.size()) {
        hasUpdate = true;
    }

    if (hasUpdate) {
        QString downloadUrl;
        QJsonArray assets = root.value("assets").toArray();
        for (const QJsonValue& assetVal : assets) {
            QJsonObject asset = assetVal.toObject();
            QString name = asset.value("name").toString();
            // Prefer the Windows installer (.exe) or the portable zip
            if (name.endsWith(".exe", Qt::CaseInsensitive) ||
                name.endsWith("-setup.exe", Qt::CaseInsensitive)) {
                downloadUrl = asset.value("browser_download_url").toString();
                break;
            }
        }
        // If no .exe found, try the html_url (release page)
        if (downloadUrl.isEmpty()) {
            downloadUrl = root.value("html_url").toString();
        }

        QString releaseNotes = root.value("body").toString();
        if (releaseNotes.isEmpty()) {
            releaseNotes = tr("No release notes provided.");
        }

        Q_EMIT updateAvailable(tagName, QUrl(downloadUrl), releaseNotes);
    } else {
        Q_EMIT launcherUpToDate();
    }

    Q_EMIT updateCheckFinished();
}

void LauncherUpdateChecker::onReplyError(QNetworkReply::NetworkError code)
{
    Q_UNUSED(code);
    if (m_reply) {
        m_reply->deleteLater();
        m_reply = nullptr;
    }
    Q_EMIT updateCheckFailed(tr("Network error while checking for updates."));
    Q_EMIT updateCheckFinished();
}
