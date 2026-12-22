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

#include "LauncherUpdateDialog.h"

#include <QLabel>
#include <QProgressBar>
#include <QPushButton>
#include <QVBoxLayout>

LauncherUpdateDialog::LauncherUpdateDialog(QWidget* parent)
    : QDialog(parent)
{
    setWindowTitle(tr("Launcher Update Available"));
    setMinimumWidth(450);
    setModal(true);

    m_layout = new QVBoxLayout(this);
    m_layout->setSpacing(12);
    m_layout->setContentsMargins(20, 20, 20, 20);

    m_versionLabel = new QLabel(this);
    m_versionLabel->setStyleSheet("font-size: 16px; font-weight: 700;");
    m_layout->addWidget(m_versionLabel);

    m_notesLabel = new QLabel(this);
    m_notesLabel->setWordWrap(true);
    m_notesLabel->setStyleSheet("font-size: 13px; color: #c2bed8;");
    m_layout->addWidget(m_notesLabel);

    m_statusLabel = new QLabel(this);
    m_statusLabel->setStyleSheet("font-size: 12px; color: #a5a5a5;");
    m_statusLabel->hide();
    m_layout->addWidget(m_statusLabel);

    m_progressBar = new QProgressBar(this);
    m_progressBar->setRange(0, 100);
    m_progressBar->setValue(0);
    m_progressBar->hide();
    m_layout->addWidget(m_progressBar);

    auto* btnLayout = new QHBoxLayout();
    btnLayout->addStretch(1);

    m_laterBtn = new QPushButton(tr("Later"), this);
    m_laterBtn->setMinimumWidth(100);
    connect(m_laterBtn, &QPushButton::clicked, this, &LauncherUpdateDialog::onLater);
    btnLayout->addWidget(m_laterBtn);

    m_updateBtn = new QPushButton(tr("Update Now"), this);
    m_updateBtn->setMinimumWidth(120);
    m_updateBtn->setDefault(true);
    connect(m_updateBtn, &QPushButton::clicked, this, &LauncherUpdateDialog::onUpdateNow);
    btnLayout->addWidget(m_updateBtn);

    m_layout->addLayout(btnLayout);
}

void LauncherUpdateDialog::setUpdateDetails(const QString& newVersion,
                                             const QString& releaseNotes,
                                             const QUrl& downloadUrl)
{
    m_downloadUrl = downloadUrl;
    m_versionLabel->setText(tr("Aetheria Launcher %1 is available.").arg(newVersion));
    m_notesLabel->setText(releaseNotes);
    m_updateBtn->setEnabled(true);
    m_laterBtn->setEnabled(true);
    m_progressBar->hide();
    m_statusLabel->hide();
}

void LauncherUpdateDialog::downloadStarted()
{
    m_updateBtn->setEnabled(false);
    m_laterBtn->setEnabled(false);
    m_progressBar->setValue(0);
    m_progressBar->show();
    m_statusLabel->setText(tr("Downloading update..."));
    m_statusLabel->show();
}

void LauncherUpdateDialog::downloadProgress(qint64 bytesReceived, qint64 bytesTotal)
{
    m_progressBar->show();
    if (bytesTotal > 0) {
        m_progressBar->setMaximum(bytesTotal);
        m_progressBar->setValue(bytesReceived);
        m_statusLabel->setText(tr("Downloading update... (%1%)")
                                   .arg(static_cast<int>((bytesReceived * 100) / bytesTotal)));
    } else {
        m_progressBar->setMaximum(0);
        m_progressBar->setValue(0);
        m_statusLabel->setText(tr("Downloading update..."));
    }
}

void LauncherUpdateDialog::downloadFinished()
{
    m_progressBar->hide();
    m_statusLabel->setText(tr("Download complete. Ready to install."));
    m_statusLabel->show();
    m_updateBtn->setText(tr("Install & Restart"));
    m_updateBtn->setEnabled(true);
    m_laterBtn->setEnabled(true);
}

void LauncherUpdateDialog::downloadFailed(const QString& error)
{
    m_progressBar->hide();
    m_statusLabel->setText(tr("Download failed: %1").arg(error));
    m_statusLabel->show();
    m_updateBtn->setText(tr("Update Now"));
    m_updateBtn->setEnabled(true);
    m_laterBtn->setEnabled(true);
}

void LauncherUpdateDialog::onUpdateNow()
{
    Q_EMIT updateRequested();
}

void LauncherUpdateDialog::onLater()
{
    Q_EMIT updateDismissed();
    reject();
}
