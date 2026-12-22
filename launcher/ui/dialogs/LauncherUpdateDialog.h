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

#include <QDialog>
#include <QUrl>

class QLabel;
class QPushButton;
class QVBoxLayout;
class QProgressBar;

/**
 * \brief Dialog shown when a launcher update is available.
 *
 * Shows the new version number, release notes, and offers
 * "Update Now" and "Later" actions. Also shows download progress
 * when an update is in progress.
 */
class LauncherUpdateDialog : public QDialog {
    Q_OBJECT

   public:
    explicit LauncherUpdateDialog(QWidget* parent = nullptr);

    /// Set the update details shown in the dialog.
    void setUpdateDetails(const QString& newVersion, const QString& releaseNotes, const QUrl& downloadUrl);

    /// Called when download starts. Shows the progress bar.
    void downloadStarted();

    /// Called with download progress.
    void downloadProgress(qint64 bytesReceived, qint64 bytesTotal);

    /// Called when download finishes successfully.
    void downloadFinished();

    /// Called when download fails.
    void downloadFailed(const QString& error);

    QUrl downloadUrl() const { return m_downloadUrl; }

   signals:
    /// Emitted when the user clicks "Update Now".
    void updateRequested();

    /// Emitted when the user clicks "Later" (dismiss).
    void updateDismissed();

   private slots:
    void onUpdateNow();
    void onLater();

   private:
    QVBoxLayout* m_layout = nullptr;
    QLabel* m_versionLabel = nullptr;
    QLabel* m_notesLabel = nullptr;
    QPushButton* m_updateBtn = nullptr;
    QPushButton* m_laterBtn = nullptr;
    QProgressBar* m_progressBar = nullptr;
    QLabel* m_statusLabel = nullptr;
    QUrl m_downloadUrl;
};
