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

#include <QIcon>
#include <QLabel>
#include <QPixmap>
#include <QPushButton>
#include <QWidget>

class QMenu;
class QPaintEvent;
class QResizeEvent;
class QEvent;
class QMouseEvent;

/**
 * \brief Custom-painted Aetheria home screen with interactive hover/press states.
 *
 * Provides visual feedback for all interactive elements: hover highlights,
 * press-down effects, loading spinners, and success/error notifications.
 */
class AetheriaHome : public QWidget {
    Q_OBJECT

   public:
    explicit AetheriaHome(QWidget* parent);
    void setState(bool installed, const QString& version, bool canPlay);
    void setDownloadsVersion(const QString& version);
    void setAccount(const QString& name, const QIcon& icon, QMenu* menu);

    /// Show a temporary notification (success or error).
    void showNotification(const QString& message, bool isError = false);

    /// Set loading state for the play/update buttons.
    void setLoading(bool loading);

   signals:
    void play();
    void update();
    void settings();

   protected:
    void paintEvent(QPaintEvent*) override;
    void resizeEvent(QResizeEvent*) override;
    bool eventFilter(QObject*, QEvent*) override;
    void timerEvent(QTimerEvent* event) override;
    void mouseMoveEvent(QMouseEvent*) override;
    void mousePressEvent(QMouseEvent*) override;
    void mouseReleaseEvent(QMouseEvent*) override;

   private:
    QPushButton* button(const QString& text, const char* name);
    QPixmap m_art{ ":/aetheria/twilight.jpg" }, m_mark{ ":/aetheria/mark.png" };
    QPushButton *m_home, *m_settings, *m_profile, *m_update, *m_play;
    QLabel *m_title, *m_status;

    // Interactive state
    QPushButton* m_hoveredBtn = nullptr;
    QPushButton* m_pressedBtn = nullptr;
    bool m_loading = false;
    qreal m_loadingAngle = 0;

    // Notification
    QString m_notificationText;
    bool m_notificationIsError = false;
    qreal m_notificationOpacity = 0;
    int m_notificationTimerId = -1;

    // Timer for loading animation
    int m_loadingTimerId = -1;

    void updateButtonGeometry();
    void drawButtonBackground(QPainter& p, QPushButton* btn);
    void drawLoadingSpinner(QPainter& p);
};
