// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/Shell.h"

#include <QClipboard>
#include <QDir>
#include <QGuiApplication>
#include <QTime>

#include "Application.h"
#include "DesktopServices.h"
#include "settings/SettingsObject.h"
#include "ui/MainWindow.h"
#include "ui/dialogs/AboutDialog.h"

#ifdef Q_OS_WIN
#include <windows.h>
#endif

Shell::Shell(MainWindow* window) : QObject(window), m_window(window)
{
    connect(&m_clock, &QTimer::timeout, this, &Shell::updateHour);
    m_clock.start(60 * 1000);
    updateHour();
    updateReducedMotion();
}

void Shell::updateHour()
{
    const auto now = QTime::currentTime();
    m_hour = now.hour() + now.minute() / 60.0;
    emit hourChanged();
}

void Shell::updateReducedMotion()
{
    bool reduced = APPLICATION->settings()->get("AetheriaReduceMotion").toBool() ||
                   // Without a working graphics card every animated frame costs processor time.
                   APPLICATION->settings()->get("AetheriaSoftwareRendering").toBool();
#ifdef Q_OS_WIN
    BOOL animations = TRUE;
    if (SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &animations, 0) && !animations) {
        reduced = true;
    }
#endif
    if (reduced != m_reducedMotion) {
        m_reducedMotion = reduced;
        emit reducedMotionChanged();
    }
}

bool Shell::customChrome() const
{
#ifdef Q_OS_WIN
    return true;
#else
    return false;
#endif
}

bool Shell::maximized() const
{
    return m_window->isMaximized();
}

void Shell::setVisible(bool visible)
{
    if (visible != m_visible) {
        m_visible = visible;
        if (visible) {
            updateHour();
        }
        emit ambientChanged();
    }
}

void Shell::setActive(bool active)
{
    if (active != m_active) {
        m_active = active;
        emit ambientChanged();
    }
}

void Shell::setGameRunning(bool running)
{
    if (running != m_gameRunning) {
        m_gameRunning = running;
        emit ambientChanged();
    }
}

void Shell::setKeyboardNavigation(bool keyboard)
{
    if (keyboard != m_keyboard) {
        m_keyboard = keyboard;
        emit keyboardNavigationChanged();
    }
}

void Shell::setMaximizeHovered(bool hovered)
{
    if (hovered != m_maximizeHovered) {
        m_maximizeHovered = hovered;
        emit maximizeHoveredChanged();
    }
}

void Shell::minimize()
{
    m_window->showMinimized();
}

void Shell::toggleMaximize()
{
    if (m_window->isMaximized()) {
        m_window->showNormal();
    } else {
        m_window->showMaximized();
    }
}

void Shell::close()
{
    m_window->close();
}

void Shell::quitAnyway()
{
    m_window->closeWithoutAsking();
}

void Shell::openUrl(const QString& url)
{
    const QUrl target(url);
    if (target.scheme() == "https" || target.scheme() == "http") {
        DesktopServices::openUrl(target);
    }
}

void Shell::copy(const QString& text)
{
    QGuiApplication::clipboard()->setText(text);
}

void Shell::openDataFolder()
{
    DesktopServices::openPath(QDir::current().absolutePath());
}

void Shell::openLogs()
{
    APPLICATION->showLogWindow();
}

void Shell::openAdvancedSettings()
{
    APPLICATION->ShowGlobalSettings(m_window);
    updateReducedMotion();
}

void Shell::openAbout()
{
    AboutDialog(m_window).exec();
}
