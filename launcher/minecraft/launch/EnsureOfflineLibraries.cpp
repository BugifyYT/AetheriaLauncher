// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Prism Launcher - Minecraft Launcher
 *  Copyright (C) 2026 Octol1ttle <l1ttleofficial@outlook.com>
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

#include "EnsureOfflineLibraries.h"

#include "minecraft/LaunchProfile.h"
#include "minecraft/Library.h"
#include "minecraft/PackProfile.h"

EnsureOfflineLibraries::EnsureOfflineLibraries(LaunchTask* parent, MinecraftInstance* instance) : LaunchStep(parent), m_instance(instance)
{}

void EnsureOfflineLibraries::executeTask()
{
    const auto profile = m_instance->getPackProfile()->getProfile();
    if (!profile || profile->getMinecraftVersion().isEmpty() || !profile->getMainJar()) {
        emit logLine(tr("Required Minecraft/Fabric version metadata is missing or incomplete.\n"
                        "An Internet connection is required to download it during the first installation. Connect to the Internet and "
                        "launch the instance again in online mode (or use 'Update modpack' in the launcher) to finish the installation."),
                     MessageLevel::Fatal);
        emitFailed("Required version metadata is missing");
        return;
    }

    const QStringList problems = profile->verifyLibraryFiles(m_instance->runtimeContext(), m_instance->getLocalLibraryPath(),
                                                             m_instance->jarModsDir(), true);

    if (problems.isEmpty()) {
        emitSucceeded();
        return;
    }

    emit logLine("Missing or invalid libraries:", MessageLevel::Error);
    for (const auto& problem : problems) {
        emit logLine("  " + problem, MessageLevel::Error);
    }
    emit logLine(tr("\nThis instance cannot be launched because %1 required game file(s) are missing or invalid.\n"
                    "An Internet connection is required to download them during the first installation. Connect to the Internet and "
                    "launch the instance again in online mode (or use 'Update modpack' in the launcher) to finish downloading all "
                    "required Minecraft, Fabric and Mojang libraries.")
                     .arg(problems.size()),
                 MessageLevel::Fatal);
    emitFailed("Required libraries are missing or invalid");
}
