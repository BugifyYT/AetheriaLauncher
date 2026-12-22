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

#include "LauncherUpdateInstaller.h"

#include <QProcess>
#include <QStandardPaths>

#include "BuildConfig.h"
#include "FileSystem.h"

LauncherUpdateInstaller::LauncherUpdateInstaller(QObject* parent)
    : QObject(parent)
{
}

void LauncherUpdateInstaller::installUpdate(const QUrl& downloadUrl, const QString& versionTag)
{
    Q_UNUSED(downloadUrl);
    m_versionTag = versionTag;

    Q_EMIT downloadStarted();

    // Launch the external updater (prismlauncher_updater.exe) which knows how to
    // download from GitHub releases, verify, back up, and replace the running
    // executable. We pass the version tag so it knows which release to install.
    auto exeName = QStringLiteral("%1_updater").arg(BuildConfig.LAUNCHER_APP_BINARY_NAME);
#ifdef Q_OS_WIN32
    exeName.append(".exe");

    auto env = QProcessEnvironment::systemEnvironment();
    env.insert("__COMPAT_LAYER", "RUNASINVOKER");
#endif

    QString appDir = QCoreApplication::applicationDirPath();
    QString updaterExe = FS::PathCombine(appDir, exeName);

    if (!QFileInfo(updaterExe).isFile()) {
        Q_EMIT downloadFailed(
            tr("External updater not found at %1.").arg(updaterExe));
        return;
    }

    // Arguments for the external updater:
    //   --dir <appDir>        where the launcher is installed
    //   --install-version <tag>  which GitHub release version to install
    QStringList args = { "--dir", appDir, "--install-version", m_versionTag };
#ifdef Q_OS_WIN32
    args.prepend("--pre-release");  // allow pre-release tags if needed
#endif

    QProcess proc;
    proc.setProgram(updaterExe);
    proc.setArguments(args);
#ifdef Q_OS_WIN32
    proc.setProcessEnvironment(env);
#endif

    bool result = proc.startDetached();
    if (!result) {
        Q_EMIT downloadFailed(tr("Failed to start the external updater."));
        return;
    }

    Q_EMIT downloadFinished();
    Q_EMIT updaterLaunched();
}
