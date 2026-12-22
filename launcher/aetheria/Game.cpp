// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/Game.h"

#include "Application.h"
#include "aetheria/Modpack.h"
#include "launch/LaunchTask.h"
#include "minecraft/MinecraftInstance.h"
#include "minecraft/auth/AccountList.h"
#include "minecraft/launch/MinecraftTarget.h"

Game::Game(Modpack* modpack, QObject* parent) : QObject(parent), m_modpack(modpack)
{
    m_second.setInterval(1000);
    connect(&m_second, &QTimer::timeout, this, &Game::elapsedChanged);
    connect(modpack, &Modpack::changed, this, &Game::changed);

    // Launches can also start from a shortcut or from the instance window.
    connect(APPLICATION, &Application::instanceLaunching, this, [this](MinecraftInstance* instance, LaunchController* controller) {
        if (instance == m_modpack->instance()) {
            follow(instance, controller);
        }
    });

    // The window may have been closed and opened again while the game runs.
    if (auto* instance = modpack->instance(); instance && instance->isRunning() && instance->launchController()) {
        follow(instance, instance->launchController());
        auto* task = instance->getLaunchTask();
        if (task && task->pid() > 0) {
            m_startedAt = QDateTime::fromMSecsSinceEpoch(instance->lastLaunch());
            setPhase(Phase::Running);
        }
    }
}

QString Game::phase() const
{
    switch (m_phase) {
        case Phase::Preparing:
            return "preparing";
        case Phase::Running:
            return "running";
        case Phase::Idle:
            break;
    }
    return "idle";
}

int Game::elapsed() const
{
    return m_phase == Phase::Running && m_startedAt.isValid() ? int(m_startedAt.secsTo(QDateTime::currentDateTime())) : 0;
}

QString Game::played() const
{
    const auto* instance = m_modpack->instance();
    const qint64 minutes = instance ? instance->totalTimePlayed() / 60 : 0;
    if (minutes < 1) {
        return {};
    }
    if (minutes < 60) {
        return minutes == 1 ? tr("a minute") : tr("%1 minutes").arg(minutes);
    }
    const qint64 hours = minutes / 60;
    return hours == 1 ? tr("an hour") : tr("%1 hours").arg(QLocale().toString(hours));
}

void Game::setPhase(Phase phase)
{
    if (phase == m_phase) {
        return;
    }
    m_phase = phase;
    if (phase == Phase::Running) {
        m_second.start();
    } else {
        m_second.stop();
    }
    emit changed();
    emit elapsedChanged();
}

void Game::setStatus(const QString& text, double progress)
{
    QString tidy = text.simplified();
    while (tidy.endsWith('.')) {
        tidy.chop(1);
    }
    if (!tidy.isEmpty()) {
        m_status = tidy;
    }
    m_progress = progress;
    emit statusChanged();
}

void Game::follow(MinecraftInstance* instance, LaunchController* controller)
{
    m_controller = controller;
    const auto account = APPLICATION->accounts()->defaultAccount();
    m_player = account ? account->profileName() : QString();
    setStatus(tr("Opening the realm"), -1);
    setPhase(Phase::Preparing);

    disconnect(m_processWatch);
    m_processWatch = connect(instance, &BaseInstance::gameProcessChanged, this, [this](bool running) {
        if (running) {
            m_startedAt = QDateTime::currentDateTime();
            setPhase(Phase::Running);
        }
    });
    connect(controller, &Task::status, this, [this](const QString& text) { setStatus(text, -1); });
    connect(controller, &LaunchController::stepStarted, this, [this](Task* task) {
        connect(task, &Task::status, this, [this](const QString& text) { setStatus(text, m_progress); });
        connect(task, &Task::progress, this, [this](qint64 current, qint64 total) {
            // Tiny jobs flash by; a meter would only flicker.
            setStatus({}, total > 5 ? qBound(0.0, double(current) / double(total), 1.0) : -1);
        });
        connect(task, &Task::finished, this, [this] { setStatus(tr("Starting Minecraft"), -1); });
        setStatus(task->getStatus(), -1);
    });
    connect(controller, &LaunchController::playingOffline, this, [this] { emit notice(tr("No connection to Microsoft, so you are playing offline")); });

    const auto end = [this] {
        m_controller = nullptr;
        setPhase(Phase::Idle);
    };
    connect(controller, &Task::succeeded, this, end);
    connect(controller, &Task::aborted, this, end);
    connect(controller, &Task::failed, this, [this, end](const QString& reason) {
        end();
        emit crashed(reason);
    });
}

void Game::play()
{
    if (auto* instance = m_modpack->instance(); instance && m_phase == Phase::Idle) {
        APPLICATION->launch(instance);
    }
}

void Game::playWorld(const QString& folder)
{
    if (auto* instance = m_modpack->instance(); instance && m_phase == Phase::Idle) {
        APPLICATION->launch(instance, LaunchMode::Normal, std::make_shared<MinecraftTarget>(MinecraftTarget::parse(folder, true)));
    }
}

void Game::stop()
{
    if (m_phase == Phase::Running) {
        emit stopQuestioned();
    } else {
        stopNow();
    }
}

void Game::stopNow()
{
    if (m_controller) {
        m_controller->abortNow();
    }
}

void Game::openPage(const QString& shelf)
{
    if (auto* instance = m_modpack->instance()) {
        APPLICATION->showInstanceWindow(instance, shelf == "shots" ? "screenshots" : shelf);
    }
}
