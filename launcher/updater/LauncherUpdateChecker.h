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

#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QObject>
#include <QString>
#include <QUrl>

/**
 * \brief Checks for updates to the launcher application itself.
 *
 * This system is completely independent of the Minecraft modpack update system.
 * It queries the GitHub releases API for the latest launcher release and
 * compares it against the currently installed version.
 */
class LauncherUpdateChecker : public QObject {
    Q_OBJECT

   public:
    explicit LauncherUpdateChecker(QObject* parent = nullptr);

    /// Start checking for updates. Emits updateAvailable() or updateCheckFinished().
    void checkForUpdates();

    /// The URL of the GitHub releases API to query (default is the Aetheria launcher repo).
    void setUpdateUrl(const QUrl& url) { m_updateUrl = url; }
    QUrl updateUrl() const { return m_updateUrl; }

   signals:
    /// Emitted when a newer version is available. Arguments: newVersion, downloadUrl, releaseNotes
    void updateAvailable(const QString& newVersion, const QUrl& downloadUrl, const QString& releaseNotes);

    /// Emitted when the launcher is already up to date.
    void launcherUpToDate();

    /// Emitted when the check fails. Argument: human-readable error message.
    void updateCheckFailed(const QString& errorMessage);

    /// Emitted when the check completes (success or failure).
    void updateCheckFinished();

   private slots:
    void onReplyFinished();
    void onReplyError(QNetworkReply::NetworkError code);

   private:
    QNetworkAccessManager m_networkManager;
    QNetworkReply* m_reply = nullptr;
    QUrl m_updateUrl;

    static QString versionString();
};
