// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Aetheria Launcher - Minecraft Launcher
 *  Copyright (C) 2026 Aetheria Contributors
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 */
#pragma once

#include <QMainWindow>

class Accounts;
class Game;
class PlayerLibrary;
class Modpack;
class Prefs;
class Scenes;
class Shell;
class StageView;
class Updater;

/// The launcher's one window. The interface itself is Qt Quick (aetheria/ui) inside
/// StageView; this class gives it a frame and a parent for the classic dialogs.
class MainWindow : public QMainWindow {
    Q_OBJECT

   public:
    explicit MainWindow(QWidget* parent = nullptr);
    ~MainWindow() override;

    void checkInstancePathForProblems();
    void restorePlacement();
    void closeWithoutAsking();

   signals:
    void isClosing();

   public slots:
    void updatesAllowedChanged(bool allowed);

   protected:
    void closeEvent(QCloseEvent* event) override;
    void changeEvent(QEvent* event) override;
    void showEvent(QShowEvent* event) override;
    bool nativeEvent(const QByteArray& eventType, void* message, qintptr* result) override;

   private:
    void createStage();
    void savePlacement();

    Shell* m_shell;
    Modpack* m_modpack;
    Game* m_game;
    Accounts* m_accounts;
    Updater* m_updater;
    PlayerLibrary* m_library;
    Prefs* m_prefs;
    Scenes* m_scenes;
    StageView* m_stage = nullptr;
    bool m_closeAnyway = false;
    bool m_framed = false;
    bool m_softwareRendering = false;
};
