// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Aetheria Launcher - Minecraft Launcher
 *  Copyright (C) 2026 Aetheria Contributors
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 */
#include "MainWindow.h"

#include <QCloseEvent>
#include <QDir>
#include <QIcon>
#include <QMessageBox>
#include <QScreen>
#include <QTimer>
#include <QWindow>

#include "Application.h"
#include "BuildConfig.h"
#include "FileSystem.h"
#include "aetheria/Accounts.h"
#include "aetheria/Game.h"
#include "aetheria/PlayerLibrary.h"
#include "aetheria/Modpack.h"
#include "aetheria/Prefs.h"
#include "aetheria/Scenes.h"
#include "aetheria/Shell.h"
#include "aetheria/StageView.h"
#include "aetheria/Updater.h"
#include "settings/SettingsObject.h"

#ifdef Q_OS_WIN
#include <dwmapi.h>
#include <windows.h>
#include <windowsx.h>
#endif

MainWindow::MainWindow(QWidget* parent) : QMainWindow(parent)
{
    setAttribute(Qt::WA_DeleteOnClose);
    setObjectName("MainWindow");
    setWindowTitle(BuildConfig.LAUNCHER_DISPLAYNAME);
    setWindowIcon(APPLICATION->logo());
    setMinimumSize(940, 600);
    // Shown for the blink before the first frame.
    QPalette ink = palette();
    ink.setColor(QPalette::Window, QColor(0x1c, 0x1b, 0x1f));
    setPalette(ink);

    m_shell = new Shell(this);
    m_modpack = new Modpack(this);
    m_game = new Game(m_modpack, this);
    m_accounts = new Accounts(this);
    m_updater = new Updater(this);
    m_library = new PlayerLibrary(m_modpack, this);
    m_prefs = new Prefs(m_modpack, this);
    m_scenes = new Scenes(this);

    connect(m_prefs, &Prefs::reduceMotionChanged, m_shell, &Shell::updateReducedMotion);
    connect(m_game, &Game::changed, this, [this, was = QString()]() mutable {
        const QString phase = m_game->phase();
        m_shell->setGameRunning(phase == "running");
        if (was == "running" && phase == "idle") {
            m_library->refresh();
        }
        was = phase;
    });
    connect(m_game, &Game::notice, m_shell, &Shell::notice);
    connect(m_modpack, &Modpack::failed, m_shell, &Shell::problem);
    connect(m_modpack, &Modpack::done, m_shell, &Shell::notice);
    connect(m_modpack, &Modpack::installed, this, [this] {
        m_library->refresh();
        // Straight into the game the first time, as soon as there is someone to play as.
        QTimer::singleShot(900, this, [this] {
            if (m_accounts->count() > 0) {
                m_game->play();
            } else {
                emit m_shell->signInRequested();
            }
        });
    });
    connect(m_accounts, &Accounts::welcomed, this, [this](const QString& name) { emit m_shell->notice(tr("Playing as %1").arg(name)); });
    connect(m_updater, &Updater::readyToQuit, this, &MainWindow::closeWithoutAsking);

    m_softwareRendering = APPLICATION->settings()->get("AetheriaSoftwareRendering").toBool();
    createStage();

    // Look for news once the first frames are on screen.
    QTimer::singleShot(400, this, [this] {
        m_modpack->checkQuietly();
        m_updater->check(false);
    });
}

MainWindow::~MainWindow()
{
    // The interface refers to the objects above, so it has to go first.
    delete takeCentralWidget();
}

void MainWindow::createStage()
{
    if (m_softwareRendering) {
        qputenv("QSG_RHI_PREFER_SOFTWARE_RENDERER", "1");
#ifdef Q_OS_LINUX
        qputenv("LIBGL_ALWAYS_SOFTWARE", "1");
#endif
    }
    m_stage = new StageView(m_shell, { { "Shell", m_shell },
                                       { "Modpack", m_modpack },
                                       { "Game", m_game },
                                       { "Accounts", m_accounts },
                                       { "Updater", m_updater },
                                       { "Library", m_library },
                                       { "Prefs", m_prefs },
                                       { "Scenes", m_scenes } });
#ifdef Q_OS_LINUX
    if (m_softwareRendering) {
        // Read once, while the first frame is set up. Minecraft must not inherit it.
        connect(m_stage, &QQuickWindow::sceneGraphInitialized, this, [] { qunsetenv("LIBGL_ALWAYS_SOFTWARE"); }, Qt::QueuedConnection);
    }
#endif
    connect(m_stage, &StageView::graphicsFailed, this, [this](const QString& message) {
        qWarning() << "Graphics:" << message;
        if (m_softwareRendering) {
            QMessageBox::critical(this, tr("Aetheria Launcher"),
                                  tr("The window could not be drawn on this PC. Updating the graphics driver usually helps.\n\n%1").arg(message));
            return;
        }
        // A broken driver should not keep anyone from playing: draw on the CPU from now on.
        m_softwareRendering = true;
        APPLICATION->settings()->set("AetheriaSoftwareRendering", true);
        m_shell->updateReducedMotion();
        delete takeCentralWidget();
        createStage();
    }, Qt::QueuedConnection);

    auto* container = QWidget::createWindowContainer(m_stage, this);
    container->setFocusPolicy(Qt::StrongFocus);
    setCentralWidget(container);
    container->setFocus();
}

void MainWindow::showEvent(QShowEvent* event)
{
    QMainWindow::showEvent(event);
#ifdef Q_OS_WIN
    if (!m_framed) {
        m_framed = true;
        const auto hwnd = reinterpret_cast<HWND>(winId());
        const BOOL dark = TRUE;
        DwmSetWindowAttribute(hwnd, 20 /* DWMWA_USE_IMMERSIVE_DARK_MODE */, &dark, sizeof(dark));
        const COLORREF border = RGB(0x3a, 0x39, 0x3f);
        DwmSetWindowAttribute(hwnd, 34 /* DWMWA_BORDER_COLOR */, &border, sizeof(border));
        // Ask for WM_NCCALCSIZE again, now that we answer it.
        SetWindowPos(hwnd, nullptr, 0, 0, 0, 0, SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOACTIVATE);
    }
#endif
    m_shell->setVisible(true);
}

void MainWindow::restorePlacement()
{
    const auto saved = QByteArray::fromBase64(APPLICATION->settings()->get("AetheriaWindowPlacement").toString().toLatin1());
#ifdef Q_OS_WIN
    // Windows' own notion of placement: it knows nothing of Qt's idea of the title bar we removed.
    WINDOWPLACEMENT placement{};
    if (saved.size() == sizeof(placement)) {
        memcpy(&placement, saved.constData(), sizeof(placement));
        const RECT& r = placement.rcNormalPosition;
        if (MonitorFromRect(&r, MONITOR_DEFAULTTONULL)) {
            const bool maximized = placement.showCmd == SW_SHOWMAXIMIZED;
            const auto hwnd = reinterpret_cast<HWND>(winId());
            placement.showCmd = SW_HIDE;
            SetWindowPlacement(hwnd, &placement);
            if (maximized) {
                setWindowState(windowState() | Qt::WindowMaximized);
            }
            return;
        }
    }
#else
    if (!saved.isEmpty() && restoreGeometry(saved)) {
        return;
    }
#endif
    const QRect available = screen()->availableGeometry();
    resize(qBound(940, int(available.width() * 0.68), 1440), qBound(600, int(available.height() * 0.74), 900));
    move(available.center() - rect().center());
}

void MainWindow::savePlacement()
{
    QByteArray saved;
#ifdef Q_OS_WIN
    WINDOWPLACEMENT placement{};
    placement.length = sizeof(placement);
    if (GetWindowPlacement(reinterpret_cast<HWND>(winId()), &placement)) {
        if (placement.showCmd == SW_SHOWMINIMIZED && (placement.flags & WPF_RESTORETOMAXIMIZED)) {
            placement.showCmd = SW_SHOWMAXIMIZED;
        }
        saved = QByteArray(reinterpret_cast<const char*>(&placement), sizeof(placement));
    }
#else
    saved = saveGeometry();
#endif
    APPLICATION->settings()->set("AetheriaWindowPlacement", QString::fromLatin1(saved.toBase64()));
}

void MainWindow::closeWithoutAsking()
{
    m_closeAnyway = true;
    close();
}

void MainWindow::closeEvent(QCloseEvent* event)
{
    if (m_modpack->working() && !m_closeAnyway) {
        event->ignore();
        emit m_shell->quitQuestioned();
        return;
    }
    savePlacement();
    event->accept();
    emit isClosing();
}

void MainWindow::changeEvent(QEvent* event)
{
    if (event->type() == QEvent::WindowStateChange) {
        m_shell->setVisible(!isMinimized());
        emit m_shell->windowStateChanged();
    } else if (event->type() == QEvent::ActivationChange) {
        m_shell->setActive(isActiveWindow());
        if (isActiveWindow()) {
            m_shell->updateReducedMotion();
        }
    }
    QMainWindow::changeEvent(event);
}

void MainWindow::updatesAllowedChanged(bool)
{
    // The interface follows Game.phase and only offers to restart when nothing is running.
}

bool MainWindow::nativeEvent(const QByteArray& eventType, void* message, qintptr* result)
{
#ifdef Q_OS_WIN
    // The window keeps its real frame, with the shadow, snapping and animations that come
    // with it. Only the title bar goes, and the interface draws its own in that space.
    auto* msg = static_cast<MSG*>(message);
    const HWND hwnd = msg->hwnd;
    const auto dpi = GetDpiForWindow(hwnd);
    const int edge = GetSystemMetricsForDpi(SM_CYSIZEFRAME, dpi) + GetSystemMetricsForDpi(SM_CXPADDEDBORDER, dpi);
    switch (msg->message) {
        case WM_NCCALCSIZE: {
            if (!msg->wParam) {
                break;
            }
            auto* params = reinterpret_cast<NCCALCSIZE_PARAMS*>(msg->lParam);
            const LONG top = params->rgrc[0].top;
            DefWindowProcW(hwnd, WM_NCCALCSIZE, msg->wParam, msg->lParam);
            params->rgrc[0].top = top;
            if (IsZoomed(hwnd)) {
                // A maximized window hangs over the screen edge by its frame.
                params->rgrc[0].top += edge;
                APPBARDATA bar{};
                bar.cbSize = sizeof(bar);
                if (SHAppBarMessage(ABM_GETSTATE, &bar) & ABS_AUTOHIDE) {
                    // Leave a line for the hidden taskbar to notice the pointer.
                    params->rgrc[0].bottom -= 1;
                }
            }
            *result = 0;
            return true;
        }
        case WM_NCHITTEST: {
            const LRESULT base = DefWindowProcW(hwnd, WM_NCHITTEST, msg->wParam, msg->lParam);
            if (base != HTCLIENT && base != HTCAPTION && base != HTSYSMENU && base != HTMINBUTTON && base != HTMAXBUTTON && base != HTCLOSE) {
                *result = base;
                return true;
            }
            POINT point{ GET_X_LPARAM(msg->lParam), GET_Y_LPARAM(msg->lParam) };
            ScreenToClient(hwnd, &point);
            switch (m_stage ? m_stage->zoneAt(QPoint(point.x, point.y)) : StageView::Zone::Content) {
                case StageView::Zone::TopEdge:
                    *result = HTTOP;
                    break;
                case StageView::Zone::Caption:
                    *result = HTCAPTION;
                    break;
                case StageView::Zone::Maximize:
                    *result = HTMAXBUTTON;  // brings up the snap layouts
                    break;
                case StageView::Zone::Content:
                    *result = HTCLIENT;
                    break;
            }
            return true;
        }
        case WM_NCMOUSEMOVE: {
            m_shell->setMaximizeHovered(msg->wParam == HTMAXBUTTON);
            TRACKMOUSEEVENT track{ sizeof(track), TME_LEAVE | TME_NONCLIENT, hwnd, 0 };
            TrackMouseEvent(&track);
            break;
        }
        case WM_NCMOUSELEAVE:
            m_shell->setMaximizeHovered(false);
            break;
        case WM_NCLBUTTONDOWN:
            if (msg->wParam == HTMAXBUTTON) {
                *result = 0;
                return true;
            }
            break;
        case WM_NCLBUTTONUP:
            if (msg->wParam == HTMAXBUTTON) {
                m_shell->setMaximizeHovered(false);
                m_shell->toggleMaximize();
                *result = 0;
                return true;
            }
            break;
        default:
            break;
    }
#endif
    return QMainWindow::nativeEvent(eventType, message, result);
}

void MainWindow::checkInstancePathForProblems()
{
    const QString folder = QDir(APPLICATION->settings()->get("InstanceDir").toString()).absolutePath();
    if (FS::checkProblemticPathJava(QDir(folder))) {
        emit m_shell->problem(tr("Aetheria is in a folder Java cannot handle"),
                              tr("The folder's name contains an exclamation mark, and Java cannot load games from such a folder. "
                                 "Choose another folder for the game in Settings, Advanced settings, or move the launcher.\n\n%1")
                                  .arg(QDir::toNativeSeparators(folder)));
    } else if (folder.contains("Rar$", Qt::CaseInsensitive) || folder.startsWith(QDir::tempPath()) || folder.contains("/TempState/")) {
        emit m_shell->problem(tr("Aetheria is in a temporary folder"),
                              tr("Windows clears this folder without warning, and your worlds would go with it. "
                                 "Close the launcher and move it to a permanent place first.\n\n%1")
                                  .arg(QDir::toNativeSeparators(folder)));
    }
}
