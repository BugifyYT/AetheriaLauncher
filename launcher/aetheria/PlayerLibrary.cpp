// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/PlayerLibrary.h"

#include <QDir>
#include <QLocale>
#include <QUrl>
#include <QtConcurrentRun>

#include "DesktopServices.h"
#include "FileSystem.h"
#include "aetheria/Modpack.h"
#include "minecraft/MinecraftInstance.h"
#include "minecraft/World.h"

namespace {
QString ago(const QDateTime& when)
{
    if (!when.isValid() || when.toMSecsSinceEpoch() <= 0) {
        return {};
    }
    const auto today = QDate::currentDate();
    const qint64 days = when.toLocalTime().date().daysTo(today);
    if (days <= 0) {
        return PlayerLibrary::tr("today at %1").arg(QLocale().toString(when.toLocalTime().time(), QLocale::ShortFormat));
    }
    if (days == 1) {
        return PlayerLibrary::tr("yesterday");
    }
    if (days < 14) {
        return PlayerLibrary::tr("%1 days ago").arg(days);
    }
    if (days < 60) {
        return PlayerLibrary::tr("%1 weeks ago").arg(days / 7);
    }
    return QLocale().toString(when.toLocalTime().date(), QLocale::LongFormat);
}

struct Found {
    QVariantList worlds;
    QVariantList screenshots;
};

Found scan(const QString& worldDir, const QString& shotDir)
{
    Found found;
    QList<World> worlds;
    const auto folders = QDir(worldDir).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const auto& info : folders) {
        World world(info);
        world.loadMetadata();
        if (world.isValid()) {
            worlds.append(world);
        }
    }
    std::ranges::sort(worlds, [](const World& a, const World& b) { return a.lastPlayed() > b.lastPlayed(); });
    for (const auto& world : worlds) {
        const QString mode = world.gameType().toTranslatedString();
        const QString when = ago(world.lastPlayed());
        const QString icon = QDir(world.container().absoluteFilePath()).filePath("icon.png");
        found.worlds.append(QVariantMap{
            { "name", world.name().isEmpty() ? world.folderName() : world.name() },
            { "folder", world.folderName() },
            { "icon", QFile::exists(icon) ? QUrl::fromLocalFile(icon).toString() : QString() },
            { "detail", when.isEmpty() ? mode : PlayerLibrary::tr("%1, played %2").arg(mode, when) },
        });
    }

    const auto shots = QDir(shotDir).entryInfoList({ "*.png", "*.jpg" }, QDir::Files, QDir::Time);
    for (const auto& info : shots.mid(0, 60)) {
        found.screenshots.append(QVariantMap{
            { "name", ago(info.lastModified()) },
            { "path", info.absoluteFilePath() },
            { "url", QUrl::fromLocalFile(info.absoluteFilePath()).toString() },
        });
    }
    return found;
}
}  // namespace

PlayerLibrary::PlayerLibrary(Modpack* modpack, QObject* parent) : QObject(parent), m_modpack(modpack)
{
    refresh();
}

void PlayerLibrary::refresh()
{
    const int request = ++m_request;
    auto* instance = m_modpack->instance();
    if (!instance) {
        m_worlds.clear();
        m_screenshots.clear();
        emit changed();
        return;
    }
    QtConcurrent::run(scan, instance->worldDir(), FS::PathCombine(instance->gameRoot(), "screenshots")).then(this, [this, request](const Found& found) {
        if (request == m_request && (found.worlds != m_worlds || found.screenshots != m_screenshots)) {
            m_worlds = found.worlds;
            m_screenshots = found.screenshots;
            emit changed();
        }
    });
}

void PlayerLibrary::openFolder(const QString& shelf)
{
    auto* instance = m_modpack->instance();
    if (!instance) {
        return;
    }
    const QString path = shelf == "worlds"  ? instance->worldDir()
                         : shelf == "shots" ? FS::PathCombine(instance->gameRoot(), "screenshots")
                         : shelf == "mods"  ? instance->modsRoot()
                                            : instance->gameRoot();
    DesktopServices::openPath(path, true);
}

void PlayerLibrary::openFile(const QString& path)
{
    DesktopServices::openPath(path);
}
