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

#include <QObject>
#include <QString>
#include <QUrl>

/**
 * \brief Launches the external updater process to install a launcher update.
 *
 * The external updater (prismlauncher_updater.exe) handles downloading from
 * GitHub releases, verifying, backing up, and replacing the running executable.
 * This class is completely independent of the modpack update system.
 */
class LauncherUpdateInstaller : public QObject {
    Q_OBJECT

   public:
    explicit LauncherUpdateInstaller(QObject* parent = nullptr);

    /// Launch the external updater to install the given version tag.
    void installUpdate(const QUrl& downloadUrl, const QString& versionTag);

   signals:
    /// Emitted when the update process begins.
    void downloadStarted();

    /// Emitted with download progress (from the external updater).
    void downloadProgress(qint64 bytesReceived, qint64 bytesTotal);

    /// Emitted when the download completes successfully.
    void downloadFinished();

    /// Emitted when the download/install fails.
    void downloadFailed(const QString& error);

    /// Emitted when the external updater has been launched and the launcher should exit.
    void updaterLaunched();

   private:
    QString m_versionTag;
};
