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

#include "AetheriaHome.h"

#include <QEvent>
#include <QMenu>
#include <QMouseEvent>
#include <QPainter>
#include <QPainterPath>
#include <QTimer>

static void initAetheriaResources() { Q_INIT_RESOURCE(aetheria); }

AetheriaHome::AetheriaHome(QWidget* parent) : QWidget((initAetheriaResources(), parent))
{
    m_art.load(":/aetheria/twilight.jpg");
    m_mark.load(":/aetheria/mark.png");
    setObjectName("aetheriaHome");
    setStyleSheet(
        "QLabel{background:transparent;color:#f8f7ff;font-size:16px;font-weight:600;}"
        "QLabel#status{font-size:14px;color:#c2bed8;font-weight:400;}"
        "QPushButton{color:#c7c5df;border:none;border-radius:10px;background:transparent;padding:9px 13px;font-size:15px;font-weight:600;}"
        "QPushButton#tab{color:#cbb6ff;}"
        "QPushButton#primary{background:qlineargradient(x1:0,y1:0,x2:1,y2:1,stop:0 #e0d3ff,stop:0.5 #b69dff,stop:1 #9977fc);color:#20153f;font-size:20px;font-weight:700;border-radius:13px;}"
        "QPushButton#primary:hover{background:#cfbfff;}"
        "QPushButton:disabled,QPushButton#primary:disabled{background:#27253b;color:#9995aa;}"
        "QPushButton::menu-indicator{width:0;}");
    m_home = button(tr("Home"), "tab");
    m_settings = button(tr("Settings"), "nav");
    m_profile = button({}, "profile");
    m_update = button({}, "upgrade");
    m_play = button(tr("▶   Play"), "primary");
    m_title = new QLabel(this);
    m_status = new QLabel(this);
    m_status->setObjectName("status");
    connect(m_play, &QPushButton::clicked, this, &AetheriaHome::play);
    connect(m_update, &QPushButton::clicked, this, &AetheriaHome::update);
    connect(m_settings, &QPushButton::clicked, this, &AetheriaHome::settings);
    parent->installEventFilter(this);
    setGeometry(parent->rect());

    // Enable mouse tracking for hover effects
    setMouseTracking(true);
    m_home->setMouseTracking(true);
    m_settings->setMouseTracking(true);
    m_profile->setMouseTracking(true);
    m_update->setMouseTracking(true);
    m_play->setMouseTracking(true);

    // Loading animation timer (60 FPS)
    m_loadingTimerId = startTimer(16);
}

QPushButton* AetheriaHome::button(const QString& text, const char* name)
{
    auto* b = new QPushButton(text, this);
    b->setObjectName(name);
    b->setCursor(Qt::PointingHandCursor);
    b->setMouseTracking(true);
    return b;
}

void AetheriaHome::setState(bool installed, const QString& version, bool canPlay)
{
    m_title->setText(installed ? QString("Aetheria %1").arg(version) : QString("Aetheria"));
    m_status->setText(installed ? tr("Ready to play") : tr("Not installed"));
    m_update->setText(installed ? tr("⟳  Update modpack") : tr("Download Aetheria"));
    m_play->setEnabled(canPlay && !m_loading);
}

void AetheriaHome::setAccount(const QString& name, const QIcon& icon, QMenu* menu)
{
    m_profile->setText(name + "   ▾");
    m_profile->setIcon(icon);
    m_profile->setMenu(menu);
}

void AetheriaHome::showNotification(const QString& message, bool isError)
{
    m_notificationText = message;
    m_notificationIsError = isError;
    m_notificationOpacity = 1.0;

    if (m_notificationTimerId != -1) {
        killTimer(m_notificationTimerId);
    }
    // Show notification for 4 seconds, then fade out over 1 second
    m_notificationTimerId = startTimer(5000);
    update();
}

void AetheriaHome::setLoading(bool loading)
{
    m_loading = loading;
    m_play->setEnabled(!loading);
    m_update->setEnabled(!loading);
    update();
}

void AetheriaHome::timerEvent(QTimerEvent* event)
{
    if (event->timerId() == m_loadingTimerId) {
        if (m_loading) {
            m_loadingAngle += 15;
            if (m_loadingAngle >= 360) {
                m_loadingAngle = 0;
            }
            update();
        }
    } else if (event->timerId() == m_notificationTimerId) {
        // Fade out notification
        m_notificationOpacity -= 0.1;
        if (m_notificationOpacity <= 0) {
            m_notificationOpacity = 0;
            m_notificationText.clear();
            killTimer(m_notificationTimerId);
            m_notificationTimerId = -1;
        }
        update();
    } else {
        QWidget::timerEvent(event);
    }
}

bool AetheriaHome::eventFilter(QObject* o, QEvent* e)
{
    if (o == parent() && e->type() == QEvent::Resize) {
        setGeometry(parentWidget()->rect());
        raise();
        updateButtonGeometry();
    }
    return QWidget::eventFilter(o, e);
}

void AetheriaHome::mouseMoveEvent(QMouseEvent* event)
{
    QWidget::mouseMoveEvent(event);

    // Detect which button is being hovered
    QPushButton* hovered = nullptr;
    for (auto* btn : {m_home, m_settings, m_profile, m_update, m_play}) {
        if (btn && btn->isEnabled() && btn->rect().contains(btn->mapFromParent(event->pos()))) {
            hovered = btn;
            break;
        }
    }

    if (hovered != m_hoveredBtn) {
        m_hoveredBtn = hovered;
        update();
    }
}

void AetheriaHome::mousePressEvent(QMouseEvent* event)
{
    QWidget::mousePressEvent(event);

    for (auto* btn : {m_home, m_settings, m_profile, m_update, m_play}) {
        if (btn && btn->isEnabled() && btn->rect().contains(btn->mapFromParent(event->pos()))) {
            m_pressedBtn = btn;
            update();
            return;
        }
    }
}

void AetheriaHome::mouseReleaseEvent(QMouseEvent* event)
{
    QWidget::mouseReleaseEvent(event);

    m_pressedBtn = nullptr;
    update();
}

void AetheriaHome::resizeEvent(QResizeEvent*)
{
    const int w = width(), h = height();
    m_home->setGeometry(222, 20, 76, 40);
    m_settings->setGeometry(416, 19, 86, 40);
    m_profile->setGeometry(w - 213, 19, 184, 40);
    m_title->setGeometry(99, h - 70, 300, 22);
    m_status->setGeometry(99, h - 46, 300, 20);
    m_update->setGeometry(w - 464, h - 77, 196, 56);
    m_play->setGeometry(w - 253, h - 77, 214, 56);
}

void AetheriaHome::updateButtonGeometry()
{
    const int w = width(), h = height();
    m_home->setGeometry(222, 20, 76, 40);
    m_settings->setGeometry(416, 19, 86, 40);
    m_profile->setGeometry(w - 213, 19, 184, 40);
    m_title->setGeometry(99, h - 70, 300, 22);
    m_status->setGeometry(99, h - 46, 300, 20);
    m_update->setGeometry(w - 464, h - 77, 196, 56);
    m_play->setGeometry(w - 253, h - 77, 214, 56);
}

void AetheriaHome::drawButtonBackground(QPainter& p, QPushButton* btn)
{
    if (!btn || !btn->isVisible())
        return;

    const QRect btnRect = btn->geometry();
    if (btnRect.isEmpty())
        return;

    const bool isPressed = (btn == m_pressedBtn);
    const bool isHovered = (btn == m_hoveredBtn) && !isPressed;
    const bool isDisabled = !btn->isEnabled();
    const bool isPrimary = (btn->objectName() == "primary");
    const bool isUpgrade = (btn->objectName() == "upgrade");

    // Base colors
    QColor baseColor;
    QColor hoverColor;
    QColor pressedColor;
    QColor disabledColor("#27253b");

    if (isPrimary) {
        baseColor = QColor("#e0d3ff"); // gradient start
        hoverColor = QColor("#cfbfff");
        pressedColor = QColor("#9878eb");
    } else if (isUpgrade) {
        baseColor = QColor("#1d1c31");
        hoverColor = QColor("#302b49");
        pressedColor = QColor("#443861");
    } else {
        // Tab/nav buttons - transparent background
        baseColor = QColor(0, 0, 0, 0);
        hoverColor = QColor(255, 255, 255, 30);
        pressedColor = QColor(255, 255, 255, 60);
    }

    if (isDisabled) {
        p.fillRect(btnRect, disabledColor);
    } else if (isPressed) {
        p.fillRect(btnRect, pressedColor);
    } else if (isHovered) {
        p.fillRect(btnRect, hoverColor);
    } else {
        p.fillRect(btnRect, baseColor);
    }

    // Border radius
    p.setPen(Qt::NoPen);
    QPainterPath path;
    int radius = isPrimary ? 13 : 10;
    path.addRoundedRect(btnRect, radius, radius);
    // We already filled, so the rounded rect clip is implicit via the button geometry
}

void AetheriaHome::drawLoadingSpinner(QPainter& p)
{
    if (!m_loading)
        return;

    const int centerX = width() / 2;
    const int centerY = height() / 2 - 40;
    const int radius = 24;
    const int lineWidth = 3;

    p.setRenderHint(QPainter::Antialiasing);
    QPen pen;
    pen.setWidth(lineWidth);
    pen.setCapStyle(Qt::RoundCap);

    const int segmentCount = 12;
    for (int i = 0; i < segmentCount; ++i) {
        qreal angle = m_loadingAngle + (i * 360.0 / segmentCount);
        qreal rad = qDegreesToRadians(angle);
        qreal opacity = 1.0 - (i / qreal(segmentCount));

        QColor color("#b69dff");
        color.setAlphaF(opacity);

        int x1 = centerX + qCos(rad) * (radius - lineWidth);
        int y1 = centerY + qSin(rad) * (radius - lineWidth);
        int x2 = centerX + qCos(rad) * radius;
        int y2 = centerY + qSin(rad) * radius;

        pen.setColor(color);
        p.setPen(pen);
        p.drawLine(x1, y1, x2, y2);
    }
}

void AetheriaHome::paintEvent(QPaintEvent*)
{
    QPainter p(this);
    p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
    const QColor base("#0d0d1b");
    p.fillRect(rect(), base);

    const QRect hero(0, 77, width(), height() - 181);
    if (!m_art.isNull() && !hero.isEmpty()) {
        const QSize s = hero.size().scaled(m_art.size(), Qt::KeepAspectRatio);
        p.drawPixmap(hero, m_art, QRect(QPoint((m_art.width() - s.width()) / 2, (m_art.height() - s.height()) / 2), s));
    }
    QLinearGradient left(0, 0, width() * 0.55, 0);
    left.setColorAt(0, QColor(13, 13, 27, 235));
    left.setColorAt(1, QColor(13, 13, 27, 0));
    p.fillRect(hero, left);
    QLinearGradient low(0, hero.bottom() - 220, 0, hero.bottom());
    low.setColorAt(0, QColor(13, 13, 27, 0));
    low.setColorAt(1, base);
    p.fillRect(QRect(0, hero.bottom() - 220, width(), 221), low);

    p.drawPixmap(QRect(30, 20, 38, 38), m_mark);

    auto text = [&](int x, int y, const QString& t, int px, int weight, qreal spacing, const QBrush& brush) {
        QFont f("Segoe UI");
        f.setPixelSize(px);
        f.setWeight(QFont::Weight(weight));
        f.setLetterSpacing(QFont::AbsoluteSpacing, spacing);
        QPainterPath path;
        path.addText(x, y, f, t);
        p.fillPath(path, brush);
    };
    text(80, 46, "AETHERIA", 18, 800, 3, QColor("#f8f7ff"));
    text(105, 388, "✦", 34, 700, 0, QColor("#ffdc9a"));
    text(152, 385, "OFFICIAL MODPACK", 22, 700, 4, QColor("#ffdc9a"));
    QLinearGradient ink(0, 425, 0, 540);
    ink.setColorAt(0, Qt::white);
    ink.setColorAt(1, QColor("#d6c8ff"));
    text(99, 535, "Aetheria", 148, 900, -2, ink);
    text(105, 611, "Minecraft 1.21.11   •   Fabric 0.20.1", 28, 400, 0, QColor("#e6e1f5"));

    // modpack box icon
    p.setPen(QPen(QColor("#b69dff"), 2));
    const int y = height() - 70;
    p.drawPolygon(QPolygon({ { 62, y }, { 82, y + 11 }, { 82, y + 33 }, { 62, y + 44 }, { 42, y + 33 }, { 42, y + 11 } }));
    p.drawPolyline(QPolygon({ { 42, y + 11 }, { 62, y + 22 }, { 82, y + 11 } }));
    p.drawLine(62, y + 22, 62, y + 44);

    // Draw button backgrounds with hover/press effects
    for (auto* btn : {m_home, m_settings, m_profile, m_update, m_play}) {
        drawButtonBackground(p, btn);
    }

    // Draw loading spinner
    drawLoadingSpinner(p);

    // Draw notification
    if (!m_notificationText.isEmpty() && m_notificationOpacity > 0) {
        p.setOpacity(m_notificationOpacity);
        QColor notifColor = m_notificationIsError ? QColor("#ff5555") : QColor("#55ff55");
        p.setPen(Qt::NoPen);
        p.setBrush(notifColor);
        p.drawRoundedRect(QRect(10, height() - 60, width() - 20, 40), 8, 8);

        p.setOpacity(1.0);
        p.setPen(QColor("#ffffff"));
        QFont f = p.font();
        f.setPointSize(12);
        f.setWeight(QFont::Bold);
        p.setFont(f);
        p.drawText(QRect(20, height() - 60, width() - 40, 40), Qt::AlignVCenter | Qt::AlignLeft, m_notificationText);
    }
}
