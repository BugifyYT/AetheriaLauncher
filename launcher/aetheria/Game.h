// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QDateTime>
#include <QObject>
#include <QPointer>
#include <QTimer>

#include "LaunchController.h"

class MinecraftInstance;
class Modpack;

/// Starting Minecraft and following it until it closes.
class Game : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString phase READ phase NOTIFY changed)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(double progress READ progress NOTIFY statusChanged)
    Q_PROPERTY(int elapsed READ elapsed NOTIFY elapsedChanged)
    Q_PROPERTY(QString played READ played NOTIFY changed)
    Q_PROPERTY(QString playerName READ playerName NOTIFY changed)

   public:
    Game(Modpack* modpack, QObject* parent);

    QString phase() const;
    QString statusText() const { return m_status; }
    double progress() const { return m_progress; }
    int elapsed() const;
    QString played() const;
    QString playerName() const { return m_player; }

    Q_INVOKABLE void play();
    Q_INVOKABLE void playWorld(const QString& folder);
    /// Cancels a launch right away. A running game is asked about first.
    Q_INVOKABLE void stop();
    Q_INVOKABLE void stopNow();
    Q_INVOKABLE void openPage(const QString& shelf);

   signals:
    void changed();
    void statusChanged();
    void elapsedChanged();
    void stopQuestioned();
    void crashed(const QString& reason);
    void notice(const QString& text);

   private:
    enum class Phase { Idle, Preparing, Running };

    void follow(MinecraftInstance* instance, LaunchController* controller);
    void setPhase(Phase phase);
    void setStatus(const QString& text, double progress);

    Modpack* m_modpack;
    QPointer<LaunchController> m_controller;
    QMetaObject::Connection m_processWatch;
    QMetaObject::Connection m_playedWatch;
    Phase m_phase = Phase::Idle;
    QString m_status;
    double m_progress = -1;
    QString m_player;
    QDateTime m_startedAt;
    QTimer m_second;
};
