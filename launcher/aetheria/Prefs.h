// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QObject>
#include <QVariant>

class Modpack;
class QWidget;

/// The settings people actually change. They live in the same places as the
/// advanced settings, so both always agree.
class Prefs : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString skyMode READ skyMode WRITE setSkyMode NOTIFY changed)
    Q_PROPERTY(bool reduceMotion READ reduceMotion WRITE setReduceMotion NOTIFY changed)
    Q_PROPERTY(int maxMemory READ maxMemory WRITE setMaxMemory NOTIFY changed)
    Q_PROPERTY(int systemMemory READ systemMemory CONSTANT)
    Q_PROPERTY(bool launchMaximized READ launchMaximized WRITE setLaunchMaximized NOTIFY changed)
    Q_PROPERTY(int windowWidth READ windowWidth WRITE setWindowWidth NOTIFY changed)
    Q_PROPERTY(int windowHeight READ windowHeight WRITE setWindowHeight NOTIFY changed)
    Q_PROPERTY(bool closeAfterLaunch READ closeAfterLaunch WRITE setCloseAfterLaunch NOTIFY changed)
    Q_PROPERTY(bool showConsole READ showConsole WRITE setShowConsole NOTIFY changed)
    Q_PROPERTY(bool automaticJava READ automaticJava WRITE setAutomaticJava NOTIFY changed)
    Q_PROPERTY(QString javaPath READ javaPath NOTIFY changed)
    Q_PROPERTY(QString jvmArgs READ jvmArgs WRITE setJvmArgs NOTIFY changed)

   public:
    Prefs(Modpack* modpack, QWidget* window);

    QString skyMode() const;
    void setSkyMode(const QString& mode);
    bool reduceMotion() const;
    void setReduceMotion(bool reduce);
    int maxMemory() const { return read("OverrideMemory", "MaxMemAlloc").toInt(); }
    void setMaxMemory(int mib);
    int systemMemory() const;
    bool launchMaximized() const { return read("OverrideWindow", "LaunchMaximized").toBool(); }
    void setLaunchMaximized(bool on) { write("OverrideWindow", "LaunchMaximized", on); }
    int windowWidth() const { return read("OverrideWindow", "MinecraftWinWidth").toInt(); }
    void setWindowWidth(int width) { write("OverrideWindow", "MinecraftWinWidth", width); }
    int windowHeight() const { return read("OverrideWindow", "MinecraftWinHeight").toInt(); }
    void setWindowHeight(int height) { write("OverrideWindow", "MinecraftWinHeight", height); }
    bool closeAfterLaunch() const { return read("OverrideMiscellaneous", "CloseAfterLaunch").toBool(); }
    void setCloseAfterLaunch(bool on) { write("OverrideMiscellaneous", "CloseAfterLaunch", on); }
    bool showConsole() const { return read("OverrideConsole", "ShowConsole").toBool(); }
    void setShowConsole(bool on) { write("OverrideConsole", "ShowConsole", on); }
    bool automaticJava() const;
    void setAutomaticJava(bool on);
    QString javaPath() const;
    QString jvmArgs() const { return read("OverrideJavaArgs", "JvmArgs").toString(); }
    void setJvmArgs(const QString& args) { write("OverrideJavaArgs", "JvmArgs", args.trimmed()); }

    Q_INVOKABLE void browseJava();
    Q_INVOKABLE void reload() { emit changed(); }

   signals:
    void changed();
    void reduceMotionChanged();

   private:
    /// Aetheria follows the general settings unless its own were switched on in the
    /// advanced window. Read and write whichever one counts.
    QVariant read(const char* gate, const char* key) const;
    void write(const char* gate, const char* key, const QVariant& value);

    Modpack* m_modpack;
    QWidget* m_window;
};
