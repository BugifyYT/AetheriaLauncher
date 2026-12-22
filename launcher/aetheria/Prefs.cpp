// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/Prefs.h"

#include <QDir>
#include <QFileDialog>
#include <QFileInfo>

#include "Application.h"
#include "HardwareInfo.h"
#include "aetheria/Modpack.h"
#include "minecraft/MinecraftInstance.h"
#include "settings/SettingsObject.h"

Prefs::Prefs(Modpack* modpack, QWidget* window) : QObject(window), m_modpack(modpack), m_window(window)
{
    connect(APPLICATION, &Application::globalSettingsApplied, this, &Prefs::changed);
}

QVariant Prefs::read(const char* gate, const char* key) const
{
    if (auto* instance = m_modpack->instance(); instance && instance->settings()->get(gate).toBool()) {
        return instance->settings()->get(key);
    }
    return APPLICATION->settings()->get(key);
}

void Prefs::write(const char* gate, const char* key, const QVariant& value)
{
    auto* instance = m_modpack->instance();
    auto* target = instance && instance->settings()->get(gate).toBool() ? instance->settings() : APPLICATION->settings();
    if (target->get(key) != value) {
        target->set(key, value);
        emit changed();
    }
}

QString Prefs::skyMode() const
{
    return APPLICATION->settings()->get("AetheriaSky").toString();
}

void Prefs::setSkyMode(const QString& mode)
{
    APPLICATION->settings()->set("AetheriaSky", mode);
    emit changed();
}

bool Prefs::reduceMotion() const
{
    return APPLICATION->settings()->get("AetheriaReduceMotion").toBool();
}

void Prefs::setReduceMotion(bool reduce)
{
    APPLICATION->settings()->set("AetheriaReduceMotion", reduce);
    emit changed();
    emit reduceMotionChanged();
}

void Prefs::setMaxMemory(int mib)
{
    write("OverrideMemory", "MaxMemAlloc", mib);
    if (read("OverrideMemory", "MinMemAlloc").toInt() > mib) {
        write("OverrideMemory", "MinMemAlloc", mib);
    }
}

int Prefs::systemMemory() const
{
    return int(HardwareInfo::totalRamMiB());
}

bool Prefs::automaticJava() const
{
    auto* instance = m_modpack->instance();
    if (instance && instance->settings()->get("OverrideJavaLocation").toBool() && !instance->settings()->get("AutomaticJava").toBool()) {
        return false;
    }
    return APPLICATION->settings()->get("AutomaticJavaSwitch").toBool();
}

void Prefs::setAutomaticJava(bool on)
{
    APPLICATION->settings()->set("AutomaticJavaSwitch", on);
    APPLICATION->settings()->set("AutomaticJavaDownload", on);
    APPLICATION->settings()->set("UserAskedAboutAutomaticJavaDownload", true);
    if (auto* instance = m_modpack->instance(); instance && instance->settings()->get("OverrideJavaLocation").toBool()) {
        // Hand the choice back to the setting that is on screen.
        instance->settings()->set("OverrideJavaLocation", false);
    }
    emit changed();
}

QString Prefs::javaPath() const
{
    return QDir::toNativeSeparators(read("OverrideJavaLocation", "JavaPath").toString());
}

void Prefs::browseJava()
{
#ifdef Q_OS_WIN
    const QString filter = tr("Java (javaw.exe java.exe)");
#else
    const QString filter = tr("Java (java)");
#endif
    const QString path = QFileDialog::getOpenFileName(m_window, tr("Choose Java"), QFileInfo(javaPath()).path(), filter);
    if (!path.isEmpty()) {
        write("OverrideJavaLocation", "JavaPath", path);
    }
}
